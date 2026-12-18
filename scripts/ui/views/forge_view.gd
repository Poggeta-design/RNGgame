extends Control
## The main screen: upgrades on the left, the Forge in the middle,
## the charm board, odds and recent rolls on the right.

var main
var sigil
var board
var up_list: VBoxContainer
var up_rows := {}
var buy_mode := 1
var mode_btns := []
var autobuy_btn: Button
var r_name: Label
var r_sub: Label
var r_tally: RichTextLabel
var r_combo: Label
var r_box: Control
var roll_btn: Button
var auto_btn: Button
var meter: ProgressBar
var meter_lbl: Label
var boon_btn: Button
var boon_row: HFlowContainer
var odds_box: VBoxContainer
var recent_box: VBoxContainer
var reforge_hint: Label
var last_header := 0.0
var recent: Array = []
var shown_tier := -1
var odds_acc := 0.0
var boon_count := -1


func setup(m) -> void:
	main = m
	var root := UI.hbox(16)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	root.add_child(_build_upgrades())
	root.add_child(_build_center())
	root.add_child(_build_right())
	board.fx = main.fx
	sigil.clicked.connect(func(): main._manual_roll())
	Game.changed.connect(_on_changed)


# ================================================================== left: upgrades

func _build_upgrades() -> Control:
	var p := UI.panel(14)
	p.custom_minimum_size = Vector2(350, 0)
	var v := UI.vbox(10)
	p.add_child(v)
	var head := UI.hbox(6)
	head.add_child(UI.heading("Upgrades", UI.GOLD, 17))
	head.add_child(UI.spacer())
	for m in [1, 10, 0]:
		var b := UI.button("Max" if m == 0 else "x%d" % m, Color.TRANSPARENT, 13)
		b.custom_minimum_size = Vector2(44, 30)
		b.toggle_mode = true
		b.button_pressed = m == buy_mode
		b.pressed.connect(func():
			buy_mode = m
			for mb in mode_btns:
				mb.button_pressed = mb.get_meta("m") == m
			_refresh_upgrades())
		b.set_meta("m", m)
		mode_btns.append(b)
		head.add_child(b)
	v.add_child(head)
	autobuy_btn = UI.button("Auto-Buy: ON", UI.GREEN, 13)
	autobuy_btn.custom_minimum_size = Vector2(0, 30)
	autobuy_btn.pressed.connect(func():
		Game.settings.autobuy = not Game.settings.autobuy
		_refresh_upgrades())
	v.add_child(autobuy_btn)
	var sc := UI.scroll()
	up_list = UI.vbox(8)
	up_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(up_list)
	v.add_child(sc)
	reforge_hint = UI.label("", 13, UI.EMBER.lerp(UI.TEXT, 0.3), "body", 600)
	reforge_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(reforge_hint)
	for id in Defs.UPGRADE_ORDER:
		var row := _make_up_row(id)
		up_list.add_child(row)
	return p


func _make_up_row(id: String) -> Control:
	var u: Dictionary = Defs.UPGRADES[id]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, 64)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := UI.hbox(10)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	h.add_child(UI.icon(u.icon, 34))
	var mid := UI.vbox(-2)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UI.hbox(6)
	var nm := UI.label(u.name, 16, UI.TEXT, "body", 700)
	top.add_child(nm)
	var lv := UI.label("", 13, UI.DIM, "body", 600)
	top.add_child(lv)
	mid.add_child(top)
	var eff := UI.label("", 13, UI.GREEN.lerp(UI.TEXT, 0.35), "body", 550)
	mid.add_child(eff)
	var msb := UI.bar(UI.GOLD, 3)
	msb.custom_minimum_size = Vector2(0, 3)
	mid.add_child(msb)
	h.add_child(mid)
	var cost := UI.vbox(-3)
	cost.alignment = BoxContainer.ALIGNMENT_CENTER
	var cl := UI.label("", 15, UI.GOLD, "body", 750)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost.add_child(cl)
	var cn := UI.label("", 11, UI.DIM, "body", 600)
	cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost.add_child(cn)
	h.add_child(cost)
	b.add_child(h)
	b.pressed.connect(func(): _buy(id, b))
	b.mouse_entered.connect(func(): Sfx.play("hover", 1.0, -16.0, 0.04))
	up_rows[id] = {"btn": b, "lv": lv, "eff": eff, "cost": cl, "n": cn, "ms": msb}
	return b


func _buy(id: String, b: Control) -> void:
	var n := 1000 if buy_mode == 0 else buy_mode
	var got := Game.buy_up_n(id, n)
	if got > 0:
		var lv := Game.up_lv(id)
		var ms := false
		for m in Defs.MILESTONES:
			if lv >= m and lv - got < m:
				ms = true
		Sfx.play("milestone" if ms else "buy", randf_range(0.97, 1.05), -4.0)
		main.fx.burst(b.get_global_rect().get_center() + Vector2(-120, 0), UI.GOLD, 14 if not ms else 40, 220.0, 0.6, true, 0.8)
		if ms:
			main.toast("%s milestone! Effect boosted." % Defs.UPGRADES[id].name, UI.GOLD, Defs.UPGRADES[id].icon)
		_refresh_upgrades()
	else:
		Sfx.play("deny", 1.0, -8.0, 0.1)


func _effect_text(id: String) -> String:
	var u: Dictionary = Defs.UPGRADES[id]
	var lv := Game.up_lv(id)
	if u.has("mul") and u.mul.has("auto"):
		return "Rolls once a second" if lv > 0 else "Rolls for you"
	var parts := []
	var hit := Game.milestones_hit(lv)
	for k in u.get("lin", {}):
		var v: float = 1.0 + u.lin[k] * lv
		v *= pow(u.get("ms", {}).get(k, 1.0), hit)
		parts.append("x%s %s" % [Defs.fnum(snappedf(v, 0.01)), _stat_name(k)])
	for k in u.get("mul", {}):
		if k == "power":
			parts.append("+%d%% charm strength" % int(round(u.mul[k] * lv * 100.0)))
		elif k == "cd":
			parts.append("-%d%% cooldown" % int(round((1.0 - pow(u.mul[k], lv)) * 100.0)))
		else:
			parts.append("x%s %s" % [Defs.fnum(snappedf(pow(u.mul[k], lv), 0.01)), _stat_name(k)])
	return ", ".join(parts)


func _stat_name(k: String) -> String:
	return {"coin": "Coins", "luck": "Luck", "rps": "auto speed", "manual": "manual Luck", "gem": "Gems",
		"mut": "mutations", "combo": "combo", "chance": "fire chance", "meter": "boon speed"}.get(k, k)


func _refresh_upgrades() -> void:
	for m in mode_btns:
		m.button_pressed = m.get_meta("m") == buy_mode
	autobuy_btn.visible = Game.S.autobuy > 0.0
	autobuy_btn.text = "Auto-Buy: %s" % ("ON" if Game.settings.autobuy else "OFF")
	UI.tint(autobuy_btn, UI.GREEN if Game.settings.autobuy else UI.FAINT)
	for id in Defs.UPGRADE_ORDER:
		var row: Dictionary = up_rows[id]
		var vis := Game.up_visible(id)
		row.btn.visible = vis
		if not vis:
			continue
		var u: Dictionary = Defs.UPGRADES[id]
		var lv := Game.up_lv(id)
		var maxed := Game.up_maxed(id)
		row.lv.text = ("Lv %d" % lv) if u.max != 1 else ("Owned" if lv > 0 else "")
		row.eff.text = _effect_text(id) if lv > 0 else u.desc
		# milestone progress
		var prev := 0
		var nxt := -1
		for m in Defs.MILESTONES:
			if lv < m:
				nxt = m
				break
			prev = m
		row.ms.visible = u.has("ms") and nxt > 0
		if nxt > 0:
			row.ms.value = float(lv - prev) / float(nxt - prev)
			row.ms.tooltip_text = "Next milestone at level %d" % nxt
		if maxed:
			row.cost.text = "MAX"
			row.n.text = ""
			row.btn.disabled = true
			_style_row(row.btn, UI.FAINT, false)
			continue
		var n := 1
		var total := Game.up_cost(id)
		if buy_mode != 1:
			var k := 0
			var sum := N.ZERO
			var limit := 1000 if buy_mode == 0 else buy_mode
			while k < limit:
				var c := Game.up_cost(id, lv + k)
				var ns := N.add(sum, c)
				if buy_mode == 0 and ns > Game.cur.coins + 1.0e-9 and k > 0:
					break
				sum = ns
				k += 1
				if u.max > 0 and lv + k >= u.max:
					break
			n = maxi(k, 1)
			total = sum
		var can: bool = Game.cur.coins >= total - 1.0e-9
		row.cost.text = UI.num(total)
		row.cost.add_theme_color_override("font_color", UI.GOLD if can else UI.FAINT.lerp(UI.GOLD, 0.3))
		row.n.text = ("x%d" % n) if buy_mode != 1 else ""
		row.btn.disabled = false
		_style_row(row.btn, UI.GOLD, can)
	var hint := ""
	if Game.run.trial != "":
		var t: Dictionary = Defs.TRIALS[Game.run.trial]
		hint = "Trial goal: %s / %s Coins this run" % [UI.num(Game.run.coins), UI.num(t.goal)]
	elif Game.life.reforges == 0:
		if Game.asc.coins >= Game.REFORGE_REQ - 3.0:
			hint = "Earn %s Coins to unlock Reforge  (%s so far)" % [UI.num(Game.REFORGE_REQ), UI.num(Game.asc.coins)]
	else:
		var g := Game.reforge_gain()
		if not N.is_zero(g):
			hint = "Reforge now for +%s Embers" % UI.num(g)
	reforge_hint.text = hint
	reforge_hint.visible = hint != ""


func _style_row(b: Button, c: Color, hot: bool) -> void:
	var n := UI.box(Color(c, 0.09 if hot else 0.03), Color(c, 0.4 if hot else 0.08), 12, 1, 0.0)
	var h := UI.box(Color(c, 0.16 if hot else 0.05), Color(c, 0.75 if hot else 0.15), 12, 1, 0.0)
	var p := UI.box(Color(c, 0.26), Color(c, 0.9), 12, 1, 0.0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("hover_pressed", p)
	b.add_theme_stylebox_override("disabled", UI.box(Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.04), 12, 1, 0.0))


# ================================================================== center: the forge

func _build_center() -> Control:
	var v := UI.vbox(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# result header
	r_box = UI.vbox(2)
	r_box.custom_minimum_size = Vector2(0, 150)
	r_name = UI.label("ROLL", 60, UI.TEXT, "display", 900)
	r_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_name.pivot_offset = Vector2(300, 40)
	r_box.add_child(r_name)
	r_sub = UI.label("Click the Forge or press Space", 17, UI.DIM, "body", 600)
	r_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_box.add_child(r_sub)
	r_tally = UI.rich("", 19, UI.TEXT)
	r_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_tally.custom_minimum_size = Vector2(0, 30)
	r_box.add_child(r_tally)
	r_combo = UI.label("", 17, UI.PINK, "display", 800)
	r_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_box.add_child(r_combo)
	v.add_child(r_box)
	# sigil
	var sc := CenterContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sigil = load("res://scripts/ui/widgets/sigil.gd").new()
	sigil.custom_minimum_size = Vector2(340, 340)
	sc.add_child(sigil)
	v.add_child(sc)
	# buttons
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	roll_btn = UI.button("ROLL", UI.GOLD, 22)
	UI.tint(roll_btn, UI.GOLD, true)
	roll_btn.add_theme_font_override("font", UI.font("display", 900))
	roll_btn.custom_minimum_size = Vector2(230, 56)
	roll_btn.pressed.connect(func(): main._manual_roll())
	row.add_child(roll_btn)
	auto_btn = UI.button("AUTO", UI.CYAN, 16)
	auto_btn.custom_minimum_size = Vector2(170, 56)
	auto_btn.pressed.connect(func():
		Game.settings.auto_on = not Game.settings.auto_on
		Sfx.play("click")
		refresh())
	row.add_child(auto_btn)
	v.add_child(row)
	# boons
	var bp := UI.panel(12)
	var bv := UI.vbox(6)
	bp.add_child(bv)
	var bh := UI.hbox(8)
	bh.add_child(UI.icon("1f31f", 22))
	meter_lbl = UI.label("Boon meter", 14, UI.TEXT, "body", 650)
	meter_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bh.add_child(meter_lbl)
	boon_btn = UI.button("Choose a boon", UI.PINK, 14)
	boon_btn.custom_minimum_size = Vector2(0, 32)
	boon_btn.pressed.connect(func(): main.open_draft())
	bh.add_child(boon_btn)
	bv.add_child(bh)
	meter = UI.bar(UI.PINK, 8)
	bv.add_child(meter)
	boon_row = HFlowContainer.new()
	boon_row.add_theme_constant_override("h_separation", 4)
	boon_row.add_theme_constant_override("v_separation", 4)
	bv.add_child(boon_row)
	v.add_child(bp)
	return v


# ================================================================== right: board, odds, recent

func _build_right() -> Control:
	var v := UI.vbox(14)
	v.custom_minimum_size = Vector2(440, 0)
	var bp := UI.panel(14)
	var bv := UI.vbox(10)
	bp.add_child(bv)
	var bh := UI.hbox(8)
	bh.add_child(UI.heading("Charm Board", UI.VIOLET, 17))
	bh.add_child(UI.spacer())
	var eb := UI.button("Edit", UI.VIOLET, 13)
	eb.custom_minimum_size = Vector2(70, 28)
	eb.pressed.connect(func(): main.show_view("charms"))
	bh.add_child(eb)
	bv.add_child(bh)
	board = load("res://scripts/ui/widgets/board.gd").new()
	board.set_cell_size(70)
	board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board.cell_clicked.connect(func(_c): main.show_view("charms"))
	bv.add_child(board)
	v.add_child(bp)
	var lp := UI.panel(14)
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lh := UI.hbox(16)
	lp.add_child(lh)
	var ov := UI.vbox(4)
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov.add_child(UI.heading("Your Odds", UI.GREEN, 15))
	odds_box = UI.vbox(1)
	ov.add_child(odds_box)
	lh.add_child(ov)
	var rv := UI.vbox(4)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(UI.heading("Recent", UI.CYAN, 15))
	recent_box = UI.vbox(1)
	rv.add_child(recent_box)
	lh.add_child(rv)
	v.add_child(lp)
	return v


func _refresh_odds() -> void:
	UI.clear(odds_box)
	var ll := Game.luck_log()
	var odds: Array = Game.tier_odds(ll)
	var fl := Game.floor_tier(ll)
	var top := mini(fl + 11, Defs.TOP)
	for t in range(fl, top + 1):
		var h := UI.hbox(4)
		var known: bool = Game.life.tiers[t] > 0
		var nm := UI.label(Defs.rarity_name(t) if known else "???", 14, Defs.rarity_color(t) if known else UI.FAINT, "body", 700)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var p: float = odds[t]
		var txt := "floor" if t == fl and p > 0.5 else UI.odds(p)
		var ol := UI.label(txt, 13, UI.DIM if t != fl else UI.GREEN, "body", 600)
		h.add_child(ol)
		odds_box.add_child(h)
		h.tooltip_text = "%s: base odds %s" % [Defs.rarity_name(t) if known else "Undiscovered rarity", UI.odds_n(Defs.RARITIES[t].n)]
		h.mouse_filter = Control.MOUSE_FILTER_PASS


func _push_recent(r: Dictionary) -> void:
	recent.push_front(r)
	if recent.size() > 12:
		recent.pop_back()


func _refresh_recent() -> void:
	UI.clear(recent_box)
	for r in recent:
		var h := UI.hbox(4)
		var nm := Defs.rarity_name(r.tier)
		if r.mut > 0:
			nm = Defs.MUTATIONS[r.mut].name.substr(0, 1) + ". " + nm
		var l := UI.label(nm, 14, Defs.rarity_color(r.tier), "body", 700)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		h.add_child(l)
		var c := UI.label("+" + UI.num(r.coins) if not N.is_zero(r.coins) else "0", 13, UI.GOLD.lerp(UI.DIM, 0.3), "body", 600)
		h.add_child(c)
		recent_box.add_child(h)


# ================================================================== rolls

func on_roll(r: Dictionary, hidden: bool) -> void:
	_push_recent(r)
	var now := Time.get_ticks_msec() / 1000.0
	var quick: bool = not r.manual and Game.rps() > 3.0
	var important: bool = r.manual or r.tier >= shown_tier or r.tier >= Game.floor_tier(r.luck) + 2 or r.mut > 0
	var strength: float = clampf((r.tier - Game.floor_tier(r.luck)) / 6.0, 0.0, 1.0)
	sigil.flare(r.tier, strength * 0.8 + (0.2 if r.manual else 0.0))
	if Game.settings.get("cascade", true) or r.manual:
		board.play(r, quick and not r.manual)
	if hidden:
		return
	if important or now - last_header > 0.12:
		last_header = now
		_show_header(r, important and (r.manual or r.tier >= Game.floor_tier(r.luck) + 1))
	if r.manual or (r.tier >= Game.floor_tier(r.luck) + 2):
		var pos: Vector2 = sigil.get_global_rect().get_center() + Vector2(randf_range(-60, 60), -60)
		if not N.is_zero(r.coins):
			main.fx.float_text(pos, "+" + UI.num(r.coins), UI.GOLD, 24 if r.manual else 20)
		if r.tier >= 3:
			main.fx.burst(sigil.get_global_rect().get_center(), Defs.rarity_color(r.tier), 20 + r.tier * 4, 300.0 + r.tier * 20, 0.8, true)
			main.fx.ring(sigil.get_global_rect().get_center(), Defs.rarity_color(r.tier), 60, 200 + r.tier * 8, 0.6, 3.0)


func _show_header(r: Dictionary, pop: bool) -> void:
	var t: int = r.tier
	shown_tier = t
	r_name.text = Defs.rarity_name(t).to_upper()
	UI.rarity_style(r_name, t)
	var parts := []
	if r.mut > 0:
		var md: Dictionary = Defs.MUTATIONS[r.mut]
		parts.append("[color=#%s][b]%s[/b][/color]" % [md.c.to_html(false), md.name.to_upper()])
	parts.append(UI.odds_n(Defs.RARITIES[t].n))
	if r.free:
		parts.append("[color=#c9d6ff]free roll[/color]")
	r_sub.text = ""
	r_sub.visible = false
	var sub := "   ·   ".join(parts)
	# tally: base x mult = total
	var mult_log: float = r.coins - r.base if not N.is_zero(r.coins) else 0.0
	if r.stakes_zero:
		r_tally.text = "[center]%s   [color=#5d5680]High Stakes: pays nothing below Epic[/color][/center]" % sub
	else:
		r_tally.text = "[center]%s   [color=#a49cc4]value[/color] [b]%s[/b] [color=#a49cc4]x[/color] [color=#ff8ff0][b]%s[/b][/color] [color=#a49cc4]=[/color] [color=#ffcf6b][b]+%s[/b][/color][/center]" % [
			sub, Defs.fnum(snappedf(pow(10.0, r.base), 0.1)) if r.base < 6.0 else UI.num(r.base), N.fmt_mult(mult_log).substr(1), UI.num(r.coins)]
	var combo_txt := ""
	if r.count >= 2:
		combo_txt = "%s  %d CHARMS  x%s" % [_combo_name(r.count), r.count, Defs.fnum(snappedf(pow(10.0, r.combo), 0.1)) if r.combo < 6.0 else UI.num(r.combo)]
	for s in r.syn:
		combo_txt += "   ·   %s x%s" % [_syn_name(s.tag), Defs.fnum(snappedf(s.mult, 0.1))]
	r_combo.text = combo_txt
	if pop:
		r_name.pivot_offset = r_name.size / 2.0
		r_name.scale = Vector2(1.18, 1.18)
		var tw := create_tween()
		tw.tween_property(r_name, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _combo_name(n: int) -> String:
	var names := {2: "DOUBLE", 3: "TRIPLE", 4: "QUAD", 5: "PENTA", 6: "HEXA", 7: "MEGA", 8: "ULTRA", 10: "HYPER", 12: "GODLIKE", 15: "IMPOSSIBLE", 18: "BEYOND"}
	var best := ""
	for k in names:
		if n >= k:
			best = names[k]
	return best


func _syn_name(tag: String) -> String:
	return {"nature": "OVERGROWTH", "gold": "GOLD RUSH", "fire": "FIRESTORM", "arcane": "ATTUNEMENT",
		"void": "THE DEEP", "time": "TIME WARP"}.get(tag, tag.to_upper())


func on_draft() -> void:
	refresh()
	if boon_btn.visible:
		var tw := create_tween()
		boon_btn.pivot_offset = boon_btn.size / 2.0
		tw.tween_property(boon_btn, "scale", Vector2(1.12, 1.12), 0.12)
		tw.tween_property(boon_btn, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


# ================================================================== refresh

func _on_changed() -> void:
	if visible:
		_refresh_upgrades()


func on_show() -> void:
	board.refresh_stats()
	refresh()


func on_prestige() -> void:
	recent.clear()
	shown_tier = -1
	r_name.text = "ROLL"
	r_name.material = null
	r_name.add_theme_color_override("font_color", UI.TEXT)
	r_tally.text = ""
	r_combo.text = ""
	board.refresh_stats()


func refresh() -> void:
	_refresh_upgrades()
	auto_btn.visible = Game.auto_unlocked()
	auto_btn.text = "AUTO %s   %s/s" % ["ON" if Game.settings.auto_on else "OFF", Defs.fnum(snappedf(Game.rps(), 0.1))]
	UI.tint(auto_btn, UI.CYAN if Game.settings.auto_on else UI.FAINT, Game.settings.auto_on)
	# boons
	var has_boons: bool = Game.life.boons > 0 or Game.run.pending > 0 or not Game.run.draft.is_empty() or Game.run.meter > 0.0
	var need := Game.meter_need()
	meter.value = clampf(Game.run.meter / need, 0.0, 1.0)
	var ready: int = Game.run.pending + (1 if not Game.run.draft.is_empty() else 0)
	meter_lbl.text = "Boon meter   %d / %d" % [int(Game.run.meter), int(need)] if Game.run.trial != "ascetic" else "No boons in this trial"
	boon_btn.visible = ready > 0
	boon_btn.text = "Choose a boon" + ("  (%d)" % ready if ready > 1 else "")
	if Game.run.boons.size() != boon_count:
		boon_count = Game.run.boons.size()
		UI.clear(boon_row)
		var counts := {}
		for b in Game.run.boons:
			counts[b] = counts.get(b, 0) + 1
		for b in counts:
			var bd: Dictionary = Defs.BOONS[b]
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", UI.box(Color(Defs.BOON_RARITY[bd.r].c, 0.12), Color(Defs.BOON_RARITY[bd.r].c, 0.5), 8, 1, 3.0))
			var hh := UI.hbox(2)
			hh.add_child(UI.icon(bd.icon, 22))
			if counts[b] > 1:
				hh.add_child(UI.label("x%d" % counts[b], 12, UI.TEXT, "body", 700))
			p.add_child(hh)
			p.tooltip_text = "%s (%s)\n%s" % [bd.name, Defs.BOON_RARITY[bd.r].name, bd.desc]
			p.mouse_filter = Control.MOUSE_FILTER_STOP
			boon_row.add_child(p)
	# odds and recent
	_refresh_odds()
	_refresh_recent()
	roll_btn.text = "ROLL"


func badge() -> bool:
	return not Game.run.draft.is_empty()
