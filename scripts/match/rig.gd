class_name Rig
extends Node3D
## Realistic footballer: MakeHuman CC0 body with a retargeted CC0 animation set.

const MODEL := "res://assets/players/mh_player.glb"
const CLIPS := {
	"idle": "Idle_Loop_Rig",
	"walk": "Walk_Loop_Rig",
	"jog": "Jog_Fwd_Loop_Rig",
	"sprint": "Sprint_Loop_Rig",
	"jump": "Jump_Loop_Rig",
	"roll": "Roll_Rig",
	"punch": "Punch_Cross_Rig",
	"kick": "Kick",
}

var anim: AnimationPlayer
var skel: Skeleton3D
var _names := {}
var _current := ""

func build(kit: Color, kit2: Color, is_gk: bool, number: int) -> void:
	var ps: PackedScene = load(MODEL)
	if ps == null:
		return
	var inst: Node3D = ps.instantiate()
	add_child(inst)
	_scan(inst, kit, kit2, is_gk)
	_resolve()
	play("idle")

func _scan(n: Node, kit: Color, kit2: Color, is_gk: bool) -> void:
	if n is AnimationPlayer and anim == null:
		anim = n
	if n is Skeleton3D and skel == null:
		skel = n
	if n is MeshInstance3D and n.mesh != null:
		for i in range(n.mesh.get_surface_count()):
			var m = n.get_active_material(i)
			if m is StandardMaterial3D:
				var mm: StandardMaterial3D = m.duplicate()
				var nm := str(mm.resource_name).to_lower()
				if nm.contains("shirt") or nm.contains("sock"):
					mm.albedo_color = kit
				elif nm.contains("short"):
					mm.albedo_color = kit2
				elif nm.contains("boot"):
					mm.albedo_color = Color("0a0a0c")
				elif nm.contains("skin"):
					mm.albedo_color = Color("8d6142") if is_gk else Color("b98a63")
				mm.roughness = 0.72
				n.set_surface_override_material(i, mm)
	for c in n.get_children():
		_scan(c, kit, kit2, is_gk)

func _resolve() -> void:
	if anim == null:
		return
	for key in CLIPS:
		var want: String = CLIPS[key]
		var found := ""
		for n in anim.get_animation_list():
			if str(n) == want or str(n) == "MH_" + want:
				found = n
				break
		if found == "":
			for n in anim.get_animation_list():
				if str(n).ends_with(want):
					found = n
					break
		if found != "":
			_names[key] = found
	if _names.has("kick"):
		var ka: Animation = anim.get_animation(_names["kick"])
		if ka != null:
			ka.loop_mode = Animation.LOOP_NONE

func play(key: String, speed_scale: float = 1.0) -> void:
	if anim == null or not _names.has(key):
		return
	if _current != key:
		anim.play(_names[key])
		_current = key
	anim.speed_scale = speed_scale

## Kept for the actor: pick the clip from movement speed.
func pose(_phase: float, speed: float, kick: float, _lean: float = 0.0) -> void:
	if kick >= 0.0 and _names.has("kick"):
		if _current != "kick":
			play("kick", 1.0)
			if anim != null and _names.has("kick"):
				anim.seek(0.0, true)
		return
	if speed > 5.6:
		play("sprint", clampf(speed / 7.5, 0.8, 1.35))
	elif speed > 3.2:
		play("jog", clampf(speed / 5.2, 0.7, 1.3))
	elif speed > 0.5:
		play("walk", clampf(speed / 2.0, 0.6, 1.4))
	else:
		play("idle", 1.0)
