class_name Rig
extends Node3D
## Skinned footballer: Quaternius CC0 base character, posed procedurally.

const MODEL := "res://assets/players/casual.glb"

var skel: Skeleton3D
var b := {}

func build(kit: Color, kit2: Color, is_gk: bool, number: int) -> void:
	var ps: PackedScene = load(MODEL)
	if ps == null:
		return
	var inst: Node3D = ps.instantiate()
	add_child(inst)
	_scan(inst, kit, kit2, is_gk)
	if skel == null:
		return
	for n in ["Hips", "Abdomen", "Torso", "Chest", "Neck", "Head",
			"Shoulder.L", "UpperArm.L", "LowerArm.L", "Hand.L",
			"Shoulder.R", "UpperArm.R", "LowerArm.R", "Hand.R",
			"UpperLeg.L", "LowerLeg.L", "Foot.L",
			"UpperLeg.R", "LowerLeg.R", "Foot.R"]:
		var i := skel.find_bone(n)
		if i >= 0:
			b[n] = i

func _scan(n: Node, kit: Color, kit2: Color, is_gk: bool) -> void:
	if n is Skeleton3D and skel == null:
		skel = n
	if n is MeshInstance3D and n.mesh != null:
		for i in range(n.mesh.get_surface_count()):
			var m = n.get_active_material(i)
			if m is StandardMaterial3D:
				var mm: StandardMaterial3D = m.duplicate()
				var nm := str(mm.resource_name).to_lower()
				if nm.contains("purple") or nm.contains("lightblue") or nm.contains("blue"):
					mm.albedo_color = kit
				elif nm.contains("white"):
					mm.albedo_color = kit2
				elif nm.contains("skin"):
					mm.albedo_color = Color("c98d64") if not is_gk else Color("8a6248")
				mm.roughness = 0.72
				mm.metallic_specular = 0.35
				n.set_surface_override_material(i, mm)
	for c in n.get_children():
		_scan(c, kit, kit2, is_gk)

func _rot(name: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	if not b.has(name):
		return
	var q := Quaternion(Vector3.RIGHT, x) * Quaternion(Vector3.UP, y) * Quaternion(Vector3.BACK, z)
	skel.set_bone_pose_rotation(b[name], q)

## phase: gait phase, speed: m/s, kick: 0..1 shot progress (-1 = none)
func pose(phase: float, speed: float, kick: float, lean: float = 0.0) -> void:
	if skel == null:
		return
	if kick >= 0.0:
		_kick(kick)
		return
	var run := clampf(speed / 6.5, 0.0, 1.0)
	if run < 0.06:
		_rot("UpperLeg.L", 0.02)
		_rot("UpperLeg.R", 0.02)
		_rot("LowerLeg.L", 0.05)
		_rot("LowerLeg.R", 0.05)
		_rot("UpperArm.L", 0.05, 0.0, -0.12)
		_rot("UpperArm.R", 0.05, 0.0, 0.12)
		_rot("LowerArm.L", 0.25)
		_rot("LowerArm.R", 0.25)
		_rot("Torso", 0.0)
		_rot("Chest", 0.0)
		return
	var s := sin(phase)
	var c := cos(phase)
	_rot("UpperLeg.L", s * 0.95 * run, 0.0, 0.0)
	_rot("UpperLeg.R", -s * 0.95 * run, 0.0, 0.0)
	_rot("LowerLeg.L", maxf(0.0, -s) * 1.25 * run + 0.08)
	_rot("LowerLeg.R", maxf(0.0, s) * 1.25 * run + 0.08)
	_rot("Foot.L", -s * 0.35 * run)
	_rot("Foot.R", s * 0.35 * run)
	_rot("UpperArm.L", -s * 0.75 * run, 0.0, -0.15)
	_rot("UpperArm.R", s * 0.75 * run, 0.0, 0.15)
	_rot("LowerArm.L", 0.55 + maxf(0.0, -s) * 0.5)
	_rot("LowerArm.R", 0.55 + maxf(0.0, s) * 0.5)
	_rot("Torso", 0.06 + lean * 0.25, s * 0.08 * run, 0.0)
	_rot("Chest", 0.0, -s * 0.12 * run, 0.0)
	_rot("Head", -0.05 - lean * 0.2)

## Three measured poses from the reference: backswing, strike, follow-through.
func _kick(t: float) -> void:
	var plant := 0.0
	var thigh := 0.0
	var knee := 0.0
	var torso := 0.0
	if t < 0.45:
		var k := t / 0.45
		plant = lerpf(0.0, 0.35, k)
		thigh = lerpf(0.0, -1.6, k)
		knee = lerpf(0.1, 1.65, k)
		torso = lerpf(0.0, -0.5, k)
	elif t < 0.62:
		var k := (t - 0.45) / 0.17
		plant = lerpf(0.35, 0.2, k)
		thigh = lerpf(-1.6, 1.55, k)
		knee = lerpf(1.65, 0.25, k)
		torso = lerpf(-0.5, -0.2, k)
	else:
		var k := clampf((t - 0.62) / 0.38, 0.0, 1.0)
		plant = lerpf(0.2, 0.1, k)
		thigh = lerpf(1.55, 0.9, k)
		knee = lerpf(0.25, 2.1, k)
		torso = lerpf(-0.2, 0.05, k)
	_rot("UpperLeg.L", -plant, 0.0, 0.0)
	_rot("LowerLeg.L", 0.45, 0.0, 0.0)
	_rot("UpperLeg.R", thigh, 0.0, 0.0)
	_rot("LowerLeg.R", knee, 0.0, 0.0)
	_rot("Foot.R", -0.35)
	_rot("UpperArm.L", -0.9, 0.0, -0.5)
	_rot("UpperArm.R", 0.7, 0.0, 0.35)
	_rot("LowerArm.L", 1.1)
	_rot("LowerArm.R", 0.5)
	_rot("Torso", torso, -0.35, 0.0)
	_rot("Chest", torso * 0.4, -0.2, 0.0)
	_rot("Head", 0.35)
