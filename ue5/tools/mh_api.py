import unreal, json
out = {}
names = [n for n in dir(unreal) if "MetaHuman" in n or "Metahuman" in n]
out["names"] = names
try:
    cls = getattr(unreal, "MetaHumanCharacter", None)
    out["has_class"] = cls is not None
    if cls:
        out["methods"] = [m for m in dir(cls) if not m.startswith("_")][:80]
except Exception as e:
    out["err"] = str(e)
try:
    out["editor_asset_lib"] = [m for m in dir(unreal.EditorAssetLibrary) if "Meta" in m or "asset" in m][:20]
except Exception as e:
    pass
open("/opt/py/out.json","w").write(json.dumps(out, indent=1))
