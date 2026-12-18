extends Control
## Stats: numbers about this run, this Ascension and your whole history.

var main
var cols := []


func setup(m) -> void:
	main = m
	var root := UI.hbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	for t in [["Your Power", UI.CYAN, "1f4aa"], ["This Run", UI.GOLD, "1f3b2"], ["Lifetime", UI.VIOLET, "1f30c"]]:
		var p := UI.panel(18)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(6)
		p.add_child(v)
		var h := UI.hbox(10)
		h.add_child(UI.icon(t[2], 30))
		h.add_child(UI.heading(t[0], t[1], 18))
		v.add_child(h)
		v.add_child(UI.gap(4))
		var sc := UI.scroll()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var list := UI.vbox(2)
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(list)
		v.add_child(sc)
		root.add_child(p)
		cols.append([list, t[1]])


func _fill(col: int, rows: Array) -> void:
	var list: VBoxContainer = cols[col][0]
	var c: Color = cols[col][1]
	while list.get_child_count() < rows.size():
		var h := UI.hbox(8)
		h.custom_minimum_size = Vector2(0, 30)
		var k := UI.label("", 15, UI.DIM)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(k)
		var val := UI.label("", 15, c.lerp(Color.WHITE, 0.45), "body", 700)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(val)
		list.add_child(h)
	for i in list.get_child_count():
		var h: HBoxContainer = list.get_child(i)
		h.visible = i < rows.size()
		if i < rows.size():
			(h.get_child(0) as Label).text = rows[i][0]
			(h.get_child(1) as Label).text = rows[i][1]


func _x(l: float) -> String:
	if l < 3.0:
		return N.fmt_mult(l)
	return "x" + UI.num(l)


func refresh() -> void:
	var S: Dictionary = Game.S
	_fill(0, [
		["Luck", _x(Game.luck_log(false))],
		["Luck on your own rolls", _x(Game.luck_log(true))],
		["Coin multiplier", _x(S.coin)],
		["Gem multiplier", _x(S.gem)],
		["Charm fire chance", _x(S.chance)],
		["Charm power", "x%s" % Defs.fnum(S.power)],
		["Mutation chance", _x(S.mut)],
		["Combo bonus", _x(S.combo)],
		["Boon meter speed", _x(S.meter)],
		["Auto rolls per second", Defs.fnum(Game.rps()) if Game.auto_unlocked() else "-"],
		["Roll cooldown", "%.2fs" % Game.roll_cooldown()],
		["Boon choices", str(Game.boon_choices())],
		["Board cells open", "%d / 20" % Game.cells_open()],
		["Ember bonus", _x(S.ember)],
		["Lowest possible rarity", Defs.RARITIES[Game.floor_tier(Game.luck_log(false))].name],
	])
	var tr := "None"
	if Game.run.trial != "":
		tr = Defs.TRIALS[Game.run.trial].name
	_fill(1, [
		["Time in this run", N.fmt_time(Game.run.time)],
		["Rolls", UI.comma(int(Game.run.rolls))],
		["Coins earned", UI.num(Game.run.coins)],
		["Coins per second", UI.num(Game.income_rate)],
		["Gems per second", UI.num(Game.gem_rate)],
		["Best rarity", Defs.RARITIES[Game.run.best_tier].name],
		["Best single roll", UI.num(Game.run.best_roll) + " Coins"],
		["Best combo", "%d charms" % Game.run.best_combo],
		["Chain", UI.comma(int(Game.run.get("chain", 0)))],
		["Boons taken", str(Game.run.boons.size())],
		["Trial", tr],
		["Time this Ascension", N.fmt_time(Game.asc.time)],
		["Embers this Ascension", UI.num(Game.asc.embers)],
	])
	var L: Dictionary = Game.life
	_fill(2, [
		["Time played", N.fmt_time(L.time)],
		["Total rolls", UI.comma(int(L.rolls))],
		["Rolls by hand", UI.comma(int(L.manual))],
		["Free rolls", UI.comma(int(L.free_rolls))],
		["Coins earned", UI.num(L.coins)],
		["Best rarity ever", Defs.RARITIES[L.best_tier].name],
		["Best mutation", Defs.MUTATIONS[L.best_mut].name if L.best_mut > 0 else "-"],
		["Best roll ever", UI.num(L.best_roll) + " Coins"],
		["Best combo ever", "%d charms" % L.best_combo],
		["Charm fires", UI.comma(int(L.fires))],
		["Capsules opened", UI.comma(int(L.capsules))],
		["Boons taken", UI.comma(int(L.boons))],
		["Shooting stars caught", UI.comma(int(L.stars))],
		["Omens seen", UI.comma(int(L.omens))],
		["Reforges", UI.comma(int(L.reforges))],
		["Ascensions", UI.comma(int(L.ascends))],
		["Embers earned", UI.num(L.embers)],
		["Starlight earned", UI.num(L.starlight)],
		["Transcends", UI.comma(int(L.get("transcends", 0)))],
		["Aether earned", UI.num(L.get("aether", N.ZERO))],
		["Best Rift tier", str(int(Game.rifts.get("best", 0)))],
		["Best chain", UI.comma(int(L.get("best_chain", 0)))],
		["Overloads", UI.comma(int(L.get("bursts", 0)))],
		["Items found", UI.comma(int(Game.gear.get("drops", 0)))],
		["Trials completed", "%d / %d" % [Game.trials_done.size(), Defs.TRIAL_ORDER.size()]],
		["Feats", "%d / %d" % [Game.feats.size(), Defs.feats().size()]],
	])


func on_show() -> void:
	refresh()


func badge() -> bool:
	return false
