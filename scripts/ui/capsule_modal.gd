extends Control
## Capsule opening: the capsule shakes (more for rarer charms), cracks open and shows the charm.

var main
var res: Dictionary
var view
var t := 0.0
var phase := 0  # 0 shaking, 1 opened
var shakes := 2
var open_at := 1.4
var info: VBoxContainer
var rc := Color.WHITE
var cc := Color.WHITE
var icon_tex: Texture2D
var hint_c := Color.WHITE
var rays := 0.0
var skip := false


func setup(m, r: Dictionary, v) -> void:
	main = m
	res = r
	view = v
	custom_minimum_size = Vector2(620, 600)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cd: Dictionary = Defs.CHARMS[res.id]
	rc = Defs.CHARM_RARITY[cd.r].c
	cc = Defs.CAPSULES[res.capsule].c
	icon_tex = Defs.icon(cd.icon)
	shakes = 2 + cd.r
	open_at = 0.55 + shakes * 0.38
	hint_c = cc
	info = UI.vbox(8)
	info.position = Vector2(0, 360)
	info.size = Vector2(620, 240)
	info.alignment = BoxContainer.ALIGNMENT_BEGIN
	info.modulate.a = 0.0
	add_child(info)
	Sfx.play("capsule_shake", 0.9)


func _gui_input(e: InputEvent) -> void:
	if phase == 0 and e is InputEventMouseButton and e.pressed:
		t = maxf(t, open_at - 0.05)


func _process(delta: float) -> void:
	t += delta
	if phase == 0:
		var k := int((t - 0.2) / 0.38)
		var cd: Dictionary = Defs.CHARMS[res.id]
		# colour hint walks up through the rarities as the shakes go on
		var step := clampi(k - 1, 0, cd.r)
		hint_c = cc.lerp(Defs.CHARM_RARITY[step].c, 0.7)
		if t > 0.2 and fmod(t - 0.2, 0.38) < delta and t < open_at - 0.1:
			Sfx.play("capsule_shake", 1.0 + k * 0.06)
		if t >= open_at:
			_open()
	rays += delta
	queue_redraw()


func _open() -> void:
	phase = 1
	var cd: Dictionary = Defs.CHARMS[res.id]
	var c := get_global_rect().position + Vector2(310, 200)
	Sfx.play("capsule_open", 1.0 - cd.r * 0.04)
	if res.new:
		Sfx.play("charm_new", 1.0, -2.0)
	elif res.up:
		Sfx.play("level_up")
	main.fx.burst(c, rc, 40 + cd.r * 30, 380.0 + cd.r * 80.0, 1.1, true, 1.0 + cd.r * 0.2)
	main.fx.ring(c, rc, 30.0, 300.0 + cd.r * 60.0, 0.7, 5.0)
	if cd.r >= 3:
		main.fx.ring(c, Color.WHITE, 10.0, 420.0, 0.9, 3.0)
		main.screen_flash(rc, 0.25 + 0.1 * (cd.r - 3))
	_build_info()
	create_tween().tween_property(info, "modulate:a", 1.0, 0.3)


func _build_info() -> void:
	var cd: Dictionary = Defs.CHARMS[res.id]
	var tag := UI.label("", 15, UI.GREEN, "display", 800)
	if res.new:
		tag.text = "NEW CHARM"
		tag.add_theme_color_override("font_color", UI.GOLD)
	elif res.max:
		tag.text = "ALREADY MAXED  ·  GEMS REFUNDED"
		tag.add_theme_color_override("font_color", UI.CYAN)
	elif res.up:
		tag.text = "LEVEL UP!  NOW LEVEL %d" % res.lv
	else:
		tag.text = "DUPLICATE  ·  +XP"
		tag.add_theme_color_override("font_color", UI.DIM)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(tag)
	var nm := UI.label(cd.name, 36, rc.lerp(Color.WHITE, 0.25), "display", 900)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.glow(nm, rc, 0.45)
	info.add_child(nm)
	var sub := UI.label("%s  ·  %s" % [Defs.CHARM_RARITY[cd.r].name, Defs.TAGS[cd.tag].name], 15, Defs.TAGS[cd.tag].c, "body", 700)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_child(sub)
	var d := UI.label(Defs.charm_text(res.id, Game.charm_lv(res.id)), 15, UI.TEXT)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(560, 0)
	var dc := CenterContainer.new()
	dc.add_child(d)
	info.add_child(dc)
	if res.new and Game.board.find(res.id) < 0:
		var w := UI.label("Your board is full. Place it from the Charms screen.", 13, UI.FAINT)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_child(w)
	info.add_child(UI.gap(6))
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var again := UI.button("Open another   %s Gems" % UI.num(Game.capsule_cost(res.capsule)), cc, 15)
	again.custom_minimum_size = Vector2(250, 44)
	again.disabled = not Game.can_open(res.capsule)
	again.pressed.connect(func():
		main.close_modal()
		view._open(res.capsule))
	row.add_child(again)
	var done := UI.button("Done", UI.VIOLET, 15)
	done.custom_minimum_size = Vector2(130, 44)
	done.pressed.connect(func(): main.close_modal())
	row.add_child(done)
	info.add_child(row)


func _draw() -> void:
	draw_style_box(UI.box(Color(0.06, 0.045, 0.12, 0.92), Color(rc if phase == 1 else cc, 0.35), 22, 1), Rect2(Vector2.ZERO, size))
	var c := Vector2(310, 200)
	var cd: Dictionary = Defs.CHARMS[res.id]
	if phase == 0:
		var k := clampf(t / open_at, 0.0, 1.0)
		var sh := sin(t * 38.0) * (3.0 + k * 9.0) * (1.0 if fmod(t - 0.2, 0.38) < 0.22 else 0.15)
		var p := c + Vector2(sh, 0)
		# glow
		for i in 6:
			draw_circle(p, 150.0 - i * 14.0, Color(hint_c, 0.025 + k * 0.03))
		var rad := 92.0
		draw_circle(p, rad, Color(0.07, 0.06, 0.13))
		# top half tinted
		var pts := PackedVector2Array()
		for i in 33:
			var a := PI + PI * i / 32.0
			pts.append(p + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, Color(hint_c, 0.85))
		draw_circle(p + Vector2(-30, -42), 18, Color(1, 1, 1, 0.22))
		draw_arc(p, rad, 0, TAU, 64, Color(hint_c.lerp(Color.WHITE, 0.4), 0.9), 3.0)
		# seam with leaking light
		var seam := Color(hint_c.lerp(Color.WHITE, 0.6), 0.4 + k * 0.6)
		draw_line(p + Vector2(-rad, 0), p + Vector2(rad, 0), seam, 3.0 + k * 5.0)
		draw_circle(p, 18, Color(0.12, 0.1, 0.2))
		draw_arc(p, 18, 0, TAU, 24, seam, 3.0)
		if k > 0.6:
			for i in 5:
				var a := t * 0.8 + i * TAU / 5.0
				draw_line(p, p + Vector2(cos(a), sin(a) * 0.2) * (rad + 30.0 * k), Color(hint_c, 0.25 * k), 2.0)
	else:
		var age := t - open_at
		var s := minf(age / 0.35, 1.0)
		var e := 1.0 - pow(1.0 - s, 3.0)
		# god rays
		var n: int = 10 + cd.r * 4
		for i in n:
			var a: float = rays * 0.25 + i * TAU / n
			var l := 230.0 + 40.0 * sin(rays * 2.0 + i)
			var w := 0.07
			var poly := PackedVector2Array([c, c + Vector2(cos(a - w), sin(a - w)) * l, c + Vector2(cos(a + w), sin(a + w)) * l])
			draw_colored_polygon(poly, Color(rc, 0.07 * e))
		for i in 6:
			draw_circle(c, (130.0 - i * 16.0) * e, Color(rc, 0.05))
		# shell halves flying apart
		var off := 60.0 + age * 300.0
		var fade := clampf(1.0 - age * 2.0, 0.0, 1.0)
		if fade > 0.0:
			for side in [-1, 1]:
				var pts := PackedVector2Array()
				for i in 17:
					var a := (PI if side < 0 else 0.0) + PI * i / 16.0
					pts.append(c + Vector2(0, side * off) + Vector2(cos(a), sin(a)) * 92.0)
				draw_colored_polygon(pts, Color(cc, 0.6 * fade))
		var sz := 150.0 * e * (1.0 + 0.03 * sin(rays * 3.0))
		draw_texture_rect(icon_tex, Rect2(c - Vector2(sz, sz) / 2.0, Vector2(sz, sz)), false)
