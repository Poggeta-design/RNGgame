extends Control
## Wheel of Destiny: you choose what each segment does, the wheel picks one.
## Every landing adds a stack that lasts for the rest of the run.

var main
var wheel_ctl: Control
var stacks_box: VBoxContainer
var timer_bar: ProgressBar
var timer_label: Label
var result_label: Label
var angle := 0.0
var target_angle := 0.0
var spin_from := 0.0
var spin_t := 1.0
var spin_dur := 3.0
var queue := []
var hover_seg := -1
var t := 0.0


func setup(m) -> void:
	main = m
	var h := UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	var center := UI.vbox(10)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(center)
	var tp := UI.panel(UI.ORANGE, 0.35)
	center.add_child(tp)
	var tv := UI.vbox(6)
	tp.add_child(tv)
	var th := UI.hbox()
	th.add_child(UI.title("WHEEL OF DESTINY", 24, UI.ORANGE))
	th.add_child(UI.spacer())
	timer_label = UI.label("", 17, UI.ORANGE, "body", 700)
	th.add_child(timer_label)
	tv.add_child(th)
	var d := UI.label("Click a segment to change what it gives. The wheel spins on its own; each landing adds a stack that lasts until your next reset.", 15, UI.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(d)
	timer_bar = UI.bar(UI.ORANGE, 8)
	tv.add_child(timer_bar)
	wheel_ctl = Control.new()
	wheel_ctl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wheel_ctl.mouse_filter = Control.MOUSE_FILTER_STOP
	wheel_ctl.draw.connect(_draw_wheel)
	wheel_ctl.gui_input.connect(_on_input)
	center.add_child(wheel_ctl)
	result_label = UI.label(" ", 30, UI.ORANGE, "title", 900, true)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(result_label)
	var sp := UI.panel(UI.ORANGE, 0.25)
	sp.custom_minimum_size = Vector2(320, 0)
	h.add_child(sp)
	var sv := UI.vbox(8)
	sp.add_child(sv)
	sv.add_child(UI.title("STACKS THIS RUN", 18, UI.ORANGE))
	stacks_box = UI.vbox(6)
	sv.add_child(stacks_box)
	sv.add_child(UI.spacer())
	var legend := UI.vbox(4)
	sv.add_child(legend)
	legend.add_child(UI.title("SEGMENT TYPES", 14, UI.DIM))
	for k in Data.WHEEL_ORDER:
		var w: Dictionary = Data.WHEEL_TYPES[k]
		legend.add_child(UI.label("%s: %s" % [w.name, w.desc], 13, w.color))
	Game.wheel_spun.connect(_on_spun)


func _seg_count() -> int:
	Game.ensure_wheel_size()
	return Game.wheel.segments.size()


func _on_spun(res: Dictionary) -> void:
	if not visible:
		return
	queue.append(res)
	if spin_t >= 1.0:
		_start_next()


func _start_next() -> void:
	if queue.is_empty():
		return
	var res: Dictionary = queue.pop_front()
	var n := _seg_count()
	var seg := TAU / n
	# pointer is at the top (-PI/2); segment i spans [i*seg, (i+1)*seg) from angle
	var want: float = -PI / 2.0 - (res.index + 0.5) * seg + randf_range(-0.3, 0.3) * seg
	var base := angle - fmod(angle, TAU)
	target_angle = base + TAU * 4.0 + fposmod(want, TAU)
	while target_angle < angle + TAU * 3.0:
		target_angle += TAU
	spin_from = angle
	spin_t = 0.0
	spin_dur = 3.2 if res.depth == 0 else 2.0
	result_label.text = " "
	set_meta("pending", res)


func _process(delta: float) -> void:
	t += delta
	if not visible:
		return
	if spin_t < 1.0:
		var prev := angle
		spin_t = minf(1.0, spin_t + delta / spin_dur)
		var e := 1.0 - pow(1.0 - spin_t, 4.0)
		angle = lerpf(spin_from, target_angle, e)
		var n := _seg_count()
		if int(prev / (TAU / n)) != int(angle / (TAU / n)):
			Sfx.play("tick", 1.0 + (1.0 - spin_t) * 0.5, -6.0, 0.02)
		if spin_t >= 1.0:
			var res: Dictionary = get_meta("pending", {})
			if not res.is_empty():
				var w: Dictionary = Data.WHEEL_TYPES[res.type]
				result_label.text = w.name.to_upper() + ("  ·  RESPIN!" if res.type == "respin" else "  +1 STACK")
				result_label.add_theme_color_override("font_color", w.color)
				UI.set_glow(result_label, w.color, 0.7)
				Sfx.play("unlock")
				main.fx.burst(wheel_ctl.global_position + wheel_ctl.size / 2.0, w.color, 80, 500.0)
			_start_next.call_deferred()
	wheel_ctl.queue_redraw()


func _on_input(e: InputEvent) -> void:
	var c := wheel_ctl.size / 2.0
	var r := minf(wheel_ctl.size.x, wheel_ctl.size.y) * 0.45
	if e is InputEventMouseMotion:
		var d: Vector2 = e.position - c
		hover_seg = -1
		if d.length() < r and d.length() > r * 0.2:
			var n := _seg_count()
			var a := fposmod(d.angle() - angle, TAU)
			hover_seg = int(a / (TAU / n)) % n
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if hover_seg >= 0 and spin_t >= 1.0:
			Game.cycle_segment(hover_seg)
			Sfx.play("tick", 1.2)


func _draw_wheel() -> void:
	var c := wheel_ctl.size / 2.0
	var r := minf(wheel_ctl.size.x, wheel_ctl.size.y) * 0.45
	var n := _seg_count()
	var seg := TAU / n
	var f := UI.font("title", 800)
	for i in 10:
		wheel_ctl.draw_circle(c, r * (1.04 + i * 0.03), Color(UI.ORANGE, 0.0))
	for i in n:
		var type: String = Game.wheel.segments[i]
		var w: Dictionary = Data.WHEEL_TYPES[type]
		var col: Color = w.color
		var a0 := angle + i * seg
		var pts := PackedVector2Array([c])
		for k in 25:
			pts.append(c + Vector2.from_angle(a0 + seg * k / 24.0) * r)
		var lit := i == hover_seg and spin_t >= 1.0
		var fill := Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 0.95)
		if i % 2 == 1:
			fill = fill.darkened(0.25)
		if lit:
			fill = fill.lightened(0.25)
		if spin_t >= 1.0 and Game.wheel.last == i:
			fill = fill.lightened(0.15 + 0.1 * sin(t * 6.0))
		wheel_ctl.draw_colored_polygon(pts, fill)
		wheel_ctl.draw_line(c, c + Vector2.from_angle(a0) * r, Color(0.03, 0.05, 0.11, 1.0), 2.0, true)
		# label
		var mid := a0 + seg / 2.0
		var lp := c + Vector2.from_angle(mid) * r * 0.64
		var txt: String = w.name.to_upper()
		var fs := 15 if n <= 8 else 12
		var sz := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		# keep labels readable: text on the lower half is turned the other way up
		var rot := mid + PI / 2.0
		if fposmod(mid, TAU) < PI:
			rot = mid - PI / 2.0
		wheel_ctl.draw_set_transform(lp, rot, Vector2.ONE)
		wheel_ctl.draw_string(f, Vector2(-sz.x / 2.0, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.3))
		wheel_ctl.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	wheel_ctl.draw_arc(c, r, 0, TAU, 96, Color(UI.ORANGE, 0.6), 2.0, true)
	for i in n * 2:
		var a := angle + i * seg / 2.0
		wheel_ctl.draw_circle(c + Vector2.from_angle(a) * (r - 8), 3.5, Color(1, 0.9, 0.6, 0.6 + 0.4 * sin(t * 4.0 + i)))
	# hub
	wheel_ctl.draw_circle(c, r * 0.17, Color(0.04, 0.06, 0.13, 1.0))
	wheel_ctl.draw_arc(c, r * 0.17, 0, TAU, 48, UI.ORANGE, 3.0, true)
	var hub := "✺"
	var hf := UI.font("body", 700)
	var hs := hf.get_string_size(hub, HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
	wheel_ctl.draw_string(hf, c + Vector2(-hs.x / 2.0, 14), hub, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, UI.ORANGE)
	# pointer at top
	var tip := c + Vector2(0, -r + 18)
	var ptr := PackedVector2Array([tip, c + Vector2(-16, -r - 22), c + Vector2(16, -r - 22)])
	wheel_ctl.draw_colored_polygon(ptr, Color.WHITE)
	wheel_ctl.draw_polyline(PackedVector2Array([ptr[0], ptr[1], ptr[2], ptr[0]]), UI.ORANGE, 2.0, true)


func refresh() -> void:
	var iv := Game.wheel_interval()
	timer_bar.max_value = iv
	timer_bar.value = iv - Game.wheel.timer
	timer_label.text = "Next spin in %ds" % int(ceil(Game.wheel.timer))
	for ch in stacks_box.get_children():
		ch.queue_free()
	var wp := N.val(Game.stat("wheel_power"))
	var any := false
	for k in Data.WHEEL_ORDER:
		var n: int = Game.wheel.stacks.get(k, 0)
		if n <= 0:
			continue
		any = true
		var w: Dictionary = Data.WHEEL_TYPES[k]
		var eff := ""
		match k:
			"coins": eff = N.fmt_mult(n * N.log10(1.0 + wp)) + " Coins"
			"luck": eff = N.fmt_mult(n * N.log10(1.0 + 0.05 * wp)) + " Luck"
			"chance": eff = N.fmt_mult(n * N.log10(1.0 + 0.05 * wp)) + " triggers"
			"combo": eff = N.fmt_mult(n * N.log10(1.0 + 0.5 * wp)) + " combos"
			"shards": eff = N.fmt_mult(n * N.log10(1.0 + wp)) + " Shards"
			"fortune": eff = N.fmt_mult(n * N.log10(1.0 + 0.25 * wp)) + " Fortune"
		stacks_box.add_child(UI.label("%s ×%d   %s" % [w.name, n, eff], 16, w.color, "body", 700))
	if not any:
		stacks_box.add_child(UI.label("No stacks yet.", 15, UI.DIM))


func on_show() -> void:
	refresh()
