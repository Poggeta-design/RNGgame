extends Control
## Slot machine: spins for free on a timer. Three of a kind gives a big buff.

var main
var reels := []
var spin_btn: Button
var timer_bar: ProgressBar
var result_label: Label
var result_sub: Label
var spinning := false
var pending := {}


class Reel extends Control:
	var symbol := 0
	var shown := 0
	var spinning := false
	var stop_at := 0.0
	var t := 0.0
	var tick_acc := 0.0
	var win := false
	var blur := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(170, 220)

	func start(target: int, delay: float) -> void:
		symbol = target
		spinning = true
		win = false
		stop_at = t + delay

	func _process(delta: float) -> void:
		t += delta
		if spinning:
			tick_acc += delta
			blur = 1.0
			if tick_acc > 0.05:
				tick_acc = 0.0
				shown = (shown + 1) % Data.SLOT_SYMBOLS.size()
			if t >= stop_at:
				spinning = false
				shown = symbol
				Sfx.play("reel", randf_range(0.9, 1.1), 0.0, 0.0)
		blur = move_toward(blur, 0.0, delta * 4.0)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var sym: Dictionary = Data.SLOT_SYMBOLS[shown]
		var col: Color = sym.color
		var border := col if win else Color(UI.GOLD, 0.4)
		draw_style_box(UI.box(Color("191c23"), border if win else Color(1, 1, 1, 0.08), 8, 2 if win else 1, 0.0, 0.0), r)
		var titled: bool = sym.id == "seven" or sym.id == "bar"
		var f := UI.font("title", 900) if titled else UI.font("body", 700)
		var fs := 54 if sym.id == "bar" else 96
		var g: String = sym.glyph
		var sz := f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var c := r.get_center()
		var yoff := sin(t * 40.0) * 18.0 * blur
		if blur > 0.2:
			draw_string(f, c + Vector2(-sz.x / 2.0, 34 + yoff - 40), g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, 0.2))
		draw_string(f, c + Vector2(-sz.x / 2.0, 34 + yoff), g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, 1.0 - blur * 0.4))
		var tf := UI.font("title", 700)
		var tsz := tf.get_string_size(sym.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(tf, Vector2(c.x - tsz.x / 2.0, r.end.y - 16), sym.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(col, 0.8))
		# drum shading: the reel darkens toward top and bottom like a real cylinder
		var bands := 10
		var bh := (size.y - 8.0) * 0.28 / bands
		for i in bands:
			var a := 0.55 * (1.0 - float(i) / bands)
			draw_rect(Rect2(4, 4 + i * bh, size.x - 8, bh + 1), Color(0, 0, 0, a * 0.5))
			draw_rect(Rect2(4, size.y - 4 - (i + 1) * bh, size.x - 8, bh + 1), Color(0, 0, 0, a * 0.5))
		# glass highlight and payline
		draw_rect(Rect2(10, size.y * 0.3, 3, size.y * 0.4), Color(1, 1, 1, 0.05))
		var pl := Color(border, 0.35 if not win else 0.8)
		draw_line(Vector2(4, c.y), Vector2(14, c.y), pl, 2.0)
		draw_line(Vector2(size.x - 14, c.y), Vector2(size.x - 4, c.y), pl, 2.0)


func setup(m) -> void:
	main = m
	var h := UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	var center := UI.vbox(14)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(center)
	var mp := PanelContainer.new()
	mp.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.02), Color.TRANSPARENT, 8, 0, 0.0, 30.0))
	mp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(mp)
	var v := UI.vbox(18)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	mp.add_child(v)
	var t := UI.title("★  LUCKY SEVENS  ★", 34, UI.GOLD)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var row := UI.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for i in 3:
		var r := Reel.new()
		row.add_child(r)
		reels.append(r)
	result_label = UI.label(" ", 38, UI.GOLD, "title", 900, true)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_label)
	result_sub = UI.label(" ", 18, UI.TEXT, "body", 700)
	result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(result_sub)
	timer_bar = UI.bar(UI.GOLD, 8)
	timer_bar.custom_minimum_size = Vector2(540, 8)
	timer_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(timer_bar)
	spin_btn = UI.button("SPIN", UI.GOLD, 24)
	spin_btn.custom_minimum_size = Vector2(260, 58)
	spin_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	spin_btn.add_theme_font_override("font", UI.font("title", 900))
	spin_btn.disabled = true
	v.add_child(spin_btn)
	var note := UI.label("The machine spins for free on its own timer. Watch it here for the full show.", 14, UI.DIM)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(note)
	# paytable
	var pp := UI.panel(UI.GOLD, 0.25)
	pp.custom_minimum_size = Vector2(330, 0)
	h.add_child(pp)
	var pv := UI.vbox(8)
	pp.add_child(pv)
	pv.add_child(UI.title("PAYOUTS", 18, UI.GOLD))
	for i in range(Data.SLOT_SYMBOLS.size() - 1, -1, -1):
		var s: Dictionary = Data.SLOT_SYMBOLS[i]
		var p: Dictionary = Data.SLOT_PAYOUTS[s.id]
		var r := UI.hbox(8)
		var gtxt: String = "BAR x3" if s.id == "bar" else "%s%s%s" % [s.glyph, s.glyph, s.glyph]
		var g := UI.label(gtxt, 15 if s.id == "bar" else 18, s.color, "body", 700)
		g.custom_minimum_size = Vector2(70, 0)
		r.add_child(g)
		var txt := ""
		match p.type:
			"coin": txt = "x%s Coins for %ds" % [Data._num(p.val), int(p.dur)]
			"luck": txt = "x%s Luck for %ds" % [Data._num(p.val), int(p.dur)]
			"chance": txt = "x%s triggers for %ds" % [Data._num(p.val), int(p.dur)]
			"combo": txt = "x%s combos for %ds" % [Data._num(p.val), int(p.dur)]
			"super": txt = "Next %d rolls trigger ALL modifiers" % int(p.val)
			"shards": txt = "Instant x%s Shards" % Data._num(p.val)
		var l := UI.label("%s\n%s" % [p.name, txt], 14, UI.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		pv.add_child(r)
	pv.add_child(UI.label("Any pair: x2 Coins for 15s", 14, UI.DIM))
	Game.slot_spun.connect(_on_spun)


func _on_spun(res: Dictionary) -> void:
	if not visible:
		return
	spinning = true
	pending = res
	result_label.text = " "
	result_sub.text = " "
	for i in 3:
		reels[i].start(res.reels[i], 0.7 + i * 0.45)
	await get_tree().create_timer(0.7 + 2 * 0.45 + 0.1).timeout
	spinning = false
	_show_result(res)


func _show_result(res: Dictionary) -> void:
	if res.match == 3:
		var sym: Dictionary = Data.SLOT_SYMBOLS[res.reels[0]]
		for r in reels:
			r.win = true
		result_label.text = res.name.to_upper()
		result_label.add_theme_color_override("font_color", sym.color)
		UI.set_glow(result_label, sym.color, 0.8)
		result_sub.text = "THREE OF A KIND!"
		Sfx.play("jackpot" if sym.id == "seven" else "combo")
		main.fx.burst(result_label.global_position + result_label.size / 2.0, sym.color, 160, 650.0, 1.3)
		if Game.settings.shake:
			main.shake = 10.0
	elif res.match == 2:
		result_label.text = "PAIR"
		result_label.add_theme_color_override("font_color", UI.GOLD)
		result_sub.text = "x2 Coins for 15s"
		Sfx.play("coin")
	else:
		result_label.text = "NO LUCK"
		result_label.add_theme_color_override("font_color", UI.FAINT)
		result_sub.text = " "


func refresh() -> void:
	var iv := Game.slot_interval()
	timer_bar.max_value = iv
	timer_bar.value = iv - Game.slots.timer
	spin_btn.text = "SPINNING..." if spinning else "NEXT SPIN IN %ds" % int(ceil(Game.slots.timer))
	if not spinning:
		for i in 3:
			if not reels[i].spinning:
				reels[i].shown = Game.slots.reels[i]
