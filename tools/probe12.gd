extends Node

func _ready() -> void:
	var ps = load("res://assets/players/mh_player.glb")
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
			print("PROBE anims=", names.size())
			print("PROBE sample=", names.slice(0, 8))
		if c is Skeleton3D:
			print("PROBE bones=", c.get_bone_count())
		for ch in c.get_children():
			stack.append(ch)
	get_tree().quit()
