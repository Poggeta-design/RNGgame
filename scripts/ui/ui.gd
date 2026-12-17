class_name UI
extends RefCounted
## Shared look: palette, fonts, styleboxes and small widget helpers.

## Deep-space palette. MAGENTA is the primary accent (starlight blue; name kept for the views).
const BG := Color("050914")
const PANEL := Color(0.06, 0.09, 0.18, 0.35)
const PANEL_HI := Color(0.1, 0.14, 0.28, 0.5)
const LINE := Color(0.55, 0.7, 1.0, 0.12)
const TEXT := Color("e6ecff")
const DIM := Color("8794b8")
const FAINT := Color("434d6b")
const MAGENTA := Color("7fb8ff")
const CYAN := Color("6fe3ff")
const GOLD := Color("ffc65c")
const GREEN := Color("7ef0b0")
const RED := Color("ff6f88")
const PURPLE := Color("a98bff")
const ORANGE := Color("ff9e5e")

const CUR_COLORS := {"coins": GOLD, "shards": CYAN, "fortune": PURPLE, "fate": Color("7ef0d8"), "destiny": ORANGE}
const CUR_NAMES := {"coins": "Coins", "shards": "Shards", "fortune": "Fortune", "fate": "Fate", "destiny": "Destiny"}
const CUR_GLYPH := {"coins": "●", "shards": "◆", "fortune": "✦", "fate": "☾", "destiny": "✺"}

static var _fonts := {}
static var theme: Theme


static func font(kind: String = "body", weight: int = 500) -> Font:
	var key := "%s_%d" % [kind, weight]
	if _fonts.has(key):
		return _fonts[key]
	var base: FontFile
	if kind == "title":
		base = load("res://assets/fonts/oxanium.woff2")
		weight = mini(weight, 800)
	else:
		base = load("res://assets/fonts/exo2.woff2")
	var dejavu: FontFile = load("res://assets/fonts/DejaVuSans.ttf")
	base.fallbacks = [dejavu]
	var v := FontVariation.new()
	v.base_font = base
	var ts := TextServerManager.get_primary_interface()
	v.variation_opentype = {ts.name_to_tag("wght"): weight}
	_fonts[key] = v
	return v


static func box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 10, bw: int = 1,
		glow: float = 0.0, pad: float = 10.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	return s


static func build_theme() -> Theme:
	if theme:
		return theme
	var t := Theme.new()
	t.default_font = font("body", 500)
	t.default_font_size = 17
	t.set_color("font_color", "Label", TEXT)
	# buttons
	var bn := box(Color(0.1, 0.15, 0.3, 0.45), Color(MAGENTA, 0.18), 6, 1, 0.0, 8.0)
	bn.content_margin_left = 14
	bn.content_margin_right = 14
	var bh := box(Color(0.14, 0.2, 0.4, 0.6), Color(MAGENTA, 0.45), 6, 1, 0.0, 8.0)
	bh.content_margin_left = 14
	bh.content_margin_right = 14
	var bp := box(Color(MAGENTA, 0.3), Color(MAGENTA, 0.8), 6, 1, 0.0, 8.0)
	bp.content_margin_left = 14
	bp.content_margin_right = 14
	var bd := box(Color(1, 1, 1, 0.02), Color.TRANSPARENT, 6, 0, 0.0, 8.0)
	bd.content_margin_left = 14
	bd.content_margin_right = 14
	t.set_stylebox("normal", "Button", bn)
	t.set_stylebox("hover", "Button", bh)
	t.set_stylebox("pressed", "Button", bp)
	t.set_stylebox("hover_pressed", "Button", bp)
	t.set_stylebox("disabled", "Button", bd)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", FAINT)
	t.set_font("font", "Button", font("title", 600))
	t.set_font_size("font_size", "Button", 16)
	# panels
	t.set_stylebox("panel", "PanelContainer", box(PANEL, Color.TRANSPARENT, 8, 0, 0.0, 14.0))
	t.set_stylebox("panel", "Panel", box(PANEL, Color.TRANSPARENT, 8, 0))
	# tooltips
	t.set_stylebox("panel", "TooltipPanel", box(Color("0b1226"), Color(MAGENTA, 0.35), 6, 1, 0.0, 10.0))
	t.set_color("font_color", "TooltipLabel", TEXT)
	# scrollbars
	var sb := box(Color(1, 1, 1, 0.04), Color.TRANSPARENT, 4, 0, 0.0, 0.0)
	var grab := box(Color(1, 1, 1, 0.15), Color.TRANSPARENT, 4, 0, 0.0, 0.0)
	var grab_h := box(Color(1, 1, 1, 0.3), Color.TRANSPARENT, 4, 0, 0.0, 0.0)
	for k in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", k, sb)
		t.set_stylebox("grabber", k, grab)
		t.set_stylebox("grabber_highlight", k, grab_h)
		t.set_stylebox("grabber_pressed", k, grab_h)
	# progress bars
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.06), Color.TRANSPARENT, 3, 0, 0.0, 0.0))
	t.set_stylebox("fill", "ProgressBar", box(MAGENTA, Color.TRANSPARENT, 3, 0, 0.0, 0.0))
	t.set_color("font_color", "ProgressBar", TEXT)
	# sliders
	t.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.1), Color.TRANSPARENT, 3, 0, 0.0, 2.0))
	t.set_stylebox("grabber_area", "HSlider", box(MAGENTA, Color.TRANSPARENT, 3, 0, 0.0, 2.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(MAGENTA.lightened(0.2), Color.TRANSPARENT, 3, 0, 0.0, 2.0))
	# check buttons
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", Color.WHITE)
	t.set_stylebox("normal", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("pressed", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("hover_pressed", "CheckButton", StyleBoxEmpty.new())
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	# line edit
	t.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.25), LINE, 6, 1, 0.0, 8.0))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0.3), Color(MAGENTA, 0.6), 6, 1, 0.0, 8.0))
	t.set_stylebox("normal", "TextEdit", box(Color(0, 0, 0, 0.25), LINE, 6, 1, 0.0, 8.0))
	t.set_stylebox("focus", "TextEdit", box(Color(0, 0, 0, 0.3), Color(MAGENTA, 0.6), 6, 1, 0.0, 8.0))
	theme = t
	return t


static func label(text: String, size: int = 17, color: Color = TEXT, kind: String = "body",
		weight: int = 500, glow: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind, weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if glow:
		set_glow(l, color)
	return l


static func set_glow(l: Label, color: Color, strength: float = 0.4) -> void:
	var fs := l.get_theme_font_size("font_size")
	var outline := clampi(int(fs * 0.18), 2, 10)
	strength *= 0.5
	if fs < 26:
		strength *= 0.4
	l.add_theme_color_override("font_shadow_color", Color(color.r, color.g, color.b, strength))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", outline)


static func title(text: String, size: int = 22, color: Color = MAGENTA) -> Label:
	# section heading: spaced-out caps in a light tint of the section colour
	var l := label(text.to_upper(), int(size * 0.82), TEXT.lerp(color, 0.55), "title", 700)
	return l


static func panel(border: Color = MAGENTA, alpha: float = 0.28, pad: float = 14.0) -> PanelContainer:
	var p := PanelContainer.new()
	# borderless section: content is grouped by spacing, not frames
	p.add_theme_stylebox_override("panel", box(Color(1, 1, 1, 0.0), Color.TRANSPARENT, 8, 0, 0.0, pad))
	return p


static func button(text: String, color: Color = MAGENTA, size: int = 17) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	if color != MAGENTA:
		tint_button(b, color)
	return b


static func tint_button(b: Button, color: Color) -> void:
	var n := box(Color(color, 0.12), Color(color, 0.3), 6, 1, 0.0, 8.0)
	var h := box(Color(color, 0.2), Color(color, 0.6), 6, 1, 0.0, 8.0)
	var p := box(Color(color, 0.32), color, 6, 1, 0.0, 8.0)
	for s in [n, h, p]:
		s.content_margin_left = 14
		s.content_margin_right = 14
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func bar(color: Color, height: float = 10.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, height)
	p.add_theme_stylebox_override("fill", box(color, Color.TRANSPARENT, 3, 0, 0.0, 0.0))
	return p


static func pct(x: float) -> String:
	if x >= 0.1:
		return "%.1f%%" % (x * 100.0)
	if x >= 0.001:
		return "%.2f%%" % (x * 100.0)
	if x <= 0.0:
		return "0%"
	return "1 in %s" % N.fmt(N.log10(1.0 / x))
