extends Control
## Charms: arrange your board, open capsules and browse your collection.

var main
var board
var cells_lbl: Label
var cell_btn: Button
var caps_row: HBoxContainer
var grid: GridContainer
var detail: VBoxContainer
var selected := ""
var cards := {}
var auto_opt: OptionButton


func setup(m) -> void:
	main = m
	var root := UI.hbox(16)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	# left: board
	var lp := UI.panel(18)
	lp.custom_minimum_size = Vector2(590, 0)
	var lv := UI.vbox(12)
	lp.add_child(lv)
	var lh := UI.hbox(10)
	lh.add_child(UI.heading("Your Board", UI.VIOLET, 18))
	lh.add_child(UI.spacer())
	cells_lbl = UI.label("", 15, UI.DIM, "body", 600)
	lh.add_child(cells_lbl)
	lv.add_child(lh)
	var tip := UI.label("Drag charms onto the board. Charms only work on the board. Touching charms affect each other, and the order runs left to right, top to bottom. Right-click a charm to remove it.", 14, UI.DIM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(tip)
	var bc := CenterContainer.new()
	bc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board = load("res://scripts/ui/widgets/board.gd").new()
	board.edit = true
	board.set_cell_size(100)
	board.cell_clicked.connect(_on_cell)
	bc.add_child(board)
	lv.add_child(bc)
	cell_btn = UI.button("", UI.CYAN, 16)
	cell_btn.custom_minimum_size = Vector2(0, 48)
	cell_btn.pressed.connect(func():
		if Game.buy_cell():
			Sfx.play("unlock")
			main.fx.burst(board.get_global_rect().get_center(), UI.CYAN, 50, 400.0, 1.0, true)
			refresh()
		else:
			Sfx.play("deny"))
	lv.add_child(cell_btn)
	root.add_child(lp)
	# right: capsules, collection, details
	var rv := UI.vbox(14)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cp := UI.panel(16)
	var cv := UI.vbox(10)
	cp.add_child(cv)
	var ch := UI.hbox(10)
	ch.add_child(UI.heading("Capsules", UI.CYAN, 17))
	ch.add_child(UI.spacer())
	auto_opt = OptionButton.new()
	auto_opt.focus_mode = Control.FOCUS_NONE
	auto_opt.add_theme_font_size_override("font_size", 13)
	auto_opt.item_selected.connect(func(i):
		Game.settings.autocaps = "" if i == 0 else Defs.CAPSULE_ORDER[i - 1])
	ch.add_child(auto_opt)
	cv.add_child(ch)
	caps_row = UI.hbox(12)
	cv.add_child(caps_row)
	rv.add_child(cp)
	var gp := UI.panel(16)
	gp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var gv := UI.vbox(10)
	gp.add_child(gv)
	var gh := UI.hbox(10)
	gh.add_child(UI.heading("Collection", UI.GOLD, 17))
	var cnt := UI.label("", 14, UI.DIM, "body", 600)
	cnt.name = "Count"
	gh.add_child(cnt)
	gv.add_child(gh)
	var sc := UI.scroll()
	grid = GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	gv.add_child(sc)
	detail = UI.vbox(4)
	detail.custom_minimum_size = Vector2(0, 96)
	gv.add_child(detail)
	rv.add_child(gp)
	root.add_child(rv)
	for id in Defs.CHARM_ORDER:
		var c := _charm_card(id)
		grid.add_child(c)
		cards[id] = c
	Game.board_changed.connect(func(): if visible: refresh())
	Game.capsule_opened.connect(_on_opened)


func _charm_card(id: String) -> Control:
	var card: Control = load("res://scripts/ui/widgets/charm_card.gd").new()
	card.setup(id)
	card.picked.connect(func(cid):
		selected = cid
		Sfx.play("click")
		_refresh_detail())
	return card


func _on_cell(cell: int) -> void:
	if selected != "" and Game.charms.has(selected) and Game.cell_open(cell):
		Game.place(selected, cell)
		Sfx.play("place")
		board.pops[cell] = 0.25
		selected = ""
		_refresh_detail()
	elif Game.board[cell] != "":
		selected = Game.board[cell]
		_refresh_detail()


func _refresh_caps() -> void:
	UI.clear(caps_row)
	for t in Defs.CAPSULE_ORDER:
		var cd: Dictionary = Defs.CAPSULES[t]
		var unlocked := Game.capsule_unlocked(t)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box(Color(cd.c, 0.1 if unlocked else 0.03), Color(cd.c, 0.5 if unlocked else 0.12), 14, 1, 12.0))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := UI.vbox(6)
		p.add_child(v)
		var h := UI.hbox(8)
		h.add_child(UI.icon("1f381", 36))
		var nv := UI.vbox(-2)
		nv.add_child(UI.label(cd.name if unlocked else "Locked", 16, cd.c.lerp(Color.WHITE, 0.4) if unlocked else UI.FAINT, "body", 750))
		var odds := []
		var tot := 0.0
		for w in cd.w:
			tot += w
		for i in cd.w.size():
			if cd.w[i] > 0.0:
				odds.append("%s %s" % [Defs.CHARM_RARITY[i].name.substr(0, 1), UI.pct(cd.w[i] / tot)])
		nv.add_child(UI.label("  ".join(odds) if unlocked else ("From the Forge tree" if t == "astral" else "From the Star Chart"), 11, UI.DIM))
		h.add_child(nv)
		v.add_child(h)
		var b := UI.button("", cd.c, 15)
		b.custom_minimum_size = Vector2(0, 38)
		if unlocked:
			b.text = "Open   %s Gems" % UI.num(Game.capsule_cost(t))
			b.disabled = not Game.can_open(t)
			b.pressed.connect(func(): _open(t))
		else:
			b.text = "Locked"
			b.disabled = true
		v.add_child(b)
		caps_row.add_child(p)
	auto_opt.visible = Game.S.autocaps > 0.0
	if auto_opt.visible and auto_opt.item_count == 0:
		auto_opt.add_item("Auto-open: off")
		for t in Defs.CAPSULE_ORDER:
			auto_opt.add_item("Auto-open: " + Defs.CAPSULES[t].name)
	if auto_opt.visible:
		var idx := 0 if Game.settings.autocaps == "" else Defs.CAPSULE_ORDER.find(Game.settings.autocaps) + 1
		auto_opt.select(idx)


func _open(t: String) -> void:
	var res: Dictionary = Game.open_capsule(t)
	if res.is_empty():
		Sfx.play("deny")
		return
	var m: Control = load("res://scripts/ui/capsule_modal.gd").new()
	m.setup(main, res, self)
	main.open_modal(m, true)


func _on_opened(res: Dictionary) -> void:
	if visible:
		refresh()
	elif res.new:
		main.toast("New charm: %s" % Defs.CHARMS[res.id].name, Defs.CHARM_RARITY[Defs.CHARMS[res.id].r].c, Defs.CHARMS[res.id].icon)


func _refresh_detail() -> void:
	UI.clear(detail)
	for id in cards:
		cards[id].set_selected(id == selected)
	if selected == "":
		var l := UI.label("Select a charm to see what it does. Click a board cell to place the selected charm.", 14, UI.FAINT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(l)
		return
	var cd: Dictionary = Defs.CHARMS[selected]
	var h := UI.hbox(12)
	h.add_child(UI.icon(cd.icon, 56))
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var owned := Game.charms.has(selected)
	var title := UI.label(cd.name if owned else "Undiscovered charm", 20, Defs.CHARM_RARITY[cd.r].c.lerp(Color.WHITE, 0.3), "display", 800)
	v.add_child(title)
	v.add_child(UI.label("%s  ·  %s" % [Defs.CHARM_RARITY[cd.r].name, Defs.TAGS[cd.tag].name], 13, Defs.TAGS[cd.tag].c, "body", 650))
	var txt: String = board.charm_tooltip(selected, Game.board.find(selected)) if owned else "Find it in capsules. Its rarity is %s." % Defs.CHARM_RARITY[cd.r].name
	var d := UI.label(txt.split("\n", true, 1)[1] if owned and txt.contains("\n") else txt, 14, UI.TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	if owned:
		var on := Game.board.find(selected) >= 0
		var b := UI.button("Remove" if on else "Place", UI.VIOLET, 14)
		b.custom_minimum_size = Vector2(100, 36)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func():
			var at := Game.board.find(selected)
			if at >= 0:
				Game.unplace(at)
			else:
				for c in Defs.CELL_ORDER:
					if Game.cell_open(c) and Game.board[c] == "":
						Game.place(selected, c)
						break
			Sfx.play("place")
			_refresh_detail())
		h.add_child(b)
	detail.add_child(h)


func refresh() -> void:
	board.refresh_stats()
	var open := Game.cells_open()
	cells_lbl.text = "%d / 20 cells open" % open
	var c := Game.next_cell_cost()
	if c >= 0.0 and open < 20:
		cell_btn.visible = true
		cell_btn.text = "Unlock a new board cell   %s Gems" % UI.num(c)
		cell_btn.disabled = Game.cur.gems < c
	else:
		cell_btn.visible = false
	_refresh_caps()
	for id in cards:
		cards[id].refresh()
	var cnt: Label = find_child("Count", true, false)
	if cnt:
		cnt.text = "%d / %d found" % [Game.charms.size(), Defs.CHARM_ORDER.size()]


func on_show() -> void:
	refresh()
	_refresh_detail()


func badge() -> bool:
	return Game.can_open("basic") or (Game.next_cell_cost() >= 0.0 and Game.cur.gems >= Game.next_cell_cost())
