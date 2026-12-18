class_name UI
extends RefCounted
## Shared look for Luckforge 2.0: palette, fonts, glass panels and widget helpers.

const BG := Color("07050f")
const TEXT := Color("efeaff")
const DIM := Color("a49cc4")
const FAINT := Color("5d5680")
const LINE := Color(0.75, 0.7, 1.0, 0.09)
const GOLD := Color("ffcf6b")
const EMBER := Color("ff8a4c")
const CYAN := Color("6fe3ff")
const VIOLET := Color("a98bff")
const GREEN := Color("6ee7a8")
const RED := Color("ff5d7a")
const PINK := Color("ff8ff0")
const STAR := Color("bfe9ff")

const CUR := {
	"coins": {"name": "Coins", "c": Color("ffcf6b"), "icon": "1fa99"},
	"gems": {"name": "Gems", "c": Color("6fe3ff"), "icon": "1f48e"},
	"embers": {"name": "Embers", "c": Color("ff8a4c"), "icon": "1f525"},
	"starlight": {"name": "Starlight", "c": Color("bfe9ff"), "icon": "1f31f"},
	"aether": {"name": "Aether", "c": Color("7fd4ff"), "icon": "1f4a0"},
}

static var _fonts := {}
static var theme: Theme
static var _shader_cache := {}


static func font(kind: String = "body", weight: int = 500) -> Font:
	var key := "%s_%d" % [kind, weight]
	if _fonts.has(key):
		return _fonts[key]
	var dejavu: FontFile = load("res://assets/fonts/DejaVuSans.ttf")
	var f: Font
	if kind == "display":
		var base: FontFile = load("res://assets/fonts/cinzel-900.woff2" if weight >= 800 else "res://assets/fonts/cinzel-700.woff2")
		base.fallbacks = [load("res://assets/fonts/outfit.woff2"), dejavu]
		f = base
	else:
		var b: FontFile = load("res://assets/fonts/outfit.woff2")
		b.fallbacks = [dejavu]
		var v := FontVariation.new()
		v.base_font = b
		var ts := TextServerManager.get_primary_interface()
		v.variation_opentype = {ts.name_to_tag("wght"): weight}
		f = v
	_fonts[key] = f
	return f


static func box(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 12, bw: int = 1,
		pad: float = 12.0, shadow: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw if border.a > 0.0 else 0)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	s.anti_aliasing = true
	s.anti_aliasing_size = 0.8
	if shadow > 0.0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = int(shadow)
		s.shadow_offset = Vector2(0, shadow * 0.3)
	return s


## The standard frosted panel.
static func glass(pad: float = 16.0, tint: Color = Color(0.11, 0.09, 0.2), alpha: float = 0.62) -> StyleBoxFlat:
	var s := box(Color(tint, alpha), Color(1, 1, 1, 0.07), 16, 1, pad, 18.0)
	s.border_width_top = 1
	s.border_color = Color(0.85, 0.8, 1.0, 0.09)
	return s


static func build_theme() -> Theme:
	if theme:
		return theme
	var t := Theme.new()
	t.default_font = font("body", 500)
	t.default_font_size = 17
	t.set_color("font_color", "Label", TEXT)
	var bn := box(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.1), 10, 1, 9.0)
	var bh := box(Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.22), 10, 1, 9.0)
	var bp := box(Color(GOLD, 0.2), Color(GOLD, 0.7), 10, 1, 9.0)
	var bd := box(Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.04), 10, 1, 9.0)
	for s in [bn, bh, bp, bd]:
		s.content_margin_left = 16
		s.content_margin_right = 16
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
	t.set_font("font", "Button", font("body", 650))
	t.set_font_size("font_size", "Button", 16)
	t.set_stylebox("panel", "PanelContainer", glass())
	t.set_stylebox("panel", "Panel", glass())
	t.set_stylebox("panel", "TooltipPanel", box(Color("130f24"), Color(GOLD, 0.35), 10, 1, 12.0, 10.0))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font("font", "TooltipLabel", font("body", 500))
	t.set_font_size("font_size", "TooltipLabel", 15)
	var sb := box(Color(1, 1, 1, 0.03), Color.TRANSPARENT, 4, 0, 0.0)
	var grab := box(Color(1, 1, 1, 0.14), Color.TRANSPARENT, 4, 0, 0.0)
	var grab_h := box(Color(1, 1, 1, 0.28), Color.TRANSPARENT, 4, 0, 0.0)
	for k in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", k, sb)
		t.set_stylebox("grabber", k, grab)
		t.set_stylebox("grabber_highlight", k, grab_h)
		t.set_stylebox("grabber_pressed", k, grab_h)
	t.set_stylebox("background", "ProgressBar", box(Color(1, 1, 1, 0.06), Color.TRANSPARENT, 6, 0, 0.0))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, Color.TRANSPARENT, 6, 0, 0.0))
	t.set_stylebox("slider", "HSlider", box(Color(1, 1, 1, 0.1), Color.TRANSPARENT, 4, 0, 2.0))
	t.set_stylebox("grabber_area", "HSlider", box(GOLD, Color.TRANSPARENT, 4, 0, 2.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD.lightened(0.2), Color.TRANSPARENT, 4, 0, 2.0))
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		t.set_stylebox(k, "CheckButton", StyleBoxEmpty.new())
	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", Color.WHITE)
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", Color.WHITE)
	t.set_stylebox("normal", "LineEdit", box(Color(0, 0, 0, 0.3), LINE, 8, 1, 10.0))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0.35), Color(GOLD, 0.6), 8, 1, 10.0))
	t.set_stylebox("normal", "TextEdit", box(Color(0, 0, 0, 0.3), LINE, 8, 1, 10.0))
	t.set_stylebox("focus", "TextEdit", box(Color(0, 0, 0, 0.35), Color(GOLD, 0.6), 8, 1, 10.0))
	var ob := box(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.1), 10, 1, 8.0)
	t.set_stylebox("normal", "OptionButton", ob)
	t.set_stylebox("hover", "OptionButton", box(Color(1, 1, 1, 0.09), Color(1, 1, 1, 0.2), 10, 1, 8.0))
	t.set_stylebox("pressed", "OptionButton", ob)
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_stylebox("panel", "PopupMenu", box(Color("130f24"), Color(1, 1, 1, 0.12), 10, 1, 6.0, 10.0))
	t.set_stylebox("hover", "PopupMenu", box(Color(GOLD, 0.18), Color.TRANSPARENT, 6, 0, 4.0))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	theme = t
	return t


# ------------------------------------------------------------------ widgets

static func label(text: String, size: int = 17, color: Color = TEXT, kind: String = "body", weight: int = 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind, weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func rich(text: String, size: int = 16, color: Color = TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_override("normal_font", font("body", 500))
	r.add_theme_font_override("bold_font", font("body", 750))
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func glow(l: Label, color: Color, strength: float = 0.5, size: int = -1) -> void:
	var fs := l.get_theme_font_size("font_size")
	l.add_theme_color_override("font_shadow_color", Color(color, strength))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	l.add_theme_constant_override("shadow_outline_size", size if size >= 0 else clampi(int(fs * 0.35), 3, 18))


static func outline(l: Label, color: Color = Color(0.02, 0.01, 0.05, 0.85), size: int = 5) -> void:
	l.add_theme_color_override("font_outline_color", color)
	l.add_theme_constant_override("outline_size", size)


static func heading(text: String, color: Color = GOLD, size: int = 15) -> Label:
	var l := label(text.to_upper(), size, color.lerp(TEXT, 0.25), "display", 700)
	l.add_theme_constant_override("line_spacing", 0)
	return l


static func button(text: String, color: Color = Color.TRANSPARENT, size: int = 16) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", size)
	if color.a > 0.0:
		tint(b, color)
	b.mouse_entered.connect(func(): Sfx.play("hover", 1.0, -14.0, 0.04))
	return b


static func tint(b: Button, color: Color, strong: bool = false) -> void:
	var n := box(Color(color, 0.22 if strong else 0.12), Color(color, 0.55 if strong else 0.32), 10, 1, 9.0)
	var h := box(Color(color, 0.32 if strong else 0.2), Color(color, 0.85), 10, 1, 9.0)
	var p := box(Color(color, 0.42), color, 10, 1, 9.0)
	var d := box(Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.05), 10, 1, 9.0)
	for s in [n, h, p, d]:
		s.content_margin_left = 16
		s.content_margin_right = 16
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_stylebox_override("disabled", d)


static func icon(code: String, size: float = 28.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Defs.icon(code)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func spacer(h: bool = true) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if h:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func gap(px: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func panel(pad: float = 16.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", glass(pad))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func bar(color: Color, height: float = 8.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size = Vector2(0, height)
	p.max_value = 1.0
	p.step = 0.0001
	p.add_theme_stylebox_override("fill", box(color, Color.TRANSPARENT, int(height / 2.0) + 1, 0, 0.0))
	p.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.06), Color.TRANSPARENT, int(height / 2.0) + 1, 0, 0.0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s


static func margin(c: Control, px: int) -> MarginContainer:
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, px)
	m.add_child(c)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


# ------------------------------------------------------------------ text

static func num(a: float) -> String:
	var mode: String = Game.settings.get("notation", "short")
	if N.is_zero(a) or a < 3.0:
		return N.fmt(a)
	if mode == "sci":
		return N.sci(a)
	if mode == "eng":
		var e := int(floor(a / 3.0)) * 3
		var m := pow(10.0, a - e)
		return "%.2fe%d" % [m, e]
	return N.fmt(a)


static func odds(p: float) -> String:
	if p >= 0.995:
		return "always"
	if p <= 0.0:
		return "never"
	if p >= 0.1:
		return "%d%%" % int(round(p * 100.0))
	var inv := 1.0 / p
	if inv < 1000.0:
		return "1 in %s" % comma(int(round(inv)))
	return "1 in %s" % num(N.log10(inv))


static func odds_n(n: float) -> String:
	if n < 0.01:
		return "1 in 1"
	if n < 6.0:
		return "1 in %s" % comma(int(round(pow(10.0, n))))
	return "1 in %s" % num(n)


static func comma(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	var k := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		k += 1
		if k % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if v < 0 else "") + out


static func pct(x: float) -> String:
	if x >= 0.995:
		return "100%"
	if x >= 0.1:
		return "%d%%" % int(round(x * 100.0))
	if x >= 0.01:
		return "%.1f%%" % (x * 100.0)
	return "%.2f%%" % (x * 100.0)


# ------------------------------------------------------------------ rarity text

## Applies the animated rarity look (gradient, aurora, void, rainbow) to a label.
static func rarity_style(l: Label, tier: int) -> void:
	var r: Dictionary = Defs.RARITIES[clampi(tier, 0, Defs.TOP)]
	var style: String = r.style
	l.add_theme_color_override("font_color", r.c)
	l.material = null
	match style:
		"solid":
			pass
		"glow":
			glow(l, r.c, 0.45)
		_:
			var mat := ShaderMaterial.new()
			mat.shader = shader("res://shaders/rarity_text.gdshader")
			mat.set_shader_parameter("c1", r.c)
			mat.set_shader_parameter("c2", r.get("c2", r.c.lightened(0.4)))
			mat.set_shader_parameter("c3", r.get("c3", r.get("c2", r.c)))
			var mode := {"shimmer": 0, "gradient": 1, "aurora": 2, "void": 3, "prism": 4, "rainbow": 5}.get(style, 1)
			mat.set_shader_parameter("mode", mode)
			l.material = mat
			l.add_theme_color_override("font_color", Color.WHITE)
			if style == "void":
				outline(l, r.c, maxi(3, int(l.get_theme_font_size("font_size") * 0.08)))
			glow(l, r.c, 0.5)


static func shader(path: String) -> Shader:
	if not _shader_cache.has(path):
		_shader_cache[path] = load(path)
	return _shader_cache[path]


static func tip(c: Control, text: String) -> void:
	c.tooltip_text = text
	c.mouse_filter = Control.MOUSE_FILTER_STOP if c.mouse_filter == Control.MOUSE_FILTER_IGNORE else c.mouse_filter
