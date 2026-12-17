extends Control
## Lifetime statistics and the modifier codex.

var main
var general: GridContainer
var tiers_box: VBoxContainer
var codex: VBoxContainer
var acc := 0.0


func setup(m) -> void:
	main = m
	var h := UI.hbox(14)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	var left := UI.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	var gp := UI.panel(UI.CYAN, 0.3)
	left.add_child(gp)
	var gv := UI.vbox(8)
	gp.add_child(gv)
	gv.add_child(UI.title("LIFETIME", 18, UI.CYAN))
	general = GridContainer.new()
	general.columns = 4
	general.add_theme_constant_override("h_separation", 24)
	general.add_theme_constant_override("v_separation", 6)
	gv.add_child(general)
	var tp := UI.panel(UI.GOLD, 0.3)
	tp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(tp)
	var tv := UI.vbox(6)
	tp.add_child(tv)
	tv.add_child(UI.title("RARITIES ROLLED", 18, UI.GOLD))
	tiers_box = UI.vbox(3)
	tv.add_child(tiers_box)
	var cp := UI.panel(UI.MAGENTA, 0.3)
	cp.custom_minimum_size = Vector2(520, 0)
	h.add_child(cp)
	var cv := UI.vbox(8)
	cp.add_child(cv)
	cv.add_child(UI.title("MODIFIER CODEX", 18, UI.MAGENTA))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(scroll)
	codex = UI.vbox(6)
	codex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(codex)


func on_show() -> void:
	acc = 1.0
	refresh()


func refresh() -> void:
	acc += 0.1
	if acc < 1.0:
		return
	acc = 0.0
	for c in general.get_children():
		c.queue_free()
	var L: Dictionary = Game.life
	var rows := [
		["Time played", N.fmt_time(L.time)], ["Total rolls", N.fmt(N.of(L.rolls))],
		["Coins earned", N.fmt(L.coins)], ["Best single roll", N.fmt(L.best_roll)],
		["Best rarity", Data.TIERS[L.best_tier].name], ["Best combo", "%d modifiers" % L.best_combo],
		["Cash Outs", str(L.prestiges[0])], ["Ascensions", str(L.prestiges[1])],
		["Transcendences", str(L.prestiges[2])], ["Hands played", str(L.hands)],
		["Best hand", Data.HAND_NAMES[L.best_hand] if L.best_hand >= 0 else "-"], ["Slot spins", str(L.spins)],
		["Jackpots (777)", str(L.jackpots)], ["Wheel spins", str(L.wheel_spins)],
		["Current run", N.fmt_time(Game.run.time)], ["Income", N.fmt(Game.income_rate) + "/s"],
	]
	for r in rows:
		general.add_child(UI.label(r[0], 15, UI.DIM))
		general.add_child(UI.label(r[1], 16, UI.TEXT, "body", 700))
	for c in tiers_box.get_children():
		c.queue_free()
	for i in Data.TIERS.size():
		var seen: bool = L.tiers[i] > 0
		var row := UI.hbox()
		var n := UI.label(Data.TIERS[i].name if seen else "???", 16, Data.tier_color(i, Time.get_ticks_msec() / 1000.0) if seen else UI.FAINT, "body", 700)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		row.add_child(UI.label(N.fmt(N.of(L.tiers[i])), 16, UI.TEXT))
		tiers_box.add_child(row)
	for c in codex.get_children():
		c.queue_free()
	for id in Data.MOD_ORDER:
		var m: Dictionary = Data.MODS[id]
		var owned := Game.has_mod(id)
		var seen: bool = owned or L.mods.has(id)
		var col: Color = Data.TAGS[m.tag]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(col, 0.08 if owned else 0.02), Color(col, 0.5 if owned else 0.15), 8, 1, 0.0, 8.0))
		var v := UI.vbox(2)
		p.add_child(v)
		var hrow := UI.hbox()
		hrow.add_child(UI.label(m.name if seen else "???", 16, col if seen else UI.FAINT, "body", 800))
		hrow.add_child(UI.label("  [%s]" % m.tag if seen else "", 13, Color(col, 0.7)))
		hrow.add_child(UI.spacer())
		if owned:
			var ch := "every %d rolls" % Game.charge_need() if m.kind == "charge" else UI.pct(Game.mod_chance(id))
			hrow.add_child(UI.label(ch, 14, UI.TEXT, "body", 700))
		v.add_child(hrow)
		if seen:
			var desc := UI.label("%s   ·   triggered %s times" % [m.desc, N.fmt(N.of(L.mods.get(id, 0)))], 13, UI.DIM)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(desc)
		codex.add_child(p)
	var syn := UI.label("Synergies: 2 modifiers of the same tag x2, 3+ x5 per extra. 4+ different tags at once: PRISM x10. Combo bonus grows with every modifier that fires on the same roll.", 13, UI.DIM)
	syn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	codex.add_child(syn)
