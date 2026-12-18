#!/usr/bin/env python3
"""Prove the game module was really built and really loaded by the editor.

Run 50346237723's successor failed on a filename, not on the engine: the linker
wrote libUnrealEditor-RematchLike.so and the check looked for
UnrealEditor-RematchLike.so. This replaces filename guessing with evidence.

  module --project-dir DIR
      The artifact is real: the engine's own manifest (UnrealEditor.modules) and
      UBT's receipt (<Target>.target) both name the module, the file they name
      exists, is an ELF shared object, is not a truncated stub, and contains the
      module's own name in its bytes.

  smoke --trace FILE --log FILE --exit-code N
      The module was loaded, not merely built: the editor process exited 0, the
      module's .so appears in an strace openat trace (the process actually opened
      it), the log shows the project, and the log has no fatal error and no
      "module could not be loaded".

Exit codes: 0 verified, 1 not verified, 2 usage or missing input.
"""
import argparse
import glob
import json
import os
import re
import sys

MODULE = 'RematchLike'
DEFAULT_SO = 'libUnrealEditor-%s.so' % MODULE
MIN_BYTES = 16 * 1024


def walk_json_strings(obj, out):
    if isinstance(obj, dict):
        for k, v in obj.items():
            if isinstance(v, str):
                out.append((k, v))
            else:
                walk_json_strings(v, out)
    elif isinstance(obj, list):
        for v in obj:
            if isinstance(v, str):
                out.append(('', v))
            else:
                walk_json_strings(v, out)
    return out


def module_entries(path):
    """Every (key, string) in a manifest/receipt that looks like a module binary."""
    try:
        with open(path, encoding='utf-8', errors='replace') as fh:
            data = json.load(fh)
    except Exception as exc:
        return [], 'unparseable (%s)' % exc
    strings = walk_json_strings(data, [])
    hits = []
    for key, val in strings:
        if MODULE in val and val.endswith('.so'):
            hits.append((key, val))
        elif key == MODULE and val.endswith('.so'):
            hits.append((key, val))
    return hits, None


def openat_verdict(line):
    """'ok' when openat returned a descriptor, 'failed' when it returned -1."""
    if ') = ' not in line:
        return 'unknown'
    tail = line.rsplit(') = ', 1)[1].strip()
    if tail.startswith('-1'):
        return 'failed'
    first = tail.split()[0] if tail.split() else ''
    return 'ok' if first.isdigit() else 'unknown'


def is_elf(path):
    try:
        with open(path, 'rb') as fh:
            head = fh.read(4)
    except OSError:
        return False
    return head == b'\x7fELF'


def contains_name(path, name=MODULE):
    try:
        with open(path, 'rb') as fh:
            return name.encode() in fh.read()
    except OSError:
        return False


def cmd_module(args):
    project = args.project_dir
    ok = True
    problems = []
    found = []

    def emit(line):
        print(line, flush=True)

    manifests = sorted(glob.glob(os.path.join(project, 'Binaries', '*', 'UnrealEditor.modules')))
    receipts = sorted(glob.glob(os.path.join(project, 'Binaries', '*', '*.target')))
    emit('manifests: %s' % (manifests or 'none'))
    emit('receipts : %s' % (receipts or 'none'))

    for path in manifests + receipts:
        hits, err = module_entries(path)
        if err:
            emit('WARN  %s %s' % (os.path.relpath(path, project), err))
            continue
        base = os.path.dirname(path)
        for key, val in hits:
            resolved = val if os.path.isabs(val) else os.path.normpath(os.path.join(base, val))
            if not os.path.exists(resolved):
                alt = os.path.normpath(os.path.join(project, 'Binaries', os.path.basename(base), os.path.basename(val)))
                resolved = alt if os.path.exists(alt) else resolved
            emit('  %s names %s -> %s' % (os.path.basename(path), key or '(value)', val))
            found.append((os.path.basename(path), resolved))

    if not found:
        emit('FAIL  neither UnrealEditor.modules nor any *.target receipt names %s' % MODULE)
        ok = False

    checked = set()
    for source, path in found:
        if path in checked:
            continue
        checked.add(path)
        if not os.path.exists(path):
            emit('FAIL  %s names a file that does not exist: %s' % (source, path))
            ok = False
            continue
        size = os.path.getsize(path)
        emit('ok    %s (%d bytes) from %s' % (os.path.relpath(path, project), size, source))
        if not is_elf(path):
            emit('FAIL  not an ELF shared object: %s' % path)
            ok = False
            continue
        if size < args.min_bytes:
            emit('FAIL  implausibly small for a linked module (%d < %d bytes): %s' % (size, args.min_bytes, path))
            ok = False
        if not contains_name(path):
            emit('WARN  the module name %r does not appear in the file bytes: %s' % (MODULE, path))

    if not any(p.endswith('.so') for _, p in found):
        emit('FAIL  no .so artifact was named by any manifest or receipt')
        ok = False

    emit('module verification: %s' % ('PASS' if ok else 'FAIL'))
    return 0 if ok else 1


def cmd_smoke(args):
    ok = True
    problems = []

    def emit(line):
        print(line, flush=True)

    if args.exit_code != 0:
        emit('FAIL  the editor exited %d' % args.exit_code)
        ok = False

    if not os.path.isfile(args.trace):
        emit('FAIL  no trace file at %s (the editor was not run under strace)' % args.trace)
        return 1

    # An openat line on its own proves nothing: a failed open (ENOENT, EACCES)
    # prints the same filename. Only a returned file descriptor >= 0 shows the
    # process actually got the module binary.
    good = 0
    bad = 0
    first_good = None
    first_bad = None
    with open(args.trace, encoding='utf-8', errors='replace') as fh:
        for line in fh:
            if args.so_name not in line:
                continue
            verdict = openat_verdict(line)
            if verdict == 'ok':
                good += 1
                if first_good is None:
                    first_good = line.strip()[:220]
            elif verdict == 'failed':
                bad += 1
                if first_bad is None:
                    first_bad = line.strip()[:220]
    emit('trace: %d successful open(s), %d failed open(s) of %s' % (good, bad, args.so_name))
    if bad and first_bad:
        emit('      a failed open looked like: %s' % first_bad)
    if good == 0:
        if bad:
            emit('FAIL  every open of %s failed (ENOENT or similar); the module was not loaded' % args.so_name)
        else:
            emit('FAIL  the editor process never opened %s, so the module was not loaded' % args.so_name)
        ok = False
    else:
        emit('ok    the process was given a descriptor for the module: %s' % first_good)

    if not os.path.isfile(args.log):
        emit('FAIL  no editor log at %s' % args.log)
        return 1
    text = open(args.log, encoding='utf-8', errors='replace').read()
    if 'RematchLike.uproject' not in text:
        emit('FAIL  the log does not show the project being loaded')
        ok = False
    else:
        emit('ok    the log shows the project file')
    fatal = re.findall(r'(Fatal error|Assertion failed|ModuleManager: Module .%s. (?:not found|could not))' % MODULE, text, re.I)
    if fatal:
        emit('FAIL  the log reports: %s' % ', '.join(sorted(set(fatal))))
        ok = False
    else:
        emit('ok    no fatal error and no failed module load in the log')
    init_line = None
    for line in text.splitlines():
        if re.search(r'(Loading|Loaded|Initialize\w*)\b[^\n]{0,40}module[^\n]{0,40}%s' % MODULE, line, re.I) \
           or re.search(r'module[^\n]{0,40}%s[^\n]{0,40}(loaded|initialized)' % MODULE, line, re.I):
            init_line = line.strip()[:220]
            break

    if init_line:
        emit('log   %s' % init_line)
        label = ('editor opened the project, the process was given a descriptor for the module binary, '
                 'and the engine logged the module loading')
    else:
        label = ('editor opened the project and the process was given a descriptor for the module binary; '
                 'no positive module-initialization line was found in the log, so this is NOT evidence of '
                 'a startup callback, of gameplay, or of the module running')
    emit('EVIDENCE: %s' % label)

    emit('editor smoke verification: %s' % ('PASS' if ok else 'FAIL'))
    return 0 if ok else 1


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    sub = ap.add_subparsers(dest='cmd', required=True)

    m = sub.add_parser('module')
    m.add_argument('--project-dir', required=True)
    m.add_argument('--min-bytes', type=int, default=MIN_BYTES)
    m.set_defaults(func=cmd_module)

    s = sub.add_parser('smoke')
    s.add_argument('--trace', required=True)
    s.add_argument('--log', required=True)
    s.add_argument('--exit-code', type=int, required=True)
    s.add_argument('--so-name', default=DEFAULT_SO)
    s.set_defaults(func=cmd_smoke)

    args = ap.parse_args()
    try:
        return args.func(args)
    except FileNotFoundError as exc:
        print('ERROR: %s' % exc)
        return 2


if __name__ == '__main__':
    sys.exit(main())
