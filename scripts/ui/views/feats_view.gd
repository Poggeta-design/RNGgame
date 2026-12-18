extends Control
## Feats: long-term goals. Each one completed gives +4% Luck forever.

var main
var grid: GridContainer
var sum_lbl: Label
var bonus_lbl: Label
var cards := {}


func setup(m) -> void:
	main = m
	var root := UI.vbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var top := UI.panel(18)
	var h := UI.hbox(24)
	top.add_child(h)
	h.add_child(UI.icon("1f3c5", 56))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("FEATS", 34, UI.GOLD, "display", 900)
	UI.glow(t, UI.GOLD, 0.35)
	v.add_child(t)
	sum_lbl = UI.label("", 15, UI.DIM)
	v.add_child(sum_lbl)
	h.add_child(v)
	bonus_lbl = UI.label("", 18, UI.GREEN, "body", 750)
	bonus_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(bonus_lbl)
	root.add_child(top)
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	root.add_child(sc)
	for f in Defs.feats():
		var c := _card(f)
		grid.add_child(c)
		cards[f.id] = c


func _card(f: Dictionary) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 86)
	var h := UI.hbox(12)
	p.add_child(h)
	var ic := UI.icon(f.icon, 40)
	ic.name = "Icon"
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nm := UI.label(f.name, 16, UI.TEXT, "body", 750)
	nm.name = "Name"
	v.add_child(nm)
	var d := UI.label(f.desc, 13, UI.DIM)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var b := UI.bar(UI.GOLD, 5)
	b.name = "Bar"
	v.add_child(b)
	h.add_child(v)
	return p


func refresh() -> void:
	var n := Game.feats.size()
	var total := Defs.feats().size()
	sum_lbl.text = "%d / %d feats completed. Each one gives +4%% Luck, multiplied together." % [n, total]
	bonus_lbl.text = "x%s Luck" % Defs.fnum(pow(1.04, n))
	for f in Defs.feats():
		var p: PanelContainer = cards[f.id]
		var done: bool = Game.feats.has(f.id)
		p.add_theme_stylebox_override("panel", UI.box(Color(UI.GOLD, 0.07) if done else Color(1, 1, 1, 0.025), Color(UI.GOLD, 0.45) if done else UI.LINE, 14, 1, 12.0, 10.0))
		var ic: TextureRect = p.find_child("Icon", true, false)
		ic.modulate = Color.WHITE if done else Color(0.4, 0.38, 0.55, 0.55)
		var nm: Label = p.find_child("Name", true, false)
		nm.add_theme_color_override("font_color", UI.GOLD if done else UI.TEXT)
		var b: ProgressBar = p.find_child("Bar", true, false)
		var prog := Game.feat_progress(f)
		var frac := 1.0
		if not done:
			if f.type == "run_coins":
				frac = clampf(prog / f.target, 0.0, 1.0)
			elif f.type in ["best_tier", "best_mut"]:
				frac = clampf(prog / f.target, 0.0, 1.0)
			else:
				frac = clampf(log(1.0 + prog) / log(1.0 + f.target), 0.0, 1.0) if f.target > 20 else clampf(prog / f.target, 0.0, 1.0)
		b.value = frac * 100.0
		b.tooltip_text = "Done!" if done else "%s / %s" % [Defs.fnum(prog), Defs.fnum(f.target)]
		p.tooltip_text = b.tooltip_text


func on_show() -> void:
	refresh()


func badge() -> bool:
	return false
