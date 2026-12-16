extends Node

func _ready() -> void:
	for path in ["res://assets/stadium/stadium.glb", "res://assets/crowd/crowd.glb"]:
		var ps = load(path)
		if ps == null:
			print("PROBE load failed ", path)
			continue
		var n = ps.instantiate()
		add_child(n)
		await get_tree().process_frame
		var box := AABB()
		var first := true
		var meshes := 0
		var stack := [n]
		while not stack.is_empty():
			var c = stack.pop_back()
			if c is MeshInstance3D and c.mesh != null:
				meshes += 1
				var b: AABB = c.global_transform * c.get_aabb()
				if first:
					box = b
					first = false
				else:
					box = box.merge(b)
			for ch in c.get_children():
				stack.append(ch)
		print("PROBE ", path, " meshes=", meshes, " aabb=", box)
		n.queue_free()
	get_tree().quit()
