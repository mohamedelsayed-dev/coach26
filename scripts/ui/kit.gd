class_name Kit
extends RefCounted
## Shared look: colours, fonts, and small builders for the whole UI.

const BG := Color("070d0b")
const BG2 := Color("0d1613")
const PANEL := Color("13221c")
const PANEL2 := Color("1a2c24")
const LINE := Color("254237")
const TEXT := Color("eaf2ed")
const MUTED := Color("8ba79a")
const ACCENT := Color("21c36b")
const ACCENT_DARK := Color("0f7a43")
const GOLD := Color("f2c14e")
const DANGER := Color("e8542a")
const UI_SCALE := 1.0

static func fit(c: Control) -> void:
	# Screens are added under a plain Node, so their parent rect is zero and
	# anchored children collapse. Give the screen the real viewport rect.
	var vp := c.get_viewport().get_visible_rect().size
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2.ZERO
	c.size = vp
	c.get_viewport().size_changed.connect(func() -> void:
		if is_instance_valid(c):
			c.size = c.get_viewport().get_visible_rect().size
	)

static func font() -> Font:
	return load("res://assets/fonts/Cairo.ttf")

static func bold_font() -> Font:
	var fv := FontVariation.new()
	fv.base_font = font()
	fv.variation_opentype = {"wght": 700}
	return fv

static func box(color: Color, radius: int = 14, border: Color = Color(0, 0, 0, 0), border_w: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	return s

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 30
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	t.set_stylebox("panel", "Panel", box(PANEL))
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "Button", TEXT)
	t.set_stylebox("normal", "Button", box(PANEL2, 12, LINE, 1))
	t.set_stylebox("hover", "Button", box(Color("22392f"), 12, ACCENT_DARK, 1))
	t.set_stylebox("pressed", "Button", box(ACCENT_DARK, 12, ACCENT, 1))
	t.set_stylebox("disabled", "Button", box(Color("16241f"), 12))
	t.set_color("font_pressed_color", "Button", Color("ffffff"))
	t.set_font("font", "Button", font())
	t.set_stylebox("background", "ProgressBar", box(Color("0a1310"), 8))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, 8))
	return t

static func label(text: String, size: int = 17, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * UI_SCALE))
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", bold_font())
	l.add_theme_constant_override("line_spacing", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func button(text: String, size: int = 18, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_font_size_override("font_size", int(size * UI_SCALE))
	b.add_theme_font_override("font", bold_font())
	if accent:
		b.add_theme_stylebox_override("normal", box(ACCENT_DARK, 12, ACCENT, 1))
		b.add_theme_stylebox_override("hover", box(ACCENT, 12, ACCENT, 1))
		b.add_theme_color_override("font_color", Color("ffffff"))
	return b

static func panel(color: Color = PANEL, radius: int = 16, border: Color = LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius, border, 1))
	return p

static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func spacer(h: float = 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	if h == 0:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c

static func divider() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size = Vector2(0, 1)
	return r

static func chip(text: String, color: Color = ACCENT) -> PanelContainer:
	var p := panel(Color(color.r * 0.25, color.g * 0.25, color.b * 0.25, 1.0), 999, color)
	var l := label(text, 14, color, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.custom_minimum_size = Vector2(64, 30)
	return p

static func pos_color(pos: String) -> Color:
	match pos:
		"GK":
			return GOLD
		"DF":
			return Color("5aa9e6")
		"MF":
			return ACCENT
		_:
			return DANGER
