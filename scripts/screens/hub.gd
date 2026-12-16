extends Control
## Career hub: table, fixtures, squad, transfer market, tactics.

signal play_match
signal back_to_menu

var _content: VBoxContainer
var _tab := "table"
var _tabs_bar: HBoxContainer

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := Kit.vbox(8)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 14
	root.offset_right = -14
	root.offset_top = 12
	root.offset_bottom = -12
	add_child(root)

	root.add_child(_header())
	root.add_child(_next_match_card())
	root.add_child(_tab_bar())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_content = Kit.vbox(8)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_content)

	Career.changed.connect(_refresh)
	_refresh()

func _header() -> Control:
	var p := Kit.panel(Kit.BG2, 14, Kit.LINE)
	var h := Kit.hbox(10)
	p.add_child(h)
	var club := Career.my_club()
	var col := ColorRect.new()
	col.color = Color("#" + club["c1"])
	col.custom_minimum_size = Vector2(6, 44)
	h.add_child(col)
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.label(club["name"], 22, Kit.TEXT, true))
	v.add_child(Kit.label("الجولة " + str(mini(Career.round_index() + 1, Career.fixtures().size())) + " من " + str(Career.fixtures().size()) + " · المركز " + str(Career.my_position()), 13, Kit.MUTED))
	h.add_child(v)
	var b := Kit.button("الميزانية: " + String.num(Career.budget(), 1) + "M", 13)
	b.custom_minimum_size = Vector2(120, 42)
	b.disabled = true
	h.add_child(b)
	var m := Kit.button("خروج", 13)
	m.custom_minimum_size = Vector2(64, 42)
	m.pressed.connect(func(): back_to_menu.emit())
	h.add_child(m)
	return p

func _next_match_card() -> Control:
	var p := Kit.panel(Kit.PANEL2, 16, Kit.ACCENT_DARK)
	var v := Kit.vbox(8)
	p.add_child(v)
	var fx := Career.next_fixture()
	if fx.is_empty():
		v.add_child(Kit.label("الموسم خلص", 22, Kit.GOLD, true))
		v.add_child(Kit.label("المركز النهائي: " + str(Career.my_position()), 16, Kit.MUTED))
		return p
	var home: String = fx[0]
	var away: String = fx[1]
	var mine: String = Career.state["club"]
	var opponent: String = away if home == mine else home
	var venue := "على أرضك" if home == mine else "برّه"
	var line := Kit.hbox(8)
	var l1 := Kit.label(Data.club_name(mine), 20, Kit.TEXT, true)
	l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l1)
	line.add_child(Kit.label("ضد", 14, Kit.MUTED))
	var l2 := Kit.label(Data.club_name(opponent), 20, Kit.GOLD, true)
	l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	line.add_child(l2)
	v.add_child(line)
	v.add_child(Kit.label(venue + " · تقييم الخصم " + str(Data.club_by_id(opponent)["rating"]), 13, Kit.MUTED))

	var btns := Kit.hbox(8)
	var play := Kit.button("العب الماتش ٣D", 19, true)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.pressed.connect(func(): play_match.emit())
	btns.add_child(play)
	var sim := Kit.button("محاكاة سريعة", 16)
	sim.custom_minimum_size = Vector2(130, 50)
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
	var opp: String = away if home == mine else home
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var my_att := Career.team_rating(mine) + (2.0 if home == mine else 0.0)
	var opp_att := Career.team_rating(opp) + (2.0 if home == opp else 0.0)
	var hs := Career.sim_goals(my_att, opp_att, rng)
	var as_ := Career.sim_goals(opp_att, my_att, rng)
	if home == mine:
		Career.finish_round(hs, as_)
	else:
		Career.finish_round(as_, hs)
	_refresh()

func _tab_bar() -> Control:
	var p := Kit.panel(Kit.BG2, 12, Kit.LINE)
	_tabs_bar = Kit.hbox(4)
	p.add_child(_tabs_bar)
	for t in [["table", "الجدول"], ["fixtures", "المباريات"], ["squad", "الفريق"], ["market", "السوق"], ["tactics", "الخطة"]]:
		var b := Kit.button(t[1], 14)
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
		var keys := ["table", "fixtures", "squad", "market", "tactics"]
		var on: bool = keys[i] == _tab
		b.add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
	match _tab:
		"table":
			_table()
		"fixtures":
			_fixtures()
		"squad":
			_squad()
		"market":
			_market()
		"tactics":
			_tactics()

func _row(cells: Array, header: bool = false) -> Control:
	var h := Kit.hbox(4)
	for i in range(cells.size()):
		var txt: String = str(cells[i])
		var l := Kit.label(txt, 14 if header else 15, Kit.MUTED if header else Kit.TEXT, header)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL if i == 1 else Control.SIZE_SHRINK_CENTER
		if i == 1:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		else:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i != 1:
			l.custom_minimum_size = Vector2(42, 0)
		h.add_child(l)
	return h

func _table() -> void:
	var p := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(4)
	p.add_child(v)
	v.add_child(_row(["#", "النادي", "لعب", "ف", "ت", "خ", "له", "عليه", "نقاط"], true))
	v.add_child(Kit.divider())
	var rows := Career.table_rows()
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var mine: bool = r["id"] == Career.state["club"]
		var rr := _row([str(i + 1), r["name"], str(r["p"]), str(r["w"]), str(r["d"]), str(r["l"]), str(r["gf"]), str(r["ga"]), str(r["pts"])])
		if mine:
			rr.modulate = Kit.ACCENT
		v.add_child(rr)
	_content.add_child(p)

func _fixtures() -> void:
	var fx := Career.fixtures()
	var mine: String = Career.state["club"]
	var results := {}
	for r in Career.state.get("results", []):
		results[str(r["home"]) + "|" + str(r["away"])] = str(r["hs"]) + "-" + str(r["as"])
	for i in range(fx.size()):
		var round_pairs: Array = fx[i]
		var p := Kit.panel(Kit.PANEL, 12, Kit.LINE)
		var v := Kit.vbox(3)
		p.add_child(v)
		v.add_child(Kit.label("الجولة " + str(i + 1), 14, Kit.ACCENT, true))
		for pair in round_pairs:
			var key: String = str(pair[0]) + "|" + str(pair[1])
			var score: String = results.get(key, "—")
			var line := _row([score, Data.club_name(pair[0]) + " × " + Data.club_name(pair[1])])
			if pair[0] == mine or pair[1] == mine:
				line.modulate = Kit.GOLD
			v.add_child(line)
		_content.add_child(p)

func _squad() -> void:
	var p := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(4)
	p.add_child(v)
	v.add_child(_row(["مركز", "اللاعب", "سن", "تقييم", "لياقة", "قيمة"], true))
	v.add_child(Kit.divider())
	var starters := {}
	for pl in Career.lineup():
		starters[pl["name"]] = true
	for pl in Career.squad():
		var st: float = float(pl.get("stamina", 100.0))
		var line := _row([pl["pos"], pl["name"], str(pl["age"]), str(pl["ovr"]), str(int(st)), String.num(float(pl["value"]), 1) + "M"])
		if not starters.has(pl["name"]):
			line.modulate = Color(1, 1, 1, 0.55)
		v.add_child(line)
	_content.add_child(p)

func _market() -> void:
	var market: Array = Career.state.get("market", [])
	var p := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(6)
	p.add_child(v)
	v.add_child(Kit.label("لاعبين معروضين · ميزانيتك " + String.num(Career.budget(), 1) + "M", 15, Kit.MUTED))
	for i in range(market.size()):
		var pl: Dictionary = market[i]
		var row := Kit.hbox(6)
		var info := Kit.vbox(0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(Kit.label(pl["name"], 16, Kit.TEXT, true))
		info.add_child(Kit.label(pl["pos"] + " · " + Data.club_name(pl.get("club", "ahly")) + " · تقييم " + str(pl["ovr"]), 12, Kit.MUTED))
		row.add_child(info)
		var price := Kit.label(String.num(float(pl["price"]), 1) + "M", 15, Kit.GOLD, true)
		row.add_child(price)
		var b := Kit.button("اشتري", 14, true)
		b.custom_minimum_size = Vector2(78, 42)
		b.disabled = float(pl["price"]) > Career.budget()
		var idx := i
		b.pressed.connect(func():
			Career.buy(idx)
			_refresh()
		)
		row.add_child(b)
		v.add_child(row)
		v.add_child(Kit.divider())
	_content.add_child(p)

func _tactics() -> void:
	var p := Kit.panel(Kit.PANEL, 14, Kit.LINE)
	var v := Kit.vbox(10)
	p.add_child(v)
	v.add_child(Kit.label("الخطة", 16, Kit.ACCENT, true))
	var fh := Kit.hbox(6)
	for key in Data.FORMATIONS.keys():
		var b := Kit.button(Data.FORMATIONS[key]["name"], 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on: bool = str(Career.state.get("formation", "442")) == key
		b.add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on else Kit.PANEL2, 10, Kit.ACCENT if on else Kit.LINE, 1))
		var k: String = key
		b.pressed.connect(func():
			Career.set_formation(k)
			_refresh()
		)
		fh.add_child(b)
	v.add_child(fh)

	v.add_child(Kit.label("الأسلوب", 16, Kit.ACCENT, true))
	var mh := Kit.hbox(6)
	for key in Data.MENTALITIES.keys():
		var b := Kit.button(Data.MENTALITIES[key]["name"], 15)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on2: bool = str(Career.state.get("mentality", "balanced")) == key
		b.add_theme_stylebox_override("normal", Kit.box(Kit.ACCENT_DARK if on2 else Kit.PANEL2, 10, Kit.ACCENT if on2 else Kit.LINE, 1))
		var k2: String = key
		b.pressed.connect(func():
			Career.set_mentality(k2)
			_refresh()
		)
		mh.add_child(b)
	v.add_child(mh)

	v.add_child(Kit.label("التشكيل الأساسي", 16, Kit.ACCENT, true))
	for pl in Career.lineup():
		var row := Kit.hbox(6)
		row.add_child(Kit.chip(pl["pos"], Kit.pos_color(pl["pos"])))
		var nm := Kit.label(pl["name"], 15)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		row.add_child(Kit.label("تقييم " + str(pl["ovr"]), 13, Kit.MUTED))
		var bn := Kit.button("بدّل", 12)
		bn.custom_minimum_size = Vector2(64, 36)
		var pname: String = pl["name"]
		bn.pressed.connect(func(): _open_swap(pname))
		row.add_child(bn)
		v.add_child(row)
	_content.add_child(p)

func _open_swap(out_name: String) -> void:
	for c in _content.get_children():
		c.queue_free()
	var p := Kit.panel(Kit.PANEL2, 14, Kit.GOLD)
	var v := Kit.vbox(8)
	p.add_child(v)
	v.add_child(Kit.label("بدّل " + out_name + " بمين؟", 18, Kit.GOLD, true))
	for pl in Career.bench():
		var b := Kit.button(pl["pos"] + " · " + pl["name"] + " · " + str(pl["ovr"]), 15)
		var nm: String = pl["name"]
		b.pressed.connect(func():
			Career.swap_player(nm, out_name)
			_tab = "tactics"
			_refresh()
		)
		v.add_child(b)
	var cancel := Kit.button("إلغاء", 14)
	cancel.pressed.connect(func(): _refresh())
	v.add_child(cancel)
	_content.add_child(p)
