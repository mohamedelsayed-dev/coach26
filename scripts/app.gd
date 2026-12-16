extends Node
## App root: owns the current screen and the flow between them.

var current: Node = null
var _bg: ColorRect

func _ready() -> void:
	TranslationServer.set_locale("ar")
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_bg = ColorRect.new()
	_bg.color = Kit.BG
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_bg)
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		if q is String and str(q).contains("dev=match"):
			Career.new_career("ahly")
			_start_match("play")
			return
	_show_menu()

func _clear() -> void:
	if current != null and is_instance_valid(current):
		current.queue_free()
	current = null

func _show_menu() -> void:
	_clear()
	if _bg != null:
		_bg.visible = true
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
	if _bg != null:
		_bg.visible = true
	var h: Control = load("res://scripts/screens/hub.gd").new()
	h.theme = Kit.make_theme()
	add_child(h)
	current = h
	h.play_match.connect(_show_prematch)
	h.back_to_menu.connect(_show_menu)

func _show_prematch() -> void:
	_clear()
	var p: Control = load("res://scripts/screens/prematch.gd").new()
	p.theme = Kit.make_theme()
	add_child(p)
	current = p
	p.back.connect(_show_hub)
	p.kickoff.connect(_start_match)

func _start_match(mode: String) -> void:
	var fx := Career.next_fixture()
	if fx.is_empty():
		_show_hub()
		return
	_clear()
	if _bg != null:
		_bg.visible = false
	var m: Node3D = load("res://scripts/match/match.gd").new()
	m.home_id = fx[0]
	m.away_id = fx[1]
	m.mode = mode
	add_child(m)
	current = m
	m.match_done.connect(_on_match_done)

func _on_match_done(hs: int, as_: int) -> void:
	Career.finish_round(hs, as_)
	await get_tree().create_timer(0.3).timeout
	_show_postmatch()

func _show_postmatch() -> void:
	_clear()
	if _bg != null:
		_bg.visible = true
	var s: Control = load("res://scripts/screens/postmatch.gd").new()
	s.theme = Kit.make_theme()
	add_child(s)
	current = s
	s.cont.connect(_show_hub)
