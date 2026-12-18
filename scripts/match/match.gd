extends Node3D
## One 3D match: pitch, 22 players, ball, camera, touch controls, coach panel.

signal match_done(hs: int, as_: int)

func my_rating() -> float:
	var r := 6.0 + float(my_goals) * 1.3 + minf(float(my_touches) * 0.03, 1.2)
	if score[0] > score[1]:
		r += 0.4
	elif score[0] < score[1]:
		r -= 0.3
	return clampf(snappedf(r, 0.1), 3.0, 10.0)

const PX := 34.0
const PZ := 22.0
const GOAL_HALF := 3.66
const GOAL_H := 2.44
const BALL_R := 0.11
var match_seconds := 260.0

var team_ids := ["ahly", "zamalek"]
var home_id := "ahly"
var away_id := "zamalek"
var actors: Array = []
var ball: MeshInstance3D
var ball_pos := Vector3.ZERO
var ball_vel := Vector3.ZERO
var carrier: Actor = null
var team_size := 5
var last_touch := 0
var score := [0, 0]
var game_min := 0.0
var half := 1
var state := "kickoff"
var timer := 1.5
var dirs := [1.0, -1.0]
var mentality := ["balanced", "balanced"]
var formation := ["442", "442"]
var mode := "watch"
var controlled: Actor = null
var joy := Vector2.ZERO
var sprinting := false
var charge := 0.0
var charging := false
var slide_t := 0.0
var rng := RandomNumberGenerator.new()
var cam: Camera3D
var hud: Control
var clock_label: Label
var score_label: Label
var msg_label: Label
var poss_bar: ProgressBar
var pause_layer: Control
var fps_tag: Label
var minimap: Control
var stamina_bar: ProgressBar
var poss_time := [1.0, 1.0]
var dbg := {"pick": 0, "pass": 0, "shot": 0, "null": 0}
var my_name := ""
var my_goals := 0
var my_touches := 0
var my_actor: Actor = null
var goal_cut := 0.0
var clock_t := 0.0
var kicker: Actor = null
var kick_time := -10.0
var shots := [0, 0]
var _joy_rect := Rect2()
var _joy_index := -1
var _msg_time := 0.0
var _last_state := ""

func setup(home: String, away: String, user_mode: String) -> void:
	home_id = home
	away_id = away
	team_ids = [home, away]
	mode = user_mode
	formation[0] = str(Career.state.get("formation", "442"))
	mentality[0] = str(Career.state.get("mentality", "balanced"))
	formation[1] = ["442", "433", "352"][rng.randi_range(0, 2)]

func _ready() -> void:
	rng.randomize()
	my_name = Career.player_name()
	_build_world()
	_build_teams()
	_build_ball()
	_build_hud()
	_build_audio()
	_kickoff(0)
	_update_camera(1.0)

## Procedural audio set: continuous crowd bed plus one-shots, all generated
## offline as WAV so nothing is fetched at runtime (docs/rematch-build-spec.md 6).
var amb: AudioStreamPlayer
var sfx := {}

func _build_audio() -> void:
	amb = AudioStreamPlayer.new()
	var crowd := load("res://assets/audio/crowd_ambience.wav") as AudioStreamWAV
	if crowd != null:
		crowd = crowd.duplicate() as AudioStreamWAV
		crowd.loop_mode = AudioStreamWAV.LOOP_FORWARD
		crowd.loop_begin = 0
		crowd.loop_end = int(crowd.get_length() * float(crowd.mix_rate))
		amb.stream = crowd
	amb.volume_db = -13.0
	add_child(amb)
	amb.play()
	for n in ["whistle", "kick", "roar", "net"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.wav" % n)
		p.volume_db = -6.0
		add_child(p)
		sfx[n] = p

func _sfx(n: String, db: float = 0.0, pitch: float = 1.0) -> void:
	var p: AudioStreamPlayer = sfx.get(n)
	if p == null:
		return
	p.volume_db = -6.0 + db
	p.pitch_scale = pitch
	p.play()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()

	# Night stadium: dark sky, deep teal ambient, the pitch is the only lit stage.
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("04070e")
	sky_mat.sky_horizon_color = Color("0b1a24")
	sky_mat.sky_curve = 0.1
	sky_mat.sky_energy_multiplier = 0.6
	sky_mat.ground_bottom_color = Color("02050a")
	sky_mat.ground_horizon_color = Color("0a1418")
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat

	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_color = Color("1d4a5c")
	e.ambient_light_sky_contribution = 0.35
	e.ambient_light_energy = 0.85
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.92
	e.tonemap_white = 4.0

	e.glow_enabled = true
	e.glow_intensity = 0.95
	e.glow_strength = 1.0
	e.glow_bloom = 0.14
	e.glow_hdr_threshold = 0.85
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	# Forward+ only features: ignored by the web Compatibility build, active on Android.
	e.sdfgi_enabled = true
	e.sdfgi_use_occlusion = true
	e.sdfgi_bounce_feedback = 0.5
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.012
	e.volumetric_fog_albedo = Color("c9d8e8")
	e.volumetric_fog_emission = Color("1a2a38")
	e.volumetric_fog_length = 90.0

	e.ssao_enabled = true
	e.ssao_radius = 2.2
	e.ssao_intensity = 2.4
	e.ssao_power = 1.6
	e.ssao_detail = 0.6

	e.fog_enabled = true
	e.fog_light_color = Color("2f5f78")
	e.fog_light_energy = 0.22
	e.fog_density = 0.0016
	e.fog_sky_affect = 0.0

	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 0.92

	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -28, 0)
	sun.light_energy = 0.85
	sun.light_color = Color("d7e9ff")
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-22, 150, 0)
	rim.light_energy = 1.15
	rim.light_color = Color("ff9c4a")
	add_child(rim)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-60, 60, 0)
	fill.light_energy = 0.22
	fill.light_color = Color("6fd0ff")
	add_child(fill)

	_stadium()
	_pitch_overlay()
	_crowd()
	_floodlights()


	cam = Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.5
	cam.far = 400.0
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 42.0
	attrs.dof_blur_far_transition = 30.0
	attrs.dof_blur_near_enabled = false
	cam.attributes = attrs
	add_child(cam)
	cam.current = true
	_vignette()

func _stadium() -> void:
	var ps := load("res://assets/stadium/stadium.glb")
	if ps == null:
		return
	var st: Node3D = ps.instantiate()
	# model's marked pitch is 105 x 68 m inside a 107.6 x 73.6 plane; scale so
	# the playing pitch is the 68 x 44 m the match logic uses.
	var k := 0.6475
	st.scale = Vector3(k, k, k)
	add_child(st)
	# damp grass: let the floodlights break on it
	var stack: Array = [st]
	while not stack.is_empty():
		var c = stack.pop_back()
		if c is MeshInstance3D and c.mesh != null:
			for i in range(c.mesh.get_surface_count()):
				var m = c.get_active_material(i)
				if m is StandardMaterial3D:
					var mm: StandardMaterial3D = m.duplicate()
					if str(c.name).contains("pitch"):
						mm.roughness = 0.62
						mm.metallic_specular = 0.15
						mm.albedo_color = mm.albedo_color.darkened(0.62).lerp(Color("0d3417"), 0.72)
						mm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					else:
						mm.roughness = 0.95
						mm.albedo_color = mm.albedo_color.darkened(0.72)
					c.set_surface_override_material(i, mm)
		for ch in c.get_children():
			stack.append(ch)

func _pitch_overlay() -> void:
	var pl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(PX * 2.0 + 26.0, PZ * 2.0 + 20.0)
	pm.subdivide_width = 4
	pm.subdivide_depth = 4
	pl.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/textures/pitch_albedo.png")
	mat.albedo_color = Color(0.30, 0.50, 0.28)
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/pitch_normal.png")
	mat.normal_scale = 1.2
	mat.roughness = 0.62
	mat.metallic_specular = 0.45
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	pl.material_override = mat
	pl.position = Vector3(0, 0.03, 0)
	add_child(pl)

func _deep_pitch_texture() -> ImageTexture:
	var w := 512
	var h := 332
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var a := Color("1f6b2e")
	var b := Color("17561f")
	img.fill(a)
	var bands := 8
	for i in range(bands):
		if i % 2 == 0:
			continue
		img.fill_rect(Rect2i(int(i * w / float(bands)), 0, int(w / float(bands)) + 1, h), b)
	var pr := RandomNumberGenerator.new()
	pr.seed = 21
	for i in range(9000):
		var px := pr.randi_range(0, w - 1)
		var py := pr.randi_range(0, h - 1)
		img.set_pixel(px, py, img.get_pixel(px, py).lightened(pr.randf_range(-0.05, 0.06)))
	var line := Color("f2f6ef")
	var t := 5
	img.fill_rect(Rect2i(2, 2, w - 4, t), line)
	img.fill_rect(Rect2i(2, h - 5, w - 4, t), line)
	img.fill_rect(Rect2i(2, 2, t, h - 4), line)
	img.fill_rect(Rect2i(w - 5, 2, t, h - 4), line)
	img.fill_rect(Rect2i(int(w / 2) - 1, 2, 2, h - 4), line)
	var cx := w / 2
	var cy := h / 2
	var r := int(h * 0.135)
	for ang in range(0, 360):
		var x := cx + int(cos(deg_to_rad(ang)) * r)
		var y := cy + int(sin(deg_to_rad(ang)) * r)
		if x > 1 and x < w - 2 and y > 1 and y < h - 2:
			img.set_pixel(x, y, line)
			img.set_pixel(x + 1, y, line)
	var bw := int(w * 0.16)
	var bd := int(h * 0.55)
	img.fill_rect(Rect2i(2, cy - bd / 2, bw, 2), line)
	img.fill_rect(Rect2i(2, cy + bd / 2, bw, 2), line)
	img.fill_rect(Rect2i(bw, cy - bd / 2, 2, bd), line)
	img.fill_rect(Rect2i(w - bw - 2, cy - bd / 2, bw, 2), line)
	img.fill_rect(Rect2i(w - bw - 2, cy + bd / 2, bw, 2), line)
	img.fill_rect(Rect2i(w - bw - 2, cy - bd / 2, 2, bd), line)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## Massed crowd in the stands: a few thousand instanced figures, dark and dense,
## because empty seats are what made the stadium read as a void.
func _crowd() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cap := CapsuleMesh.new()
	cap.radius = 0.26
	cap.height = 1.05
	cap.radial_segments = 6
	cap.rings = 3
	mm.mesh = cap
	var mats: Array[Transform3D] = []
	var cols: Array[Color] = []
	var palette := [Color("1b2436"), Color("232c40"), Color("2e2540"), Color("3a2b33"),
		Color("1f3348"), Color("33262e"), Color("28303a"), Color("3d3446")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260626
	var rows := 10
	for r in range(rows):
		var y := 1.35 + r * 1.45
		var x := -30.0
		while x <= 30.0:
			for side in [-1.0, 1.0]:
				var z: float = side * (PZ + 1.4 + r * 0.82)
				mats.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)),
					Vector3(x + rng.randf_range(-0.18, 0.18), y + rng.randf_range(-0.08, 0.12), z)))
				cols.append(palette[rng.randi_range(0, palette.size() - 1)])
			x += 0.92
		if r > 6:
			continue
		var zz := -19.0
		while zz <= 19.0:
			for side2 in [-1.0, 1.0]:
				var xx: float = side2 * (PX + 1.4 + r * 0.82)
				mats.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)),
					Vector3(xx, y + rng.randf_range(-0.08, 0.12), zz + rng.randf_range(-0.18, 0.18))))
				cols.append(palette[rng.randi_range(0, palette.size() - 1)])
			zz += 0.92
	mm.instance_count = mats.size()
	for i in range(mats.size()):
		mm.set_instance_transform(i, mats[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var cmat := StandardMaterial3D.new()
	cmat.vertex_color_use_as_albedo = true
	cmat.roughness = 0.95
	cmat.albedo_color = Color(1, 1, 1)
	mmi.material_override = cmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	print("CROWD ", mats.size())

func _floodlights() -> void:
	for corner in [Vector3(-1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(1, 0, 1)]:
		var sp := SpotLight3D.new()
		sp.light_color = Color("e6f2ff")
		sp.light_energy = 5.5
		sp.spot_range = 85.0
		sp.spot_angle = 48.0
		sp.spot_attenuation = 0.55
		sp.shadow_enabled = false
		sp.position = Vector3(corner.x * (PX + 14.0), 21.0, corner.z * (PZ + 14.0))
		add_child(sp)
		sp.look_at(Vector3(0, 0, 0), Vector3.UP)

func _vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 d = UV - vec2(0.5);
	float v = smoothstep(0.32, 0.95, length(d) * 1.35);
	COLOR = vec4(0.0, 0.02, 0.05, v * 0.55);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	r.material = sm
	layer.add_child(r)

func _pitch_texture() -> ImageTexture:
	var w := 1024
	var h := 664
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("63c65c"))
	for i in range(16):
		if i % 2 == 0:
			continue
		img.fill_rect(Rect2i(int(i * w / 16.0), 0, int(w / 16.0) + 1, h), Color("46a844"))
	var pr := RandomNumberGenerator.new()
	pr.seed = 9
	for i in range(26000):
		var px := pr.randi_range(0, w - 1)
		var py := pr.randi_range(0, h - 1)
		var c := img.get_pixel(px, py)
		img.set_pixel(px, py, c.lightened(pr.randf_range(-0.06, 0.09)))
	var line := Color("fdfefb")
	var t := 4
	var m := 26
	img.fill_rect(Rect2i(m, m, w - 2 * m, t), line)
	img.fill_rect(Rect2i(m, h - m - t, w - 2 * m, t), line)
	img.fill_rect(Rect2i(m, m, t, h - 2 * m), line)
	img.fill_rect(Rect2i(w - m - t, m, t, h - 2 * m), line)
	img.fill_rect(Rect2i(w / 2 - t / 2, m, t, h - 2 * m), line)
	var cx := w / 2
	var cy := h / 2
	var rad := 82
	for y in range(cy - rad - 4, cy + rad + 4):
		for x in range(cx - rad - 4, cx + rad + 4):
			var d := sqrt(pow(x - cx, 2) + pow(y - cy, 2))
			if absf(d - rad) < 2.0:
				img.set_pixel(x, y, line)
	img.fill_rect(Rect2i(cx - 4, cy - 4, 8, 8), line)
	var pa_w := int(w * 0.16)
	var pa_h := int(h * 0.42)
	img.fill_rect(Rect2i(m, cy - pa_h / 2, t, pa_h), line)
	img.fill_rect(Rect2i(m, cy - pa_h / 2, pa_w, t), line)
	img.fill_rect(Rect2i(m, cy + pa_h / 2, pa_w, t), line)
	img.fill_rect(Rect2i(w - m - pa_w, cy - pa_h / 2, t, pa_h), line)
	img.fill_rect(Rect2i(w - m - pa_w, cy - pa_h / 2, pa_w, t), line)
	img.fill_rect(Rect2i(w - m - pa_w, cy + pa_h / 2, pa_w, t), line)
	var ga_w := int(w * 0.06)
	var ga_h := int(h * 0.18)
	img.fill_rect(Rect2i(m, cy - ga_h / 2, ga_w, t), line)
	img.fill_rect(Rect2i(m, cy + ga_h / 2, ga_w, t), line)
	img.fill_rect(Rect2i(w - m - ga_w, cy - ga_h / 2, ga_w, t), line)
	img.fill_rect(Rect2i(w - m - ga_w, cy + ga_h / 2, ga_w, t), line)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _goals() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("f4f8f6")
	white.roughness = 0.4
	for side in [-1.0, 1.0]:
		for z in [-GOAL_HALF, GOAL_HALF]:
			var post := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.06
			cm.height = GOAL_H
			post.mesh = cm
			post.material_override = white
			post.position = Vector3(side * PX, GOAL_H / 2.0, z)
			add_child(post)
		var bar := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.06
		bm.bottom_radius = 0.06
		bm.height = GOAL_HALF * 2.0
		bar.mesh = bm
		bar.material_override = white
		bar.rotation_degrees = Vector3(90, 0, 0)
		bar.position = Vector3(side * PX, GOAL_H, 0)
		add_child(bar)

func _stands() -> void:
	var crowd := _crowd_texture()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = crowd
	mat.roughness = 1.0
	mat.uv1_scale = Vector3(5, 2, 1)
	var specs := [
		[Vector3(0, 7.0, -PZ - 9.0), Vector3(124, 14, 14)],
		[Vector3(0, 7.0, PZ + 9.0), Vector3(124, 14, 14)],
		[Vector3(-PX - 11.0, 7.0, 0), Vector3(14, 14, 80)],
		[Vector3(PX + 11.0, 7.0, 0), Vector3(14, 14, 80)]
	]
	for s in specs:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = s[1]
		mi.mesh = bm
		mi.material_override = mat
		mi.position = s[0]
		add_child(mi)
	var board_mat := StandardMaterial3D.new()
	board_mat.albedo_color = Color("0a1219")
	board_mat.emission_enabled = true
	board_mat.emission = Color("2b4a5c")
	board_mat.emission_energy_multiplier = 0.35
	var board_specs := [
		[Vector3(0, 1.2, -PZ - 1.6), Vector3(104, 2.2, 0.5)],
		[Vector3(0, 1.2, PZ + 1.6), Vector3(104, 2.2, 0.5)],
		[Vector3(-PX - 1.6, 1.2, 0), Vector3(0.5, 2.2, 66)],
		[Vector3(PX + 1.6, 1.2, 0), Vector3(0.5, 2.2, 66)]
	]
	for b in board_specs:
		var bi := MeshInstance3D.new()
		var bb := BoxMesh.new()
		bb.size = b[1]
		bi.mesh = bb
		bi.material_override = board_mat
		bi.position = b[0]
		add_child(bi)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("1b2b33")
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("ffffff")
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("fff6e0")
	lamp_mat.emission_energy_multiplier = 2.2
	for corner in [Vector3(-1, 0, -1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(1, 0, 1)]:
		var pole := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.35
		cm.bottom_radius = 0.5
		cm.height = 22.0
		pole.mesh = cm
		pole.material_override = pole_mat
		pole.position = Vector3(corner.x * (PX + 16.0), 11.0, corner.z * (PZ + 16.0))
		add_child(pole)
		var lamp := MeshInstance3D.new()
		var bm2 := BoxMesh.new()
		bm2.size = Vector3(5, 1.4, 0.5)
		lamp.mesh = bm2
		lamp.material_override = lamp_mat
		lamp.position = pole.position + Vector3(0, 11.5, 0)
		add_child(lamp)
		var cone := MeshInstance3D.new()
		var cn := CylinderMesh.new()
		cn.top_radius = 2.4
		cn.bottom_radius = 15.0
		cn.height = 26.0
		cn.cap_top = false
		cn.cap_bottom = false
		cone.mesh = cn
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cmat.albedo_color = Color(0.72, 0.82, 1.0, 0.05)
		cmat.disable_receive_shadows = true
		cone.material_override = cmat
		cone.position = lamp.position + Vector3(0, -13.5, 0)
		add_child(cone)

func _crowd_texture() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color("141a2e"))
	var palette := [Color("2a3350"), Color("3a4468"), Color("5b4a6e"), Color("6b3f52"), Color("233a55"), Color("4a3a3f")]
	for y in range(128):
		for x in range(128):
			var c: Color = palette[rng.randi_range(0, palette.size() - 1)]
			var warm := float(y) / 128.0
			c = c.lerp(Color("8a4a3a"), warm * 0.35)
			c = c.lerp(Color("1c2a44"), (1.0 - warm) * 0.3)
			img.set_pixel(x, y, c.darkened(rng.randf_range(0.0, 0.35)))
	# occasional larger, dimmer patches: a flag, a shirt, a banner
	for i in range(40):
		var fx := rng.randi_range(2, 116)
		var fy := rng.randi_range(2, 116)
		var fc: Color = [Color("9a9384"), Color("8f7a45"), Color("8a4438"), Color("3d5a80")][rng.randi_range(0, 3)]
		fc = fc.darkened(rng.randf_range(0.15, 0.4))
		var fw := rng.randi_range(2, 4)
		var fh := rng.randi_range(2, 3)
		for dx in range(fw):
			for dy in range(fh):
				if fx + dx < 128 and fy + dy < 128:
					var edge: float = 1.0 - float(maxi(absi(dx - fw / 2), absi(dy - fh / 2))) / (float(maxi(fw, fh)) * 0.7)
					img.set_pixel(fx + dx, fy + dy, fc.lerp(img.get_pixel(fx + dx, fy + dy), clamp(1.0 - edge, 0.0, 0.85)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _build_teams() -> void:
	var squads: Array = []
	squads.append(Career.lineup())
	squads.append(Data.make_squad(hash(away_id) % 100000 + 11, int(Data.club_by_id(away_id)["rating"]), away_id))
	for t in range(2):
		var club := Data.club_by_id(team_ids[t])
		var kit := Color("#" + club["c1"])
		var kit2 := Color("#" + club["c2"])
		var gk_kit := Color("243447") if t == 0 else Color("f2c14e")
		var fkey: String = ("S%d" % team_size) if team_size < 11 else str(formation[t])
		var slots: Array = Data.FORMATIONS[fkey]["slots"]
		var xi := _order_xi(squads[t], slots)
		for i in range(slots.size()):
			var a := Actor.new()
			a.team = t
			a.role = slots[i][0]
			a.slot = Vector2(slots[i][1], slots[i][2])
			a.is_gk = a.role == "GK"
			if i < xi.size():
				a.data = xi[i]
			else:
				a.data = {"name": "لاعب", "ovr": 68, "pac": 68, "sho": 68, "pas": 68, "def": 68, "phy": 68, "pos": a.role, "stamina": 100.0}
			a.stamina = float(a.data.get("stamina", 100.0))
			a.base_speed = 4.5 + float(a.data.get("pac", 70)) * 0.036 + (0.0 if a.is_gk else 0.7)
			a.speed = a.base_speed
			var hh := absi(hash(str(a.data.get("name", "")) + str(team_ids[t])))
			var look := Human.traits(hh, a.role, str(a.data.get("name", "")))
			look["number"] = int(a.data.get("num", i + 1))
			a.build(kit, kit2, gk_kit, look)
			add_child(a)
			actors.append(a)
			a.pos = _slot_pos(a, t)
			a.home_pos = a.pos

func _order_xi(squad: Array, slots: Array) -> Array:
	var pool := squad.duplicate()
	var out: Array = []
	for s in slots:
		var want: String = s[0]
		var best: Dictionary = {}
		var best_i := -1
		for i in range(pool.size()):
			var p: Dictionary = pool[i]
			if p.get("pos", "") == want and (best_i < 0 or float(p["ovr"]) > float(best["ovr"])):
				best = p
				best_i = i
		if best_i >= 0:
			out.append(best)
			pool.remove_at(best_i)
	for p in pool:
		if out.size() >= slots.size():
			break
		out.append(p)
	return out

func _slot_pos(a: Actor, t: int) -> Vector3:
	var d: float = dirs[t]
	return Vector3(d * (-PX + a.slot.x * PX * 2.0), 0.0, a.slot.y * PZ * 0.86)

func _build_ball() -> void:
	ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = BALL_R
	sm.height = BALL_R * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	ball.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffffff")
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color("ffffff")
	mat.emission_energy_multiplier = 0.55
	ball.material_override = mat
	add_child(ball)
	ball_pos = Vector3(0, BALL_R, 0)
	ball.position = ball_pos

func _kickoff(team: int) -> void:
	ball_pos = Vector3(0, BALL_R, 0)
	ball_vel = Vector3.ZERO
	carrier = null
	last_touch = team
	for a: Actor in actors:
		a.pos = _slot_pos(a, a.team) if not a.is_gk else _slot_pos(a, a.team)
		a.facing = Vector3(dirs[a.team], 0, 0)
		a.home_pos = a.pos
	controlled = null
	state = "kickoff"
	_sfx("whistle", -4.0)
	timer = 1.4
	_show_msg("انطلاق المباراة" if game_min < 1.0 else "ضربة بداية")

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if charging:
		charge = minf(charge + delta / 0.9, 1.0)
	if slide_t > 0.0:
		slide_t = maxf(slide_t - delta, 0.0)
	clock_t += delta
	match state:
		"kickoff":
			timer -= delta
			_idle_actors(delta)
			if timer <= 0.0:
				_give_ball_to_team(last_touch)
				state = "play"
		"play":
			_tick_play(delta)
		"restart":
			timer -= delta
			_idle_actors(delta)
			if timer <= 0.0:
				_give_ball_to_team(last_touch)
				state = "play"
		"goal":
			timer -= delta
			goal_cut = maxf(goal_cut - delta, 0.0)
			_idle_actors(delta)
			if timer <= 0.0:
				_kickoff(last_touch)
		"halftime":
			timer -= delta
			if timer <= 0.0:
				half = 2
				dirs = [dirs[1], dirs[0]]
				_kickoff(1)
				_show_msg("الشوط التاني")
		"fulltime":
			pass
	_update_camera(delta)
	_update_hud(delta)
	for a: Actor in actors:
		a.animate(delta, a.get_meta("moved", 0.0))
		if a.has_meta("moved"):
			a.set_meta("moved", 0.0)

func _tick_play(delta: float) -> void:
	game_min += delta * (90.0 / match_seconds)
	if half == 1 and game_min >= 45.0:
		state = "halftime"
		timer = 2.0
		_show_msg("نهاية الشوط الأول")
		return
	if game_min >= 90.0:
		state = "fulltime"
		_show_msg("نهاية المباراة")
		match_done.emit(score[0], score[1])
		return
	if carrier != null:
		poss_time[carrier.team] += delta
	else:
		dbg["null"] = int(dbg["null"]) + 1
	_move_actors(delta)
	_ai_ball(delta)
	_update_ball(delta)
	_check_ball_events()

func _idle_actors(delta: float) -> void:
	for a: Actor in actors:
		var target := _slot_pos(a, a.team)
		var to := target - a.pos
		to.y = 0
		if to.length() > 0.5:
			a.facing = to.normalized()
			a.pos += a.facing * 2.2 * delta
			a.set_meta("moved", 2.2)

func _move_actors(delta: float) -> void:
	for a: Actor in actors:
		if a == controlled and mode == "play":
			continue
		var target := _target_for(a)
		var to := target - a.pos
		to.y = 0
		var dist := to.length()
		if dist > 0.35:
			a.facing = to.normalized()
			var spd := a.base_speed * (0.72 + a.stamina / 350.0)
			if a == carrier:
				spd *= 1.02
			if dist < 1.4:
				spd *= 0.55
			a.pos += a.facing * spd * delta
			a.set_meta("moved", spd)
		a.pos.x = clampf(a.pos.x, -PX - 3.0, PX + 3.0)
		a.pos.z = clampf(a.pos.z, -PZ - 3.0, PZ + 3.0)
		a.pos.y = 0.0
	# user-controlled player
	if mode == "play":
		if my_actor == null:
			for a: Actor in actors:
				if a.team == 0 and str(a.data.get("name", "")) == my_name:
					my_actor = a
					break
		if my_actor != null:
			controlled = my_actor
		elif controlled == null or controlled.team != 0:
			controlled = _nearest_actor(0, ball_pos)
		if controlled != null:
			var dir := Vector3(joy.x, 0, -joy.y)
			var spd2 := controlled.base_speed * (1.28 if sprinting else 1.0) * (0.8 + controlled.stamina / 500.0)
			if dir.length() > 0.12:
				dir = dir.normalized()
				controlled.facing = dir
				controlled.pos += dir * spd2 * delta
				controlled.stamina = maxf(controlled.stamina - delta * 1.4, 30.0)
				controlled.set_meta("moved", spd2)
			controlled.pos.x = clampf(controlled.pos.x, -PX - 3.0, PX + 3.0)
			controlled.pos.z = clampf(controlled.pos.z, -PZ - 3.0, PZ + 3.0)
			controlled.pos.y = 0.0
	# simple separation
	for i in range(actors.size()):
		var a1: Actor = actors[i]
		for j in range(i + 1, actors.size()):
			var a2: Actor = actors[j]
			var d := a1.pos - a2.pos
			d.y = 0
			var l := d.length()
			if l < 0.62 and l > 0.001:
				var push := d / l * (0.62 - l) * 0.5
				a1.pos += push
				a2.pos -= push

func _target_for(a: Actor) -> Vector3:
	var t := a.team
	var d: float = dirs[t]
	var ment: Dictionary = Data.MENTALITIES[mentality[t]]
	if a.is_gk:
		var gx: float = d * (PX - 2.2)
		var tz := clampf(ball_pos.z * 0.45, -GOAL_HALF - 0.6, GOAL_HALF + 0.6)
		if ball_pos.x * d > PX - 22.0:
			tz = clampf(ball_pos.z * 0.85, -GOAL_HALF - 1.5, GOAL_HALF + 1.5)
		return Vector3(gx, 0, tz)
	if a == carrier:
		var goal := Vector3(d * (PX + 2.0), 0, clampf(ball_pos.z * 0.5, -12.0, 12.0))
		var to := goal - a.pos
		to.y = 0
		return a.pos + to.normalized() * 6.0
	if _chaser(t) == a:
		var lead := ball_vel * 0.18
		lead.y = 0
		return ball_pos + lead
	var shift := clampf(ball_pos.x * d / PX, -1.0, 1.0) * 0.24 + float(ment["shift"]) * 0.5
	var base := _slot_pos(a, t)
	base.x = d * (-PX + clampf(a.slot.x + shift, 0.02, 0.95) * PX * 2.0)
	base.z = a.slot.y * PZ * 0.86 * float(ment["width"]) + ball_pos.z * 0.22
	return base

func _chaser(team: int) -> Actor:
	var best: Actor = null
	var best_d := 1e9
	for a: Actor in actors:
		if a.team != team or a.is_gk:
			continue
		var d := a.pos.distance_to(ball_pos)
		if d < best_d:
			best_d = d
			best = a
	return best

func _nearest_actor(team: int, to: Vector3) -> Actor:
	var best: Actor = null
	var best_d := 1e9
	for a: Actor in actors:
		if a.team != team or a.is_gk:
			continue
		var d := a.pos.distance_to(to)
		if d < best_d:
			best_d = d
			best = a
	return best

func _give_ball_to_team(team: int) -> void:
	var a := _nearest_actor(team, ball_pos)
	if a == null:
		return
	a.pos = Vector3(ball_pos.x, 0, ball_pos.z) + Vector3(-0.4 * dirs[team], 0, 0)
	carrier = a
	last_touch = team
	ball_pos = Vector3(ball_pos.x, BALL_R, ball_pos.z)

func _ai_ball(delta: float) -> void:
	if carrier == null:
		return
	if carrier.team == 0 and mode == "play" and carrier == controlled:
		return
	carrier.think -= delta
	var d: float = dirs[carrier.team]
	var to_goal := Vector3(d * PX, 0, 0) - carrier.pos
	var dist_goal := to_goal.length()
	var pressure := 1e9
	for a: Actor in actors:
		if a.team != carrier.team:
			pressure = minf(pressure, a.pos.distance_to(carrier.pos))
	var shoot_range := 30.0
	if dist_goal < shoot_range and absf(carrier.pos.z) < 26.0:
		if rng.randf() < 0.5:
			_shoot(carrier)
			return
	if carrier.think <= 0.0 or pressure < 2.4:
		carrier.think = rng.randf_range(0.55, 1.6)
		var mate := _best_pass(carrier)
		if mate != null and (pressure < 3.4 or rng.randf() < 0.6):
			_pass(carrier, mate)
			return
		if dist_goal < shoot_range + 8.0 and rng.randf() < 0.5:
			_shoot(carrier)

func _best_pass(a: Actor) -> Actor:
	var d: float = dirs[a.team]
	var best: Actor = null
	var best_score := -1e9
	for m: Actor in actors:
		if m.team != a.team or m == a or m.is_gk:
			continue
		var rel := m.pos - a.pos
		rel.y = 0
		var dist := rel.length()
		if dist < 4.0 or dist > 42.0:
			continue
		var forward := rel.x * d / maxf(dist, 1.0)
		var openness := 14.0
		for o: Actor in actors:
			if o.team != a.team:
				openness = minf(openness, o.pos.distance_to(m.pos))
		var sc := forward * 26.0 + openness * 1.7 - dist * 0.22
		if sc > best_score:
			best_score = sc
			best = m
	return best

func _pass(a: Actor, m: Actor) -> void:
	var to := m.pos - a.pos
	to.y = 0
	var dist := to.length()
	var dir := to.normalized()
	var power := clampf(9.0 + dist * 0.55, 10.0, 26.0)
	carrier = null
	ball_pos = a.pos + dir * 0.5
	ball_pos.y = BALL_R + 0.05
	ball_vel = dir * power + Vector3(0, clampf(dist * 0.05, 0.4, 2.2), 0)
	last_touch = a.team
	a.facing = dir
	kicker = a
	kick_time = clock_t
	a.kick_t = 0.0
	dbg["pass"] += 1
	_sfx("kick", -7.0, randf_range(0.94, 1.06))

func _shoot(a: Actor, power: float = 1.0) -> void:
	var d: float = dirs[a.team]
	var target_z := rng.randf_range(-GOAL_HALF + 0.5, GOAL_HALF - 0.5)
	var target_y := rng.randf_range(0.35, GOAL_H - 0.35)
	var target := Vector3(d * (PX + 0.4), target_y, target_z)
	var flat := Vector3(target.x - a.pos.x, 0.0, target.z - a.pos.z)
	var dist := flat.length()
	var dir := flat.normalized()
	var shot_speed := clampf((16.0 + dist * 0.55) * power, 18.0, 44.0)
	var t := dist / shot_speed
	var vy := (target.y - 0.3) / maxf(t, 0.05) + 0.5 * 21.0 * t
	carrier = null
	ball_pos = a.pos + dir * 0.55
	ball_pos.y = 0.3
	ball_vel = dir * shot_speed + Vector3(0, clampf(vy, 0.2, 6.0), 0)
	last_touch = a.team
	shots[a.team] += 1
	kicker = a
	kick_time = clock_t
	a.kick_t = 0.0
	dbg["shot"] += 1
	_sfx("kick", -1.0, randf_range(0.84, 0.94))
	a.facing = dir

func _update_ball(delta: float) -> void:
	# The ball is always a free body. Nothing glues it to a player; a nearby
	# player only nudges it, so dribbling is pushing the ball into space.
	ball_vel.y -= 21.0 * delta
	ball_pos += ball_vel * delta
	if ball_pos.y <= BALL_R:
		ball_pos.y = BALL_R
		if ball_vel.y < -0.4:
			ball_vel.y = -ball_vel.y * 0.48
		else:
			ball_vel.y = 0.0
		var f := clampf(1.0 - 1.9 * delta, 0.0, 1.0)
		ball_vel.x *= f
		ball_vel.z *= f

	var near: Actor = null
	var near_d := 1e9
	for a: Actor in actors:
		if a == kicker and clock_t - kick_time < 0.3:
			continue
		var dist := a.pos.distance_to(Vector3(ball_pos.x, 0, ball_pos.z))
		if dist < near_d:
			near_d = dist
			near = a

	if near != null and near_d < 1.35 and ball_pos.y < 1.3:
		if near.is_gk and absf(near.pos.x) > PX - 14.0 and ball_vel.length() > 16.0:
			if rng.randf() < 0.55:
				carrier = near
				last_touch = near.team
				ball_vel *= 0.2
				_show_msg("تصدي!")
			else:
				ball_vel = Vector3(-ball_vel.x * 0.35, 3.0, rng.randf_range(-6.0, 6.0))
				last_touch = near.team
			return
		carrier = near
		last_touch = near.team
		var spd := maxf(float(near.get_meta("moved", 3.0)), 1.8)
		var dir := near.facing
		dir.y = 0
		dir = dir.normalized()
		var ahead := ball_pos - near.pos
		ahead.y = 0
		if ahead.dot(dir) > -0.25:
			ball_vel.x = lerpf(ball_vel.x, dir.x * spd * 1.25, 0.55)
			ball_vel.z = lerpf(ball_vel.z, dir.z * spd * 1.25, 0.55)
			if near == my_actor:
				my_touches += 1 if clock_t - kick_time > 0.35 else 0
	elif carrier != null:
		var dc := carrier.pos.distance_to(Vector3(ball_pos.x, 0, ball_pos.z))
		if dc > 1.9:
			carrier = null
	ball.position = ball_pos
	if ball_vel.length() > 0.3:
		var axis := Vector3(ball_vel.z, 0, -ball_vel.x).normalized()
		ball.rotate(axis, ball_vel.length() * delta * 0.6)
	# tackling
	if carrier != null:
		for a: Actor in actors:
			if a.team != carrier.team and a.pos.distance_to(carrier.pos) < 0.95:
				var def := float(a.data.get("def", 70))
				if rng.randf() < delta * (1.1 + (def - 70.0) * 0.02):
					var old := carrier
					carrier = a
					last_touch = a.team
					a.think = 0.3
					ball_vel = Vector3.ZERO
					if rng.randf() < 0.5:
						_show_msg("استخلاص")
					old.stamina = maxf(old.stamina - 2.0, 30.0)
					break

func _check_ball_events() -> void:
	if absf(ball_pos.z) > PZ + 0.3:
		var team := 1 - last_touch
		var p := Vector3(clampf(ball_pos.x, -PX + 3.0, PX - 3.0), BALL_R, signf(ball_pos.z) * (PZ - 0.6))
		_restart(p, team, "رمية تماس")
		return
	if absf(ball_pos.x) > PX:
		var side := signf(ball_pos.x)
		var scoring := 0 if side > 0.0 else 1
		if absf(ball_pos.z) < GOAL_HALF and ball_pos.y < GOAL_H:
			score[scoring] += 1
			last_touch = 1 - scoring
			state = "goal"
			timer = 5.0
			goal_cut = 3.4
			_show_msg("جووول! " + Data.club_name(team_ids[scoring]))
			_sfx("net", -2.0)
			_sfx("roar", -1.0)
			dbg["goal"] = int(dbg.get("goal", 0)) + 1
			if kicker != null and kicker == my_actor and scoring == 0:
				my_goals += 1
			print("GOAL ", Data.club_name(team_ids[scoring]), " at ", snappedf(game_min, 0.1), " -> ", score)
			carrier = null
			ball_vel = Vector3.ZERO
			return
		# goal kick or corner
		if last_touch == scoring:
			_restart(Vector3(side * (PX - 5.0), BALL_R, 0), 1 - scoring, "ضربة مرمى")
		else:
			_restart(Vector3(side * (PX - 1.0), BALL_R, signf(ball_pos.z) * (PZ - 1.0)), scoring, "ركنية")

func _restart(p: Vector3, team: int, msg: String) -> void:
	ball_pos = Vector3(p.x, BALL_R, p.z)
	ball_vel = Vector3.ZERO
	carrier = null
	last_touch = team
	state = "restart"
	timer = 1.1
	_show_msg(msg)
	if mode == "play":
		controlled = _nearest_actor(0, ball_pos)

## Broadcast camera, set to the measured reference framing
## (docs/rematch-build-spec.md): player body 27.78% of screen height
## (P05-P95 23.33-31.94), body centre 43.67% horizontally
## (P05-P95 41.56-46.02). Verified in engine by tools/cam_check.gd:
## head y 44.73%, feet y 73.21%, body 28.48%, centre x 43.85% at 1280x720.
const CAM_HFOV := 90.0     ## horizontal field of view at 16:9
const CAM_ARM := 5.05      ## metres behind the player
const CAM_HEIGHT := 2.70   ## metres above the pitch
const CAM_PITCH := 13.5    ## degrees down from horizontal
const CAM_SIDE := 0.63     ## metres to the player's right (body sits left of centre)

func _update_camera(delta: float) -> void:
	if cam == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var aspect: float = maxf(vp.x, 1.0) / maxf(vp.y, 1.0)
	var anchor: Vector3 = ball_pos
	var heading := Vector3(dirs[0], 0, 0)
	var focus: Actor = null
	if mode == "play" and controlled != null:
		focus = controlled
		anchor = controlled.pos
		heading = controlled.facing
	elif carrier != null:
		heading = Vector3(dirs[carrier.team], 0, 0)
	if heading.length() < 0.1:
		heading = Vector3(1, 0, 0)
	heading = heading.normalized()
	# blend the heading toward the ball so the camera swings with play
	var to_ball := anchor.direction_to(ball_pos)
	to_ball.y = 0
	if to_ball.length() > 0.1:
		heading = (heading * 0.65 + to_ball.normalized() * 0.35).normalized()
	heading = heading.rotated(Vector3.UP, orbit_yaw)
	var side := Vector3(-heading.z, 0, heading.x) * CAM_SIDE
	var desired := anchor - heading * CAM_ARM + Vector3(0, CAM_HEIGHT, 0) + side
	cam.position = cam.position.lerp(desired, clampf(delta * 3.2, 0.0, 1.0))
	var pitch := deg_to_rad(CAM_PITCH)
	var look_dir := Vector3(heading.x * cos(pitch), -sin(pitch), heading.z * cos(pitch))
	if state == "goal" and goal_cut > 0.0:
		var gx: float = dirs[0] * (PX - 1.2)
		var gz := signf(ball_pos.z) * 0.5
		var cut_pos := Vector3(gx, 1.9, gz)
		cam.position = cam.position.lerp(cut_pos, clampf(delta * 4.0, 0.0, 1.0))
		var cut_look := Vector3(0, 1.4, -gz * 4.0)
		if cam.position.distance_to(cut_look) > 0.8:
			cam.look_at(cut_look)
		cam.fov = 78.0
		_hide_near_camera()
		return
	if cam.position.distance_to(cam.position + look_dir) > 0.01:
		cam.look_at(cam.position + look_dir, Vector3.UP)
	cam.fov = 2.0 * rad_to_deg(atan(tan(deg_to_rad(CAM_HFOV * 0.5)) / aspect))
	_hide_near_camera()

## Nothing should fill the lens: a player standing between the camera and the
## controlled player is hidden until the camera swings clear of them.
func _hide_near_camera() -> void:
	for a: Actor in actors:
		if a == null:
			continue
		var d := a.pos.distance_to(cam.position)
		a.visible = d > 2.6

var paused := false
var joy_pad: Control
var orbit_yaw := 0.0
var orbit_pitch := 0.0
var _orbit_index := -1
var _orbit_last := Vector2.ZERO
var btn_play: Button
var play_buttons: Array = []

func _crosshair(parent: Control) -> void:
	var box := Control.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(26, 26)
	box.size = Vector2(26, 26)
	box.position = Vector2(-13, -13)
	for spec in [[Vector2(26, 2), Vector2(0, 12)], [Vector2(2, 26), Vector2(12, 0)]]:
		var bar := ColorRect.new()
		bar.color = Color(1, 1, 1, 0.55)
		bar.size = spec[0]
		bar.position = spec[1]
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(bar)
	parent.add_child(box)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.theme = Kit.make_theme()
	layer.add_child(hud)
	_crosshair(hud)

	var top := Kit.panel(Color(0.04, 0.05, 0.09, 0.82), 10, Color("6fe3ff"))
	top.anchor_left = 0.031
	top.anchor_top = 0.047
	top.anchor_right = 0.181
	top.anchor_bottom = 0.117
	top.offset_left = 0
	top.offset_top = 0
	top.offset_right = 0
	top.offset_bottom = 0
	hud.add_child(top)
	var tv := Kit.hbox(8)
	top.add_child(tv)
	clock_label = Kit.label("00:00", 15, Color("ffd166"), true)
	tv.add_child(clock_label)
	score_label = Kit.label("0 - 0", 20, Kit.TEXT, true)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(score_label)

	var top_right := Kit.hbox(6)
	top_right.anchor_left = 0.80
	top_right.anchor_top = 0.047
	top_right.anchor_right = 0.985
	top_right.anchor_bottom = 0.117
	hud.add_child(top_right)
	btn_play = Kit.button("العب", 12)
	btn_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_play.pressed.connect(_toggle_mode)
	top_right.add_child(btn_play)
	var btn_t := Kit.button("تكتيك", 12)
	btn_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_t.pressed.connect(_open_coach)
	top_right.add_child(btn_t)
	fps_tag = Kit.label("", 9, Color(1, 1, 1, 0.4))
	fps_tag.anchor_left = 0.47
	fps_tag.anchor_top = 0.02
	fps_tag.anchor_right = 0.6
	fps_tag.anchor_bottom = 0.05
	hud.add_child(fps_tag)

	msg_label = Kit.label("", 26, Kit.GOLD, true)
	msg_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	msg_label.offset_top = 150
	msg_label.offset_left = -260
	msg_label.offset_right = 260
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.modulate.a = 0.0
	hud.add_child(msg_label)

	joy_pad = Control.new()
	joy_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_pad.offset_left = 14
	joy_pad.offset_right = 254
	joy_pad.offset_top = -254
	joy_pad.offset_bottom = -14
	joy_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_pad.draw.connect(func(): _draw_joy())
	hud.add_child(joy_pad)

	var shoot := Kit.button("تسديد", 17, true)
	shoot.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	shoot.offset_left = -130
	shoot.offset_right = -22
	shoot.offset_top = -196
	shoot.offset_bottom = -106
	shoot.button_down.connect(func(): charging = true; charge = 0.0)
	shoot.button_up.connect(_user_shoot)
	hud.add_child(shoot)
	play_buttons.append(shoot)

	var pass_btn := Kit.button("تمرير", 16)
	pass_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	pass_btn.offset_left = -250
	pass_btn.offset_right = -142
	pass_btn.offset_top = -170
	pass_btn.offset_bottom = -80
	pass_btn.pressed.connect(_user_pass)
	hud.add_child(pass_btn)
	play_buttons.append(pass_btn)

	var sp := Kit.button("جري", 15)
	sp.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	sp.offset_left = -130
	sp.offset_right = -22
	sp.offset_top = -90
	sp.offset_bottom = -22
	sp.button_down.connect(func(): sprinting = true)
	sp.button_up.connect(func(): sprinting = false)
	hud.add_child(sp)
	play_buttons.append(sp)

	var tackle := Kit.button("انزلاق", 15)
	tackle.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tackle.offset_left = -250
	tackle.offset_right = -142
	tackle.offset_top = -270
	tackle.offset_bottom = -190
	tackle.pressed.connect(_user_tackle)
	hud.add_child(tackle)
	play_buttons.append(tackle)

	pause_layer = Control.new()
	pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	hud.add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(dim)
	var pv := Kit.vbox(10)
	pv.set_anchors_preset(Control.PRESET_CENTER)
	pv.offset_left = -300
	pv.offset_right = 300
	pv.offset_top = -300
	pv.offset_bottom = 300
	pause_layer.add_child(pv)
	pv.add_child(Kit.label("غرفة التكتيك", 24, Kit.GOLD, true))
	pv.add_child(Kit.label("الخطة", 15, Kit.MUTED))
	var fh := Kit.hbox(6)
	pv.add_child(fh)
	for key in Data.FORMATIONS.keys():
		var b := Kit.button(Data.FORMATIONS[key]["name"], 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = key
		b.pressed.connect(func(): _change_formation(k))
		fh.add_child(b)
	pv.add_child(Kit.label("الأسلوب", 15, Kit.MUTED))
	var mh := Kit.hbox(6)
	pv.add_child(mh)
	for key in Data.MENTALITIES.keys():
		var b := Kit.button(Data.MENTALITIES[key]["name"], 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = key
		b.pressed.connect(func(): _change_mentality(k))
		mh.add_child(b)
	var sub := Kit.button("تبديل لاعب", 16)
	sub.pressed.connect(_open_subs)
	pv.add_child(sub)
	var back := Kit.button("كمّل الماتش", 18, true)
	back.pressed.connect(func():
		pause_layer.visible = false
		paused = false
	)
	pv.add_child(back)
	minimap = Control.new()
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.anchor_left = 1.0
	minimap.anchor_top = 1.0
	minimap.anchor_right = 1.0
	minimap.anchor_bottom = 1.0
	minimap.offset_left = -24 - 120
	minimap.offset_right = -24
	minimap.offset_top = -24 - 120
	minimap.offset_bottom = -24
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(func(): _draw_minimap())
	hud.add_child(minimap)

	var st_wrap := Kit.panel(Color(0.05, 0.04, 0.12, 0.6), 12, Color(0, 0, 0, 0))
	st_wrap.anchor_left = 0.41
	st_wrap.anchor_right = 0.59
	st_wrap.anchor_top = 0.89
	st_wrap.anchor_bottom = 0.945
	hud.add_child(st_wrap)
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(0, 10)
	stamina_bar.add_theme_stylebox_override("fill", Kit.box(Color("ffd166"), 6))
	stamina_bar.add_theme_stylebox_override("background", Kit.box(Color(0, 0, 0, 0.35), 6))
	st_wrap.add_child(stamina_bar)
	_set_play_buttons(mode == "play")

func _set_play_buttons(on: bool) -> void:
	for b in play_buttons:
		b.visible = on
	if joy_pad != null:
		joy_pad.visible = on

func _toggle_mode() -> void:
	mode = "play" if mode == "watch" else "watch"
	btn_play.text = "شاهد" if mode == "play" else "العب"
	if mode == "play":
		controlled = _nearest_actor(0, ball_pos)
		_show_msg("أنت بتلعب: حرّك اللاعب بالعصا")
	minimap = Control.new()
	minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	minimap.anchor_left = 1.0
	minimap.anchor_top = 1.0
	minimap.anchor_right = 1.0
	minimap.anchor_bottom = 1.0
	minimap.offset_left = -24 - 120
	minimap.offset_right = -24
	minimap.offset_top = -24 - 120
	minimap.offset_bottom = -24
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(func(): _draw_minimap())
	hud.add_child(minimap)

	var st_wrap := Kit.panel(Color(0.05, 0.04, 0.12, 0.6), 12, Color(0, 0, 0, 0))
	st_wrap.anchor_left = 0.41
	st_wrap.anchor_right = 0.59
	st_wrap.anchor_top = 0.89
	st_wrap.anchor_bottom = 0.945
	hud.add_child(st_wrap)
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0
	stamina_bar.max_value = 100
	stamina_bar.value = 100
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(0, 10)
	stamina_bar.add_theme_stylebox_override("fill", Kit.box(Color("ffd166"), 6))
	stamina_bar.add_theme_stylebox_override("background", Kit.box(Color(0, 0, 0, 0.35), 6))
	st_wrap.add_child(stamina_bar)
	_set_play_buttons(mode == "play")

func _user_shoot() -> void:
	if mode != "play" or controlled == null:
		charging = false
		return
	var power := clampf(0.45 + charge * 1.35, 0.45, 1.8)
	charging = false
	if carrier == controlled:
		_shoot(controlled, power)
	elif carrier != null and carrier.team != 0:
		if controlled.pos.distance_to(carrier.pos) < 2.2:
			carrier = controlled
			last_touch = 0
			_show_msg("استخلاص")

func _user_tackle() -> void:
	if mode != "play" or controlled == null or slide_t > 0.0:
		return
	slide_t = 0.55
	var c := controlled
	c.speed = 11.0
	if carrier != null and carrier.team != 0 and c.pos.distance_to(carrier.pos) < 3.2:
		var away := carrier.pos - c.pos
		away.y = 0
		away = away.normalized()
		ball_vel = away * 9.0 + Vector3(0, 2.2, 0)
		last_touch = 0
		carrier = null
		_show_msg("تدخل")

func _user_pass() -> void:
	if mode != "play" or controlled == null:
		return
	if carrier == controlled:
		var m := _best_pass(controlled)
		if m != null:
			_pass(controlled, m)
		else:
			_shoot(controlled)
	elif carrier != null and carrier.team != 0 and controlled.pos.distance_to(carrier.pos) < 2.0:
		carrier = controlled
		last_touch = 0

func _change_formation(key: String) -> void:
	formation[0] = key
	var slots: Array = Data.FORMATIONS[key]["slots"]
	var i := 0
	for a: Actor in actors:
		if a.team != 0:
			continue
		if i < slots.size():
			a.slot = Vector2(slots[i][1], slots[i][2])
		i += 1
	Career.set_formation(key)
	_show_msg("الخطة: " + Data.FORMATIONS[key]["name"])

func _change_mentality(key: String) -> void:
	mentality[0] = key
	Career.set_mentality(key)
	_show_msg("الأسلوب: " + Data.MENTALITIES[key]["name"])

func _open_coach() -> void:
	paused = true
	pause_layer.visible = true

func _open_subs() -> void:
	for c in pause_layer.get_children():
		c.visible = false
	var pv := Kit.vbox(8)
	pv.set_anchors_preset(Control.PRESET_CENTER)
	pv.offset_left = -300
	pv.offset_right = 300
	pv.offset_top = -320
	pv.offset_bottom = 320
	pause_layer.add_child(pv)
	pv.add_child(Kit.label("اختار اللاعب اللي يدخل", 20, Kit.GOLD, true))
	var bench := Career.bench()
	for pl in bench:
		var b := Kit.button(pl["pos"] + " · " + pl["name"] + " · " + str(pl["ovr"]), 15)
		var nm: String = pl["name"]
		b.pressed.connect(func(): _do_sub(nm, pv))
		pv.add_child(b)
	var cancel := Kit.button("رجوع", 15)
	cancel.pressed.connect(func():
		pv.visible = false
		pause_layer.get_child(1).visible = true
	)
	pv.add_child(cancel)

func _do_sub(in_name: String, panel: VBoxContainer) -> void:
	var worst: Actor = null
	for a: Actor in actors:
		if a.team != 0 or a.is_gk:
			continue
		if worst == null or float(a.data.get("ovr", 60)) < float(worst.data.get("ovr", 60)):
			worst = a
	if worst == null:
		return
	var old_name: String = worst.data.get("name", "")
	Career.swap_player(in_name, old_name)
	for pl in Career.squad():
		if pl["name"] == in_name:
			worst.data = pl
			worst.stamina = 100.0
			worst.base_speed = 4.5 + float(pl["pac"]) * 0.036 + 0.7
			worst.speed = worst.base_speed
			break
	_show_msg("دخل " + in_name)
	for c in pause_layer.get_children():
		c.queue_free()
	pause_layer.visible = false
	paused = false
	_build_pause_again()

func _build_pause_again() -> void:
	var old := pause_layer
	pause_layer = Control.new()
	pause_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	hud.add_child(pause_layer)
	old.queue_free()

func _draw_joy() -> void:
	if joy_pad == null:
		return
	var c := joy_pad.size * 0.5
	var r := minf(joy_pad.size.x, joy_pad.size.y) * 0.44
	joy_pad.draw_circle(c, r, Color(1, 1, 1, 0.06))
	joy_pad.draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.22), 2.0, true)
	joy_pad.draw_circle(c + joy * r * 0.82, r * 0.42, Color(0.13, 0.76, 0.42, 0.8))

func _input(event: InputEvent) -> void:
	if hud == null or mode != "play":
		return
	if event is InputEventScreenTouch:
		_handle_touch(event.position, event.pressed, event.index)
	elif event is InputEventScreenDrag:
		_handle_drag(event.position, event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_touch(event.position, event.pressed, 0)
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_handle_drag(event.position, 0)

func _handle_touch(pos: Vector2, pressed: bool, index: int) -> void:
	if joy_pad == null:
		return
	var vpw: float = get_viewport().get_visible_rect().size.x
	if pressed and pos.x > vpw * 0.45:
		_orbit_index = index
		_orbit_last = pos
		return
	if not pressed and index == _orbit_index:
		_orbit_index = -1
		return
	var rect := Rect2(joy_pad.global_position, joy_pad.size)
	if pressed and rect.has_point(pos):
		_joy_index = index
		_handle_drag(pos, index)
	elif not pressed and index == _joy_index:
		_joy_index = -1
		joy = Vector2.ZERO
		joy_pad.queue_redraw()

func _handle_drag(pos: Vector2, index: int) -> void:
	if index == _orbit_index:
		var d := pos - _orbit_last
		_orbit_last = pos
		orbit_yaw -= d.x * 0.006
		orbit_pitch = clampf(orbit_pitch - d.y * 0.0025, -0.35, 1.1)
		return
	if index != _joy_index:
		return
	var c := joy_pad.global_position + joy_pad.size * 0.5
	var r := minf(joy_pad.size.x, joy_pad.size.y) * 0.44
	var v := (pos - c) / r
	if v.length() > 1.0:
		v = v.normalized()
	joy = v
	joy_pad.queue_redraw()

func _draw_minimap() -> void:
	if minimap == null:
		return
	var r := minimap.size
	var c := r * 0.5
	var rad := minf(r.x, r.y) * 0.48
	minimap.draw_circle(c, rad, Color(0.04, 0.05, 0.09, 0.62))
	minimap.draw_arc(c, rad, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
	var inner := rad * 0.82
	minimap.draw_rect(Rect2(c - Vector2(inner, inner * 0.62), Vector2(inner * 2.0, inner * 1.24)), Color(1, 1, 1, 0.18), false, 1.5)
	minimap.draw_line(Vector2(c.x, c.y - inner * 0.62), Vector2(c.x, c.y + inner * 0.62), Color(1, 1, 1, 0.18), 1.0)
	var to_map := func(p: Vector3) -> Vector2:
		return c + Vector2((p.x / PX) * inner, (p.z / PZ) * inner * 0.62)
	for a: Actor in actors:
		var col := Color("#" + Data.club_by_id(team_ids[a.team])["c1"])
		if a.team == 1:
			col = Color("#ff8a5c")
		if a == my_actor:
			col = Color("ffd166")
		minimap.draw_circle(to_map.call(a.pos), 3.2, col)
	minimap.draw_circle(to_map.call(ball_pos), 2.6, Color(1, 1, 1))

func _show_msg(text: String) -> void:
	if msg_label == null:
		return
	msg_label.text = text
	_msg_time = 1.9

func _update_hud(delta: float) -> void:
	if clock_label == null:
		return
	var mins := int(game_min)
	var secs := int((game_min - mins) * 60.0)
	clock_label.text = "%02d:%02d" % [mins, secs]
	score_label.text = str(score[0]) + " - " + str(score[1])
	if poss_bar != null:
		var total := maxf(poss_time[0] + poss_time[1], 0.1)
		poss_bar.value = poss_time[0] / total * 100.0
	if _msg_time > 0.0:
		_msg_time -= delta
		msg_label.modulate.a = clampf(_msg_time, 0.0, 1.0)
	else:
		msg_label.modulate.a = 0.0
	if mode == "play" and joy_pad != null and joy_pad.visible:
		joy_pad.queue_redraw()
	if minimap != null:
		minimap.queue_redraw()
	if fps_tag != null:
		fps_tag.text = str(Engine.get_frames_per_second()) + " fps"
	if stamina_bar != null:
		stamina_bar.value = controlled.stamina if controlled != null else 100.0

func _exit_tree() -> void:
	pass
