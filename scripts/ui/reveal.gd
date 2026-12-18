extends Control
## Full-screen reveal for rolls that are genuinely rare for you: the screen
## darkens, light gathers into the centre, then the rarity bursts out.

var main
var active := false
var t := 0.0
var dur := 3.0
var build := 1.0
var r := {}
var col := Color.WHITE
var col2 := Color.WHITE
var level := 1
var dim := 0.0
var name_lbl: Label
var sub_lbl: Label
var mut_lbl: Label
var new_lbl: Label
var coin_lbl: Label
var hit_done := false
var motes: Array = []
var rays := 0.0
var core_tex: Texture2D


func setup(m) -> void:
	main = m
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	core_tex = gt
	var v := UI.vbox(4)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -40
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(v)
	new_lbl = UI.label("NEW DISCOVERY", 22, UI.GOLD, "display", 900)
	new_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.glow(new_lbl, UI.GOLD, 0.5)
	v.add_child(new_lbl)
	mut_lbl = UI.label("", 30, Color.WHITE, "display", 900)
	mut_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(mut_lbl)
	name_lbl = UI.label("", 120, Color.WHITE, "display", 900)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(name_lbl)
	sub_lbl = UI.label("", 26, UI.TEXT, "body", 650)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub_lbl)
	coin_lbl = UI.label("", 24, UI.GOLD, "body", 800)
	coin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(coin_lbl)
	for c in v.get_children():
		c.modulate.a = 0.0


func play(res: Dictionary, p: float) -> void:
	r = res
	active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	t = 0.0
	hit_done = false
	var tier: int = r.tier
	level = 1
	var inv := -N.log10(maxf(p, 1.0e-300)) if p > 0.0 else 9.0
	if inv >= 5.0 or tier >= 14:
		level = 2
	if inv >= 8.0 or tier >= 22:
		level = 3
	build = [0.0, 0.9, 1.5, 2.4][level]
	dur = build + [0.0, 1.8, 2.4, 3.2][level]
	var rd: Dictionary = Defs.RARITIES[tier]
	col = rd.c
	col2 = rd.get("c2", col.lightened(0.4))
	if rd.style == "void":
		col2 = col
	name_lbl.text = rd.name.to_upper()
	var fs := 120 if rd.name.length() < 10 else 96
	name_lbl.add_theme_font_size_override("font_size", fs)
	UI.rarity_style(name_lbl, tier)
	if rd.style != "void":
		UI.outline(name_lbl, Color(0.02, 0.0, 0.05, 0.6), 10)
	sub_lbl.text = UI.odds_n(rd.n) + ("   ·   you had a %s chance" % UI.odds(p) if p > 0.0 else "")
	mut_lbl.visible = r.mut > 0
	if r.mut > 0:
		var md: Dictionary = Defs.MUTATIONS[r.mut]
		mut_lbl.text = md.name.to_upper()
		mut_lbl.add_theme_color_override("font_color", md.c)
		UI.glow(mut_lbl, md.c, 0.6)
	new_lbl.visible = r.new_tier
	coin_lbl.text = "+%s Coins" % UI.num(r.coins) if not N.is_zero(r.coins) else ""
	for c in name_lbl.get_parent().get_children():
		c.modulate.a = 0.0
	motes.clear()
	var vs := get_viewport_rect().size
	for i in 70 + level * 40:
		var a := randf() * TAU
		var d := randf_range(0.55, 1.1) * vs.length() * 0.5
		motes.append({"a": a, "d": d, "s": randf_range(4, 14), "sp": randf_range(0.7, 1.3)})
	Sfx.play("riser%d" % level, 1.0, -2.0, 0.0)


func skip() -> void:
	if not active:
		return
	if not hit_done:
		t = build
	else:
		t = dur


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		skip()
		accept_event()


func _hit() -> void:
	hit_done = true
	var c := get_viewport_rect().size / 2.0
	main.screen_flash(col.lerp(Color.WHITE, 0.6), 0.7 + 0.15 * level)
	main.shake = 0.5 + 0.35 * level
	main.fx.burst(c, col, 60 + level * 50, 600.0 + level * 200.0, 1.4, true, 1.3)
	main.fx.burst(c, col2, 40 + level * 30, 400.0 + level * 150.0, 1.2, false, 1.6)
	main.fx.ring(c, col, 40, 700 + level * 200, 1.0, 6.0)
	main.fx.ring(c, col2, 20, 500 + level * 150, 1.3, 3.0)
	Sfx.play("hit%d" % level, 1.0, 0.0, 0.0)
	var box := name_lbl.get_parent()
	var i := 0
	for ch in box.get_children():
		if not ch.visible:
			continue
		ch.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.05 + i * 0.12)
		tw.tween_property(ch, "modulate:a", 1.0, 0.25)
		i += 1
	name_lbl.pivot_offset = name_lbl.size / 2.0
	name_lbl.scale = Vector2(1.6, 1.6)
	var tw2 := create_tween()
	tw2.tween_property(name_lbl, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	if t >= build and not hit_done:
		_hit()
	if t < build:
		dim = clampf(t / 0.3, 0.0, 1.0)
	elif t > dur - 0.5:
		dim = clampf((dur - t) / 0.5, 0.0, 1.0)
		for ch in name_lbl.get_parent().get_children():
			ch.modulate.a = minf(ch.modulate.a, dim)
	else:
		dim = 1.0
	rays += delta * (0.4 + level * 0.2)
	if t >= dur:
		active = false
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		Sfx.duck(false)
	queue_redraw()


func _draw() -> void:
	var vs := get_viewport_rect().size
	var c := vs / 2.0
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.01, 0.0, 0.03, 0.82 * dim))
	if t < build:
		var k := t / build
		# light gathering into the centre
		for m in motes:
			var d: float = m.d * (1.0 - pow(k, 1.6 * m.sp))
			var p := c + Vector2.from_angle(m.a + k * 1.5) * d
			var s: float = m.s * (0.4 + k)
			draw_texture_rect(core_tex, Rect2(p - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(col.lerp(col2, randf() * 0.5), 0.8 * k))
		var cr := 30.0 + 120.0 * k * k
		draw_texture_rect(core_tex, Rect2(c - Vector2(cr, cr), Vector2(cr, cr) * 2.0), false, Color(col, 0.4 + 0.6 * k))
		# sigil circle drawing itself
		var sweep := TAU * minf(1.0, k * 1.3)
		draw_arc(c, 220, -PI / 2.0, -PI / 2.0 + sweep, 128, Color(col, 0.7), 3.0, true)
		draw_arc(c, 250, PI / 2.0, PI / 2.0 - sweep, 128, Color(col2, 0.45), 2.0, true)
		if level >= 2:
			for i in 6:
				var a := rays + i * TAU / 6.0
				draw_line(c + Vector2.from_angle(a) * 220, c + Vector2.from_angle(a + 2.1) * 220, Color(col, 0.3 * k), 1.5, true)
	else:
		# god rays behind the name
		var a0 := dim * (0.10 + 0.04 * level)
		var nr := 12 + level * 4
		var L := vs.length() * 0.6
		for i in nr:
			var a := rays * 0.5 + i * TAU / nr
			var w := 0.035 + 0.025 * sin(i * 3.1)
			var rc: Color = col if i % 2 == 0 else col2
			var pts := PackedVector2Array([c, c + Vector2.from_angle(a - w) * L, c + Vector2.from_angle(a + w) * L])
			draw_polygon(pts, PackedColorArray([Color(rc, a0), Color(rc, 0.0), Color(rc, 0.0)]))
		var gr := 260.0 + 40.0 * sin(t * 2.0)
		draw_texture_rect(core_tex, Rect2(c - Vector2(gr * 2.2, gr), Vector2(gr * 4.4, gr * 2.0)), false, Color(col, 0.35 * dim))
