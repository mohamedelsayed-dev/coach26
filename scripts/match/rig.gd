class_name Rig
extends Node3D
## Skinned footballer: Quaternius CC0 base character, posed procedurally.

const MODEL := "res://assets/players/casual.glb"

var skel: Skeleton3D
var b := {}
var _down := Vector3.ZERO
var _side := Vector3.ZERO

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

func _axes() -> void:
	if skel == null:
		return
	var inv := skel.global_transform.basis.inverse()
	_down = (inv * Vector3(0, -1, 0)).normalized()
	_side = (inv * Vector3(1, 0, 0)).normalized()

## Point a bone along a direction given in the skeleton's own space. Works
## whatever the rest orientation of the rig is.
func _aim(name: String, dir: Vector3) -> void:
	if not b.has(name):
		return
	var i: int = b[name]
	var rest := skel.get_bone_global_rest(i)
	var kids := skel.get_bone_children(i)
	if kids.is_empty():
		return
	var d_world := (skel.get_bone_global_rest(kids[0]).origin - rest.origin).normalized()
	var rb := rest.basis
	var d_local := (rb.inverse() * d_world).normalized()
	var t_local := (rb.inverse() * dir).normalized()
	skel.set_bone_pose_rotation(i, Quaternion(d_local, t_local))

func _swing(name: String, angle: float) -> void:
	_aim(name, _down.rotated(_side, angle))

## phase: gait phase, speed: m/s, kick: 0..1 shot progress (-1 = none)
func pose(phase: float, speed: float, kick: float, lean: float = 0.0) -> void:
	if skel == null:
		return
	if _down == Vector3.ZERO:
		_axes()
	if kick >= 0.0:
		_kick(kick)
		return
	var run := clampf(speed / 6.5, 0.0, 1.0)
	var s := sin(phase)
	if run < 0.06:
		_swing("UpperLeg.L", 0.04)
		_swing("UpperLeg.R", 0.04)
		_swing("LowerLeg.L", -0.06)
		_swing("LowerLeg.R", -0.06)
		_swing("UpperArm.L", 0.06)
		_swing("UpperArm.R", 0.06)
		_swing("LowerArm.L", 0.18)
		_swing("LowerArm.R", 0.18)
		_swing("Torso", 0.03 + lean * 0.25)
		_swing("Chest", 0.02)
		_swing("Head", -0.04 - lean * 0.2)
		return
	_swing("UpperLeg.L", s * 0.85 * run)
	_swing("UpperLeg.R", -s * 0.85 * run)
	_swing("LowerLeg.L", maxf(0.0, -s) * 1.1 * run)
	_swing("LowerLeg.R", maxf(0.0, s) * 1.1 * run)
	_swing("Foot.L", -s * 0.3 * run)
	_swing("Foot.R", s * 0.3 * run)
	_swing("UpperArm.L", -s * 0.7 * run)
	_swing("UpperArm.R", s * 0.7 * run)
	_swing("LowerArm.L", 0.3 + maxf(0.0, -s) * 0.5)
	_swing("LowerArm.R", 0.3 + maxf(0.0, s) * 0.5)
	_swing("Torso", 0.06 + lean * 0.3)
	_swing("Chest", 0.03)
	_swing("Head", -0.06 - lean * 0.2)

## Three measured poses from the reference: backswing, strike, follow-through.
func _kick(t: float) -> void:
	var thigh := 0.0
	var knee := 0.0
	var torso := 0.0
	if t < 0.45:
		var k := t / 0.45
		thigh = lerpf(0.0, -1.5, k)
		knee = lerpf(0.0, 1.5, k)
		torso = lerpf(0.0, -0.45, k)
	elif t < 0.62:
		var k := (t - 0.45) / 0.17
		thigh = lerpf(-1.5, 1.4, k)
		knee = lerpf(1.5, 0.15, k)
		torso = lerpf(-0.45, -0.15, k)
	else:
		var k := clampf((t - 0.62) / 0.38, 0.0, 1.0)
		thigh = lerpf(1.4, 0.8, k)
		knee = lerpf(0.15, 1.9, k)
		torso = lerpf(-0.15, 0.05, k)
	_swing("UpperLeg.L", 0.3)
	_swing("LowerLeg.L", 0.25)
	_swing("UpperLeg.R", thigh)
	_swing("LowerLeg.R", -knee)
	_swing("UpperArm.L", -0.8)
	_swing("UpperArm.R", 0.6)
	_swing("LowerArm.L", 0.9)
	_swing("LowerArm.R", 0.4)
	_swing("Torso", torso)
	_swing("Chest", torso * 0.5)
	_swing("Head", 0.3)
