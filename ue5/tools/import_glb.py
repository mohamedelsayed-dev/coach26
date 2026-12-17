import unreal, sys
src = "/opt/ai/football.glb"
dest = "/Game/Props"
task = unreal.AssetImportTask()
task.filename = src
task.destination_path = dest
task.destination_name = "football"
task.automated = True
task.replace_existing = True
task.save = True
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
paths = list(task.imported_object_paths)
out = ["imported: " + p for p in paths]
for p in paths:
    obj = unreal.load_asset(p)
    out.append("class=" + obj.get_class().get_name() + " path=" + p)
open("/opt/py/import_out.txt","w").write("\n".join(out))
