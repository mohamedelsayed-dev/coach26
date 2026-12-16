extends Node

func _ready() -> void:
	var n = load("res://assets/players/casual.glb").instantiate()
	add_child(n)
	await get_tree().process_frame
	var stack := [n]
	var sk: Skeleton3D = null
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is Skeleton3D:
			sk = c
		for ch in c.get_children():
			stack.append(ch)
	for nm in ["UpperArm.L", "LowerArm.L", "UpperLeg.L", "LowerLeg.L", "Torso"]:
		var i := sk.find_bone(nm)
		var rest := sk.get_bone_global_rest(i)
		var kids := sk.get_bone_children(i)
		var child_off := Vector3.ZERO
		if kids.size() > 0:
			child_off = sk.get_bone_global_rest(kids[0]).origin - rest.origin
		print("PROBE ", nm, " origin=", rest.origin, " basis_x=", rest.basis.x, " basis_y=", rest.basis.y, " basis_z=", rest.basis.z, " child_off=", child_off, " kids=", kids.size())
	get_tree().quit()
