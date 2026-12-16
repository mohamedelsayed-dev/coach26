extends Control
## Pick the club to manage.

signal picked(club_id: String)
signal back

func _ready() -> void:
	Kit.fit(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)
	var v := Kit.vbox(10)
	margin.add_child(v)

	var head := Kit.hbox(8)
	var back_btn := Kit.button("رجوع", 15)
	back_btn.custom_minimum_size = Vector2(90, 44)
	back_btn.pressed.connect(func(): back.emit())
	head.add_child(back_btn)
	head.add_child(Kit.label("اختار النادي", 26, Kit.TEXT, true))
	v.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := Kit.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for c in Data.clubs():
		list.add_child(_club_row(c))

func _club_row(c: Dictionary) -> Control:
	var p := Kit.panel(Kit.PANEL, 16, Kit.LINE)
	var h := Kit.hbox(12)
	p.add_child(h)
	var badge := ColorRect.new()
	badge.color = Color("#" + c["c1"])
	badge.custom_minimum_size = Vector2(10, 0)
	badge.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_child(badge)

	var info := Kit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(Kit.label(c["name"], 20, Kit.TEXT, true))
	info.add_child(Kit.label(c["city"] + " · ميزانية " + str(c["budget"]) + "M · الهدف: مركز " + str(c["target"]), 13, Kit.MUTED))
	h.add_child(info)

	var rate := Kit.vbox(0)
	var ov := Kit.label(str(c["rating"]), 26, Kit.ACCENT, true)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rate.add_child(ov)
	var rl := Kit.label("تقييم", 11, Kit.MUTED)
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rate.add_child(rl)
	h.add_child(rate)

	var b := Kit.button("درّب", 16, true)
	b.custom_minimum_size = Vector2(80, 44)
	var cid: String = c["id"]
	b.pressed.connect(func(): picked.emit(cid))
	h.add_child(b)
	return p
