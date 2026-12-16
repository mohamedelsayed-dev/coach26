extends Control
## Title screen.

signal start_new
signal continue_career

func _ready() -> void:
	Kit.fit(self)
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)
	var v := Kit.vbox(14)
	margin.add_child(v)

	v.add_child(Kit.spacer(30))
	var title := Kit.label("COACH 26", 52, Kit.TEXT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var sub := Kit.label("مدرب كورة ٣D — مسيرتك من الصفر", 20, Kit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.add_child(Kit.spacer(40))

	var card := Kit.panel(Kit.PANEL2, 20, Kit.LINE)
	var cv := Kit.vbox(10)
	card.add_child(cv)
	cv.add_child(Kit.label("الدوري المصري الممتاز", 22, Kit.ACCENT, true))
	cv.add_child(Kit.label("١٠ أندية، ١٨ جولة، سوق انتقالات، وماتشات ٣D بتلعبها أو تتفرج عليها وتدخل في أي لحظة.", 16, Kit.MUTED))
	v.add_child(card)

	v.add_child(Kit.spacer(24))
	if Career.has_save():
		var b := Kit.button("استكمال المسيرة", 22, true)
		b.pressed.connect(func(): continue_career.emit())
		v.add_child(b)
	var b2 := Kit.button("مسيرة جديدة", 20)
	b2.pressed.connect(func(): start_new.emit())
	v.add_child(b2)
	v.add_child(Kit.spacer(0))
	var foot := Kit.label("Godot 4.8 · كل حاجة في اللعبة مولّدة بالكود · مجاني بالكامل", 13, Color("4d6a5e"))
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(foot)
