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
	_inv = skel.global_transform.basis.inverse()

var _inv := Basis.IDENTITY

## Rotate a bone by a rotation expressed in world axes. Stable whatever the
## rest orientation of the rig is.
func _world_rot(name: String, q_world: Quaternion) -> void:
	if not b.has(name) or skel == null:
		return
	var i: int = b[name]
	var rb := skel.get_bone_global_rest(i).basis
	var q_local := Quaternion.IDENTITY
	var ax := q_world.get_axis()
	var ang := q_world.get_angle()
	if ax.length() > 0.001:
		var axs := (_inv * ax).normalized()
		var qs := Quaternion(axs, ang)
		q_local = (rb.inverse() * Basis(qs) * rb).get_rotation_quaternion()
	skel.set_bone_pose_rotation(i, q_local)

func _arm(side: String, swing: float) -> void:
	var sgn := -1.0 if side == "L" else 1.0
	var q := Quaternion(Vector3(1, 0, 0), swing) * Quaternion(Vector3(0, 0, 1), sgn * 1.35)
	_world_rot("UpperArm." + side, q)

func _leg(side: String, swing: float) -> void:
	_world_rot("UpperLeg." + side, Quaternion(Vector3(1, 0, 0), swing))

func _knee(side: String, bend: float) -> void:
	_world_rot("LowerLeg." + side, Quaternion(Vector3(1, 0, 0), bend))

func _elbow(side: String, bend: float) -> void:
	_world_rot("LowerArm." + side, Quaternion(Vector3(1, 0, 0), bend))

## phase: gait phase, speed: m/s, kick: 0..1 shot progress (-1 = none)
func pose(phase: float, speed: float, kick: float, lean: float = 0.0) -> void:
	if skel == null:
		return
	if _inv == Basis.IDENTITY:
		_axes()
	rotation.x = -lean * 0.4
	if kick >= 0.0:
		_kick(kick)
		return
	var run := clampf(speed / 6.5, 0.0, 1.0)
	var s := sin(phase)
	if run < 0.06:
		_leg("L", 0.03)
		_leg("R", 0.03)
		_knee("L", -0.06)
		_knee("R", -0.06)
		_arm("L", 0.05)
		_arm("R", 0.05)
		_elbow("L", 0.22)
		_elbow("R", 0.22)
		return
	_leg("L", s * 0.7 * run)
	_leg("R", -s * 0.7 * run)
	_knee("L", -maxf(0.0, -s) * 0.9 * run)
	_knee("R", -maxf(0.0, s) * 0.9 * run)
	_arm("L", -s * 0.55 * run)
	_arm("R", s * 0.55 * run)
	_elbow("L", 0.35 + maxf(0.0, -s) * 0.4)
	_elbow("R", 0.35 + maxf(0.0, s) * 0.4)

## Backswing, strike, follow-through, from the measured reference angles.
func _kick(t: float) -> void:
	var thigh := 0.0
	var knee := 0.0
	if t < 0.45:
		var k := t / 0.45
		thigh = lerpf(0.0, 0.85, k)
		knee = lerpf(0.0, -1.5, k)
	elif t < 0.62:
		var k := (t - 0.45) / 0.17
		thigh = lerpf(0.85, -0.8, k)
		knee = lerpf(-1.5, -0.2, k)
	else:
		var k := clampf((t - 0.62) / 0.38, 0.0, 1.0)
		thigh = lerpf(-0.8, -0.45, k)
		knee = lerpf(-0.2, -1.7, k)
	_leg("L", -0.25)
	_knee("L", -0.2)
	_leg("R", thigh)
	_knee("R", knee)
	_arm("L", -0.7)
	_arm("R", 0.5)
	_elbow("L", 0.9)
	_elbow("R", 0.4)
