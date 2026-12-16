extends Node

func _ready() -> void:
	var n = load("res://assets/stadium/stadium.glb").instantiate()
	add_child(n)
	await get_tree().process_frame
	var stack := [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is MeshInstance3D and c.mesh != null:
			var b: AABB = c.global_transform * c.get_aabb()
			print("PROBE mesh '", c.name, "' aabb=", b, " surf=", c.mesh.get_surface_count())
		for ch in c.get_children():
			stack.append(ch)
	get_tree().quit()
