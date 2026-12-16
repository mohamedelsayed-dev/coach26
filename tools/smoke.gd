extends Node

var m: Node3D
var f := 0

func _ready() -> void:
	Career.new_career("ahly")
	print("SMOKE career squad=", Career.squad().size(), " lineup=", Career.lineup().size(), " fixtures=", Career.fixtures().size(), " budget=", Career.budget())
	var hub: Control = load("res://scripts/screens/hub.gd").new()
	hub.theme = Kit.make_theme()
	add_child(hub)
	await get_tree().process_frame
	print("SMOKE hub children=", hub.get_child_count())
	hub.queue_free()
	await get_tree().process_frame
	m = load("res://scripts/match/match.gd").new()
	m.home_id = "ahly"
	m.away_id = "zamalek"
	add_child(m)
	print("SMOKE match actors=", m.actors.size(), " ball=", m.ball_pos)
	m.mode = "watch"
	m.match_seconds = 18.0

func _process(_d: float) -> void:
	f += 1
	if f % 500 == 0:
		var nm := "-"
		if m.carrier != null:
			nm = str(m.carrier.data.get("name", ""))
		print("SMOKE f=", f, " min=", snappedf(m.game_min, 0.1), " state=", m.state, " score=", m.score, " carrier=", nm, " ball=", m.ball_pos.snapped(Vector3(0.1, 0.1, 0.1)))
	if f >= 6000:
		print("SMOKE DBG ", m.dbg)
		print("SMOKE END score=", m.score, " min=", snappedf(m.game_min, 0.1), " state=", m.state)
		Career.finish_round(m.score[0], m.score[1])
		print("SMOKE table rows=", Career.table_rows().size(), " pos=", Career.my_position(), " round=", Career.round_index())
		get_tree().quit()
