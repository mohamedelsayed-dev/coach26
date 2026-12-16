extends Node

func _ready() -> void:
	var m = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	for i in range(8):
		await get_tree().process_frame
	var cur = m.get("current")
	if cur is Control:
		print("PROBE current=", cur.name, " size=", cur.size, " pos=", cur.position, " children=", cur.get_child_count())
		for c in cur.get_children():
			print("PROBE  ", c.get_class(), " size=", c.size)
	else:
		print("PROBE current is not a Control: ", cur)
	get_tree().quit()
