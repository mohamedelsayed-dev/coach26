class_name Human
extends Node3D
## Parametric footballer: skull, jaw, cheekbones, nose, brow, eyes, mouth, ears,
## neck, shoulders, torso, legs, muscle, height, skin, hair, facial hair, kit, boots.

const SKIN_TONES := [
	Color("f4d9bd"), Color("ecc39a"), Color("dca878"), Color("c98f5e"),
	Color("b0763f"), Color("8e5c30"), Color("6f4425"), Color("52321b")
]
const HAIR_COLORS := [
	Color("120e0a"), Color("1e150e"), Color("0b0908"), Color("33241a"), Color("54371f"), Color("7a5230")
]

var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var body: Node3D
var head_root: Node3D
var skin_mat: ShaderMaterial
var kit_mat: ShaderMaterial

static var _strand_tex: ImageTexture

static func traits(seed_value: int, role: String, player_name: String = "") -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = absi(seed_value)
	var t := {}
	t["skin"] = SKIN_TONES[r.randi_range(0, SKIN_TONES.size() - 1)]
	t["hair"] = HAIR_COLORS[r.randi_range(0, HAIR_COLORS.size() - 1)]
	t["hair_style"] = r.randi_range(0, 4)
	t["facial_hair"] = [0, 0, 0, 1, 2, 3][r.randi_range(0, 5)]
	t["height"] = 0.94 + float(r.randi_range(0, 14)) * 0.011
	t["build"] = 0.88 + float(r.randi_range(0, 11)) * 0.028
	t["muscle"] = 0.86 + float(r.randi_range(0, 10)) * 0.03
	t["shoulder"] = 0.92 + float(r.randi_range(0, 9)) * 0.022
	t["torso"] = 0.95 + float(r.randi_range(0, 8)) * 0.014
	t["leg"] = 0.96 + float(r.randi_range(0, 8)) * 0.012
	t["neck"] = 0.86 + float(r.randi_range(0, 8)) * 0.04
	t["skull_w"] = 0.94 + float(r.randi_range(0, 10)) * 0.014
	t["skull_h"] = 0.95 + float(r.randi_range(0, 10)) * 0.013
	t["jaw_w"] = 0.82 + float(r.randi_range(0, 12)) * 0.023
	t["chin"] = 0.8 + float(r.randi_range(0, 10)) * 0.05
	t["cheek"] = 0.7 + float(r.randi_range(0, 12)) * 0.06
	t["brow"] = 0.6 + float(r.randi_range(0, 12)) * 0.07
	t["nose_len"] = 0.8 + float(r.randi_range(0, 12)) * 0.05
	t["nose_w"] = 0.8 + float(r.randi_range(0, 10)) * 0.05
	t["eye_space"] = 0.9 + float(r.randi_range(0, 8)) * 0.03
	t["eye_size"] = 0.9 + float(r.randi_range(0, 8)) * 0.03
	t["mouth_w"] = 0.9 + float(r.randi_range(0, 8)) * 0.03
	t["ear"] = 0.85 + float(r.randi_range(0, 8)) * 0.04
	t["age"] = r.randi_range(18, 35)
	t["boot"] = [Color("f5f5f5"), Color("111318"), Color("e8542a"), Color("2fa8e0"), Color("f2c14e"), Color("21c36b")][r.randi_range(0, 5)]
	t["sleeve"] = r.randi_range(0, 1)
	t["sock_high"] = r.randi_range(0, 1)
	t["foot"] = "R" if r.randf() < 0.75 else "L"
	if role == "GK":
		t["sleeve"] = 1
	var sig: Dictionary = Data.SIGNATURE.get(player_name, {})
	for k in sig.keys():
		t[k] = sig[k]
	return t

func build(kit: Color, kit2: Color, gk: Color, t: Dictionary) -> void:
	var main: Color = gk if t.get("is_gk", false) else kit
	skin_mat = ShaderMaterial.new()
	skin_mat.shader = load("res://assets/shaders/skin.gdshader")
	skin_mat.set_shader_parameter("albedo", t["skin"])
	skin_mat.set_shader_parameter("wrap_amount", 0.42)
	skin_mat.set_shader_parameter("roughness_v", 0.62)
	kit_mat = ShaderMaterial.new()
	kit_mat.shader = load("res://assets/shaders/cloth.gdshader")
	kit_mat.set_shader_parameter("albedo", main)
	var shorts_mat := ShaderMaterial.new()
	shorts_mat.shader = kit_mat.shader
	shorts_mat.set_shader_parameter("albedo", Color("14181c") if t.get("is_gk", false) else kit2)
	var sock_mat := ShaderMaterial.new()
	sock_mat.shader = kit_mat.shader
	sock_mat.set_shader_parameter("albedo", main.darkened(0.1))
	var hair_mat := StandardMaterial3D.new()
	hair_mat.albedo_color = t["hair"]
	hair_mat.roughness = 0.85
	var boot_mat := StandardMaterial3D.new()
	boot_mat.albedo_color = t["boot"]
	boot_mat.roughness = 0.45

	body = Node3D.new()
	body.scale = Vector3(t["build"], t["height"], t["build"])
	add_child(body)

	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.2
	tm.height = 0.6
	tm.radial_segments = 12
	tm.rings = 5
	torso.mesh = tm
	torso.material_override = kit_mat
	torso.scale = Vector3(t["shoulder"], t["torso"], 1.0)
	torso.position = Vector3(0, 1.2, 0)
	body.add_child(torso)

	var hips := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.195
	hm.bottom_radius = 0.215
	hm.height = 0.24
	hm.radial_segments = 12
	hips.mesh = hm
	hips.material_override = shorts_mat
	hips.position = Vector3(0, 0.84, 0)
	body.add_child(hips)

	var neck := MeshInstance3D.new()
	var nm := CylinderMesh.new()
	nm.top_radius = 0.055 * t["neck"]
	nm.bottom_radius = 0.065 * t["neck"]
	nm.height = 0.12
	nm.radial_segments = 10
	neck.mesh = nm
	neck.material_override = skin_mat
	neck.position = Vector3(0, 1.5, 0)
	body.add_child(neck)

	head_root = Node3D.new()
	head_root.position = Vector3(0, 1.62, 0)
	body.add_child(head_root)
	_build_head(t, hair_mat)

	leg_l = _limb(sock_mat, 0.072 * t["muscle"], 0.78 * t["leg"], Vector3(-0.095, 0.78, 0))
	leg_r = _limb(sock_mat, 0.072 * t["muscle"], 0.78 * t["leg"], Vector3(0.095, 0.78, 0))
	arm_l = _limb(skin_mat, 0.052 * t["muscle"], 0.52, Vector3(-0.235 * t["shoulder"], 1.42, 0))
	arm_r = _limb(skin_mat, 0.052 * t["muscle"], 0.52, Vector3(0.235 * t["shoulder"], 1.42, 0))
	if int(t["sleeve"]) == 1:
		for side in [-1.0, 1.0]:
			var sl := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.radius = 0.058 * t["muscle"]
			cm.height = 0.3
			cm.radial_segments = 8
			sl.mesh = cm
			sl.material_override = kit_mat
			sl.position = Vector3(side * 0.235 * t["shoulder"], 1.28, 0)
			body.add_child(sl)
	for side in [-1.0, 1.0]:
		var boot := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.095, 0.07, 0.24)
		boot.mesh = bm
		boot.material_override = boot_mat
		boot.position = Vector3(side * 0.095, 0.04, 0.045)
		body.add_child(boot)

func _limb(mat: Material, radius: float, length: float, pivot_pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	body.add_child(pivot)
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = length
	cm.radial_segments = 8
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = mat
	mi.position = Vector3(0, -length * 0.5, 0)
	pivot.add_child(mi)
	return pivot

func _build_head(t: Dictionary, hair_mat: StandardMaterial3D) -> void:
	var hm := MeshInstance3D.new()
	hm.mesh = _head_mesh(t)
	hm.material_override = skin_mat
	head_root.add_child(hm)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color("f6f4f0")
	eye_mat.roughness = 0.25
	var iris_mat := StandardMaterial3D.new()
	iris_mat.albedo_color = Color("241a12")
	iris_mat.roughness = 0.2
	var mouth_mat := StandardMaterial3D.new()
	mouth_mat.albedo_color = Color("7d3a35")
	mouth_mat.roughness = 0.5

	var es: float = t["eye_size"]
	var sp: float = t["eye_space"]
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.0125 * es
		sm.height = 0.025 * es
		sm.radial_segments = 10
		sm.rings = 5
		eye.mesh = sm
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.036 * sp, 0.012, 0.079)
		head_root.add_child(eye)
		var iris := MeshInstance3D.new()
		var im := SphereMesh.new()
		im.radius = 0.0068 * es
		im.height = 0.012 * es
		im.radial_segments = 8
		im.rings = 4
		iris.mesh = im
		iris.material_override = iris_mat
		iris.position = Vector3(side * 0.036 * sp, 0.012, 0.088)
		head_root.add_child(iris)
		var brow := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.03 * t["mouth_w"], 0.005, 0.008)
		brow.mesh = bm
		brow.material_override = hair_mat
		brow.position = Vector3(side * 0.036 * sp, 0.036 + 0.006 * t["brow"], 0.083)
		head_root.add_child(brow)
		var ear := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.018 * t["ear"]
		em.height = 0.04 * t["ear"]
		em.radial_segments = 8
		em.rings = 4
		ear.mesh = em
		ear.material_override = skin_mat
		ear.scale = Vector3(0.35, 1.0, 0.7)
		ear.position = Vector3(side * 0.072 * t["skull_w"], -0.005, 0.004)
		head_root.add_child(ear)

	var nose := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.022 * t["nose_w"], 0.034 * t["nose_len"], 0.03 * t["nose_len"])
	nose.mesh = nm
	nose.material_override = skin_mat
	nose.position = Vector3(0, -0.012, 0.086)
	head_root.add_child(nose)

	var mouth := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.036 * t["mouth_w"], 0.008, 0.006)
	mouth.mesh = mm
	mouth.material_override = mouth_mat
	mouth.position = Vector3(0, -0.048, 0.082)
	head_root.add_child(mouth)

	# hair cap
	var cap := MeshInstance3D.new()
	cap.mesh = _hair_cap(t)
	cap.material_override = hair_mat
	head_root.add_child(cap)
	# strand cards for texture and silhouette
	var cards := int(t["hair_style"]) + 2
	for i in range(cards):
		var card := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.055, 0.05)
		card.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = _strands()
		mat.albedo_color = t["hair"]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.35
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.85
		card.material_override = mat
		var ang := float(i) / float(cards) * TAU
		card.position = Vector3(cos(ang) * 0.055, 0.05 + 0.012 * sin(ang * 2.0), sin(ang) * 0.055)
		card.rotation = Vector3(-0.5, ang, 0.15 * sin(ang))
		head_root.add_child(card)

	var fh := int(t["facial_hair"])
	if fh > 0:
		var beard := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = 0.082 * t["skull_w"]
		bsm.height = 0.14
		bsm.radial_segments = 12
		bsm.rings = 6
		beard.mesh = bsm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = t["hair"]
		bmat.roughness = 0.9
		beard.material_override = bmat
		beard.scale = Vector3(1.0, 0.55 + 0.1 * fh, 0.92)
		beard.position = Vector3(0, -0.055, 0.006)
		head_root.add_child(beard)
		if fh >= 2:
			var stache := MeshInstance3D.new()
			var sm2 := BoxMesh.new()
			sm2.size = Vector3(0.032, 0.008, 0.006)
			stache.mesh = sm2
			stache.material_override = bmat
			stache.position = Vector3(0, -0.036, 0.084)
			head_root.add_child(stache)

func _head_mesh(t: Dictionary) -> ArrayMesh:
	var rings := 16
	var segs := 20
	var verts: Array = []
	var idx: Array = []
	for i in range(rings + 1):
		var v := float(i) / float(rings)
		var theta := v * PI
		var y := cos(theta)
		var rr := sin(theta)
		for j in range(segs + 1):
			var phi := float(j) / float(segs) * TAU
			verts.append(_shape_head(cos(phi) * rr, y, sin(phi) * rr, t))
	for i in range(rings):
		for j in range(segs):
			var a := i * (segs + 1) + j
			var b := a + segs + 1
			idx.append(a); idx.append(b); idx.append(a + 1)
			idx.append(a + 1); idx.append(b); idx.append(b + 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idx:
		st.add_vertex(verts[k])
	st.generate_normals()
	return st.commit()

func _shape_head(x: float, y: float, z: float, t: Dictionary) -> Vector3:
	var w: float = 0.073 * float(t["skull_w"])
	var hh: float = 0.1 * float(t["skull_h"])
	var d: float = 0.088
	var px := x * w
	var py := y * hh
	var pz := z * d
	if y < 0.15:
		var k := clampf((0.15 - y) / 1.15, 0.0, 1.0)
		px *= lerpf(1.0, float(t["jaw_w"]), k)
		pz *= lerpf(1.0, 0.93, k)
	if y < -0.45:
		py -= (0.45 + y) * 0.045 * float(t["chin"])
	if z > 0.25 and y > -0.4 and y < 0.25:
		px *= 1.0 + float(t["cheek"]) * 0.14 * (1.0 - absf(y) * 1.6)
	if z > 0.4 and y > 0.16 and y < 0.42:
		pz += float(t["brow"]) * 0.011
	if z > 0.35 and y > 0.05 and y < 0.25 and absf(x) < 0.45:
		pz -= 0.006
	if z > 0.5 and absf(x) < 0.26 and y > -0.32 and y < 0.1:
		var f := (1.0 - absf(x) / 0.26) * (1.0 - absf(y + 0.11) / 0.44)
		pz += float(t["nose_len"]) * 0.022 * maxf(f, 0.0)
	if y < -0.55 and z > 0.3:
		pz += 0.004 * float(t["chin"])
	return Vector3(px, py, pz)

func _hair_cap(t: Dictionary) -> ArrayMesh:
	var rings := 8
	var segs := 16
	var style := int(t["hair_style"])
	var start := -0.1 - 0.06 * float(style)
	var verts: Array = []
	var idx: Array = []
	for i in range(rings + 1):
		var v := float(i) / float(rings)
		var theta := v * (PI * (0.52 + 0.04 * float(style)))
		var y := cos(theta)
		var rr := sin(theta)
		for j in range(segs + 1):
			var phi := float(j) / float(segs) * TAU
			var x := cos(phi) * rr
			var z := sin(phi) * rr
			var p := _shape_head(x, y, z, t)
			p *= 1.055
			p.y += start * 0.02
			verts.append(p)
	for i in range(rings):
		for j in range(segs):
			var a := i * (segs + 1) + j
			var b := a + segs + 1
			idx.append(a); idx.append(b); idx.append(a + 1)
			idx.append(a + 1); idx.append(b); idx.append(b + 1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idx:
		st.add_vertex(verts[k])
	st.generate_normals()
	return st.commit()

func _strands() -> ImageTexture:
	if _strand_tex != null:
		return _strand_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in range(70):
		var x := r.randi_range(2, 61)
		var y0 := r.randi_range(0, 10)
		var length := r.randi_range(40, 62)
		var alpha := r.randf_range(0.55, 1.0)
		for y in range(y0, min(y0 + length, 63)):
			var w := 1 if r.randf() < 0.7 else 2
			for dx in range(w):
				if x + dx < 64:
					img.set_pixel(x + dx, y, Color(1, 1, 1, alpha))
	_strand_tex = ImageTexture.create_from_image(img)
	return _strand_tex
