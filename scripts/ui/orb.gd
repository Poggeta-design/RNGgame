extends Control
## The glowing roll orb in the middle of the Roll screen.

var color := Color("9aa6c4")
var target_color := Color("9aa6c4")
var tier := 0
var pulse := 0.0
var spin := 0.0
var rays := 0.0
var t := 0.0
var hover := false
var charge_frac := 0.0
var cd := 0.0
var ready_flash := 0.0


func _ready() -> void:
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


func _process(delta: float) -> void:
	t += delta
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
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.3
	var scale := 1.0 + pulse * 0.12 + (0.03 if hover else 0.0) + sin(t * 2.0) * 0.01
	r *= scale
	# rays for high tiers
	if rays > 0.02:
		var n := 12
		for i in n:
			var a := spin * 0.3 + TAU * i / n
			var w := 0.07
			var len := r * (1.9 + rays * 0.9 + 0.15 * sin(t * 3.0 + i))
			var pts := PackedVector2Array([c + Vector2.from_angle(a - w) * r * 0.9,
				c + Vector2.from_angle(a) * len, c + Vector2.from_angle(a + w) * r * 0.9])
			draw_colored_polygon(pts, Color(color, 0.08 * rays))
	# outer glow
	for i in 14:
		var k := 1.0 - i / 14.0
		draw_circle(c, r * (1.0 + k * 0.9), Color(color, 0.018 + pulse * 0.012))
	# core gradient
	for i in 18:
		var k := i / 18.0
		var col := color.lerp(Color.WHITE, k * k * k * 0.7)
		col.a = 0.14 + k * 0.45
		draw_circle(c, r * (1.0 - k * 0.92), col)
	# rotating rings
	var ring_col := Color(color.lightened(0.3), 0.85)
	var segs := 6
	for i in segs:
		var a0 := spin + TAU * i / segs
		draw_arc(c, r * 1.22, a0, a0 + TAU / segs * 0.6, 24, ring_col, 3.0, true)
	for i in 3:
		var a0 := -spin * 1.6 + TAU * i / 3.0
		draw_arc(c, r * 1.4, a0, a0 + 1.4, 32, Color(color, 0.55), 2.0, true)
	# charge arc (battery)
	if charge_frac > 0.0:
		draw_arc(c, r * 1.56, -PI / 2.0, -PI / 2.0 + TAU * charge_frac, 64, Color(UI.CYAN, 0.8), 4.0, true)
	# manual-roll cooldown: a track that refills clockwise, then a quick flash when ready
	var cr := r * 1.06
	draw_arc(c, cr, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, 0.35), 6.0, true)
	if cd > 0.0:
		var fill := 1.0 - cd
		draw_arc(c, cr, -PI / 2.0, -PI / 2.0 + TAU * fill, 96, Color(color.lightened(0.4), 0.9), 4.0, true)
	else:
		draw_arc(c, cr, 0.0, TAU, 96, Color(color.lightened(0.5), 0.35 + 0.65 * ready_flash), 2.0 + 4.0 * ready_flash, true)
	# orbiting sparks
	for i in 8:
		var a := t * (0.6 + i * 0.07) + i * 0.8
		var rr := r * (1.25 + 0.25 * sin(t + i))
		draw_circle(c + Vector2.from_angle(a) * rr, 2.5 + pulse * 2.0, Color(color.lightened(0.5), 0.9))
	# label
	var f := UI.font("title", 800)
	var txt := "ROLL"
	var fs := int(r * 0.32)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var pos := c + Vector2(-w / 2.0, fs * 0.35)
	draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(1, 1, 1, 0.35 - 0.2 * cd))
	draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.05, 0.0, 0.1, 0.8 - 0.4 * cd))
