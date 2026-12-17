extends Control
## The glowing roll orb in the middle of the Roll screen.

var color := Color("a7b3cf")
var target_color := Color("a7b3cf")
var tier := 0
var pulse := 0.0
var spin := 0.0
var rays := 0.0
var t := 0.0
var hover := false
var charge_frac := 0.0
var cd := 0.0
var ready_flash := 0.0


var planet: ColorRect
var planet_mat: ShaderMaterial
var overlay: Control
var moon_a := -PI / 2.0
var wave := 0.0
var charging := 0.0  # seconds left in a charge-up
var charge_dur := 1.0
var charge_col := Color.WHITE
var jitter := Vector2.ZERO
var wave_col := Color.WHITE


func _ready() -> void:
	planet = ColorRect.new()
	planet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	planet_mat = ShaderMaterial.new()
	planet_mat.shader = load("res://shaders/planet.gdshader")
	planet.material = planet_mat
	add_child(planet)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_front)
	add_child(overlay)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): hover = true)
	mouse_exited.connect(func(): hover = false)


func hit(new_tier: int, strength: float) -> void:
	tier = new_tier
	target_color = Data.tier_color(new_tier, t)
	pulse = clampf(0.35 + strength, 0.0, 1.6)
	rays = clampf(new_tier / 6.0, 0.0, 1.5)
	spin += 0.6 + strength
	wave = 1.0
	wave_col = target_color


func charge_up(dur: float, col: Color) -> void:
	charging = dur
	charge_dur = dur
	charge_col = col


func _process(delta: float) -> void:
	t += delta
	if charging > 0.0:
		charging = maxf(0.0, charging - delta)
		var k := 1.0 - charging / charge_dur
		# the planet heats up toward the coming rarity, spins faster and trembles
		target_color = color.lerp(charge_col, k * 0.6)
		pulse = maxf(pulse, k * 1.3)
		spin += delta * 10.0 * k
		jitter = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 3.0 * k
	else:
		jitter = Vector2.ZERO
	pulse = move_toward(pulse, 0.0, delta * 2.2)
	rays = move_toward(rays, minf(tier / 10.0, 0.5), delta * 0.8)
	spin += delta * (0.25 + pulse * 2.0)
	if tier >= Data.TIERS.size() - 1:
		target_color = Data.tier_color(tier, t)
	color = color.lerp(target_color, minf(1.0, delta * 8.0))
	var new_cd := Game.cooldown_frac()
	if cd > 0.0 and new_cd <= 0.0:
		ready_flash = 1.0
	cd = new_cd
	ready_flash = move_toward(ready_flash, 0.0, delta * 4.0)
	wave = move_toward(wave, 0.0, delta * 1.8)
	# the moon travels once round the orbit per cooldown, then idles slowly
	var target := -PI / 2.0 + TAU * (1.0 - cd) if cd > 0.0 else moon_a + delta * 0.35
	moon_a = target
	var r := _radius()
	var side := r * 2.0 / 0.62
	planet.size = Vector2(side, side)
	planet.position = size / 2.0 - planet.size / 2.0 + jitter
	planet_mat.set_shader_parameter("base", color)
	planet_mat.set_shader_parameter("pulse", pulse)
	planet_mat.set_shader_parameter("spin", spin * 0.15)
	planet_mat.set_shader_parameter("hover", 1.0 if hover else 0.0)
	queue_redraw()
	overlay.queue_redraw()


func _radius() -> float:
	return minf(size.x, size.y) * 0.3


func _orbit() -> Vector2:
	var r := _radius()
	return Vector2(r * 1.55, r * 0.42)


func _draw() -> void:
	# back half of the orbit ring (behind the planet)
	var c := size / 2.0
	var o := _orbit()
	if charging > 0.0:
		var k := 1.0 - charging / charge_dur
		for i in 24:
			var a := TAU * i / 24.0 + t * 2.0
			var dist := _radius() * (2.6 - 1.5 * fmod(k * 2.0 + i * 0.13, 1.0))
			draw_circle(c + Vector2.from_angle(a) * dist, 2.0 + 2.0 * k, Color(charge_col.lightened(0.4), 0.3 + 0.6 * k))
	if wave > 0.0:
		var wr := _radius() * (1.0 + (1.0 - wave) * 0.9)
		draw_arc(c, wr, 0.0, TAU, 96, Color(wave_col, wave * (0.25 + pulse * 0.3)), 2.0 + 4.0 * wave, true)
	_ellipse(c, o, PI, TAU, Color(UI.MAGENTA, 0.18 + 0.4 * ready_flash), 1.5)
	if charge_frac > 0.0:
		_ellipse(c, o * 1.12, PI, PI + PI * charge_frac, Color(UI.CYAN, 0.5), 2.0)
	if sin(moon_a) < 0.0:
		_moon(c, o)


func _draw_front() -> void:
	var c := size / 2.0
	var o := _orbit()
	_ellipse_ov(c, o, 0.0, PI, Color(UI.MAGENTA, 0.3 + 0.5 * ready_flash), 1.5)
	if cd > 0.0:
		# lit trail along the orbit showing cooldown progress
		var a0 := -PI / 2.0
		_ellipse_ov(c, o, a0, moon_a, Color(UI.MAGENTA, 0.75), 2.5)
	if sin(moon_a) >= 0.0:
		_moon(c, o, overlay)
	var f := UI.font("title", 700)
	var txt := "ROLL"
	var r := _radius()
	var fs := int(r * 0.24)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := c + Vector2(-w / 2.0, fs * 0.35)
	overlay.draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.0, 0.02, 0.08, 0.6))
	overlay.draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.92 - 0.5 * cd))


func _moon(c: Vector2, o: Vector2, ci: CanvasItem = null) -> void:
	if ci == null:
		ci = self
	var p := c + Vector2(cos(moon_a) * o.x, sin(moon_a) * o.y)
	var mr := 7.0 + 3.0 * ready_flash
	ci.draw_circle(p, mr * 2.2, Color(UI.MAGENTA, 0.12 + 0.2 * ready_flash))
	ci.draw_circle(p, mr, Color("dfe9ff"))
	ci.draw_circle(p + Vector2(mr * 0.3, mr * 0.3), mr * 0.75, Color(0.45, 0.55, 0.8, 0.6))


func _ellipse(c: Vector2, o: Vector2, a0: float, a1: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	var n := 48
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * o.x, sin(a) * o.y))
	draw_polyline(pts, col, w, true)


func _ellipse_ov(c: Vector2, o: Vector2, a0: float, a1: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	var n := 64
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		pts.append(c + Vector2(cos(a) * o.x, sin(a) * o.y))
	if pts.size() > 1:
		overlay.draw_polyline(pts, col, w, true)
