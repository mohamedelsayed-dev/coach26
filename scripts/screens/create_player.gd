extends Control
## Create the footballer: name and position, then pick the club.

signal ready_to_pick(pname: String, pos: String)
signal back

var _name_edit: LineEdit
var _pos := "FW"

func _ready() -> void:
	Kit.fit(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)
	var v := Kit.vbox(12)
	margin.add_child(v)

	var head := Kit.hbox(10)
	var b := Kit.button("رجوع", 13)
	b.custom_minimum_size = Vector2(84, 46)
	b.pressed.connect(func(): back.emit())
	head.add_child(b)
	head.add_child(Kit.label("اعمل لاعبك", 20, Kit.TEXT, true))
	v.add_child(head)

	v.add_child(Kit.label("الاسم", 15, Kit.MUTED))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "اسمك على القميص"
	_name_edit.custom_minimum_size = Vector2(0, 56)
	_name_edit.add_theme_font_size_override("font_size", int(20 * Kit.UI_SCALE))
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_name_edit)

	v.add_child(Kit.label("المركز", 15, Kit.MUTED))
	var ph := Kit.hbox(8)
	v.add_child(ph)
	for pos in [["FW", "مهاجم"], ["MF", "وسط"], ["DF", "مدافع"], ["GK", "حارس"]]:
		var pb := Kit.button(pos[1], 15)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = pos[0]
		pb.pressed.connect(func():
			_pos = key
			_paint(ph)
		)
		ph.add_child(pb)
	_paint(ph)

	v.add_child(Kit.spacer(0))
	var go := Kit.button("كمّل لاختيار النادي", 20, true)
	go.custom_minimum_size = Vector2(0, 62)
	go.pressed.connect(func():
		ready_to_pick.emit(_name_edit.text, _pos)
	)
	v.add_child(go)
	v.add_child(Kit.label("هتبدأ عند ١٨ سنة في أول نادي، والمدرب بيقيّمك من أول ماتش.", 12, Kit.MUTED))

func _paint(row: HBoxContainer) -> void:
	var keys := ["FW", "MF", "DF", "GK"]
	for i in range(row.get_child_count()):
		var on: bool = keys[i] == _pos
		(row.get_child(i) as Button).add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
