extends Node

func _ready() -> void:
	Career.new_career("ahly", "يوسف شريف", "FW")
	var h: Control = load("res://scripts/screens/hub.gd").new()
	add_child(h)
	await get_tree().process_frame
	await get_tree().process_frame
	print("PROBE viewport=", get_viewport().get_visible_rect().size, " hub=", h.size, " pos=", h.position)
	for c in h.get_children():
		print("PROBE child ", c.get_class(), " size=", c.size, " pos=", c.position)
	await get_tree().process_frame
	var m: Node3D = load("res://scripts/match/match.gd").new()
	m.home_id = "ahly"; m.away_id = "zamalek"; m.mode = "play"
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	print("PROBE match ok children=", m.get_child_count())
	get_tree().quit()
