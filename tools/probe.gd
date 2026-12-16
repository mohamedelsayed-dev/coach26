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
	var m = h.get_children()[1]
	for c in m.get_children():
		print("PROBE   in-margin ", c.get_class(), " size=", c.size, " pos=", c.position)
	get_tree().quit()
