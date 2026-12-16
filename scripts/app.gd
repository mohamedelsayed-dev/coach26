extends Node
## App root: owns the current screen and the flow between them.

var current: Node = null

func _ready() -> void:
	TranslationServer.set_locale("ar")
	var bg := ColorRect.new()
	bg.color = Kit.BG
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	_show_menu()

func _clear() -> void:
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = null

func _show_menu() -> void:
	_clear()
	var m: Control = load("res://scripts/screens/menu.gd").new()
	m.theme = Kit.make_theme()
	add_child(m)
	current = m
	m.start_new.connect(_show_club_select)
	m.continue_career.connect(func():
		if Career.load_save():
			_show_hub()
		else:
			_show_club_select()
	)

func _show_club_select() -> void:
	_clear()
	var s: Control = load("res://scripts/screens/club_select.gd").new()
	s.theme = Kit.make_theme()
	add_child(s)
	current = s
	s.picked.connect(func(id: String):
		Career.new_career(id)
		_show_hub()
	)
	s.back.connect(_show_menu)

func _show_hub() -> void:
	_clear()
	var h: Control = load("res://scripts/screens/hub.gd").new()
	h.theme = Kit.make_theme()
	add_child(h)
	current = h
	h.play_match.connect(_start_match)
	h.back_to_menu.connect(_show_menu)

func _start_match() -> void:
	var fx := Career.next_fixture()
	if fx.is_empty():
		return
	_clear()
	var m: Node3D = load("res://scripts/match/match.gd").new()
	m.home_id = fx[0]
	m.away_id = fx[1]
	add_child(m)
	current = m
	m.match_done.connect(_on_match_done)

func _on_match_done(hs: int, as_: int) -> void:
	Career.finish_round(hs, as_)
	await get_tree().create_timer(0.2).timeout
	_show_hub()
