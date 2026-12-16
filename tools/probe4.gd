extends Node

func _ready() -> void:
	Career.new_career("ahly", "يوسف شريف", "FW")
	var host := Control.new()
	add_child(host)
	host.size = Vector2(844, 390)
	var h: Control = load("res://scripts/screens/hub.gd").new()
	host.add_child(h)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in range(5):
		await get_tree().process_frame
	print("PROBE host=", host.size, " hub=", h.size)
	var root = h.get_child(1).get_child(0).get_child(0)
	print("PROBE root=", root.size, " min=", root.get_combined_minimum_size())
	for c in root.get_children():
		print("PROBE item ", c.get_class(), " size=", c.size, " min=", c.get_combined_minimum_size())
		for cc in c.get_children():
			if cc is Control:
				print("PROBE   sub ", cc.get_class(), " size=", cc.size, " min=", cc.get_combined_minimum_size())
				for c3 in cc.get_children():
					if c3 is Control:
						var txt := ""
						if c3 is Label:
							txt = " text='" + c3.text + "' wrap=" + str(c3.autowrap_mode) + " fontsize=" + str(c3.get_theme_font_size("font_size"))
						print("PROBE     leaf ", c3.get_class(), " size=", c3.size, " min=", c3.get_combined_minimum_size(), txt)
	get_tree().quit()
