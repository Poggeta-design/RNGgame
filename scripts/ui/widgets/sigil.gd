extends Control
## The Forge: an arcane sigil you click to roll. Rings of runes turn,
## the core glows in the colour of your last roll and flares on rare hits.

signal clicked

const RUNES := ["☉", "☽", "♃", "♄", "♂", "♀", "☿", "♆", "♅", "⚶", "✶", "♇"]

var t := 0.0
var spin := 0.0
var spin_v := 0.25
var color := Color("ffcf6b")
var target := Color("ffcf6b")
var hit := 0.0
var hover := 0.0
var press := 0.0
var cd := 0.0
var level := 0
var core_tex: Texture2D
var rune_font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): set_meta("hover", true))
	mouse_exited.connect(func(): set_meta("hover", false))
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	core_tex = gt
	rune_font = load("res://assets/fonts/DejaVuSans.ttf")


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		press = 1.0
		clicked.emit()
		accept_event()


func flare(tier: int, strength: float) -> void:
	target = Defs.rarity_color(tier)
	hit = clampf(0.35 + strength, 0.0, 1.6)
	spin_v += 1.5 + strength * 4.0
	level = tier


func _process(delta: float) -> void:
	t += delta
	spin_v = lerpf(spin_v, 0.25, minf(1.0, delta * 1.6))
	spin += spin_v * delta
	color = color.lerp(target, minf(1.0, delta * 4.0))
	hit = maxf(0.0, hit - delta * 1.6)
	press = maxf(0.0, press - delta * 5.0)
	hover = move_toward(hover, 1.0 if get_meta("hover", false) else 0.0, delta * 5.0)
	cd = Game.manual_cd / maxf(Game.roll_cooldown(), 0.01)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var R := minf(size.x, size.y) / 2.0 - 6.0
	var sc := 1.0 + 0.03 * hover - 0.05 * press + 0.04 * hit
	R *= sc
	var col := color
	var gold := Color("ffcf6b")
	# outer halo
	var halo := Color(col, 0.18 + 0.35 * hit + 0.06 * hover)
	draw_texture_rect(core_tex, Rect2(c - Vector2(R, R) * 1.35, Vector2(R, R) * 2.7), false, halo)
	# outer ring with ticks
	draw_arc(c, R, 0, TAU, 160, Color(gold, 0.55), 2.0, true)
	draw_arc(c, R - 7, 0, TAU, 160, Color(gold, 0.18), 1.0, true)
	for i in 120:
		var a := spin * 0.3 + i * TAU / 120.0
		var long := i % 10 == 0
		var r1 := R - (12.0 if long else 7.0)
		draw_line(c + Vector2.from_angle(a) * r1, c + Vector2.from_angle(a) * (R - 2.0), Color(gold, 0.55 if long else 0.22), 1.5 if long else 1.0, true)
	# rune ring (counter-rotating)
	var rr := R * 0.8
	draw_arc(c, rr + 16, 0, TAU, 128, Color(col.lerp(gold, 0.5), 0.25), 1.0, true)
	draw_arc(c, rr - 16, 0, TAU, 128, Color(col.lerp(gold, 0.5), 0.25), 1.0, true)
	var fs := int(R * 0.12)
	for i in RUNES.size():
		var a := -spin * 0.6 + i * TAU / RUNES.size()
		var p := c + Vector2.from_angle(a) * rr
		var glow := 0.45 + 0.35 * sin(t * 2.0 + i) + 0.6 * hit
		var tc := Color(col.lerp(Color.WHITE, 0.3), clampf(glow, 0.2, 1.0))
		var ssz := rune_font.get_string_size(RUNES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_set_transform(p, a + PI / 2.0, Vector2.ONE)
		draw_string(rune_font, Vector2(-ssz.x / 2.0, fs * 0.35), RUNES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, tc)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# inner geometry: two rotating triangles and a heptagram ring
	var ir := R * 0.58
	for k in 2:
		var pts := PackedVector2Array()
		for i in 4:
			var a := spin * (0.8 if k == 0 else -0.8) + i * TAU / 3.0 + k * PI
			pts.append(c + Vector2.from_angle(a) * ir)
		draw_polyline(pts, Color(col.lerp(gold, 0.35), 0.5 + 0.4 * hit), 1.6, true)
	var hp := PackedVector2Array()
	for i in 8:
		var a := spin * 0.4 + (i * 3 % 7) * TAU / 7.0
		hp.append(c + Vector2.from_angle(a) * ir * 0.86)
	draw_polyline(hp, Color(col, 0.22 + 0.3 * hit), 1.0, true)
	draw_arc(c, ir, 0, TAU, 96, Color(col, 0.35), 1.2, true)
	# cooldown arc
	if cd > 0.0:
		draw_arc(c, ir + 6, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cd), 96, Color(Color.WHITE, 0.55), 3.0, true)
	# core
	var cr := R * (0.34 + 0.02 * sin(t * 2.2)) * (1.0 + 0.25 * hit)
	draw_texture_rect(core_tex, Rect2(c - Vector2(cr, cr) * 1.6, Vector2(cr, cr) * 3.2), false, Color(col, 0.55 + 0.4 * hit))
	draw_texture_rect(core_tex, Rect2(c - Vector2(cr, cr) * 0.9, Vector2(cr, cr) * 1.8), false, Color(col.lerp(Color.WHITE, 0.6), 0.9))
	draw_circle(c, cr * 0.38, Color(1, 1, 1, 0.85 + 0.15 * hit), true, -1.0, true)
	# orbiting motes
	for i in 6:
		var a := t * (0.9 + i * 0.13) + i
		var orr := R * (0.45 + 0.07 * sin(t + i * 2.0))
		var mp := c + Vector2.from_angle(a) * orr
		draw_texture_rect(core_tex, Rect2(mp - Vector2(7, 7), Vector2(14, 14)), false, Color(col.lerp(Color.WHITE, 0.4), 0.8))
