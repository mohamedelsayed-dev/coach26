extends Control
## Pre-match: the fixture, the plan, and how he wants to watch it.

signal kickoff(mode: String)
signal back

var _formation_row: HBoxContainer
var _mentality_row: HBoxContainer

func _ready() -> void:
	Kit.fit(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)
	var v := Kit.vbox(14)
	margin.add_child(v)

	var head := Kit.hbox(10)
	var back_btn := Kit.button("رجوع", 13)
	back_btn.custom_minimum_size = Vector2(84, 46)
	back_btn.pressed.connect(func(): back.emit())
	head.add_child(back_btn)
	head.add_child(Kit.label("قبل الماتش", 20, Kit.TEXT, true))
	v.add_child(head)

	var fx := Career.next_fixture()
	if fx.is_empty():
		v.add_child(Kit.label("مفيش ماتشات فاضلة", 18, Kit.MUTED))
		return
	var home: String = fx[0]
	var away: String = fx[1]
	var mine: String = Career.state["club"]
	var opp: String = away if home == mine else home

	var card := Kit.panel(Kit.PANEL2, 20, Kit.ACCENT_DARK)
	var cv := Kit.vbox(10)
	card.add_child(cv)
	var r1 := Kit.hbox(8)
	var n1 := Kit.label(Data.club_name(home), 20, Kit.TEXT, true)
	n1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(n1)
	r1.add_child(Kit.label("×", 16, Kit.MUTED))
	var n2 := Kit.label(Data.club_name(away), 20, Kit.TEXT, true)
	n2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	r1.add_child(n2)
	cv.add_child(r1)
	cv.add_child(Kit.label("تقييمك " + str(int(Career.team_rating(mine))) + " · تقييم الخصم " + str(int(Career.team_rating(opp))) + " · الجولة " + str(Career.round_index() + 1), 14, Kit.MUTED))
	cv.add_child(Kit.divider())
	cv.add_child(Kit.label("هدافين الخصم: " + Data.club_name(opp), 13, Kit.MUTED))
	v.add_child(card)

	v.add_child(Kit.label("الخطة", 16, Kit.ACCENT, true))
	_formation_row = Kit.hbox(8)
	v.add_child(_formation_row)
	for key in Data.FORMATIONS.keys():
		var b := Kit.button(Data.FORMATIONS[key]["name"], 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = key
		b.pressed.connect(func():
			Career.set_formation(k)
			_paint()
		)
		_formation_row.add_child(b)

	v.add_child(Kit.label("الأسلوب", 16, Kit.ACCENT, true))
	_mentality_row = Kit.hbox(8)
	v.add_child(_mentality_row)
	for key in Data.MENTALITIES.keys():
		var b := Kit.button(Data.MENTALITIES[key]["name"], 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var k: String = key
		b.pressed.connect(func():
			Career.set_mentality(k)
			_paint()
		)
		_mentality_row.add_child(b)

	v.add_child(Kit.spacer(0))
	var play := Kit.button("العب بنفسك", 20, true)
	play.custom_minimum_size = Vector2(0, 62)
	play.pressed.connect(func(): kickoff.emit("play"))
	v.add_child(play)
	var watch := Kit.button("اتفرج كمدرب", 18)
	watch.custom_minimum_size = Vector2(0, 56)
	watch.pressed.connect(func(): kickoff.emit("watch"))
	v.add_child(watch)
	v.add_child(Kit.label("في وضع المدرب تقدر تدخل في أي لحظة من زرار «العب».", 12, Kit.MUTED))
	_paint()

func _paint() -> void:
	var i := 0
	for b in _formation_row.get_children():
		var keys: Array = Data.FORMATIONS.keys()
		var on: bool = str(Career.state.get("formation", "442")) == keys[i]
		(b as Button).add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
		i += 1
	i = 0
	for b in _mentality_row.get_children():
		var keys: Array = Data.MENTALITIES.keys()
		var on: bool = str(Career.state.get("mentality", "balanced")) == keys[i]
		(b as Button).add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
		i += 1
