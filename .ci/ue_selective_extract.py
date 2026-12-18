#!/usr/bin/env python3
"""Extract only what a Linux cook for Android needs from an Unreal Engine zip.

  python3 ue_selective_extract.py <zip> <dest> [--list] [--min-free-gib N]

Most of the archive (Editor-only plugins, Windows and Mac binaries, source, templates,
samples) is never touched by a headless cook. Selecting entries keeps a CI runner inside
its disk budget and cuts the download to what matters when the archive is remote.

Plugins are decided from the archive itself: every .uplugin whose EnabledByDefault is true
is kept, plus a small allowlist of plugins the Android packaging path needs. Nothing is
hardcoded that the archive can tell us.

Exit codes: 0 ok, 2 nothing matched, 3 not enough space, 4 bad archive.
"""
import sys, os, json, zipfile, shutil, time

ALWAYS = [
    "Engine/Binaries/Linux/", "Engine/Binaries/Android/", "Engine/Platforms/Android/",
    "Engine/Binaries/DotNET/", "Engine/Binaries/ThirdParty/", "Engine/Content/",
    "Engine/Config/", "Engine/Shaders/", "Engine/Build/", "Engine/Intermediate/Build/",
    # the editor is built from source, so the engine source and its bundled
    # Linux toolchain (clang, dotnet sdk) have to be here too
    "Engine/Source/", "Engine/Extras/",
]
# needed by the Android packaging path even when a plugin is not on by default
ANDROID_EXTRA = [
    "Engine/Plugins/Runtime/AndroidFileServer/",
    "Engine/Plugins/Runtime/AndroidPermission/",
    "Engine/Plugins/Runtime/GooglePAD/",
]

def plugin_dirs(zf):
    keep, seen = [], set()
    for info in zf.infolist():
        if not info.filename.endswith(".uplugin"):
            continue
        try:
            with zf.open(info) as fh:
                data = json.loads(fh.read().decode("utf-8-sig"))
        except Exception:
            continue
        if data.get("EnabledByDefault"):
            folder = info.filename.rsplit("/", 1)[0] + "/"
            if folder not in seen:
                seen.add(folder); keep.append(folder)
    return keep

def main():
    if len(sys.argv) < 3:
        print(__doc__); return 1
    zpath, dest = sys.argv[1], sys.argv[2]
    only_list = "--list" in sys.argv
    min_free = 0
    if "--min-free-gib" in sys.argv:
        min_free = float(sys.argv[sys.argv.index("--min-free-gib") + 1]) * 2**30
    try:
        zf = zipfile.ZipFile(zpath)
    except Exception as e:
        print(f"cannot read archive: {e}"); return 4
    # --denylist mode: take every engine file EXCEPT the plugin directories that
    # were not selected. An allowlist of prefixes can always miss a directory that
    # UnrealBuildTool turns out to need (that has now happened twice); a denylist
    # cannot, because anything not explicitly dropped is kept.
    denylist = os.environ.get("UE_EXTRACT_MODE", "").lower() == "denylist"
    prefixes = ALWAYS + ANDROID_EXTRA + plugin_dirs(zf)
    # A platform extension plugin (Engine/Platforms/<P>/Plugins/.../<Name>_<Platform>.uplugin)
    # is useless without its parent plugin, and the parent is often not enabled by
    # default, so it would be filtered out above. Resolve every platform extension's
    # parent by name and pull its directory in as well.
    ext_parents = []
    for info in zf.infolist():
        fn = info.filename
        if not (fn.startswith("Engine/Platforms/") and fn.endswith(".uplugin")):
            continue
        base = fn.rsplit("/", 1)[-1][:-len(".uplugin")]
        parent = base.rsplit("_", 1)[0]
        if parent and parent not in ext_parents:
            ext_parents.append(parent)
    for parent in ext_parents:
        want = "/" + parent + ".uplugin"
        for info in zf.infolist():
            if info.filename.endswith(want):
                d = info.filename.rsplit("/", 1)[0] + "/"
                if d not in prefixes:
                    prefixes.append(d)
                break
    if ext_parents:
        print(f"platform extension parents resolved: {len(ext_parents)}")

    # Plugins declare dependencies in their .uplugin "Plugins" array, and those
    # dependencies are often not enabled by default, so the filter above drops
    # them and UnrealBuildTool stops with "Unable to find plugin X". Walk the
    # dependency graph from what is already selected until nothing new appears.
    name_to_dir, deps = {}, {}
    for info in zf.infolist():
        fn = info.filename
        if not fn.endswith(".uplugin") or not fn.startswith("Engine/"):
            continue
        pname = fn.rsplit("/", 1)[-1][:-len(".uplugin")]
        name_to_dir.setdefault(pname, fn.rsplit("/", 1)[0] + "/")
        try:
            with zf.open(info) as fh:
                data = json.loads(fh.read().decode("utf-8-sig"))
        except Exception:
            continue
        wanted = []
        for d in data.get("Plugins", []) or []:
            if isinstance(d, dict) and d.get("Enabled") is not False and d.get("Name"):
                wanted.append(d["Name"])
        deps[pname] = wanted
    selected = set(p.rstrip("/").rsplit("/", 1)[-1] for p in prefixes if p.startswith("Engine/Plugins"))
    added = 0
    changed = True
    while changed:
        changed = False
        for pname in list(selected):
            for dep in deps.get(pname, []):
                if dep in selected or dep not in name_to_dir:
                    continue
                selected.add(dep)
                d = name_to_dir[dep]
                if d not in prefixes:
                    prefixes.append(d)
                    added += 1
                changed = True
    print(f"plugin dependencies resolved: {added} added, {len(selected)} plugin dirs selected")
    if denylist:
        keep_plugins = set()
        for p in prefixes:
            if p.startswith("Engine/Plugins/"):
                keep_plugins.add(p)
        def wanted(fn):
            if fn.endswith("/"):
                return False
            if not fn.startswith("Engine/Plugins/"):
                return True
            return any(fn.startswith(k) for k in keep_plugins)
        picked = [i for i in zf.infolist() if wanted(i.filename)]
    else:
        picked = [i for i in zf.infolist()
                  if not i.filename.endswith("/") and any(i.filename.startswith(p) for p in prefixes)]
    total = sum(i.file_size for i in picked)
    print(f"prefixes: {len(prefixes)} (of which {len(prefixes)-len(ALWAYS)-len(ANDROID_EXTRA)} default-enabled plugin dirs)")
    print(f"selected {len(picked)} entries, {total/2**30:.2f} GiB unpacked")
    if not picked:
        return 2
    if only_list:
        for i in sorted(picked, key=lambda x: -x.file_size)[:25]:
            print(f"  {i.file_size/2**20:9.1f} MiB  {i.filename}")
        return 0
    os.makedirs(dest, exist_ok=True)
    free = shutil.disk_usage(dest).free
    # Space accounting in exact bytes. The archive is still on disk while we
    # extract, so the real constraint is the peak: archive + extracted must fit
    # on the volume. The reserve covers transient overhead, not the archive.
    need = int(total * 1.05) + min_free
    du = shutil.disk_usage(dest)
    peak = (du.total - du.free) + total
    print(f"bytes: extracted={total} free={free} total_volume={du.total} "
          f"projected_peak={peak} need_free_now={need}")
    if free < need:
        print(f"not enough space now: need {need/2**30:.2f} GiB free, have {free/2**30:.2f} GiB")
        return 3
    if peak > int(du.total * 0.95):
        print(f"projected peak {peak/2**30:.2f} GiB exceeds 95% of the volume {du.total/2**30:.2f} GiB")
        return 3
    t0 = time.time(); written = 0
    for n, info in enumerate(picked, 1):
        target = os.path.join(dest, info.filename)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with zf.open(info) as src, open(target, "wb") as dst:
            shutil.copyfileobj(src, dst, 4 << 20)
        written += info.file_size
        if n % 5000 == 0:
            print(f"  {n}/{len(picked)} files, {written/2**30:.1f} GiB", flush=True)
    el = time.time() - t0
    print(f"extracted {len(picked)} files, {written/2**30:.2f} GiB in {el/60:.1f} min "
          f"({written/2**20/max(el,1):.0f} MiB/s)")
    # zipfile does not restore unix modes, so the scripts and binaries come out
    # non-executable; mark them executable or every Build.sh call fails at once
    fixed = 0
    for root, _dirs, files in os.walk(dest):
        rel = os.path.relpath(root, dest).replace(os.sep, "/")
        want = (rel.startswith("Engine/Build/BatchFiles") or rel.startswith("Engine/Binaries/Linux")
                or rel.startswith("Engine/Binaries/DotNET") or rel.startswith("Engine/Extras"))
        for f in files:
            if not (want or f.endswith(".sh")):
                continue
            fp = os.path.join(root, f)
            try:
                os.chmod(fp, 0o755); fixed += 1
            except OSError:
                pass
    print(f"marked {fixed} files executable")
    return 0

if __name__ == "__main__":
    sys.exit(main())
