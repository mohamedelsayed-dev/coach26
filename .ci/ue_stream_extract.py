#!/usr/bin/env python3
"""Extract a remote zip without ever storing it.

Reads the central directory with HTTP range requests, then streams the archive
once from front to back, writing only the entries it keeps. Peak disk use is the
extracted tree, never the archive, which is what makes a full-engine extract fit
on a runner that cannot hold the 41 GiB archive and the engine at once.

  python3 ue_stream_extract.py URL DEST [--skip-prefix P]... [--only-prefix P]...
                               [--min-free-gib N] [--chunk-mib N] [--list]
"""
import os, sys, zlib, struct, time, shutil, urllib.request

UA = {'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36'}


def fetch(url, start, end, retries=4):
    last = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={**UA, 'Range': f'bytes={start}-{end}'})
            with urllib.request.urlopen(req, timeout=180) as r:
                return r.read()
        except urllib.error.HTTPError as exc:
            if exc.code in (401, 403):
                raise RuntimeError(f'link refused ({exc.code}); the signed URL is expired or not valid for ranges')
            last = exc
            time.sleep(1.5 * (attempt + 1))
        except Exception as exc:  # transient CDN failures happen
            last = exc
            time.sleep(1.5 * (attempt + 1))
    raise RuntimeError(f'range {start}-{end} failed: {last}')


def remote_size(url):
    req = urllib.request.Request(url, headers={**UA, 'Range': 'bytes=0-0'})
    with urllib.request.urlopen(req, timeout=60) as r:
        cr = r.headers.get('Content-Range') or ''
        cl = r.headers.get('Content-Length') or ''
    if '/' in cr:
        return int(cr.split('/')[1])
    if cl:
        return int(cl)
    raise RuntimeError('server did not report a size')


def read_central_directory(url, total):
    tail_start = max(0, total - 300000)
    tail = fetch(url, tail_start, total - 1)
    loc = tail.rfind(b'PK\x06\x07')
    if loc >= 0:
        z64 = struct.unpack('<Q', tail[loc + 8:loc + 16])[0]
        rec = fetch(url, z64, z64 + 55)
        cd_size, cd_off = struct.unpack('<QQ', rec[40:56])
    else:
        eocd = tail.rfind(b'PK\x05\x06')
        if eocd < 0:
            raise RuntimeError('no end-of-central-directory record found')
        cd_size, cd_off = struct.unpack('<II', tail[eocd + 12:eocd + 20])
    buf = b''
    start = cd_off
    step = 8 * 1024 * 1024
    while len(buf) < cd_size:
        end = min(start + step - 1, cd_off + cd_size - 1)
        buf += fetch(url, start, end)
        start = end + 1
    entries = []
    p = 0
    while p < len(buf) - 46 and buf[p:p + 4] == b'PK\x01\x02':
        (sig, vmb, vne, flag, comp, mt, md, crc, csize, usize,
         nlen, elen, clen, dstart, iattr, eattr, lho) = struct.unpack('<IHHHHHHIIIHHHHHII', buf[p:p + 46])
        name = buf[p + 46:p + 46 + nlen].decode('utf-8', 'replace')
        entries.append((lho, name, csize, usize, comp))
        p += 46 + nlen + elen + clen
    entries.sort()
    return entries


def wanted(name, only, skip):
    if name.endswith('/'):
        return False
    if any(name.startswith(s) for s in skip):
        return False
    if only and not any(name.startswith(o) for o in only):
        return False
    return True


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 1
    if sys.argv[1] == '--url-file':
        raw = open(sys.argv[2]).read()
        import re as _re
        m = _re.search(r'url\s*=\s*"(.*)"', raw)
        url = m.group(1) if m else raw.strip()
        dest = sys.argv[3]
        args = sys.argv[4:]
    else:
        url, dest = sys.argv[1], sys.argv[2]
        args = sys.argv[3:]
    only, skip = [], []
    min_free_gib, chunk_mib, list_only = 2.0, 32, False
    i = 0
    while i < len(args):
        a = args[i]
        if a == '--only-prefix':
            only.append(args[i + 1]); i += 2
        elif a == '--skip-prefix':
            skip.append(args[i + 1]); i += 2
        elif a == '--min-free-gib':
            min_free_gib = float(args[i + 1]); i += 2
        elif a == '--chunk-mib':
            chunk_mib = int(args[i + 1]); i += 2
        elif a == '--list':
            list_only = True; i += 1
        else:
            print('unknown argument', a); return 1

    total = remote_size(url)
    print(f'archive bytes: {total}')
    entries = read_central_directory(url, total)
    keep = [e for e in entries if wanted(e[1], only, skip)]
    need = sum(e[3] for e in keep)
    print(f'entries: {len(entries)}, keeping {len(keep)}, {need/2**30:.2f} GiB unpacked')
    if list_only:
        for e in keep[:20]:
            print(f'  {e[3]/2**20:8.1f} MiB  {e[1]}')
        return 0

    os.makedirs(dest, exist_ok=True)
    du = shutil.disk_usage(dest)
    reserve = int(min_free_gib * 2**30)
    if du.free < need + reserve:
        print(f'not enough space: need {need/2**30:.2f} GiB + {min_free_gib} GiB reserve, have {du.free/2**30:.2f} GiB')
        return 3

    chunk = chunk_mib * 1024 * 1024
    buf = b''
    buf_start = 0
    written = 0
    done = 0
    t0 = time.time()

    def ensure(end):
        nonlocal buf, buf_start
        while buf_start + len(buf) <= end:
            start = buf_start + len(buf)
            stop = min(start + chunk - 1, total - 1)
            buf += fetch(url, start, stop)
            if len(buf) > 4 * chunk:  # keep the buffer bounded
                drop = len(buf) - 2 * chunk
                buf = buf[drop:]
                buf_start += drop

    for lho, name, csize, usize, comp in keep:
        ensure(lho + 29)
        off = lho - buf_start
        hdr = buf[off:off + 30]
        if hdr[:4] != b'PK\x03\x04':
            continue
        nlen, elen = struct.unpack('<HH', hdr[26:30])
        data_start = lho + 30 + nlen + elen
        ensure(data_start + csize - 1)
        raw = buf[data_start - buf_start: data_start - buf_start + csize]
        target = os.path.join(dest, name)
        os.makedirs(os.path.dirname(target) or dest, exist_ok=True)
        try:
            payload = zlib.decompress(raw, -15) if comp == 8 else raw
        except zlib.error:
            print('skip (decompress failed):', name)
            continue
        with open(target, 'wb') as fh:
            fh.write(payload)
        if name.startswith(('Engine/Build/BatchFiles', 'Engine/Binaries/Linux', 'Engine/Binaries/DotNET',
                            'Engine/Extras')) or name.endswith('.sh'):
            try:
                os.chmod(target, 0o755)
            except OSError:
                pass
        written += usize
        done += 1
        if done % 5000 == 0:
            el = time.time() - t0
            print(f'  {done}/{len(keep)} files, {written/2**30:.1f} GiB, {written/2**20/max(el,1):.0f} MiB/s', flush=True)
    el = time.time() - t0
    print(f'extracted {done} files, {written/2**30:.2f} GiB in {el/60:.1f} min ({written/2**20/max(el,1):.0f} MiB/s)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
