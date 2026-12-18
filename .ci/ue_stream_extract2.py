#!/usr/bin/env python3
"""Extract a remote zip with the standard library, over HTTP range requests.

zipfile does the ZIP64 parsing and the decompression; this file only supplies a
seekable, chunk-caching range reader, so nothing about the archive format is
re-implemented here.

  python3 ue_stream_extract2.py --url-file CURLRC DEST [--skip-prefix P]...
                                [--only-prefix P]... [--min-free-gib N]
                                [--chunk-mib N] [--list]

Exit codes: 0 all requested members written and verified, 3 not enough space,
4 a member failed or a required file is missing, 5 the link was refused.
"""
import io, os, re, shutil, sys, time, urllib.error, urllib.request, zipfile

UA = {'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36'}

REQUIRED = [
    'Engine/Build/BatchFiles/Linux/Build.sh',
    'Engine/Binaries/Linux/UnrealEditor',
    'Engine/Binaries/Linux/UnrealEditor-Cmd',
    'Engine/Binaries/DotNET/UnrealBuildTool/UnrealBuildTool.dll',
]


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


def main():
    argv = sys.argv[1:]
    if len(argv) < 3:
        print(__doc__)
        return 1
    if argv[0] == '--url-file':
        raw = open(argv[1]).read()
        m = re.search(r'url\s*=\s*"(.*)"', raw)
        url = m.group(1) if m else raw.strip()
        dest = argv[2]
        argv = argv[3:]
    else:
        url, dest = argv[0], argv[1]
        argv = argv[2:]

    only, skip = [], []
    min_free_gib, chunk_mib, list_only = 2.0, 32, False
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
        elif a == '--list':
            list_only = True; i += 1
        else:
            print('unknown argument', a); return 1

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
    print(f'members: {len(zf.infolist())}, keeping {len(infos)}, {need / 2**30:.2f} GiB unpacked')
    if list_only:
        for i in infos[:20]:
            print(f'  {i.file_size / 2**20:8.1f} MiB  {i.filename}')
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
    for n, info in enumerate(infos, 1):
        target = os.path.join(dest, info.filename)
        os.makedirs(os.path.dirname(target) or dest, exist_ok=True)
        try:
            with zf.open(info) as src, open(target, 'wb') as dst:
                shutil.copyfileobj(src, dst, 4 << 20)
            got = os.path.getsize(target)
            if got != info.file_size:
                raise RuntimeError(f'size {got} != {info.file_size}')
        except Exception as exc:
            failures.append((info.filename, str(exc)))
            continue
        if info.filename.startswith(('Engine/Build/BatchFiles', 'Engine/Binaries/Linux',
                                     'Engine/Binaries/DotNET', 'Engine/Extras')) or info.filename.endswith('.sh'):
            try:
                os.chmod(target, 0o755)
            except OSError:
                pass
        written += info.file_size
        if n % 5000 == 0:
            el = time.time() - t0
            print(f'  {n}/{len(infos)} members, {written / 2**30:.1f} GiB, {written / 2**20 / max(el, 1):.0f} MiB/s, {reader.requests} requests', flush=True)

    el = time.time() - t0
    print(f'wrote {len(infos) - len(failures)}/{len(infos)} members, {written} bytes '
          f'({written / 2**30:.2f} GiB) in {el / 60:.1f} min, {reader.requests} range requests, '
          f'{reader.bytes_fetched} bytes fetched')

    if failures:
        print(f'FAILED members: {len(failures)}')
        for name, why in failures[:10]:
            print('  ', name, '->', why)
        return 4

    missing = []
    for rel in REQUIRED:
        p = os.path.join(dest, rel)
        if not os.path.isfile(p):
            missing.append(rel + ' (missing)')
        elif rel.endswith('.sh') and not os.access(p, os.X_OK):
            missing.append(rel + ' (not executable)')
    if missing:
        print('FAILED required files:')
        for m in missing:
            print('  ', m)
        return 4
    print('verified: Build.sh executable, prebuilt editor, UnrealEditor-Cmd and UnrealBuildTool present')
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except RuntimeError as exc:
        print('ERROR:', exc)
        sys.exit(5)
