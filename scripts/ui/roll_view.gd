extends Control
## The main Roll screen: orb, last result, modifiers, odds and roll log.

var main
var orb
var tier_label: Label
var gain_label: Label
var combo_label: Label
var mods_grid: GridContainer
var mod_chips := {}
var odds_box: VBoxContainer
var odds_rows := []
var luck_label: Label
var streak_bar: ProgressBar
var streak_label: Label
var battery_box: Control
var battery_bar: ProgressBar
var log_box: VBoxContainer
var auto_btn: Button
var roll_btn: Button
var info_label: Label
var cards_bar: ProgressBar
var cards_box: Control
var cards_label: Label
var run_label: Label
var run_bar: ProgressBar
var run_hint: Label
var visual_acc := 0.0
var best_vals := {}
var pending_visual: Dictionary = {}


func setup(m) -> void:
	main = m
	var h := UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	# ---- left column: odds + streak
	var left := UI.vbox(12)
	left.custom_minimum_size = Vector2(300, 0)
	h.add_child(left)
	var op := UI.panel(UI.CYAN, 0.3)
	left.add_child(op)
	var ov := UI.vbox(6)
	op.add_child(ov)
	var oh := UI.hbox()
	oh.add_child(UI.title("ODDS", 18, UI.CYAN))
	oh.add_child(UI.spacer())
	luck_label = UI.label("Luck x1.00", 16, UI.GREEN, "body", 700, true)
	oh.add_child(luck_label)
	ov.add_child(oh)
	odds_box = UI.vbox(3)
	ov.add_child(odds_box)
	for i in Data.TIERS.size():
		var row := UI.hbox(6)
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(6, 18)
		dot.color = Data.TIERS[i].color
		row.add_child(dot)
		var name := UI.label(Data.TIERS[i].name, 16, Data.TIERS[i].color, "body", 600)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		var val := UI.label("", 15, UI.DIM, "body", 600)
		row.add_child(val)
		odds_box.add_child(row)
		odds_rows.append({"row": row, "name": name, "val": val, "dot": dot})
	var sp := UI.panel(UI.GREEN, 0.3)
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(sp)
	var sv := UI.vbox(6)
	sp.add_child(sv)
	var sh := UI.hbox()
	sh.add_child(UI.title("STREAK", 16, UI.GREEN))
	sh.add_child(UI.spacer())
	streak_label = UI.label("0", 16, UI.GREEN, "body", 700)
	sh.add_child(streak_label)
	sv.add_child(sh)
	streak_bar = UI.bar(UI.GREEN, 10)
	sv.add_child(streak_bar)
	var hint := UI.label("Any modifier trigger keeps the streak alive. +5% Coins per streak.", 13, UI.DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(hint)
	battery_box = UI.vbox(4)
	var bh := UI.hbox()
	bh.add_child(UI.title("BATTERY", 14, UI.CYAN))
	battery_box.add_child(bh)
	battery_bar = UI.bar(UI.CYAN, 8)
	battery_box.add_child(battery_bar)
	sv.add_child(battery_box)
	cards_box = UI.vbox(4)
	var ch := UI.hbox()
	ch.add_child(UI.title("NEXT HAND", 14, UI.RED))
	ch.add_child(UI.spacer())
	cards_label = UI.label("", 14, UI.RED)
	ch.add_child(cards_label)
	cards_box.add_child(ch)
	cards_bar = UI.bar(UI.RED, 8)
	cards_box.add_child(cards_bar)
	sv.add_child(cards_box)
	sv.add_child(UI.spacer())
	# this run's highlights: something to chase inside a run
	var bp := UI.vbox(4)
	var sepl := HSeparator.new()
	sepl.add_theme_stylebox_override("separator", UI.box(UI.LINE, Color.TRANSPARENT, 0, 0, 0.0, 0.0))
	bp.add_child(sepl)
	bp.add_child(UI.title("RUN HIGHLIGHTS", 14, UI.GOLD))
	for pair in [["tier", "Best roll"], ["hit", "Biggest hit"], ["combo", "Best combo"], ["rolls", "Rolls"]]:
		var row := UI.hbox(6)
		var k := UI.label(pair[1], 14, UI.DIM)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		var v := UI.label("-", 14, Color.WHITE, "body", 700)
		row.add_child(v)
		bp.add_child(row)
		best_vals[pair[0]] = v
	sv.add_child(bp)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	sv.add_child(gap)
	var rh := UI.hbox()
	rh.add_child(UI.title("THIS RUN", 14, UI.PURPLE))
	rh.add_child(UI.spacer())
	run_label = UI.label("", 14, UI.PURPLE, "body", 700)
	rh.add_child(run_label)
	sv.add_child(rh)
	run_bar = UI.bar(UI.PURPLE, 8)
	sv.add_child(run_bar)
	run_hint = UI.label("", 13, UI.DIM)
	run_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(run_hint)

	# ---- center: orb + result + modifiers
	var center := UI.vbox(8)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.custom_minimum_size = Vector2(200, 0)
	center.clip_contents = true
	h.add_child(center)
	tier_label = UI.label("READY", 52, UI.TEXT, "title", 800, true)
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(tier_label)
	gain_label = UI.label("Click the orb or press SPACE", 22, UI.DIM, "title", 700)
	gain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gain_label.clip_text = true
	center.add_child(gain_label)
	combo_label = UI.label(" ", 18, UI.MAGENTA, "body", 700, true)
	combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	combo_label.max_lines_visible = 2
	combo_label.custom_minimum_size = Vector2(200, 48)
	combo_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	center.add_child(combo_label)
	orb = load("res://scripts/ui/orb.gd").new()
	orb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	orb.custom_minimum_size = Vector2(300, 300)
	orb.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			main.manual_roll())
	center.add_child(orb)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	roll_btn = UI.button("ROLL", UI.MAGENTA, 24)
	roll_btn.custom_minimum_size = Vector2(220, 56)
	roll_btn.add_theme_font_override("font", UI.font("title", 800))
	roll_btn.pressed.connect(func(): main.manual_roll())
	row.add_child(roll_btn)
	auto_btn = UI.button("AUTO: ON", UI.CYAN, 16)
	auto_btn.custom_minimum_size = Vector2(170, 56)
	auto_btn.pressed.connect(func():
		Game.settings.auto_on = not Game.settings.auto_on
		Sfx.play("tick"))
	row.add_child(auto_btn)
	center.add_child(row)
	info_label = UI.label("", 14, UI.DIM)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(info_label)
	var mp := UI.panel(UI.MAGENTA, 0.25, 10.0)
	center.add_child(mp)
	var mv := UI.vbox(6)
	mp.add_child(mv)
	mv.add_child(UI.title("MODIFIERS", 14, UI.MAGENTA))
	mods_grid = GridContainer.new()
	mods_grid.columns = 6
	mods_grid.add_theme_constant_override("h_separation", 6)
	mods_grid.add_theme_constant_override("v_separation", 6)
	mv.add_child(mods_grid)

	# ---- right: roll log
	var rp := UI.panel(UI.GOLD, 0.25)
	rp.custom_minimum_size = Vector2(290, 0)
	h.add_child(rp)
	var rv := UI.vbox(6)
	rp.add_child(rv)
	rv.add_child(UI.title("ROLL LOG", 18, UI.GOLD))
	log_box = UI.vbox(2)
	rv.add_child(log_box)
	main.revealed.connect(_on_rolled)


func orb_global_center() -> Vector2:
	return orb.global_position + orb.size / 2.0


func _rebuild_mods() -> void:
	var owned: Array = Game.owned_mods()
	if owned.size() == mod_chips.size():
		return
	for c in mods_grid.get_children():
		c.queue_free()
	mod_chips.clear()
	for id in owned:
		var m: Dictionary = Data.MODS[id]
		var col: Color = Data.TAGS[m.tag]
		var chip := PanelContainer.new()
		chip.custom_minimum_size = Vector2(118, 0)
		chip.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.03), Color.TRANSPARENT, 4, 0, 0.0, 6.0))
		var v := UI.vbox(0)
		var n := UI.label(m.name, 13, col, "body", 700)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var c := UI.label("", 11, UI.DIM)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(c)
		chip.add_child(v)
		chip.tooltip_text = "%s  [%s]\n%s" % [m.name, m.tag, m.desc]
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		mods_grid.add_child(chip)
		mod_chips[id] = {"chip": chip, "chance": c, "col": col}
	if owned.is_empty():
		var l := UI.label("None yet. Unlock modifiers in the TREE.", 14, UI.DIM)
		mods_grid.add_child(l)


func charge_up(dur: float, col: Color) -> void:
	orb.charge_up(dur, col)


func _on_rolled(r: Dictionary, show: bool = true) -> void:
	if not visible:
		return
	if not show:
		_add_log(r, false)
		return
	# fast auto-rolls: throttle the heavy visuals, but always show manual and big rolls
	var important: bool = r.manual or r.tier >= 3 or r.count >= 3
	visual_acc += 1.0
	if not important and visual_acc < 2.0:
		_add_log(r, false)
		return
	visual_acc = 0.0
	_show_result(r)
	_add_log(r, true)


func _show_result(r: Dictionary) -> void:
	var tier: int = r.tier
	var col := Data.tier_color(tier, Time.get_ticks_msec() / 1000.0)
	tier_label.text = Data.TIERS[tier].name.to_upper()
	tier_label.add_theme_color_override("font_color", col)
	UI.set_glow(tier_label, col, 0.5 + minf(tier, 8) * 0.06)
	tier_label.pivot_offset = tier_label.size / 2.0
	tier_label.scale = Vector2(1.0 + minf(tier, 8) * 0.03 + 0.08, 1.0 + minf(tier, 8) * 0.03 + 0.08)
	create_tween().tween_property(tier_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if N.is_zero(r.coins):
		gain_label.text = "no payout"
		gain_label.add_theme_color_override("font_color", UI.FAINT)
	else:
		gain_label.text = "+%s Coins" % N.fmt(r.coins)
		if not N.is_zero(r.shards):
			gain_label.text += "   +%s Shards" % N.fmt(r.shards)
		gain_label.add_theme_color_override("font_color", UI.GOLD)
	var bits := []
	if r.super:
		bits.append("SUPERNOVA ROLL")
	if r.combo != "":
		bits.append("%s COMBO %s" % [r.combo, N.fmt_mult(r.combo_mult)])
	for s in r.synergies:
		bits.append("%s x%s" % [s.name, Data._num(s.mult)])
	combo_label.text = "  ·  ".join(bits) if not bits.is_empty() else " "
	orb.hit(tier, minf(r.count * 0.12 + tier * 0.08, 1.2))
	for id in r.fired:
		if mod_chips.has(id):
			var chip: PanelContainer = mod_chips[id].chip
			var c: Color = mod_chips[id].col
			chip.add_theme_stylebox_override("panel", UI.box(Color(c, 0.18), Color.TRANSPARENT, 4, 0, 0.0, 6.0))
			chip.pivot_offset = chip.size / 2.0
			chip.scale = Vector2(1.12, 1.12)
			var tw := chip.create_tween()
			tw.tween_property(chip, "scale", Vector2.ONE, 0.2)
			tw.tween_interval(0.25)
			tw.tween_callback(func():
				chip.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.03), Color.TRANSPARENT, 4, 0, 0.0, 6.0)))


func _add_log(r: Dictionary, _shown: bool) -> void:
	var tier: int = r.tier
	if not r.manual and tier < 2 and r.count < 2:
		return  # keep the log readable during auto-roll
	var row := UI.hbox(6)
	var col := Data.tier_color(tier, Time.get_ticks_msec() / 1000.0)
	var n := UI.label(Data.TIERS[tier].name, 15, col, "body", 700)
	n.custom_minimum_size = Vector2(92, 0)
	row.add_child(n)
	var g := UI.label("+" + N.fmt(r.coins), 15, UI.GOLD, "body", 600)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(g)
	if r.count >= 2:
		row.add_child(UI.label("%dx" % r.count, 14, UI.MAGENTA, "body", 700))
	log_box.add_child(row)
	log_box.move_child(row, 0)
	while log_box.get_child_count() > 22:
		var last := log_box.get_child(log_box.get_child_count() - 1)
		log_box.remove_child(last)
		last.queue_free()


func refresh() -> void:
	_rebuild_mods()
	var luck := Game.luck_now()
	luck_label.text = "Luck %s" % N.fmt_mult(N.log10(luck))
	var odds: Array = Game.tier_odds(luck)
	var shown_to := mini(Game.life.best_tier + 2, Data.TIERS.size() - 1)
	for i in odds_rows.size():
		var o: Dictionary = odds_rows[i]
		if i <= shown_to:
			o.name.text = Data.TIERS[i].name
			o.val.text = UI.pct(odds[i])
			o.name.add_theme_color_override("font_color", Data.tier_color(i, Time.get_ticks_msec() / 1000.0))
		else:
			o.name.text = "???"
			o.val.text = ""
			o.name.add_theme_color_override("font_color", UI.FAINT)
		o.dot.color = Data.tier_color(i, Time.get_ticks_msec() / 1000.0) if i <= shown_to else UI.FAINT
	var cap := Game.stat("streak_cap")
	streak_bar.max_value = cap
	streak_bar.value = minf(Game.streak, cap)
	streak_label.text = "%d  (x%.2f)" % [Game.streak, 1.0 + 0.05 * minf(Game.streak, cap)]
	battery_box.visible = Game.has_mod("battery")
	battery_bar.max_value = Game.charge_need()
	battery_bar.value = Game.charge
	orb.charge_frac = float(Game.charge) / Game.charge_need() if Game.has_mod("battery") else 0.0
	cards_box.visible = Game.stat("cards") > 0.0
	if cards_box.visible:
		cards_bar.max_value = Game.hand_need()
		cards_bar.value = Game.cards.progress
		cards_label.text = "HAND READY" if Game.cards.state == "dealt" else "%d / %d rolls" % [Game.cards.progress, Game.hand_need()]
	var rps := Game.auto_rps()
	auto_btn.visible = rps > 0.0
	auto_btn.text = ("AUTO: ON  %.1f/s" % rps) if Game.settings.auto_on else "AUTO: OFF"
	for id in mod_chips:
		mod_chips[id].chance.text = "always" if Data.MODS[id].kind == "charge" else UI.pct(Game.mod_chance(id))
	var bt: int = Game.run.best_tier
	best_vals.tier.text = Data.TIERS[bt].name if Game.run.rolls > 0 else "-"
	best_vals.tier.add_theme_color_override("font_color", Data.tier_color(bt, Time.get_ticks_msec() / 1000.0))
	best_vals.hit.text = "+" + N.fmt(Game.run.best_roll) if not N.is_zero(Game.run.best_roll) else "-"
	best_vals.combo.text = "%d modifiers" % Game.run.best_combo if Game.run.best_combo > 0 else "-"
	best_vals.rolls.text = N.fmt(N.log10(maxf(1.0, Game.run.rolls))) if Game.run.rolls >= 1000 else str(Game.run.rolls)
	var req: float = Game.LAYERS[0].req
	run_label.text = "%s Coins  ·  %s" % [N.fmt(Game.run.coins), N.fmt_time(Game.run.time)]
	run_bar.max_value = 1.0
	run_bar.value = clampf(maxf(Game.run.coins, 0.0) / req, 0.0, 1.0)
	if Game.can_prestige(0):
		run_hint.text = "Cash Out ready: +%s Fortune (PRESTIGE tab)" % N.fmt(Game.prestige_gain(0))
		run_hint.add_theme_color_override("font_color", UI.PURPLE)
	else:
		run_hint.text = "Earn %s Coins in one run to unlock Cash Out." % N.fmt(req)
		run_hint.add_theme_color_override("font_color", UI.DIM)
	info_label.text = "Coin bonus %s   ·   Modifier power %.2f   ·   Combo bonus %s" % [
		N.fmt_mult(Game.stat("coin") + Game.buff_sum("coin")), Game.stat("power"), N.fmt_mult(Game.stat("combo") + Game.buff_sum("combo"))]


func on_show() -> void:
	refresh()
