extends Node

func _ready() -> void:
	var ps = load("res://assets/anims/AnimationLibrary_Godot_Standard.gltf")
	if ps == null:
		print("PROBE load failed")
		get_tree().quit()
		return
	var n = ps.instantiate()
	add_child(n)
	await get_tree().process_frame
	var stack := [n]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is AnimationPlayer:
			var names: PackedStringArray = c.get_animation_list()
			print("PROBE anims=", names.size(), " sample=", names.slice(0, 12))
		if c is Skeleton3D:
			var bones := []
			for i in range(c.get_bone_count()):
				bones.append(c.get_bone_name(i))
			print("PROBE bones=", bones.size(), " ", bones.slice(0, 30))
		for ch in c.get_children():
			stack.append(ch)
	get_tree().quit()
