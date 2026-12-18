#!/usr/bin/env python3
"""Set the project up for an Android ES3.1 build, idempotently.

  python3 patch_project.py <path to ue5 directory>

Two changes, both required for the first APK:
  * bSupportsVulkan=False with bBuildForES31=True, so the phone never tries Vulkan.
  * the MetaHuman plugins disabled, because UnrealBuildTool stops the Android build with
    "MetaHuman.uplugin is referenced ... with a mismatched SupportedTargetPlatforms".
Safe to run twice: it only writes when something actually changes.
"""
import json, sys, os

def main():
    if len(sys.argv) < 2:
        print(__doc__); return 1
    ue5 = sys.argv[1]
    uproject = os.path.join(ue5, "RematchLike.uproject")
    ini = os.path.join(ue5, "Config", "DefaultEngine.ini")
    changed = []

    j = json.load(open(uproject))
    touched = False
    for pl in j.get("Plugins", []):
        if pl.get("Enabled") is not False:
            pl["Enabled"] = False
            touched = True
    if touched:
        json.dump(j, open(uproject, "w"), indent=1)
        changed.append("uproject: MetaHuman plugins disabled")

    s = open(ini).read()
    if "bSupportsVulkan" not in s:
        if "bBuildForES31=True" not in s:
            print("no bBuildForES31 line to anchor the Vulkan setting to"); return 2
        s = s.replace("bBuildForES31=True", "bBuildForES31=True\nbSupportsVulkan=False")
        open(ini, "w").write(s)
        changed.append("DefaultEngine.ini: Vulkan off, ES3.1 on")

    print("changed: " + (", ".join(changed) if changed else "nothing (already set up)"))
    assert "bSupportsVulkan=False" in open(ini).read()
    assert all(pl.get("Enabled") is False for pl in json.load(open(uproject)).get("Plugins", []))
    return 0

if __name__ == "__main__":
    sys.exit(main())
