#!/usr/bin/env python3
"""Extract a remote zip over HTTP range requests, keeping the archive's Unix modes.

v3 replaces v2, which is the extractor that run 50326232186 used.

Why v2 failed: it restored +x from a hard-coded allowlist
(Engine/Build/BatchFiles, Engine/Binaries/Linux, Engine/Binaries/DotNET,
Engine/Extras, *.sh). Every other tool in the archive stayed 0644, so
Engine/Source/ThirdParty/Intel/ISPC/bin/Linux/ispc had no execute bit and
UnrealBuildTool died 5 s into the editor build with
  Win32Exception: ... '/home/runner/ue/Engine/Source/ThirdParty/Intel/ISPC/bin/Linux/ispc' ... Permission denied

v3 fixes that with two independent paths, so the result does not depend on how
the ZIP was authored:

  1. Per member, the Unix mode stored in the ZIP entry (external_attr >> 16) is
     applied, with setuid/setgid/sticky stripped and owner-write forced on so a
     later pass can still overwrite the file.
  2. After extraction a sweep walks the tree and restores +x on every regular
     file that is an ELF binary (\\x7fELF) or carries a #! interpreter line.
     This is the path that matters if Epic's archive was written by a tool that
     stored no Unix attributes at all.

Also new in v3, each independent of the mode fix:
  * symlink entries (S_IFLNK) are recreated as symlinks, after all regular files
    are written, and only when the target is relative and resolves inside the
    destination. v2 wrote them out as 30-byte text files, which breaks anything
    that execs a binary through them.
  * member names that are absolute, drive-qualified or contain '..' are refused
    rather than written outside the destination.
  * --verify-tools actually spawns the binaries UnrealBuildTool execs first
    (ispc, clang, ld.lld, the bundled dotnet host) and reports their real exit
    status, so a broken tool layout fails at the end of extraction instead of
    inside UBT.
  * --only-prefix + --verify-tools lets a run pull a few hundred MB (just the
    ISPC toolchain) and prove the exec-bit fix on the real archive before
    spending 40 minutes on the full 44 GB stream.
  * --verify-only re-checks an existing tree without touching the network.
    --no-verify skips the gate, for a canary extraction of a subtree that is not
    meant to contain the whole toolchain.

  python3 ue_stream_extract3.py --url-file CURLRC DEST [--skip-prefix P]...
                               [--only-prefix P]... [--min-free-gib N]
                               [--chunk-mib N] [--list] [--no-probe]
                               [--no-verify] [--report FILE]
  python3 ue_stream_extract3.py --verify-only DEST [--no-probe] [--report FILE]

Exit codes: 0 verified, 2 usage, 3 not enough space, 4 member failed / unsafe
member / required file missing, 5 the link was refused, 6 a tool that UBT
execs is missing, not executable, or does not start.
"""
import glob
import io
import os
import re
import shutil
import stat
import subprocess
import sys
import time
import urllib.error
import urllib.request
import zipfile

UA = {'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36'}

ELF_MAGIC = b'\x7fELF'
SHEBANG = b'#!'

# set by verify_tools so locate() knows the tree it is searching
ROOT = ['']

# Files the pipeline itself needs. ('exe' = must be executable, 'file' = present)
REQUIRED_FILES = [
    ('Engine/Build/BatchFiles/Linux/Build.sh', 'exe'),
    ('Engine/Binaries/Linux/UnrealEditor', 'exe'),
    ('Engine/Binaries/Linux/UnrealEditor-Cmd', 'exe'),
    ('Engine/Binaries/DotNET/UnrealBuildTool/UnrealBuildTool.dll', 'file'),
]

# The tools UBT execs before it compiles anything.
#
# name, exact globs, bare filenames to search for, probe args, fatal-if-absent.
#
# Every one of these is fatal when absent, because each is required: ispc is what
# UBT probes first and what killed v6, the dotnet host runs UnrealBuildTool, and
# the clang/lld pair is UE 5.9's bundled native toolchain. The globs come from the
# real archive index (Engine/Extras/ThirdPartyNotUE/SDKs/HostLinux/Linux_x64/
# v26_clang-20.1.8-rockylinux8/x86_64-unknown-linux-gnu/bin), with a bounded
# name search as a fallback so a future engine version is still found.
PROBE_TOOLS = [
    ('ispc', ['Engine/Source/ThirdParty/Intel/ISPC/bin/Linux/ispc'],
     ['ispc'], ['--version'], True),
    # UE 5.9's installed Linux build ships its own native toolchain here; read from
    # the real archive index, not guessed. Both are fatal again now that the
    # expected path is known: a missing compiler means a broken tree, not a
    # different layout.
    ('clang', ['Engine/Extras/ThirdPartyNotUE/SDKs/HostLinux/Linux_x64/*/x86_64-unknown-linux-gnu/bin/clang',
               'Engine/Source/ThirdParty/*/clang-*/bin/clang'],
     ['clang'], ['--version'], True),
    ('ld.lld', ['Engine/Extras/ThirdPartyNotUE/SDKs/HostLinux/Linux_x64/*/x86_64-unknown-linux-gnu/bin/ld.lld',
                'Engine/Source/ThirdParty/*/clang-*/bin/ld.lld'],
     ['ld.lld'], ['--version'], True),
    ('dotnet', ['Engine/Binaries/ThirdParty/DotNet/*/linux-x64/dotnet',
                'Engine/Binaries/ThirdParty/DotNet/*/dotnet'],
     ['dotnet'], ['--list-runtimes'], True),
]


def locate(patterns, names, roots, max_depth=10):
    """First path matching a glob, else a bounded walk for a file of that name."""
    for pat in patterns:
        found = sorted(glob.glob(os.path.join(ROOT[0], pat)))
        if found:
            return found[0]
    for root in roots:
        base = os.path.join(ROOT[0], root)
        if not os.path.isdir(base):
            continue
        depth0 = base.rstrip('/').count('/')
        for cur, dirs, files in os.walk(base):
            if cur.count('/') - depth0 >= max_depth:
                dirs[:] = []
            for fn in files:
                if fn in names:
                    return os.path.join(cur, fn)
    return None


class RangeReader(io.RawIOBase):
    """Seekable read-only file over HTTP ranges, with a small chunk cache."""

    def __init__(self, url, chunk=32 * 1024 * 1024, cache_chunks=6):
        self.url = url
        self.chunk = chunk
        self.cache_chunks = cache_chunks
        self.cache = {}
        self.order = []
        self.pos = 0
        self.requests = 0
        self.bytes_fetched = 0
        self.size = self._size()

    def _size(self):
        req = urllib.request.Request(self.url, headers={**UA, 'Range': 'bytes=0-0'})
        with urllib.request.urlopen(req, timeout=60) as r:
            cr = r.headers.get('Content-Range') or ''
            cl = r.headers.get('Content-Length') or ''
        if '/' in cr:
            return int(cr.split('/')[1])
        if cl:
            return int(cl)
        raise RuntimeError('server did not report a size')

    def readable(self):
        return True

    def seekable(self):
        return True

    def tell(self):
        return self.pos

    def seek(self, off, whence=0):
        if whence == 0:
            self.pos = off
        elif whence == 1:
            self.pos += off
        else:
            self.pos = self.size + off
        return self.pos

    def _chunk(self, idx):
        if idx in self.cache:
            return self.cache[idx]
        a = idx * self.chunk
        b = min(a + self.chunk - 1, self.size - 1)
        data = None
        last = None
        for attempt in range(4):
            try:
                req = urllib.request.Request(self.url, headers={**UA, 'Range': f'bytes={a}-{b}'})
                with urllib.request.urlopen(req, timeout=180) as r:
                    data = r.read()
                break
            except urllib.error.HTTPError as exc:
                if exc.code in (401, 403):
                    raise RuntimeError(f'link refused ({exc.code}); the signed URL is expired or will not serve ranges')
                last = exc
                time.sleep(1.5 * (attempt + 1))
            except Exception as exc:
                last = exc
                time.sleep(1.5 * (attempt + 1))
        if data is None:
            raise RuntimeError(f'range {a}-{b} failed: {last}')
        self.requests += 1
        self.bytes_fetched += len(data)
        self.cache[idx] = data
        self.order.append(idx)
        while len(self.order) > self.cache_chunks:
            old = self.order.pop(0)
            self.cache.pop(old, None)
        return data

    def read(self, n=-1):
        if n is None or n < 0:
            n = self.size - self.pos
        if n == 0:
            return b''
        out = bytearray()
        while n > 0 and self.pos < self.size:
            idx = self.pos // self.chunk
            off = self.pos - idx * self.chunk
            data = self._chunk(idx)
            take = min(n, len(data) - off)
            if take <= 0:
                break
            out += data[off:off + take]
            self.pos += take
            n -= take
        return bytes(out)

    def readinto(self, b):
        data = self.read(len(b))
        b[:len(data)] = data
        return len(data)


def safe_target(dest, name):
    """Map an archive member name to a path inside dest, or refuse it."""
    if not name or name.startswith('/') or name.startswith('\\'):
        return None, 'absolute path'
    if re.match(r'^[A-Za-z]:[\\/]', name):
        return None, 'drive-qualified path'
    parts = [p for p in name.replace('\\', '/').split('/') if p not in ('', '.')]
    if not parts:
        return None, 'empty path'
    if any(p == '..' for p in parts):
        return None, 'parent-directory escape'
    target = os.path.join(dest, *parts)
    root = os.path.realpath(dest)
    if os.path.commonpath([root, os.path.realpath(target)]) != root:
        return None, 'resolves outside destination'
    return target, None


def member_perm(info):
    """Permissions to apply for a regular member: stored mode, sanitised."""
    raw = (info.external_attr >> 16) & 0xFFFF
    perm = raw & 0o777
    if not perm:
        return 0o644, False          # archive carried no Unix mode
    if not perm & 0o200:
        perm |= 0o600                # keep it overwritable on the next pass
    return perm, bool(perm & 0o111)


def member_is_symlink(info):
    return stat.S_ISLNK((info.external_attr >> 16) & 0xFFFF)


def sweep_executables(dest, log):
    """Restore +x on ELF binaries and #! scripts the archive stored without a mode."""
    fixed = 0
    scanned = 0
    examples = []
    for root, dirs, files in os.walk(dest):
        for fn in files:
            path = os.path.join(root, fn)
            try:
                st = os.lstat(path)
            except OSError:
                continue
            if not stat.S_ISREG(st.st_mode):
                continue
            if st.st_mode & 0o111:
                continue
            scanned += 1
            try:
                with open(path, 'rb') as fh:
                    head = fh.read(4)
            except OSError:
                continue
            if head == ELF_MAGIC or head[:2] == SHEBANG:
                try:
                    # a mode-less archive yields 0600 from some ZIP writers; the
                    # exec bit is what matters, and a tool must stay readable to
                    # the runner user, so settle on a plain 0755
                    os.chmod(path, (st.st_mode & 0o777) | 0o755)
                except OSError as exc:
                    log.append(f'sweep: chmod failed {path}: {exc}')
                    continue
                fixed += 1
                if len(examples) < 8:
                    examples.append(os.path.relpath(path, dest))
    return scanned, fixed, examples


def verify_tools(dest, probe=True):
    """Check the layout UBT needs and spawn each tool UBT execs first."""
    ok = True
    lines = []

    def emit(s):
        lines.append(s)
        print(s, flush=True)

    emit('--- engine tool inventory ---')
    for rel, kind in REQUIRED_FILES:
        p = os.path.join(dest, rel)
        if not os.path.isfile(p):
            emit(f'MISSING   {rel}')
            ok = False
            continue
        mode = stat.S_IMODE(os.stat(p).st_mode)
        if kind == 'exe' and not os.access(p, os.X_OK):
            emit(f'NO-EXEC   {rel}  mode={oct(mode)}')
            ok = False
        else:
            emit(f'ok        {rel}  mode={oct(mode)}')

    ROOT[0] = dest
    for name, patterns, names, args, fatal in PROBE_TOOLS:
        path = locate(patterns, names, ['Engine/Source/ThirdParty', 'Engine/Extras',
                                        'Engine/Binaries/ThirdParty'])
        if not path:
            if fatal:
                emit(f'MISSING   {name} (looked for {", ".join(patterns)} and by name under Engine)')
                ok = False
            else:
                emit(f'warn      {name} not located by name under Engine; '
                     f'UnrealBuildTool resolves its own toolchain, so this is not fatal')
            continue
        rel = os.path.relpath(path, dest)
        mode = stat.S_IMODE(os.stat(path).st_mode)
        if not os.access(path, os.X_OK):
            emit(f'NO-EXEC   {rel}  mode={oct(mode)}  (this is the v6 failure: UBT gets "Permission denied")')
            ok = False
            continue
        if not probe:
            emit(f'ok        {rel}  mode={oct(mode)}  (not spawned, --no-probe)')
            continue
        try:
            res = subprocess.run([path] + args, capture_output=True, timeout=240, cwd=dest)
        except PermissionError as exc:
            emit(f'NO-EXEC   {rel}  spawn refused: {exc}')
            ok = False
            continue
        except subprocess.TimeoutExpired:
            emit(f'TIMEOUT   {rel} {" ".join(args)} did not return in 240 s')
            ok = False
            continue
        except OSError as exc:
            emit(f'BROKEN    {rel}  cannot start: {exc}')
            ok = False
            continue
        first = ''
        blob = (res.stdout or b'') + (res.stderr or b'')
        for line in blob.decode('utf-8', 'replace').splitlines():
            if line.strip():
                first = line.strip()
                break
        if res.returncode != 0:
            emit(f'BROKEN    {rel} {" ".join(args)} exited {res.returncode}: {first}')
            ok = False
        else:
            emit(f'ok        {rel}  mode={oct(mode)}  {" ".join(args)} -> {first}')

    installed = os.path.isfile(os.path.join(dest, 'Engine/Build/InstalledBuild.txt'))
    emit(f'note      Engine/Build/InstalledBuild.txt present: {installed}'
         + ('' if installed else '  (without it UBT may treat the engine as a source build)'))
    emit('--- end tool inventory ---')
    return ok, lines


def main():
    argv = sys.argv[1:]
    if not argv:
        print(__doc__)
        return 2

    verify_only = False
    if argv[0] == '--verify-only':
        if len(argv) < 2:
            print(__doc__)
            return 2
        verify_only = True
        dest = argv[1]
        argv = argv[2:]
        url = None
    elif argv[0] == '--url-file':
        raw = open(argv[1]).read()
        m = re.search(r'url\s*=\s*"(.*)"', raw)
        url = m.group(1) if m else raw.strip()
        dest = argv[2]
        argv = argv[3:]
    else:
        url, dest = argv[0], argv[1]
        argv = argv[2:]

    only, skip = [], []
    min_free_gib, chunk_mib, list_only, probe, report = 2.0, 32, False, True, None
    do_verify = True
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == '--only-prefix':
            only.append(argv[i + 1]); i += 2
        elif a == '--skip-prefix':
            skip.append(argv[i + 1]); i += 2
        elif a == '--min-free-gib':
            min_free_gib = float(argv[i + 1]); i += 2
        elif a == '--chunk-mib':
            chunk_mib = int(argv[i + 1]); i += 2
        elif a == '--report':
            report = argv[i + 1]; i += 2
        elif a == '--list':
            list_only = True; i += 1
        elif a == '--no-probe':
            probe = False; i += 1
        elif a == '--no-verify':
            do_verify = False; i += 1
        else:
            print('unknown argument', a)
            return 2

    log = []
    rc = 0
    if verify_only:
        ok, lines = verify_tools(dest, probe=probe)
        log.extend(lines)
        rc = 0 if ok else 6
    else:
        rc = extract(url, dest, only, skip, min_free_gib, chunk_mib, list_only, probe, log,
                     do_verify=do_verify)
        if rc != 0:
            print('extraction failed with', rc)

    if report:
        with open(report, 'w') as fh:
            fh.write('\n'.join(log) + '\n')
        print('tool report written to', report)
    return rc


def extract(url, dest, only, skip, min_free_gib, chunk_mib, list_only, probe, log,
            do_verify=True):
    reader = RangeReader(url, chunk=chunk_mib * 1024 * 1024)
    print(f'archive bytes: {reader.size}')
    zf = zipfile.ZipFile(reader)

    def wanted(name):
        if name.endswith('/'):
            return False
        if any(name.startswith(s) for s in skip):
            return False
        if only and not any(name.startswith(o) for o in only):
            return False
        return True

    infos = [i for i in zf.infolist() if wanted(i.filename)]
    need = sum(i.file_size for i in infos)
    with_mode = sum(1 for i in infos if ((i.external_attr >> 16) & 0xFFFF))
    with_exec = sum(1 for i in infos if ((i.external_attr >> 16) & 0o111))
    print(f'members: {len(zf.infolist())}, keeping {len(infos)}, {need / 2**30:.2f} GiB unpacked')
    print(f'archive mode metadata: {with_mode}/{len(infos)} members carry a Unix mode, {with_exec} carry an exec bit')
    log.append(f'archive mode metadata: {with_mode}/{len(infos)} members carry a Unix mode, {with_exec} carry an exec bit')
    if list_only:
        for i in infos[:40]:
            m = (i.external_attr >> 16) & 0xFFFF
            print(f'  {i.file_size / 2**20:9.2f} MiB  mode={oct(m & 0o7777) if m else "none":>7}  {i.filename}')
        return 0

    os.makedirs(dest, exist_ok=True)
    free = shutil.disk_usage(dest).free
    reserve = int(min_free_gib * 2**30)
    print(f'free bytes: {free}, need {need} + reserve {reserve}')
    if free < need + reserve:
        print('not enough space')
        return 3

    t0 = time.time()
    written = 0
    failures = []
    refused = []
    links = []
    exec_restored = 0
    for n, info in enumerate(infos, 1):
        target, why = safe_target(dest, info.filename)
        if target is None:
            refused.append((info.filename, why))
            continue
        if member_is_symlink(info):
            links.append((info, target))
            continue
        perm, has_exec = member_perm(info)
        try:
            os.makedirs(os.path.dirname(target) or dest, exist_ok=True)
            with zf.open(info) as src, open(target, 'wb') as dst:
                shutil.copyfileobj(src, dst, 4 << 20)
            got = os.path.getsize(target)
            if got != info.file_size:
                raise RuntimeError(f'size {got} != {info.file_size}')
            os.chmod(target, perm)
            if has_exec:
                exec_restored += 1
        except Exception as exc:
            failures.append((info.filename, str(exc)))
            continue
        written += info.file_size
        if n % 5000 == 0:
            el = time.time() - t0
            print(f'  {n}/{len(infos)} members, {written / 2**30:.1f} GiB, '
                  f'{written / 2**20 / max(el, 1):.0f} MiB/s, {reader.requests} requests', flush=True)

    # symlinks last, so nothing is written through a link we created
    links_made = 0
    for info, target in links:
        try:
            with zf.open(info) as src:
                link_target = src.read(4096).decode('utf-8', 'replace')
            if os.path.isabs(link_target):
                refused.append((info.filename, 'symlink with absolute target'))
                continue
            resolved = os.path.realpath(os.path.join(os.path.dirname(target), link_target))
            if os.path.commonpath([os.path.realpath(dest), resolved]) != os.path.realpath(dest):
                refused.append((info.filename, 'symlink target escapes destination'))
                continue
            if os.path.lexists(target):
                os.unlink(target)
            os.symlink(link_target, target)
            links_made += 1
        except Exception as exc:
            failures.append((info.filename, f'symlink: {exc}'))

    el = time.time() - t0
    print(f'wrote {len(infos) - len(failures) - len(refused) - len(links)} members, {written} bytes '
          f'({written / 2**30:.2f} GiB) in {el / 60:.1f} min, {reader.requests} range requests, '
          f'{reader.bytes_fetched} bytes fetched')
    print(f'exec bit restored from archive mode on {exec_restored} members, {links_made} symlinks created')

    scanned, swept, examples = sweep_executables(dest, log)
    print(f'exec sweep: scanned {scanned} non-executable files, restored +x on {swept}')
    for e in examples:
        print('  sweep +x:', e)
    log.append(f'exec sweep: scanned {scanned}, restored +x on {swept}')
    log.extend('sweep +x: ' + e for e in examples)

    if failures:
        print(f'FAILED members: {len(failures)}')
        for name, why in failures[:10]:
            print('  ', name, '->', why)
        return 4
    if refused:
        print(f'REFUSED unsafe members: {len(refused)}')
        for name, why in refused[:10]:
            print('  ', name, '->', why)
        return 4

    if not do_verify:
        print('skipping the tool gate (--no-verify)')
        return 0
    ok, lines = verify_tools(dest, probe=probe)
    log.extend(lines)
    return 0 if ok else 6


if __name__ == '__main__':
    try:
        sys.exit(main())
    except RuntimeError as exc:
        print('ERROR:', exc)
        sys.exit(5)
