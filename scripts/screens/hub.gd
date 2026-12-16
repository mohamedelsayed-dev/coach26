extends Control
## Player hub: profile, league, fixtures, off-pitch choices.

signal play_match
signal back_to_menu

var _content: VBoxContainer
var _tab := "me"
var _tabs_bar: HBoxContainer
const TABS := [["me", "ملفي"], ["table", "الجدول"], ["fixtures", "المباريات"], ["life", "القرارات"]]

func _ready() -> void:
	Kit.fit(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)
	var page := ScrollContainer.new()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(page)
	var root := Kit.vbox(8)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(root)
	root.add_child(_header())
	root.add_child(_next_match_card())
	root.add_child(_tab_bar())
	_content = Kit.vbox(8)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(_content)
	Career.changed.connect(_refresh)
	_refresh()

func _header() -> Control:
	var p := Kit.panel(Kit.BG2, 14, Kit.LINE)
	var h := Kit.hbox(10)
	p.add_child(h)
	var club := Career.my_club()
	var col := ColorRect.new()
	col.color = Color("#" + club["c1"])
	col.custom_minimum_size = Vector2(6, 48)
	h.add_child(col)
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.label(Career.player_name(), 20, Kit.TEXT, true))
	v.add_child(Kit.label(Data.club_name(str(Career.state["club"])) + " · جولة " + str(mini(Career.round_index() + 1, Career.fixtures().size())), 12, Kit.MUTED))
	h.add_child(v)
	var rate := Kit.vbox(0)
	rate.custom_minimum_size = Vector2(46, 0)
	var ov := Kit.label(str(Career.player().get("ovr", 60)), 24, Kit.ACCENT, true)
	ov.autowrap_mode = TextServer.AUTOWRAP_OFF
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rate.add_child(ov)
	var rl := Kit.label("تقييم", 10, Kit.MUTED)
	rl.autowrap_mode = TextServer.AUTOWRAP_OFF
	rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rate.add_child(rl)
	h.add_child(rate)
	var m := Kit.button("خروج", 12)
	m.custom_minimum_size = Vector2(62, 42)
	m.pressed.connect(func(): back_to_menu.emit())
	h.add_child(m)
	return p

func _next_match_card() -> Control:
	var p := Kit.panel(Kit.PANEL2, 16, Kit.ACCENT_DARK)
	var v := Kit.vbox(8)
	p.add_child(v)
	var fx := Career.next_fixture()
	if fx.is_empty():
		v.add_child(Kit.label("الموسم خلص", 20, Kit.GOLD, true))
		return p
	var mine: String = Career.state["club"]
	var home: String = fx[0]
	var away: String = fx[1]
	var opp: String = away if home == mine else home
	var line := Kit.hbox(8)
	var l1 := Kit.label(Data.club_name(home), 17, Kit.TEXT, true)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l1)
	var l2 := Kit.label(Data.club_name(away), 17, Kit.GOLD, true)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.add_child(l2)
	v.add_child(line)
	v.add_child(Kit.label("الخصم " + Data.club_name(opp) + " · لياقتك " + str(int(Career.player().get("fitness", 100))), 12, Kit.MUTED))
	var btns := Kit.hbox(8)
	var play := Kit.button("العب الماتش", 17, true)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(func(): play_match.emit())
	btns.add_child(play)
	var sim := Kit.button("محاكاة", 13)
	sim.custom_minimum_size = Vector2(100, 50)
	sim.pressed.connect(_quick_sim)
	btns.add_child(sim)
	v.add_child(btns)
	return p

func _quick_sim() -> void:
	var fx := Career.next_fixture()
	if fx.is_empty():
		return
	var mine: String = Career.state["club"]
	var home: String = fx[0]
	var away: String = fx[1]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var hs := Career.sim_goals(Career.team_rating(home) + 2.0, Career.team_rating(away), rng)
	var as_ := Career.sim_goals(Career.team_rating(away), Career.team_rating(home) + 2.0, rng)
	if home == mine:
		Career.finish_round(hs, as_)
	else:
		Career.finish_round(as_, hs)
	var goals := 0
	if rng.randf() < 0.45:
		goals = 1
	Career.record_player_match(goals, 0, clampf(6.0 + float(goals) * 1.1 + rng.randf_range(-0.7, 0.8), 4.5, 9.5))
	_refresh()

func _tab_bar() -> Control:
	var p := Kit.panel(Kit.BG2, 12, Kit.LINE)
	_tabs_bar = Kit.hbox(4)
	p.add_child(_tabs_bar)
	for t in TABS:
		var b := Kit.button(t[1], 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		var key: String = t[0]
		b.pressed.connect(func():
			_tab = key
			_refresh()
		)
		_tabs_bar.add_child(b)
	return p

func _refresh() -> void:
	if _content == null:
		return
	for c in _content.get_children():
		c.queue_free()
	for i in range(_tabs_bar.get_child_count()):
		var b: Button = _tabs_bar.get_child(i)
		var on: bool = TABS[i][0] == _tab
		b.add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
	match _tab:
		"me":
			_me()
		"table":
			_table()
		"fixtures":
			_fixtures()
		"life":
			_life()

func _bar(label_text: String, value: float, color: Color) -> Control:
	var v := Kit.vbox(2)
	v.add_child(Kit.label(label_text + " " + str(int(value)), 12, Kit.MUTED))
	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = 100
	pb.value = value
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 8)
	pb.add_theme_stylebox_override("fill", Kit.box(color, 5))
	pb.add_theme_stylebox_override("background", Kit.box(Color(1, 1, 1, 0.08), 5))
	v.add_child(pb)
	return v

func _me() -> void:
	var p := Career.player()
	var st := Career.stats()
	var card := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(8)
	card.add_child(v)
	var top := Kit.hbox(8)
	var nm := Kit.label(Career.player_name(), 20, Kit.TEXT, true)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	top.add_child(Kit.chip("الحالة: " + Career.form_string(), Kit.GOLD))
	v.add_child(top)
	v.add_child(_bar("لياقة", float(p.get("fitness", 100.0)), Kit.ACCENT))
	v.add_child(_bar("ثقة المدرب", float(p.get("trust", 50)), Color("6fe3ff")))
	v.add_child(_bar("الجمهور", float(p.get("fans", 50)), Color("ff8a5c")))
	v.add_child(Kit.divider())
	var row := Kit.hbox(6)
	for pair in [["ماتشات", str(st.get("apps", 0))], ["أهداف", str(st.get("goals", 0))], ["تقييم", String.num(Career.avg_rating(), 2)], ["نجم", str(st.get("motm", 0))]]:
		var box := Kit.vbox(0)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val := Kit.label(pair[1], 18, Kit.ACCENT, true)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(val)
		var lab := Kit.label(pair[0], 11, Kit.MUTED)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lab)
		row.add_child(box)
	v.add_child(row)
	_content.add_child(card)
	var attr := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var av := Kit.vbox(6)
	attr.add_child(av)
	av.add_child(Kit.label("الصفات", 14, Kit.ACCENT, true))
	for pair in [["سرعة", "pac"], ["تسديد", "sho"], ["تمرير", "pas"], ["دفاع", "def"], ["بدنية", "phy"]]:
		av.add_child(_bar(pair[0], float(p.get(pair[1], 60)), Kit.ACCENT))
	_content.add_child(attr)
	var story := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var sv := Kit.vbox(4)
	story.add_child(sv)
	sv.add_child(Kit.label("اللي بيحصل", 14, Kit.GOLD, true))
	for line in Career.state.get("story", []):
		sv.add_child(Kit.label("• " + str(line), 13, Kit.MUTED))
	_content.add_child(story)

func _table() -> void:
	var p := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(4)
	p.add_child(v)
	var rows := Career.table_rows()
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var h := Kit.hbox(6)
		var pos := Kit.label(str(i + 1), 13, Kit.MUTED)
		pos.custom_minimum_size = Vector2(32, 0)
		h.add_child(pos)
		var nm := Kit.label(r["name"], 14, Kit.TEXT, r["id"] == Career.state["club"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		h.add_child(Kit.label(str(r["p"]), 12, Kit.MUTED))
		var pts := Kit.label(str(r["pts"]), 14, Kit.ACCENT, true)
		pts.custom_minimum_size = Vector2(38, 0)
		pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(pts)
		if r["id"] == Career.state["club"]:
			h.modulate = Kit.ACCENT
		v.add_child(h)
	_content.add_child(p)

func _fixtures() -> void:
	var fx := Career.fixtures()
	var mine: String = Career.state["club"]
	var results := {}
	for r in Career.state.get("results", []):
		results[str(r["home"]) + "|" + str(r["away"])] = str(r["hs"]) + "-" + str(r["as"])
	for i in range(fx.size()):
		var p := Kit.panel(Kit.PANEL, 10, Kit.LINE)
		var v := Kit.vbox(2)
		p.add_child(v)
		v.add_child(Kit.label("الجولة " + str(i + 1), 12, Kit.ACCENT, true))
		for pair in fx[i]:
			var key: String = str(pair[0]) + "|" + str(pair[1])
			var h := Kit.hbox(6)
			var sc := Kit.label(str(results.get(key, "—")), 12, Kit.MUTED)
			sc.custom_minimum_size = Vector2(42, 0)
			h.add_child(sc)
			var nm := Kit.label(Data.club_name(pair[0]) + " × " + Data.club_name(pair[1]), 12, Kit.TEXT)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(nm)
			if pair[0] == mine or pair[1] == mine:
				h.modulate = Kit.GOLD
			v.add_child(h)
		_content.add_child(p)

func _life() -> void:
	var d: Dictionary = Career.state.get("decisions", {})
	var card := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(8)
	card.add_child(v)
	v.add_child(Kit.label("تركيز التمرين", 14, Kit.ACCENT, true))
	var tr := Kit.hbox(6)
	for t in [["shooting", "تسديد"], ["passing", "تمرير"], ["pace", "سرعة"], ["fitness", "بدنية"]]:
		var b := Kit.button(t[1], 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on: bool = str(d.get("training", "")) == t[0]
		b.add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
		var key: String = t[0]
		b.pressed.connect(func():
			Career.decide("training", key)
			_refresh()
		)
		tr.add_child(b)
	v.add_child(tr)
	var rb := Kit.button(("راحة قبل الماتش (+18 لياقة)" if not bool(d.get("rest", false)) else "الراحة مفعّلة"), 13)
	rb.pressed.connect(func():
		Career.decide("rest", not bool(d.get("rest", false)))
		_refresh()
	)
	v.add_child(rb)
	v.add_child(Kit.label("الميديا", 14, Kit.ACCENT, true))
	var mh := Kit.hbox(6)
	for m in [["quiet", "اسكت"], ["bold", "بجرأة"], ["humble", "تواضع"]]:
		var b := Kit.button(m[1], 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on2: bool = str(d.get("media", "quiet")) == m[0]
		b.add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on2 else Kit.PANEL2, 10, Kit.ACCENT if on2 else Kit.LINE, 1))
		var key2: String = m[0]
		b.pressed.connect(func():
			Career.decide("media", key2)
			_refresh()
		)
		mh.add_child(b)
	v.add_child(mh)
	_content.add_child(card)
	var interest: Array = Career.state.get("interest", [])
	var ic := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var iv := Kit.vbox(6)
	ic.add_child(iv)
	iv.add_child(Kit.label("اهتمام الأندية", 14, Kit.GOLD, true))
	if interest.is_empty():
		iv.add_child(Kit.label("لسه محدش بيسأل.", 12, Kit.MUTED))
	for l in interest:
		iv.add_child(Kit.label("• " + Data.club_name(l["club"]), 13, Kit.TEXT))
	_content.add_child(ic)
