extends Control
## Screen-space juice: floating numbers, particle bursts, shockwave rings, banners.

static var dot_tex: Texture2D
static var spark_tex: Texture2D
var live_floats := 0
var rings: Array = []  # {pos, r, max, t, dur, c, w}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	make_textures()


static func make_textures() -> void:
	if dot_tex:
		return
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	dot_tex = gt
	# four-pointed sparkle
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var dx := absf(x - sz / 2.0 + 0.5) / (sz / 2.0)
			var dy := absf(y - sz / 2.0 + 0.5) / (sz / 2.0)
			var a := maxf(0.0, 1.0 - (dx * 7.0 + dy) ) + maxf(0.0, 1.0 - (dy * 7.0 + dx))
			a += maxf(0.0, 1.0 - sqrt(dx * dx + dy * dy) * 3.0) * 0.8
			a = clampf(a, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	spark_tex = ImageTexture.create_from_image(img)


func _process(delta: float) -> void:
	if rings.is_empty():
		return
	for r in rings:
		r.t += delta
	rings = rings.filter(func(r): return r.t < r.dur)
	queue_redraw()


func _draw() -> void:
	for r in rings:
		var k: float = r.t / r.dur
		var e := 1.0 - pow(1.0 - k, 3.0)
		var rad: float = lerpf(r.r, r.max, e)
		var a := (1.0 - k) * float(r.c.a)
		draw_arc(r.pos, rad, 0, TAU, 96, Color(r.c, a), r.w * (1.0 - k * 0.6), true)
		draw_arc(r.pos, rad * 0.96, 0, TAU, 96, Color(r.c, a * 0.3), r.w * 3.0 * (1.0 - k), true)


func ring(pos: Vector2, color: Color, from_r: float = 20.0, to_r: float = 260.0, dur: float = 0.6, width: float = 4.0) -> void:
	if Game.settings.get("particles", 1.0) <= 0.0:
		return
	rings.append({"pos": pos, "r": from_r, "max": to_r, "t": 0.0, "dur": dur, "c": color, "w": width})
	queue_redraw()


func float_text(pos: Vector2, text: String, color: Color, size: int = 26, rise: float = 80.0, dur: float = 1.0) -> void:
	if live_floats > 36:
		return
	live_floats += 1
	var l := UI.label(text, size, color, "body", 800)
	UI.outline(l, Color(0.03, 0.01, 0.07, 0.9), maxi(4, size / 5))
	add_child(l)
	l.reset_size()
	l.position = pos - l.size / 2.0 + Vector2(randf_range(-16, 16), 0)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(0.5, 0.5)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - rise, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, dur * 0.4).set_delay(dur * 0.6)
	tw.chain().tween_callback(func():
		live_floats -= 1
		l.queue_free())


func burst(pos: Vector2, color: Color, amount: int = 30, speed: float = 360.0, life: float = 0.9, sparkle: bool = false, size: float = 1.0) -> void:
	var pm: float = Game.settings.get("particles", 1.0)
	if pm <= 0.0:
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = false
	p.amount = clampi(int(amount * pm), 4, 200)
	p.lifetime = life
	p.explosiveness = 0.92
	p.texture = spark_tex if sparkle else dot_tex
	p.direction = Vector2.UP
	p.spread = 180.0
	p.gravity = Vector2(0, 60)
	p.initial_velocity_min = speed * 0.3
	p.initial_velocity_max = speed
	p.damping_min = 60.0
	p.damping_max = 160.0
	p.scale_amount_min = 0.12 * size
	p.scale_amount_max = (0.5 if sparkle else 0.35) * size
	p.angular_velocity_min = -180
	p.angular_velocity_max = 180
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color.lightened(0.5), 1.0))
	ramp.add_point(0.4, color)
	ramp.set_color(ramp.get_point_count() - 1, Color(color, 0.0))
	p.color_ramp = ramp
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


func banner(title: String, sub: String, color: Color, icon: String = "") -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.03, 0.1, 0.9), Color(color, 0.6), 16, 1, 16.0, 20.0))
	var h := UI.hbox(14)
	if icon != "":
		h.add_child(UI.icon(icon, 44))
	var v := UI.vbox(0)
	var t := UI.label(title, 28, color, "display", 900)
	UI.glow(t, color, 0.45)
	v.add_child(t)
	v.add_child(UI.label(sub, 16, UI.TEXT, "body", 600))
	h.add_child(v)
	p.add_child(h)
	add_child(p)
	p.reset_size()
	var w := get_viewport_rect().size.x
	p.position = Vector2((w - p.size.x) / 2.0, -p.size.y - 10)
	var tw := create_tween()
	tw.tween_property(p, "position:y", 100.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
