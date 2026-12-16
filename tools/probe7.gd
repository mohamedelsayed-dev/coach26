extends Node

func _ready() -> void:
	var ps = load("res://assets/players/casual.glb")
	if ps == null:
		print("PROBE load failed")
		get_tree().quit()
		return
	var n = ps.instantiate()
	add_child(n)
	await get_tree().process_frame
	var stack := [n]
	var anims := []
	var skels := 0
	var meshes := 0
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is AnimationPlayer:
			anims = c.get_animation_list()
		if c is Skeleton3D:
			skels += 1
			print("PROBE skeleton bones=", c.get_bone_count(), " first=", c.get_bone_name(0) if c.get_bone_count() > 0 else "-")
		if c is MeshInstance3D:
			meshes += 1
		for ch in c.get_children():
			stack.append(ch)
	print("PROBE meshes=", meshes, " skeletons=", skels, " anims=", anims.size())
	print("PROBE anim names=", anims.slice(0, 30))
	var box := AABB()
	var first := true
	stack = [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is MeshInstance3D and c.mesh != null:
			var b: AABB = c.global_transform * c.get_aabb()
			box = b if first else box.merge(b)
			first = false
		for ch in c.get_children():
			stack.append(ch)
	print("PROBE aabb=", box)
	get_tree().quit()
