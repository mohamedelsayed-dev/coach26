extends Node
## Static game data: clubs, name pools, squad generation, fixtures.

const FIRST_NAMES := [
	"محمد", "أحمد", "مصطفى", "عمر", "كريم", "يوسف", "حسام", "طارق", "إبراهيم", "سيف",
	"زياد", "أدهم", "مروان", "نادر", "شادي", "بلال", "أنس", "خالد", "رامي", "عمرو",
	"فتحي", "عبدالله", "محمود", "وليد", "ياسر", "حاتم", "إسلام", "تامر", "أيمن", "جلال"
]
const LAST_NAMES := [
	"عبد الرحمن", "السيد", "فتحي", "الشناوي", "حسن", "إبراهيم", "سعيد", "منصور", "الدسوقي", "الشامي",
	"جابر", "عطية", "الزيات", "سليمان", "رفعت", "قنديل", "بدوي", "النجار", "شعبان", "حجازي",
	"الغندور", "مرسي", "عوض", "الصياد", "خليل", "بدر", "العشري", "سمير", "رمضان", "الفيومي"
]

## Identity mode: "real" uses the real club names and the real squads table below.
## "original" swaps in invented club names and generated squads, with no other code change.
const IDENTITY_MODE := "real"

const ORIGINAL_CLUBS := [
	{"id": "ahly", "name": "نادي النيل", "short": "NIL", "c1": "c8102e", "c2": "ffffff", "rating": 84, "budget": 46.0, "city": "القاهرة", "target": 1},
	{"id": "zamalek", "name": "اتحاد الجيزة", "short": "GIZ", "c1": "f4f6f8", "c2": "c8102e", "rating": 83, "budget": 40.0, "city": "الجيزة", "target": 1},
	{"id": "pyramids", "name": "أهرامات", "short": "AHR", "c1": "1a3fa8", "c2": "f2c14e", "rating": 80, "budget": 34.0, "city": "القاهرة", "target": 2},
	{"id": "masry", "name": "بورسعيد", "short": "PSD", "c1": "0f7a3d", "c2": "ffffff", "rating": 76, "budget": 20.0, "city": "بورسعيد", "target": 4},
	{"id": "ismaily", "name": "القناة", "short": "QNA", "c1": "f5c400", "c2": "111111", "rating": 74, "budget": 16.0, "city": "الإسماعيلية", "target": 5},
	{"id": "ittihad", "name": "الساحل", "short": "SAH", "c1": "0b7d3b", "c2": "ffffff", "rating": 73, "budget": 14.0, "city": "الإسكندرية", "target": 6},
	{"id": "ceramica", "name": "كليوباترا", "short": "KLP", "c1": "2fa8e0", "c2": "0a2b46", "rating": 72, "budget": 15.0, "city": "القاهرة", "target": 6},
	{"id": "smouha", "name": "سموحة", "short": "SMO", "c1": "1b6fd6", "c2": "ffffff", "rating": 71, "budget": 12.0, "city": "الإسكندرية", "target": 7},
	{"id": "enppi", "name": "المحروسة", "short": "MHR", "c1": "123a7a", "c2": "f2f2f2", "rating": 70, "budget": 10.0, "city": "القاهرة", "target": 8},
	{"id": "gouna", "name": "البحر الأحمر", "short": "BAH", "c1": "e8542a", "c2": "111111", "rating": 69, "budget": 8.0, "city": "الغردقة", "target": 9}
]

const CLUBS := [
	{"id": "ahly", "name": "الأهلي", "short": "AHL", "c1": "c8102e", "c2": "ffffff", "rating": 84, "budget": 46.0, "city": "القاهرة", "target": 1},
	{"id": "zamalek", "name": "الزمالك", "short": "ZAM", "c1": "f4f6f8", "c2": "c8102e", "rating": 83, "budget": 40.0, "city": "الجيزة", "target": 1},
	{"id": "pyramids", "name": "بيراميدز", "short": "PYR", "c1": "1a3fa8", "c2": "f2c14e", "rating": 80, "budget": 34.0, "city": "القاهرة", "target": 2},
	{"id": "masry", "name": "المصري", "short": "MAS", "c1": "0f7a3d", "c2": "ffffff", "rating": 76, "budget": 20.0, "city": "بورسعيد", "target": 4},
	{"id": "ismaily", "name": "الإسماعيلي", "short": "ISM", "c1": "f5c400", "c2": "111111", "rating": 74, "budget": 16.0, "city": "الإسماعيلية", "target": 5},
	{"id": "ittihad", "name": "الاتحاد السكندري", "short": "ITT", "c1": "0b7d3b", "c2": "ffffff", "rating": 73, "budget": 14.0, "city": "الإسكندرية", "target": 6},
	{"id": "ceramica", "name": "سيراميكا كليوباترا", "short": "CER", "c1": "2fa8e0", "c2": "0a2b46", "rating": 72, "budget": 15.0, "city": "القاهرة", "target": 6},
	{"id": "smouha", "name": "سموحة", "short": "SMO", "c1": "1b6fd6", "c2": "ffffff", "rating": 71, "budget": 12.0, "city": "الإسكندرية", "target": 7},
	{"id": "enppi", "name": "إنبي", "short": "ENP", "c1": "123a7a", "c2": "f2f2f2", "rating": 70, "budget": 10.0, "city": "القاهرة", "target": 8},
	{"id": "gouna", "name": "الجونة", "short": "GOU", "c1": "e8542a", "c2": "111111", "rating": 69, "budget": 8.0, "city": "الغردقة", "target": 9}
]


## Real squads. Source: Al Ahly first-team list from https://www.alahlyegypt.com/en/football/first-team
## and Zamalek squad with shirt numbers and ages from https://www.fotmob.com/teams/80591/squad/zamalek-sc,
## both read on 16 Dec 2026. Ahly's page does not publish shirt numbers, so those are assigned here.
const REAL_SQUADS := {
	"ahly": [
		["محمد الشناوي", "GK", 1, 37], ["مصطفى شوبير", "GK", 31, 26], ["حمزة علاء", "GK", 24, 23],
		["ياسر إبراهيم", "DF", 6, 33], ["محمد هاني", "DF", 30, 30], ["أشرف داري", "DF", 15, 27],
		["يوسف بلمري", "DF", 22, 26], ["كريم فؤاد", "DF", 28, 28], ["ياسين مريع", "DF", 35, 22],
		["أحمد نبيل كوكا", "MF", 18, 25], ["إمام عاشور", "MF", 8, 28], ["مروان عطية", "MF", 11, 27],
		["أكرم توفيق", "MF", 25, 28], ["عمرو الجزار", "MF", 26, 24], ["محمد مجدي أفشة", "MF", 10, 30],
		["علي محمود", "MF", 29, 22], ["محمد عبدالله", "MF", 21, 24],
		["حسين الشحات", "FW", 7, 34], ["طاهر محمد طاهر", "FW", 23, 29], ["أحمد سيد زيزو", "FW", 9, 30],
		["أشرف بن شرقي", "FW", 20, 31], ["منصف بكرار", "FW", 17, 26], ["سفيان بنجديجة", "FW", 19, 24],
		["رضا سليم", "FW", 14, 26]
	],
	"zamalek": [
		["محمد صبحي", "GK", 16, 27], ["المهدي سليمان", "GK", 37, 39], ["محمود الشناوي", "GK", 46, 22],
		["محمد عواد", "GK", 99, 34],
		["عمر جابر", "DF", 4, 34], ["محمد إبراهيم", "DF", 52, 21], ["أحمد حسام", "DF", 2, 25],
		["مصطفى الزناري", "DF", 20, 27], ["محمد إسماعيل", "DF", 24, 27], ["محمود حمدي الونش", "DF", 28, 31],
		["السيد أسامة", "DF", 43, 20], ["محمود بنتايج", "DF", 3, 27], ["أحمد عيشو", "DF", 11, 23],
		["أحمد فتوح", "DF", 13, 28], ["أحمد خضري", "DF", 97, 21],
		["محمود جهاد", "MF", 6, 25], ["أحمد ربيع", "MF", 12, 25], ["محمد شحاتة", "MF", 17, 25],
		["آدم كايد", "MF", 18, 24], ["محمد السيد", "MF", 39, 20], ["عبدالله السعيد", "MF", 19, 41],
		["محمد حماد", "MF", 55, 18],
		["أوداي دباغ", "FW", 98, 28], ["أحمد شريف", "FW", 31, 23], ["شيكو بانزا", "FW", 81, 27],
		["حسام أشرف", "FW", 7, 25], ["ناصر منسي", "FW", 9, 29], ["أحمد جعفلي", "FW", 21, 23]
	]
}

## Editorial signature traits for names a fan would recognise at a glance.
## Not photographs, not measurements: silhouette only (height, build, hair, facial hair, sleeves).
const SIGNATURE := {
	"محمد الشناوي": {"height": 1.05, "build": 1.06, "hair_style": 0, "facial_hair": 1, "sleeve": 1},
	"محمد مجدي أفشة": {"height": 0.95, "build": 0.93, "hair_style": 1, "facial_hair": 0},
	"أحمد سيد زيزو": {"height": 0.97, "build": 0.92, "hair_style": 0, "facial_hair": 1},
	"حسين الشحات": {"height": 0.98, "build": 0.96, "hair_style": 2, "facial_hair": 2},
	"أشرف بن شرقي": {"height": 1.0, "build": 1.02, "hair_style": 3, "facial_hair": 1},
	"إمام عاشور": {"height": 1.0, "build": 0.94, "hair_style": 2, "facial_hair": 0},
	"عبدالله السعيد": {"height": 0.97, "build": 0.97, "hair_style": 0, "facial_hair": 2},
	"محمود حمدي الونش": {"height": 1.04, "build": 1.08, "hair_style": 0, "facial_hair": 2},
	"أوداي دباغ": {"height": 1.06, "build": 1.05, "hair_style": 1, "facial_hair": 3},
	"عمر جابر": {"height": 0.99, "build": 1.0, "hair_style": 0, "facial_hair": 2}
}

const FORMATIONS := {
	"S3": {"name": "3v3", "slots": [
		["GK", 0.04, 0.00], ["DF", 0.34, 0.00], ["FW", 0.68, 0.00]
	]},
	"S4": {"name": "4v4", "slots": [
		["GK", 0.04, 0.00], ["DF", 0.26, -0.22], ["DF", 0.26, 0.22], ["FW", 0.66, 0.00]
	]},
	"S5": {"name": "5v5", "slots": [
		["GK", 0.04, 0.00], ["DF", 0.24, -0.30], ["DF", 0.24, 0.30], ["MF", 0.48, 0.00], ["FW", 0.70, 0.00]
	]},
	"442": {"name": "4-4-2", "slots": [
		["GK", 0.04, 0.00], ["DF", 0.20, -0.55], ["DF", 0.17, -0.18], ["DF", 0.17, 0.18], ["DF", 0.20, 0.55],
		["MF", 0.44, -0.58], ["MF", 0.40, -0.20], ["MF", 0.40, 0.20], ["MF", 0.44, 0.58],
		["FW", 0.68, -0.18], ["FW", 0.68, 0.18]
	]},
	"433": {"name": "4-3-3", "slots": [
		["GK", 0.04, 0.00], ["DF", 0.20, -0.55], ["DF", 0.17, -0.18], ["DF", 0.17, 0.18], ["DF", 0.20, 0.55],
		["MF", 0.38, -0.30], ["MF", 0.34, 0.00], ["MF", 0.38, 0.30],
		["FW", 0.66, -0.60], ["FW", 0.70, 0.00], ["FW", 0.66, 0.60]
	]},
	"352": {"name": "3-5-2", "slots": [
		["GK", 0.04, 0.00], ["DF", 0.18, -0.34], ["DF", 0.15, 0.00], ["DF", 0.18, 0.34],
		["MF", 0.42, -0.66], ["MF", 0.38, -0.26], ["MF", 0.34, 0.00], ["MF", 0.38, 0.26], ["MF", 0.42, 0.66],
		["FW", 0.68, -0.18], ["FW", 0.68, 0.18]
	]}
}

const MENTALITIES := {
	"attack": {"name": "هجومي", "shift": 0.16, "press": 1.25, "width": 1.12},
	"balanced": {"name": "متوازن", "shift": 0.0, "press": 1.0, "width": 1.0},
	"defend": {"name": "دفاعي", "shift": -0.16, "press": 0.8, "width": 0.9}
}

func clubs() -> Array:
	return ORIGINAL_CLUBS if IDENTITY_MODE == "original" else CLUBS

func club_by_id(id: String) -> Dictionary:
	var list := clubs()
	for c in list:
		if c["id"] == id:
			return c
	return list[0]

func club_name(id: String) -> String:
	return club_by_id(id)["name"]

func club_color(id: String, second: bool = false) -> Color:
	var c: Dictionary = club_by_id(id)
	return Color(("#" + (c["c2"] if second else c["c1"])))

func make_squad(seed_value: int, rating: int, club_id: String = "") -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var squad: Array = []
	var real: Array = REAL_SQUADS.get(club_id, []) if IDENTITY_MODE == "real" else []
	var plan := [["GK", 2], ["DF", 6], ["MF", 6], ["FW", 4]]
	var used_names := {}
	for group in plan:
		var pos: String = group[0]
		var count: int = group[1]
		for i in range(count):
			var nm := ""
			while true:
				nm = FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)] + " " + LAST_NAMES[rng.randi_range(0, LAST_NAMES.size() - 1)]
				if not used_names.has(nm):
					used_names[nm] = true
					break
			var base := rating + rng.randi_range(-7, 6)
			if pos == "GK":
				base = rating + rng.randi_range(-6, 4)
			elif i >= count - 1:
				base = rating + rng.randi_range(-12, -4)
			var ovr := clampi(base, 48, 92)
			var age := rng.randi_range(18, 34)
			var p := {
				"name": nm,
				"pos": pos,
				"age": age,
				"ovr": ovr,
				"pac": clampi(ovr + rng.randi_range(-9, 9) + (4 if pos == "FW" else 0) - (6 if pos == "GK" else 0), 40, 96),
				"sho": clampi(ovr + rng.randi_range(-10, 8) + (6 if pos == "FW" else -4 if pos == "GK" else 0), 35, 96),
				"pas": clampi(ovr + rng.randi_range(-8, 8) + (4 if pos == "MF" else 0), 40, 96),
				"def": clampi(ovr + rng.randi_range(-9, 9) + (8 if pos == "DF" else 10 if pos == "GK" else -6), 30, 96),
				"phy": clampi(ovr + rng.randi_range(-8, 8) + (4 if pos == "DF" else 0), 40, 96),
				"stamina": 100.0,
				"value": 0.0,
				"wage": 0.0
			}
			p["num"] = squad.size() + 1
			if squad.size() < real.size():
				var r: Array = real[squad.size()]
				p["name"] = r[0]
				p["pos"] = r[1]
				p["num"] = int(r[2])
				p["age"] = int(r[3])
				p["ovr"] = clampi(ovr + (2 if squad.size() < 11 else 0), 50, 92)
			p["value"] = _value_of(ovr, age)
			p["wage"] = snappedf(0.4 + pow(max(ovr - 55, 1), 1.7) * 0.012, 0.1)
			squad.append(p)
	return squad

func make_player(pname: String, pos: String, rating: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(pname + pos))
	var nm := pname.strip_edges()
	if nm == "":
		nm = FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)] + " " + LAST_NAMES[rng.randi_range(0, LAST_NAMES.size() - 1)]
	var ovr := clampi(rating - 6, 52, 78)
	var p := {
		"name": nm, "pos": pos, "age": 18, "ovr": ovr,
		"pac": clampi(ovr + rng.randi_range(-4, 6), 40, 92),
		"sho": clampi(ovr + rng.randi_range(-6, 6), 40, 92),
		"pas": clampi(ovr + rng.randi_range(-6, 6), 40, 92),
		"def": clampi(ovr + rng.randi_range(-8, 4), 35, 92),
		"phy": clampi(ovr + rng.randi_range(-6, 6), 40, 92),
		"stamina": 100.0, "num": 10, "trust": 50, "fans": 50, "fitness": 100.0,
		"value": _value_of(ovr, 18), "wage": 0.3
	}
	return p

func _value_of(ovr: int, age: int) -> float:
	var peak := 26
	var factor := 1.0 - clampf(abs(float(age - peak)) / 22.0, 0.0, 0.62)
	var v: float = pow(max(ovr - 50, 1), 2.05) * 0.0125 * factor
	return snappedf(max(v, 0.15), 0.05)

## Circle-method double round robin. Returns Array of rounds, each an Array of [home_id, away_id].
func build_fixtures(ids: Array) -> Array:
	var teams := ids.duplicate()
	if teams.size() % 2 == 1:
		teams.append("BYE")
	var n := teams.size()
	var rounds: Array = []
	for r in range(n - 1):
		var pairs: Array = []
		for i in range(n / 2):
			var home: String = teams[i]
			var away: String = teams[n - 1 - i]
			if home != "BYE" and away != "BYE":
				if (r + i) % 2 == 0:
					pairs.append([home, away])
				else:
					pairs.append([away, home])
		rounds.append(pairs)
		var last: String = teams[n - 1]
		teams.remove_at(n - 1)
		teams.insert(1, last)
	var second: Array = []
	for pairs in rounds:
		var flipped: Array = []
		for p in pairs:
			flipped.append([p[1], p[0]])
		second.append(flipped)
	return rounds + second
