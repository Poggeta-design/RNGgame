extends Control
## Overlay for juice: floating numbers, particle bursts, big callouts and toasts.

var dot_tex: Texture2D
var toasts: VBoxContainer
var callout_box: VBoxContainer
var live_floats := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 32
	gt.height = 32
	dot_tex = gt
	toasts = UI.vbox(6)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.position = Vector2(0, 92)
	toasts.custom_minimum_size = Vector2(440, 0)
	toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(toasts)
	callout_box = UI.vbox(0)
	callout_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(callout_box)


func float_text(pos: Vector2, text: String, color: Color, size: int = 26, rise: float = 90.0) -> void:
	if live_floats > 40:
		return
	live_floats += 1
	var l := UI.label(text, size, color, "title", 700)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.reset_size()
	l.position = pos - l.size / 2.0 + Vector2(randf_range(-30, 30), 0)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.6, 0.6)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - rise, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.7)
	tw.chain().tween_callback(func():
		live_floats -= 1
		l.queue_free())


func burst(pos: Vector2, color: Color, amount: int = 30, speed: float = 380.0, life: float = 0.9) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = false
	p.amount = clampi(int(amount * 0.7), 6, 140)
	p.lifetime = life
	p.explosiveness = 0.95
	p.texture = dot_tex
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0, 0)
	p.initial_velocity_min = speed * 0.35
	p.initial_velocity_max = speed * 0.9
	p.damping_min = 40.0
	p.damping_max = 120.0
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, color.lightened(0.4))
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


func callout(text: String, sub: String, color: Color, size: int = 64) -> void:
	for c in callout_box.get_children():
		c.queue_free()
	var l := UI.label(text, int(size * 0.85), color, "title", 800)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.set_glow(l, color, 1.4)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 0.9))
	callout_box.add_child(l)
	if sub != "":
		var s := UI.label(sub, int(size * 0.3), UI.TEXT, "title", 600)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s.add_theme_constant_override("outline_size", 3)
		s.add_theme_color_override("font_outline_color", Color(0.01, 0.02, 0.06, 0.9))
		callout_box.add_child(s)
	callout_box.reset_size()
	await get_tree().process_frame
	callout_box.reset_size()
	callout_box.pivot_offset = callout_box.size / 2.0
	callout_box.position = Vector2(size_x() / 2.0, get_viewport_rect().size.y * 0.42) - callout_box.size / 2.0
	callout_box.modulate.a = 1.0
	callout_box.scale = Vector2(0.6, 0.6)
	callout_box.rotation = 0.0
	var tw := create_tween()
	tw.tween_property(callout_box, "scale", Vector2(1.06, 1.06), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(callout_box, "scale", Vector2.ONE, 0.1)
	tw.tween_interval(0.9)
	tw.tween_property(callout_box, "modulate:a", 0.0, 0.45)


func size_x() -> float:
	return get_viewport_rect().size.x


func toast(text: String, color: Color) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := UI.box(Color(0.03, 0.06, 0.14, 0.92), Color.TRANSPARENT, 4, 0, 0.0, 10.0)
	ts.border_color = color
	ts.border_width_left = 3
	ts.content_margin_left = 14
	p.add_theme_stylebox_override("panel", ts)
	var l := UI.label(text, 15, UI.TEXT, "body", 500)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.set_glow(l, color, 0.5)
	p.add_child(l)
	toasts.add_child(p)
	toasts.position.x = size_x() - 440.0 - 24.0
	while toasts.get_child_count() > 5:
		toasts.get_child(0).free()
	p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


## Legendary-and-up reveal: a white core flash, two shock rings and light rays.
func supernova(pos: Vector2, color: Color, strength: float = 1.0) -> void:
	var n := Control.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(n)
	var st := {"k": 0.0}
	var rays := []
	for i in 18:
		rays.append([randf() * TAU, randf_range(0.5, 1.0)])
	n.draw.connect(func():
		var k: float = st.k
		var inv := 1.0 - k
		var r := 30.0 + k * 820.0 * strength
		for ray in (rays if inv > 0.05 else []):
			var a: float = ray[0]
			var len: float = r * 1.1 * ray[1]
			var w := 0.025 * inv
			var pts := PackedVector2Array([pos + Vector2.from_angle(a - w) * 20.0, pos + Vector2.from_angle(a) * len, pos + Vector2.from_angle(a + w) * 20.0])
			n.draw_colored_polygon(pts, Color(color.lightened(0.5), 0.35 * inv))
		n.draw_circle(pos, 120.0 * strength * inv, Color(1, 1, 1, 0.55 * inv * inv))
		n.draw_arc(pos, r, 0, TAU, 128, Color(color.lightened(0.3), inv), 12.0 * inv + 1.0, true)
		n.draw_arc(pos, r * 0.62, 0, TAU, 128, Color(1, 1, 1, 0.6 * inv), 5.0 * inv + 1.0, true))
	var tw := create_tween()
	tw.tween_method(func(v: float):
		st.k = v
		n.queue_redraw(), 0.0, 1.0, 1.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(n.queue_free)
	burst(pos, color, int(160 * strength), 950.0 * strength, 1.6)
	burst(pos, Color.WHITE, 50, 520.0, 1.0)
