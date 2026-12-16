class_name Actor
extends Node3D
## One footballer: procedural body with per-player variation, plus movement state.

var team := 0
var role := "MF"
var slot := Vector2(0.4, 0.0)
var home_pos := Vector3.ZERO
var pos := Vector3.ZERO
var facing := Vector3(0, 0, 1)
var speed := 6.2
var base_speed := 6.2
var stamina := 100.0
var is_gk := false
var data := {}
var number := 1
var think := 0.0
var has_ball := false

var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _body: Node3D
var _phase := 0.0
var _tag: Label3D

const SKIN := [Color("8d5524"), Color("c68642"), Color("e0ac69"), Color("6b4423"), Color("f1c27d"), Color("a86b3c")]
const HAIR := [Color("14100c"), Color("241a12"), Color("0d0b09"), Color("3a2a1a")]

func build(kit_main: Color, kit_second: Color, gk_kit: Color, look: Dictionary) -> void:
	var skin: Color = look.get("skin", SKIN[0])
	var hair_color: Color = look.get("hair", HAIR[0])
	var h_scale: float = look.get("height", 1.0)
	var b_scale: float = look.get("build", 1.0)
	var hair_style: int = look.get("hair_style", 0)
	number = int(look.get("number", 1))

	var m_kit := StandardMaterial3D.new()
	m_kit.albedo_color = gk_kit if is_gk else kit_main
	m_kit.roughness = 0.72
	var m_shorts := StandardMaterial3D.new()
	m_shorts.albedo_color = Color("14181c") if is_gk else kit_second
	m_shorts.roughness = 0.82
	var m_skin := StandardMaterial3D.new()
	m_skin.albedo_color = skin
	m_skin.roughness = 0.62
	var m_sock := StandardMaterial3D.new()
	m_sock.albedo_color = (gk_kit if is_gk else kit_main).darkened(0.12)
	m_sock.roughness = 0.8
	var m_hair := StandardMaterial3D.new()
	m_hair.albedo_color = hair_color
	m_hair.roughness = 0.9

	_body = Node3D.new()
	_body.scale = Vector3(b_scale, h_scale, b_scale)
	add_child(_body)

	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.21
	tm.height = 0.62
	tm.radial_segments = 10
	tm.rings = 4
	torso.mesh = tm
	torso.material_override = m_kit
	torso.position = Vector3(0, 1.2, 0)
	_body.add_child(torso)

	var hips := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.2
	hm.bottom_radius = 0.22
	hm.height = 0.24
	hm.radial_segments = 10
	hips.mesh = hm
	hips.material_override = m_shorts
	hips.position = Vector3(0, 0.84, 0)
	_body.add_child(hips)

	var head := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.115
	sm.height = 0.25
	sm.radial_segments = 12
	sm.rings = 6
	head.mesh = sm
	head.material_override = m_skin
	head.position = Vector3(0, 1.63, 0)
	_body.add_child(head)

	var hair := MeshInstance3D.new()
	var hm2 := SphereMesh.new()
	hm2.radius = 0.119
	hm2.height = 0.13 + 0.05 * hair_style
	hm2.radial_segments = 12
	hm2.rings = 4
	hair.mesh = hm2
	hair.material_override = m_hair
	hair.position = Vector3(0, 1.67 + 0.01 * hair_style, -0.012)
	_body.add_child(hair)
	if hair_style >= 2:
		var top := MeshInstance3D.new()
		var tm2 := CylinderMesh.new()
		tm2.top_radius = 0.06
		tm2.bottom_radius = 0.09
		tm2.height = 0.09
		top.mesh = tm2
		top.material_override = m_hair
		top.position = Vector3(0, 1.74, -0.02)
		_body.add_child(top)

	_leg_l = _limb(m_sock, 0.075 * b_scale, 0.78, Vector3(-0.09, 0.78, 0))
	_leg_r = _limb(m_sock, 0.075 * b_scale, 0.78, Vector3(0.09, 0.78, 0))
	_arm_l = _limb(m_skin, 0.055 * b_scale, 0.5, Vector3(-0.24, 1.4, 0))
	_arm_r = _limb(m_skin, 0.055 * b_scale, 0.5, Vector3(0.24, 1.4, 0))

	var back := Label3D.new()
	back.text = str(number)
	back.font_size = 64
	back.pixel_size = 0.0022
	back.modulate = (Color("101418") if not is_gk else Color("101418"))
	back.outline_size = 0
	back.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	back.no_depth_test = false
	back.position = Vector3(0, 1.18, -0.235)
	back.rotation_degrees = Vector3(0, 180, 0)
	_body.add_child(back)

	_tag = Label3D.new()
	_tag.text = str(number) + " " + str(data.get("name", ""))
	_tag.font_size = 40
	_tag.pixel_size = 0.0026
	_tag.modulate = Color(1, 1, 1, 0.92)
	_tag.outline_size = 12
	_tag.outline_modulate = Color(0, 0, 0, 0.65)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = false
	_tag.position = Vector3(0, 2.15, 0)
	add_child(_tag)
	position = pos

func _limb(mat: Material, radius: float, length: float, pivot_pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	_body.add_child(pivot)
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = length
	cm.radial_segments = 8
	cm.rings = 3
	mi.mesh = cm
	mi.material_override = mat
	mi.position = Vector3(0, -length * 0.5, 0)
	pivot.add_child(mi)
	return pivot

func animate(delta: float, moving_speed: float) -> void:
	if moving_speed > 0.4:
		_phase += delta * (2.4 + moving_speed * 0.75)
		var sw := sin(_phase) * clampf(moving_speed / 7.0, 0.25, 1.0)
		_leg_l.rotation.x = sw * 0.95
		_leg_r.rotation.x = -sw * 0.95
		_arm_l.rotation.x = -sw * 0.7
		_arm_r.rotation.x = sw * 0.7
		_body.position.y = absf(sin(_phase * 2.0)) * 0.035
	else:
		_phase = 0.0
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, delta * 8.0)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, delta * 8.0)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, delta * 8.0)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, delta * 8.0)
		_body.position.y = lerpf(_body.position.y, 0.0, delta * 8.0)
	position = pos
	if facing.length() > 0.01:
		var yaw := atan2(facing.x, facing.z)
		rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 10.0, 0.0, 1.0))
