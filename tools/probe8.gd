extends Node

func _ready() -> void:
	var n = load("res://assets/players/casual.glb").instantiate()
	add_child(n)
	await get_tree().process_frame
	var stack := [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is Skeleton3D:
			var names := []
			for i in range(c.get_bone_count()):
				names.append(c.get_bone_name(i))
			print("PROBE bones=", names)
		if c is MeshInstance3D:
			var mats := []
			for i in range(c.mesh.get_surface_count()):
				var m = c.get_active_material(i)
				mats.append(str(m.resource_name if m else "none") + ("/tex" if (m is StandardMaterial3D and m.albedo_texture) else "/notex"))
			print("PROBE mesh ", c.name, " surfs=", c.mesh.get_surface_count(), " mats=", mats)
		for ch in c.get_children():
			stack.append(ch)
	get_tree().quit()
