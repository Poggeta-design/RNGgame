extends Control
## The glowing roll orb in the middle of the Roll screen.

var color := Color("a3a8b3")
var target_color := Color("a3a8b3")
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
	var r := minf(size.x, size.y) * 0.34
	r *= 1.0 + pulse * 0.04 + (0.015 if hover else 0.0)
	var flat := Color("1a1d24")
	# soft colour wash behind the disc, only noticeable on good rolls
	draw_circle(c, r * 1.18, Color(color, 0.05 + 0.08 * pulse))
	draw_circle(c, r, flat)
	draw_circle(c, r * 0.985, Color(color, 0.06 + 0.1 * pulse))
	# outer ring in the tier colour
	draw_arc(c, r, 0.0, TAU, 128, Color(color, 0.85), 2.0, true)
	# cooldown track and fill
	var cr := r + 12.0
	draw_arc(c, cr, 0.0, TAU, 128, Color(1, 1, 1, 0.06), 3.0, true)
	if cd > 0.0:
		draw_arc(c, cr, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cd), 128, Color(UI.MAGENTA, 0.9), 3.0, true)
	else:
		draw_arc(c, cr, 0.0, TAU, 128, Color(UI.MAGENTA, 0.35 + 0.5 * ready_flash), 3.0, true)
	# battery charge as a thin inner arc
	if charge_frac > 0.0:
		draw_arc(c, r - 10.0, -PI / 2.0, -PI / 2.0 + TAU * charge_frac, 96, Color(UI.CYAN, 0.7), 2.0, true)
	# label
	var f := UI.font("body", 600)
	var txt := "Roll"
	var fs := int(r * 0.26)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, c + Vector2(-w / 2.0, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UI.TEXT, 0.9 - 0.45 * cd))
