extends Node

func _ready() -> void:
	var n = load("res://assets/stadium/stadium.glb").instantiate()
	add_child(n)
	await get_tree().process_frame
	var stack := [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is MeshInstance3D and c.mesh != null and str(c.name).contains("pitch"):
			for i in range(c.mesh.get_surface_count()):
				var m = c.get_active_material(i)
				var info: String = ("class=" + m.get_class()) if m else "none"
				if m is StandardMaterial3D:
					info += " albedo=" + str(m.albedo_color) + " tex=" + str(m.albedo_texture) + " shaded=" + str(m.shading_mode) + " rough=" + str(m.roughness)
				print("PROBE surf", i, " ", info)
		for ch in c.get_children():
			stack.append(ch)
	get_tree().quit()
