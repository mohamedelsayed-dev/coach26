class_name Actor
extends Node3D
## A footballer: a parametric human body plus the movement state the match reads.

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

var human: Human
var _phase := 0.0
var _tag: Label3D
var _back: Label3D

func build(kit: Color, kit2: Color, gk_kit: Color, look: Dictionary) -> void:
	number = int(look.get("number", 1))
	human = Human.new()
	add_child(human)
	var t := look.duplicate()
	t["is_gk"] = is_gk
	human.build(kit, kit2, gk_kit, t)

	_back = Label3D.new()
	_back.font = Kit.font()
	_back.text = str(number)
	_back.font_size = 64
	_back.pixel_size = 0.0022
	_back.modulate = Color("101418")
	_back.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_back.position = Vector3(0, 1.22, -0.225)
	_back.rotation_degrees = Vector3(0, 180, 0)
	add_child(_back)

	_tag = Label3D.new()
	_tag.font = Kit.font()
	_tag.text = str(number) + " " + str(data.get("name", ""))
	_tag.font_size = 34
	_tag.pixel_size = 0.0024
	_tag.modulate = Color(1, 1, 1, 0.9)
	_tag.outline_size = 10
	_tag.outline_modulate = Color(0, 0, 0, 0.6)
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position = Vector3(0, 2.12, 0)
	add_child(_tag)
	position = pos

func animate(delta: float, moving_speed: float) -> void:
	if human == null:
		return
	if moving_speed > 0.4:
		_phase += delta * (2.4 + moving_speed * 0.75)
		var sw := sin(_phase) * clampf(moving_speed / 7.0, 0.25, 1.0)
		human.leg_l.rotation.x = sw * 0.95
		human.leg_r.rotation.x = -sw * 0.95
		human.arm_l.rotation.x = -sw * 0.7
		human.arm_r.rotation.x = sw * 0.7
		human.body.position.y = absf(sin(_phase * 2.0)) * 0.035
	else:
		_phase = 0.0
		human.leg_l.rotation.x = lerpf(human.leg_l.rotation.x, 0.0, delta * 8.0)
		human.leg_r.rotation.x = lerpf(human.leg_r.rotation.x, 0.0, delta * 8.0)
		human.arm_l.rotation.x = lerpf(human.arm_l.rotation.x, 0.0, delta * 8.0)
		human.arm_r.rotation.x = lerpf(human.arm_r.rotation.x, 0.0, delta * 8.0)
		human.body.position.y = lerpf(human.body.position.y, 0.0, delta * 8.0)
	position = pos
	if facing.length() > 0.01:
		var yaw := atan2(facing.x, facing.z)
		rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 10.0, 0.0, 1.0))
