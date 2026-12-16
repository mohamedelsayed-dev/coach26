extends Node
## Career state, save/load, season simulation, transfer market.

signal changed

const SAVE_PATH := "user://coach26_save.json"

var state: Dictionary = {}

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func new_career(club_id: String, pname: String = "", pos: String = "FW") -> void:
	var club: Dictionary = Data.club_by_id(club_id)
	var ids: Array = []
	for c in Data.clubs():
		ids.append(c["id"])
	var squad := Data.make_squad(hash(club_id) % 100000 + 7, int(club["rating"]), club_id)
	var me := Data.make_player(pname, pos, int(club["rating"]))
	# put him in the squad in place of the weakest player in his position
	var replaced := false
	var worst := -1
	var worst_ovr := 999
	for i in range(squad.size()):
		if squad[i]["pos"] == pos and int(squad[i]["ovr"]) < worst_ovr:
			worst_ovr = int(squad[i]["ovr"])
			worst = i
	if worst >= 0:
		me["num"] = int(squad[worst]["num"])
		squad[worst] = me
		replaced = true
	if not replaced:
		squad.append(me)
	state = {
		"player": me,
		"stats": {"apps": 0, "goals": 0, "assists": 0, "rating_sum": 0.0, "ratings": [], "motm": 0},
		"interest": [],
		"story": ["أول يوم في النادي. المدرب قالك: فرجني على حاجة."],
		"decisions": {"training": "balanced", "rest": false, "agent": false, "media": "quiet"},
		"club": club_id,
		"season": 1,
		"round": 0,
		"budget": float(club["budget"]),
		"formation": "442",
		"mentality": "balanced",
		"squad": squad,
		"contract": 3,
		"wage": 0.4,
		"fixtures": Data.build_fixtures(ids),
		"results": [],
		"table": {},
		"market": [],
		"last": {},
		"unbeaten": 0,
		"wins": 0
	}
	for id in ids:
		state["table"][id] = {"p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0}
	_build_market()
	save()

func _build_market() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + int(state.get("season", 1))
	var pool: Array = []
	for c in Data.clubs():
		if c["id"] == state["club"]:
			continue
		var squad := Data.make_squad(hash(c["id"]) % 100000 + 11, int(c["rating"]), c["id"])
		for p in squad:
			if rng.randf() < 0.34:
				var q: Dictionary = p.duplicate()
				q["club"] = c["id"]
				q["price"] = snappedf(float(p["value"]) * rng.randf_range(1.05, 1.45), 0.05)
				pool.append(q)
	pool.sort_custom(func(a, b): return float(a["ovr"]) > float(b["ovr"]))
	state["market"] = pool.slice(0, 24)

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(state))
	f.close()

func load_save() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	state = parsed
	return true

func clear() -> void:
	state = {}
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func has_career() -> bool:
	return not state.is_empty()

func my_club() -> Dictionary:
	return Data.club_by_id(str(state.get("club", "ahly")))

func squad() -> Array:
	return state.get("squad", [])

func budget() -> float:
	return float(state.get("budget", 0.0))

func fixtures() -> Array:
	return state.get("fixtures", [])

func round_index() -> int:
	return int(state.get("round", 0))

func season_over() -> bool:
	return round_index() >= fixtures().size()

func next_fixture() -> Array:
	var fx := fixtures()
	var r := round_index()
	if r >= fx.size():
		return []
	for pair in fx[r]:
		if pair[0] == state["club"] or pair[1] == state["club"]:
			return pair
	return []

func team_rating(club_id: String) -> float:
	if club_id == state.get("club", ""):
		var total := 0.0
		var line := lineup()
		for p in line:
			total += float(p["ovr"])
		return total / max(float(line.size()), 1.0)
	return float(Data.club_by_id(club_id)["rating"])

## Formation slots mapped to a lineup: 1 GK, then best players by position, rest filled by rating.
func lineup() -> Array:
	var sq: Array = squad()
	if sq.is_empty():
		return []
	var formation: Dictionary = Data.FORMATIONS.get(str(state.get("formation", "442")), Data.FORMATIONS["442"])
	var slots: Array = formation["slots"]
	var by_pos := {"GK": [], "DF": [], "MF": [], "FW": []}
	for p in sq:
		by_pos[p["pos"]].append(p)
	for k in by_pos.keys():
		var arr: Array = by_pos[k]
		arr.sort_custom(func(a, b): return float(a["ovr"]) > float(b["ovr"]))
	var chosen: Array = []
	var taken := {}
	for s in slots:
		var pos: String = s[0]
		var pick = null
		for p in by_pos[pos]:
			if not taken.has(p["name"]):
				pick = p
				break
		if pick == null:
			for p in sq:
				if not taken.has(p["name"]):
					pick = p
					break
		if pick != null:
			taken[pick["name"]] = true
			chosen.append(pick)
	return chosen

func bench() -> Array:
	var in_xi := {}
	for p in lineup():
		in_xi[p["name"]] = true
	var out: Array = []
	for p in squad():
		if not in_xi.has(p["name"]):
			out.append(p)
	return out

func set_formation(key: String) -> void:
	if Data.FORMATIONS.has(key):
		state["formation"] = key
		save()
		changed.emit()

func set_mentality(key: String) -> void:
	if Data.MENTALITIES.has(key):
		state["mentality"] = key
		save()
		changed.emit()

func swap_player(in_name: String, out_name: String) -> void:
	# Keep the squad array order but move the chosen starter into the slot of the outgoing one
	# is not needed: lineup() picks by rating, so a swap is expressed by swapping ratings order.
	# Simpler and visible: exchange the two players' array positions.
	var sq: Array = state["squad"]
	var i_in := -1
	var i_out := -1
	for i in range(sq.size()):
		if sq[i]["name"] == in_name:
			i_in = i
		if sq[i]["name"] == out_name:
			i_out = i
	if i_in >= 0 and i_out >= 0:
		var tmp = sq[i_in]
		sq[i_in] = sq[i_out]
		sq[i_out] = tmp
		save()
		changed.emit()

func table_rows() -> Array:
	var rows: Array = []
	var tbl: Dictionary = state.get("table", {})
	for id in tbl.keys():
		var row: Dictionary = tbl[id].duplicate()
		row["id"] = id
		row["name"] = Data.club_name(id)
		row["gd"] = int(row["gf"]) - int(row["ga"])
		rows.append(row)
	rows.sort_custom(func(a, b):
		if int(a["pts"]) != int(b["pts"]):
			return int(a["pts"]) > int(b["pts"])
		if int(a["gd"]) != int(b["gd"]):
			return int(a["gd"]) > int(b["gd"])
		return int(a["gf"]) > int(b["gf"])
	)
	return rows

func my_position() -> int:
	var rows := table_rows()
	for i in range(rows.size()):
		if rows[i]["id"] == state.get("club", ""):
			return i + 1
	return rows.size()

func _apply(home: String, away: String, hs: int, as_: int) -> void:
	var tbl: Dictionary = state["table"]
	for pair in [[home, hs, as_], [away, as_, hs]]:
		var id: String = pair[0]
		var gf: int = pair[1]
		var ga: int = pair[2]
		var row: Dictionary = tbl[id]
		row["p"] = int(row["p"]) + 1
		row["gf"] = int(row["gf"]) + gf
		row["ga"] = int(row["ga"]) + ga
		if gf > ga:
			row["w"] = int(row["w"]) + 1
			row["pts"] = int(row["pts"]) + 3
		elif gf == ga:
			row["d"] = int(row["d"]) + 1
			row["pts"] = int(row["pts"]) + 1
		else:
			row["l"] = int(row["l"]) + 1
	state["results"].append({"round": round_index(), "home": home, "away": away, "hs": hs, "as": as_})

## Simulate one league goal count from ratings.
func sim_goals(att: float, dfn: float, rng: RandomNumberGenerator) -> int:
	var exp := clampf(1.35 + (att - dfn) * 0.055, 0.25, 4.2)
	var g := 0
	for i in range(6):
		if rng.randf() < exp / 6.0:
			g += 1
	return g

## Play out the rest of the current round. Pass the user's own result (or null to sim it).
func finish_round(user_hs: int = -1, user_as: int = -1) -> void:
	var fx := fixtures()
	var r := round_index()
	if r >= fx.size():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 9000 + r * 31 + int(state.get("season", 1)) * 7
	for pair in fx[r]:
		var home: String = pair[0]
		var away: String = pair[1]
		if home == state["club"] or away == state["club"]:
			if user_hs >= 0:
				_apply(home, away, user_hs, user_as)
				state["last"] = {"home": home, "away": away, "hs": user_hs, "as": user_as}
				if user_hs > user_as:
					state["wins"] = int(state.get("wins", 0)) + 1
			continue
		var hs := sim_goals(team_rating(home) + 2.0, team_rating(away), rng)
		var as_ := sim_goals(team_rating(away), team_rating(home) + 2.0, rng)
		_apply(home, away, hs, as_)
	state["round"] = r + 1
	# stamina and recovery
	var sq: Array = state["squad"]
	var starters := {}
	for p in lineup():
		starters[p["name"]] = true
	for p in sq:
		var st := float(p.get("stamina", 100.0))
		if starters.has(p["name"]):
			st -= randf_range(12.0, 22.0)
		else:
			st += 8.0
		p["stamina"] = clampf(st, 25.0, 100.0)
	# weekly income
	state["budget"] = float(state.get("budget", 0.0)) + 0.9 + float(my_position()) * -0.02
	save()
	changed.emit()

func buy(index: int) -> bool:
	var market: Array = state.get("market", [])
	if index < 0 or index >= market.size():
		return false
	var p: Dictionary = market[index]
	if float(p["price"]) > budget():
		return false
	state["budget"] = budget() - float(p["price"])
	p.erase("price")
	p.erase("club")
	state["squad"].append(p)
	market.remove_at(index)
	save()
	changed.emit()
	return true

func sell(player_name: String) -> void:
	var sq: Array = state["squad"]
	if sq.size() <= 14:
		return
	for i in range(sq.size()):
		if sq[i]["name"] == player_name:
			var p: Dictionary = sq[i]
			state["budget"] = budget() + float(p["value"]) * 0.85
			sq.remove_at(i)
			save()
			changed.emit()
			return

func player() -> Dictionary:
	return state.get("player", {})

func player_name() -> String:
	return str(player().get("name", ""))

func stats() -> Dictionary:
	return state.get("stats", {"apps": 0, "goals": 0, "assists": 0, "rating_sum": 0.0, "ratings": [], "motm": 0})

func avg_rating() -> float:
	var st := stats()
	if int(st["apps"]) == 0:
		return 0.0
	return float(st["rating_sum"]) / float(st["apps"])

func form_string() -> String:
	var rs: Array = stats().get("ratings", [])
	if rs.is_empty():
		return "-"
	var last: Array = rs.slice(maxi(rs.size() - 3, 0))
	var total := 0.0
	for r in last:
		total += float(r)
	var avg := total / float(last.size())
	if avg >= 7.5:
		return "نار"
	if avg >= 6.8:
		return "كويس"
	if avg >= 6.0:
		return "عادي"
	return "وحش"

func record_player_match(goals: int, assists: int, rating: float) -> void:
	var st := stats()
	st["apps"] = int(st["apps"]) + 1
	st["goals"] = int(st["goals"]) + goals
	st["assists"] = int(st["assists"]) + assists
	st["rating_sum"] = float(st["rating_sum"]) + rating
	var rs: Array = st["ratings"]
	rs.append(snappedf(rating, 0.1))
	if rs.size() > 8:
		rs = rs.slice(rs.size() - 8)
	st["ratings"] = rs
	if rating >= 8.0:
		st["motm"] = int(st["motm"]) + 1
	state["stats"] = st
	var p: Dictionary = player()
	p["trust"] = clampi(int(p.get("trust", 50)) + int(round((rating - 6.5) * 6.0)), 0, 100)
	p["fans"] = clampi(int(p.get("fans", 50)) + int(round((rating - 6.5) * 4.0)), 0, 100)
	p["fitness"] = clampf(float(p.get("fitness", 100.0)) - 14.0 + (6.0 if bool(state["decisions"].get("rest", false)) else 0.0), 20.0, 100.0)
	state["player"] = p
	_update_interest(rating)
	_add_story(goals, rating)
	state["decisions"]["rest"] = false
	save()
	changed.emit()

func _update_interest(rating: float) -> void:
	var list: Array = state.get("interest", [])
	var mine: String = str(state.get("club", ""))
	for c in Data.clubs():
		if c["id"] == mine:
			continue
		var chance := 0.0
		if rating >= 7.2:
			chance = 0.16
		elif rating >= 6.5:
			chance = 0.07
		if float(avg_rating()) >= 7.3:
			chance += 0.1
		if randf() < chance:
			var exists := false
			for l in list:
				if l["club"] == c["id"]:
					exists = true
			if not exists:
				list.append({"club": c["id"], "level": c["rating"]})
	state["interest"] = list

func _add_story(goals: int, rating: float) -> void:
	var story: Array = state.get("story", [])
	var line := ""
	if goals >= 2:
		line = "اتنين في ماتش واحد. الصحافة بدأت تكتب اسمك."
	elif goals == 1 and rating >= 7.5:
		line = "هدف وماتش كبير. المدرب قال إنك جاهز تبدأ أساسي."
	elif rating >= 7.0:
		line = "أداء ثابت. الجمهور بيصفق لما تلمس الكورة."
	elif rating < 5.5:
		line = "ماتش وحش. في همس في المدرجات."
	else:
		line = "ماتش عادي. لسه محتاج لحظة تفرق."
	story.append(line)
	if story.size() > 6:
		story = story.slice(story.size() - 6)
	state["story"] = story

func decide(kind: String, value) -> void:
	var d: Dictionary = state.get("decisions", {})
	var p: Dictionary = player()
	match kind:
		"training":
			d["training"] = value
			var attr := ""
			if value == "shooting":
				attr = "sho"
			elif value == "passing":
				attr = "pas"
			elif value == "fitness":
				attr = "phy"
			elif value == "pace":
				attr = "pac"
			if attr != "":
				p[attr] = clampi(int(p.get(attr, 60)) + 1, 30, 99)
				p["ovr"] = clampi(int(p.get("ovr", 60)) + 1, 30, 95)
		"rest":
			d["rest"] = bool(value)
			if bool(value):
				p["fitness"] = clampf(float(p.get("fitness", 100.0)) + 18.0, 20.0, 100.0)
		"media":
			d["media"] = value
			if value == "bold":
				p["fans"] = clampi(int(p.get("fans", 50)) + 8, 0, 100)
				p["trust"] = clampi(int(p.get("trust", 50)) - 5, 0, 100)
			elif value == "humble":
				p["trust"] = clampi(int(p.get("trust", 50)) + 6, 0, 100)
		"agent":
			d["agent"] = bool(value)
			if bool(value):
				state["budget"] = float(state.get("budget", 0.0)) + 1.5
	state["decisions"] = d
	state["player"] = p
	save()
	changed.emit()

func season_average() -> String:
	var rows := table_rows()
	if rows.is_empty():
		return "-"
	return str(my_position())
