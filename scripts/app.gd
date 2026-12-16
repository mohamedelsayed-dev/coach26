extends Node

func _ready() -> void:
	var lbl := Label.new()
	lbl.text = "Coach 26 pipeline OK"
	lbl.add_theme_font_size_override("font_size", 48)
	add_child(lbl)
	print("PIPELINE_OK")
