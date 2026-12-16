extends Control
## Post-match: the result, the table as it moved, and the way back to the hub.

signal cont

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
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var v := Kit.vbox(12)
	margin.add_child(v)

	var last: Dictionary = Career.state.get("last", {})
	var mine: String = Career.state["club"]
	var home: String = str(last.get("home", mine))
	var away: String = str(last.get("away", mine))
	var hs := int(last.get("hs", 0))
	var as_ := int(last.get("as", 0))
	var my_goals := hs if home == mine else as_
	var their_goals := as_ if home == mine else hs
	var verdict := "فوز"
	var col := Kit.ACCENT
	if my_goals < their_goals:
		verdict = "خسارة"
		col = Kit.DANGER
	elif my_goals == their_goals:
		verdict = "تعادل"
		col = Kit.GOLD

	v.add_child(Kit.label(verdict, 30, col, true))
	var card := Kit.panel(Kit.PANEL2, 20, col)
	var cv := Kit.vbox(8)
	card.add_child(cv)
	var r := Kit.hbox(10)
	var a := Kit.label(Data.club_name(home), 18, Kit.TEXT, true)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(a)
	var sc := Kit.label(str(hs) + " - " + str(as_), 34, Kit.TEXT, true)
	r.add_child(sc)
	var b := Kit.label(Data.club_name(away), 18, Kit.TEXT, true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	r.add_child(b)
	cv.add_child(r)
	var st := Career.stats()
	var rs: Array = st.get("ratings", [])
	var my_r := float(rs[rs.size() - 1]) if rs.size() > 0 else 6.0
	cv.add_child(Kit.label("تقييمك في الماتش: " + String.num(my_r, 1) + " · أهدافك في الموسم: " + str(st.get("goals", 0)), 14, Kit.GOLD))
	var line := "المدرب: كمّل كده."
	if my_r >= 8.0:
		line = "المدرب: ده اللي عايزه منك كل ماتش."
	elif my_r >= 7.0:
		line = "المدرب: كويس، بس عايزك أكتر في الجول."
	elif my_r < 5.5:
		line = "المدرب: مش كفاية. ليك فرصة تصلحها الأسبوع الجاي."
	cv.add_child(Kit.label(line, 13, Kit.MUTED))
	cv.add_child(Kit.label("المركز دلوقتي: " + str(Career.my_position()) + " من " + str(Career.table_rows().size()), 13, Kit.MUTED))
	v.add_child(card)

	var tp := Kit.panel(Kit.PANEL, 16, Kit.LINE)
	var tv := Kit.vbox(3)
	tp.add_child(tv)
	var rows := Career.table_rows()
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var h := Kit.hbox(6)
		var pos := Kit.label(str(i + 1), 13, Kit.MUTED)
		pos.custom_minimum_size = Vector2(34, 0)
		h.add_child(pos)
		var nm := Kit.label(row["name"], 15, Kit.TEXT, row["id"] == mine)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		h.add_child(Kit.label(str(row["p"]), 13, Kit.MUTED))
		h.add_child(Kit.label(str(row["pts"]), 15, Kit.ACCENT, true))
		if row["id"] == mine:
			h.modulate = Kit.ACCENT
		tv.add_child(h)
	v.add_child(tp)
	v.add_child(Kit.spacer(0))
	var go := Kit.button("استمر", 20, true)
	go.custom_minimum_size = Vector2(0, 62)
	go.pressed.connect(func(): cont.emit())
	v.add_child(go)
