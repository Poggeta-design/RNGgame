extends Control
## A shooting star that streaks across the screen. Click it for a reward.

var main
var from := Vector2.ZERO
var to := Vector2.ZERO
var t := 0.0
var dur := 7.0
var trail: Array = []
var caught := false
var tex: Texture2D
var spark: Texture2D


func setup(m) -> void:
	main = m
	var vs := get_viewport_rect().size
	var left := randf() < 0.5
	from = Vector2(-60 if left else vs.x + 60, randf_range(140, vs.y * 0.45))
	to = Vector2(vs.x + 60 if left else -60, from.y + randf_range(120, 380))
	dur = Game.star.left
	size = Vector2(90, 90)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "A shooting star! Click it."
	tex = Defs.icon("1f320")
	load("res://scripts/ui/fx.gd").make_textures()
	spark = load("res://scripts/ui/fx.gd").spark_tex


func _process(delta: float) -> void:
	if caught:
		return
	t += delta
	if not Game.star.active or t >= dur:
		queue_free()
		return
	var k := t / dur
	var p := from.lerp(to, k) + Vector2(0, sin(k * PI * 3.0) * 30.0)
	position = p - size / 2.0
	trail.push_front(p)
	if trail.size() > 26:
		trail.pop_back()
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	for i in trail.size():
		var q: Vector2 = trail[i] - position
		var a := 1.0 - float(i) / trail.size()
		var s := 22.0 * a
		draw_texture_rect(spark, Rect2(q - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(1.0, 0.9, 0.6, a * 0.7))
	var pulse := 1.0 + 0.12 * sin(t * 10.0)
	draw_texture_rect(spark, Rect2(c - Vector2(46, 46) * pulse, Vector2(92, 92) * pulse), false, Color(1, 0.95, 0.7, 0.9))
	draw_texture_rect(tex, Rect2(c - Vector2(24, 24), Vector2(48, 48)), false)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not caught:
		caught = true
		var out: Dictionary = Game.catch_star()
		Sfx.play("star_catch")
		var gp := get_global_rect().get_center()
		main.fx.burst(gp, Color(1, 0.9, 0.5), 70, 500.0, 1.1, true, 1.2)
		main.fx.ring(gp, Color(1, 0.9, 0.6), 10, 220, 0.7, 4.0)
		if not out.is_empty():
			main.fx.float_text(gp, out.text, out.c, 26, 110.0, 1.6)
		accept_event()
		queue_free()
