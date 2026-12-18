extends Control
## Index: every rarity and mutation you have found. Each find gives a permanent bonus.

var main
var rows := []
var sum_lbl: Label
var bonus_lbl: Label


func setup(m) -> void:
	main = m
	var root := UI.vbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var top := UI.panel(18)
	var h := UI.hbox(24)
	top.add_child(h)
	h.add_child(UI.icon("1f4d6", 56))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("THE INDEX", 34, UI.CYAN, "display", 900)
	UI.glow(t, UI.CYAN, 0.35)
	v.add_child(t)
	sum_lbl = UI.label("", 15, UI.DIM)
	v.add_child(sum_lbl)
	h.add_child(v)
	bonus_lbl = UI.label("", 17, UI.GREEN, "body", 750)
	bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bonus_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bonus_lbl)
	root.add_child(top)
	var p := UI.panel(14)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pv := UI.vbox(6)
	p.add_child(pv)
	# header
	var hh := _row_box()
	hh.add_child(_cell(UI.heading("RARITY", UI.DIM, 12), 260))
	hh.add_child(_cell(UI.heading("BASE ODDS", UI.DIM, 12), 170))
	hh.add_child(_cell(UI.heading("YOUR ODDS", UI.DIM, 12), 170))
	hh.add_child(_cell(UI.heading("FOUND", UI.DIM, 12), 110))
	for i in range(1, Defs.MUTATIONS.size()):
		var mh := UI.heading(Defs.MUTATIONS[i].name.to_upper(), Defs.MUTATIONS[i].c, 12)
		mh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hh.add_child(_cell(mh, 110))
	pv.add_child(hh)
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := UI.vbox(2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	pv.add_child(sc)
	root.add_child(p)
	for tier in Defs.RARITIES.size():
		var r := _row_box()
		var bg := PanelContainer.new()
		bg.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.025 if tier % 2 == 0 else 0.0), Color.TRANSPARENT, 8, 0, 6.0, 4.0))
		bg.add_child(r)
		var nm := UI.label("", 19, UI.TEXT, "display", 800)
		r.add_child(_cell(nm, 260))
		var base := UI.label(UI.odds_n(Defs.RARITIES[tier].n), 14, UI.DIM, "body", 600)
		r.add_child(_cell(base, 170))
		var yours := UI.label("", 14, UI.CYAN, "body", 650)
		r.add_child(_cell(yours, 170))
		var cnt := UI.label("", 14, UI.TEXT, "body", 600)
		r.add_child(_cell(cnt, 110))
		var dots := []
		for i in range(1, Defs.MUTATIONS.size()):
			var d := UI.label("", 16, Defs.MUTATIONS[i].c, "body", 800)
			d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			r.add_child(_cell(d, 110))
			dots.append(d)
		list.add_child(bg)
		rows.append({"name": nm, "yours": yours, "cnt": cnt, "dots": dots})


func _row_box() -> HBoxContainer:
	var h := UI.hbox(0)
	h.custom_minimum_size = Vector2(0, 34)
	return h


func _cell(c: Control, w: float) -> Control:
	c.custom_minimum_size = Vector2(w, 0)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


func refresh() -> void:
	var tiers_found := 0
	var odds: Array = Game.tier_odds(Game.luck_log(false))
	for tier in rows.size():
		var row: Dictionary = rows[tier]
		var seen := Game.index.has("%d:0" % tier) or Game._tier_seen(tier)
		var nm: Label = row.name
		if seen:
			tiers_found += 1
			if nm.text != Defs.RARITIES[tier].name:
				nm.text = Defs.RARITIES[tier].name
				UI.rarity_style(nm, tier)
		else:
			nm.text = "? ? ?"
			nm.material = null
			nm.add_theme_color_override("font_color", UI.FAINT)
			nm.remove_theme_constant_override("outline_size")
		var p: float = odds[tier] if tier < odds.size() else 0.0
		row.yours.text = UI.odds(p) if p > 0.0 else "-"
		row.cnt.text = UI.comma(int(Game.life.tiers[tier])) if seen else "0"
		for i in row.dots.size():
			var mi: int = i + 1
			var d: Label = row.dots[i]
			if not Game.mut_unlocked(mi):
				d.text = "·"
				d.modulate.a = 0.25
			elif Game.index.has("%d:%d" % [tier, mi]):
				d.text = "✦"
				d.modulate.a = 1.0
			else:
				d.text = "○"
				d.modulate.a = 0.35
	var total := Game.index.size()
	sum_lbl.text = "%d / %d rarities found  ·  %d entries in total (each rarity and mutation pair counts)" % [tiers_found, Defs.RARITIES.size(), total]
	bonus_lbl.text = "x%s Coins  ·  x%s Luck" % [Defs.fnum(pow(1.12, tiers_found)), Defs.fnum(pow(1.01, total))]


func on_show() -> void:
	refresh()


func badge() -> bool:
	return false
