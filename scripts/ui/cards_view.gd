extends Control
## Cards table: every N rolls a 5-card hand is dealt. Hold cards, draw once,
## and the poker hand gives a timed Coin multiplier.

var main
var card_nodes := []
var state_label: Label
var timer_bar: ProgressBar
var progress_bar: ProgressBar
var progress_label: Label
var draw_btn: Button
var result_label: Label
var result_sub: Label
var table_rows := []
var shown_state := ""


class CardFace extends Control:
	var card := {}
	var held := false
	var face_up := false
	var flip := 1.0
	var hover := false
	var t := 0.0

	func _ready() -> void:
		custom_minimum_size = Vector2(150, 215)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): hover = true)
		mouse_exited.connect(func(): hover = false)

	func _process(delta: float) -> void:
		t += delta
		flip = move_toward(flip, 1.0, delta * 5.0)
		queue_redraw()

	func _draw() -> void:
		var lift := -18.0 if held else (-5.0 if hover and face_up else 0.0)
		var w := size.x * absf(cos((1.0 - flip) * PI / 2.0))
		var r := Rect2(Vector2((size.x - w) / 2.0, 10 + lift), Vector2(w, size.y - 20))
		if not face_up or card.is_empty():
			draw_style_box(UI.box(Color(0.12, 0.03, 0.2, 0.95), Color(UI.MAGENTA, 0.6), 12, 2, 0.0, 0.0), r)
			var c := r.get_center()
			for i in 4:
				draw_arc(c, 18.0 + i * 12.0, t + i, t + i + PI, 24, Color(UI.MAGENTA, 0.35 - i * 0.06), 2.0, true)
			return
		var col: Color = Data.SUIT_COLORS[card.s]
		var sb := UI.box(Color(0.06, 0.02, 0.11, 0.98), col if held else Color(col, 0.6), 12, 3 if held else 2, 18.0 if held else 6.0, 0.0)
		draw_style_box(sb, r)
		if w < 40.0:
			return
		var f := UI.font("title", 800)
		var rank := Data.rank_str(card.r)
		var suit: String = Data.SUITS[card.s]
		draw_string(f, r.position + Vector2(12, 36), rank, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, col)
		draw_string(UI.font("body", 700), r.position + Vector2(12, 62), suit, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
		var big := UI.font("body", 700)
		var sz := big.get_string_size(suit, HORIZONTAL_ALIGNMENT_LEFT, -1, 84)
		draw_string(big, r.get_center() + Vector2(-sz.x / 2.0, 34), suit, HORIZONTAL_ALIGNMENT_LEFT, -1, 84, Color(col, 0.9))
		if held:
			var ht := "HELD"
			var hs := f.get_string_size(ht, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			draw_string(f, Vector2(r.get_center().x - hs.x / 2.0, r.end.y - 14), ht, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.GOLD)


func setup(m) -> void:
	main = m
	var h := UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	var center := UI.vbox(14)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(center)
	var tp := UI.panel(UI.RED, 0.35)
	center.add_child(tp)
	var tv := UI.vbox(8)
	tp.add_child(tv)
	var th := UI.hbox()
	th.add_child(UI.title("THE TABLE", 24, UI.RED))
	th.add_child(UI.spacer())
	state_label = UI.label("", 18, UI.TEXT, "body", 700)
	th.add_child(state_label)
	tv.add_child(th)
	var desc := UI.label("A hand is dealt every few rolls. Click cards to HOLD them, then DRAW to replace the rest. Your poker hand powers up your Coins for a while.", 15, UI.DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tv.add_child(desc)
	var ph := UI.hbox(10)
	progress_label = UI.label("", 15, UI.RED, "body", 700)
	progress_label.custom_minimum_size = Vector2(190, 0)
	ph.add_child(progress_label)
	progress_bar = UI.bar(UI.RED, 10)
	progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(progress_bar)
	tv.add_child(ph)
	var felt := UI.panel(UI.RED, 0.2, 20.0)
	felt.add_theme_stylebox_override("panel", UI.box(Color(0.1, 0.01, 0.07, 0.8), Color(UI.RED, 0.3), 24, 1, 0.0, 24.0))
	felt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(felt)
	var fv := UI.vbox(16)
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	felt.add_child(fv)
	var row := UI.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	fv.add_child(row)
	for i in 5:
		var c := CardFace.new()
		c.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				if Game.cards.state == "dealt":
					Game.toggle_hold(i)
					Sfx.play("card", 1.2))
		row.add_child(c)
		card_nodes.append(c)
	timer_bar = UI.bar(UI.GOLD, 6)
	timer_bar.custom_minimum_size = Vector2(500, 6)
	timer_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fv.add_child(timer_bar)
	draw_btn = UI.button("DRAW", UI.GOLD, 22)
	draw_btn.custom_minimum_size = Vector2(240, 54)
	draw_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	draw_btn.add_theme_font_override("font", UI.font("title", 800))
	draw_btn.pressed.connect(func():
		Game.draw_hand())
	fv.add_child(draw_btn)
	result_label = UI.label(" ", 40, UI.RED, "title", 900, true)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(result_label)
	result_sub = UI.label(" ", 18, UI.TEXT, "body", 700)
	result_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fv.add_child(result_sub)
	# pay table
	var pp := UI.panel(UI.GOLD, 0.25)
	pp.custom_minimum_size = Vector2(300, 0)
	h.add_child(pp)
	var pv := UI.vbox(6)
	pp.add_child(pv)
	pv.add_child(UI.title("PAY TABLE", 18, UI.GOLD))
	for i in range(Data.HAND_NAMES.size() - 1, -1, -1):
		var r := UI.hbox()
		var n := UI.label(Data.HAND_NAMES[i], 16, UI.TEXT, "body", 600)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(n)
		var v := UI.label("", 16, UI.GOLD, "body", 700)
		r.add_child(v)
		pv.add_child(r)
		table_rows.append({"i": i, "name": n, "val": v})
	pv.add_child(UI.spacer())
	var tip := UI.label("Upgrade hands in the Fortune and Fate trees: faster deals, bigger multipliers, longer buffs, and auto-play.", 13, UI.DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(tip)
	Game.hand_dealt.connect(_on_dealt)
	Game.hand_resolved.connect(_on_resolved)


func _on_dealt() -> void:
	if not visible:
		return
	Sfx.play("card", 1.0, 0.0, 0.0)
	for i in card_nodes.size():
		var c: CardFace = card_nodes[i]
		c.flip = -0.2 * i
		c.face_up = true


func _on_resolved(res: Dictionary) -> void:
	if not visible:
		return
	result_label.text = Data.HAND_NAMES[res.rank].to_upper()
	var col: Color = [UI.DIM, UI.TEXT, UI.CYAN, UI.GREEN, UI.GOLD, UI.MAGENTA, UI.ORANGE, UI.RED, UI.PURPLE, Color.WHITE][res.rank]
	result_label.add_theme_color_override("font_color", col)
	UI.set_glow(result_label, col, 0.7)
	result_sub.text = "%s Coins for %ds" % [N.fmt_mult(N.log10(res.mult)), int(Game.stat("hand_dur"))]
	result_label.pivot_offset = result_label.size / 2.0
	result_label.scale = Vector2(1.3, 1.3)
	create_tween().tween_property(result_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	main.fx.burst(result_label.global_position + result_label.size / 2.0, col, 30 + res.rank * 15, 420.0)


func refresh() -> void:
	var c: Dictionary = Game.cards
	var dealt: bool = c.state == "dealt"
	progress_bar.max_value = Game.hand_need()
	progress_bar.value = Game.hand_need() if dealt else c.progress
	progress_label.text = "HAND READY!" if dealt else "Next hand: %d / %d rolls" % [c.progress, Game.hand_need()]
	var hand: Array = c.hand if dealt else c.last.get("hand", [])
	for i in 5:
		var cf: CardFace = card_nodes[i]
		if i < hand.size():
			cf.card = hand[i]
			cf.face_up = true
		else:
			cf.face_up = false
		cf.held = dealt and c.held[i]
	draw_btn.disabled = not dealt
	draw_btn.text = "DRAW" if dealt else "WAITING..."
	timer_bar.visible = dealt
	timer_bar.max_value = 12.0
	timer_bar.value = c.timer
	if dealt:
		var cur := Game.eval_hand(c.hand)
		state_label.text = "Holding: %s  ·  auto-plays in %ds" % [Data.HAND_NAMES[cur], int(ceil(c.timer))]
	else:
		var buff_left := 0.0
		for b in Game.buffs:
			if b.id == "cards":
				buff_left = b.until - Game.time
		state_label.text = ("Buff active: %ds left" % int(buff_left)) if buff_left > 0.0 else "Roll to fill the deal meter"
		if c.last.is_empty():
			result_label.text = " "
			result_sub.text = " "
	var hm := N.val(Game.stat("hand_mult"))
	for r in table_rows:
		r.val.text = N.fmt_mult(N.log10(Data.HAND_MULTS[r.i] * hm))
		var best: int = Game.life.best_hand
		r.name.add_theme_color_override("font_color", UI.TEXT if r.i <= best else UI.DIM)


func on_show() -> void:
	refresh()
	if not Game.cards.last.is_empty() and Game.cards.state != "dealt":
		var res: Dictionary = Game.cards.last
		result_label.text = Data.HAND_NAMES[res.rank].to_upper()
		result_sub.text = "%s Coins" % N.fmt_mult(N.log10(res.mult))
