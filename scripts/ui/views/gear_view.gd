extends Control
## Gear: equipment slots, inventory, item details and the rune crafting bench.

const CELL := 52.0
const SLOT_CELL := 78.0
const DOLL := [["relic", "crown", "talisman"], ["ring1", "amulet", "ring2"], ["gloves", "", "boots"]]

var main
var slot_cells := {}
var bag_cells: Array = []
var bag_grid: GridContainer
var bag_lbl: Label
var dust_lbl: Label
var totals_box: VBoxContainer
var detail_box: VBoxContainer
var actions: HBoxContainer
var rune_grid: GridContainer
var result_lbl: Label
var salvage_opt: OptionButton
var selected := -1
var rune_btns := {}
var dirty := true


func setup(m) -> void:
	main = m
	var root := UI.hbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	# ---------------- left: equipment + totals
	var lp := UI.panel(16)
	lp.custom_minimum_size = Vector2(290, 0)
	var lv := UI.vbox(10)
	lp.add_child(lv)
	lv.add_child(UI.heading("Equipped", UI.GOLD, 17))
	var doll := GridContainer.new()
	doll.columns = 3
	doll.add_theme_constant_override("h_separation", 12)
	doll.add_theme_constant_override("v_separation", 12)
	for row in DOLL:
		for sl in row:
			if sl == "":
				var c := CenterContainer.new()
				c.custom_minimum_size = Vector2(SLOT_CELL, SLOT_CELL)
				c.add_child(UI.icon("2728", 34))
				doll.add_child(c)
				continue
			var cell: Control = load("res://scripts/ui/widgets/item_cell.gd").new()
			cell.setup(SLOT_CELL, sl)
			cell.picked.connect(_select)
			cell.activated.connect(func(u): _toggle_equip(u))
			slot_cells[sl] = cell
			doll.add_child(cell)
	var dc := CenterContainer.new()
	dc.add_child(doll)
	lv.add_child(dc)
	lv.add_child(UI.heading("From your gear", UI.CYAN, 14))
	var ts := UI.scroll()
	ts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	totals_box = UI.vbox(2)
	totals_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts.add_child(totals_box)
	lv.add_child(ts)
	root.add_child(lp)
	# ---------------- middle: bag
	var mp := UI.panel(16)
	mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mv := UI.vbox(10)
	mp.add_child(mv)
	var mh := UI.hbox(10)
	mh.add_child(UI.heading("Inventory", UI.VIOLET, 17))
	bag_lbl = UI.label("", 14, UI.DIM, "body", 650)
	mh.add_child(bag_lbl)
	mh.add_child(UI.spacer())
	mh.add_child(UI.icon("2728", 20))
	dust_lbl = UI.label("", 15, UI.PINK, "body", 750)
	UI.tip(dust_lbl, "Dust comes from salvaging items. Spend it on runes at the bench.")
	mh.add_child(dust_lbl)
	mv.add_child(mh)
	var bc := CenterContainer.new()
	bag_grid = GridContainer.new()
	bag_grid.columns = 10
	bag_grid.add_theme_constant_override("h_separation", 6)
	bag_grid.add_theme_constant_override("v_separation", 6)
	for i in Game.BAG_SIZE:
		var cell: Control = load("res://scripts/ui/widgets/item_cell.gd").new()
		cell.setup(CELL)
		cell.picked.connect(_select)
		cell.activated.connect(func(u): _toggle_equip(u))
		bag_cells.append(cell)
		bag_grid.add_child(cell)
	bc.add_child(bag_grid)
	mv.add_child(bc)
	var row := UI.hbox(8)
	var sort_b := UI.button("Sort", UI.VIOLET, 13)
	sort_b.pressed.connect(_sort)
	row.add_child(sort_b)
	for r in [[0, "Salvage Normal"], [1, "Salvage Magic and below"], [2, "Salvage Rare and below"]]:
		var b := UI.button(r[1], UI.PINK, 13)
		var rr: int = r[0]
		b.pressed.connect(func():
			var got := Game.salvage_all(rr)
			if got > 0:
				Sfx.play("shuffle")
				main.toast("Salvaged for %d Dust" % got, UI.PINK, "2728")
				if Game.find_item(selected).is_empty():
					selected = -1
			else:
				Sfx.play("deny"))
		row.add_child(b)
	mv.add_child(row)
	var arow := UI.hbox(8)
	arow.add_child(UI.label("Auto-salvage new drops:", 13, UI.DIM))
	salvage_opt = OptionButton.new()
	salvage_opt.focus_mode = Control.FOCUS_NONE
	salvage_opt.add_theme_font_size_override("font_size", 13)
	for s in ["Off", "Normal", "Magic and below", "Rare and below"]:
		salvage_opt.add_item(s)
	salvage_opt.select(int(Game.settings.get("salvage", -1)) + 1)
	salvage_opt.item_selected.connect(func(i): Game.settings.salvage = i - 1)
	arow.add_child(salvage_opt)
	var keep := CheckButton.new()
	keep.text = "but keep upgrades"
	keep.focus_mode = Control.FOCUS_NONE
	keep.add_theme_font_size_override("font_size", 13)
	keep.button_pressed = Game.settings.get("salvage_keep_better", true)
	keep.toggled.connect(func(on): Game.settings.salvage_keep_better = on)
	arow.add_child(keep)
	mv.add_child(arow)
	var hint := UI.label("Click an item to inspect it. Double-click or right-click to equip or take it off. Items marked ▲ would be an upgrade. Items drop while you roll: rarer rolls drop higher-level items.", 13, UI.FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(hint)
	# bench
	mv.add_child(UI.heading("Rune Bench", UI.PINK, 17))
	rune_grid = GridContainer.new()
	rune_grid.columns = 6
	rune_grid.add_theme_constant_override("h_separation", 6)
	rune_grid.add_theme_constant_override("v_separation", 6)
	for id in Gear.RUNE_ORDER:
		rune_grid.add_child(_rune_button(id))
	mv.add_child(rune_grid)
	result_lbl = UI.label("Pick an item, then click a rune to use it. Right-click a rune to buy one with Dust.", 13, UI.DIM)
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(result_lbl)
	root.add_child(mp)
	# ---------------- right: details
	var rp := UI.panel(16)
	rp.custom_minimum_size = Vector2(370, 0)
	var rv := UI.vbox(10)
	rp.add_child(rv)
	rv.add_child(UI.heading("Item", UI.GOLD, 17))
	var dsc := UI.scroll()
	dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_box = UI.vbox(8)
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dsc.add_child(detail_box)
	rv.add_child(dsc)
	actions = UI.hbox(8)
	rv.add_child(actions)
	root.add_child(rp)
	Game.gear_changed.connect(func(): dirty = true)


func _rune_button(id: String) -> Control:
	var rd: Dictionary = Gear.RUNES[id]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 70)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_stylebox_override("normal", UI.box(Color(UI.PINK, 0.06), Color(UI.PINK, 0.25), 10, 1))
	b.add_theme_stylebox_override("hover", UI.box(Color(UI.PINK, 0.14), Color(UI.PINK, 0.55), 10, 1))
	b.add_theme_stylebox_override("pressed", UI.box(Color(UI.PINK, 0.2), Color(UI.PINK, 0.7), 10, 1))
	b.add_theme_stylebox_override("disabled", UI.box(Color(1, 1, 1, 0.02), UI.LINE, 10, 1))
	var v := UI.vbox(-2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UI.icon(rd.icon, 24)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var cnt := UI.label("0", 13, UI.TEXT, "body", 800)
	cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cnt.name = "Count"
	v.add_child(cnt)
	var nl := UI.label(rd.name.replace("Rune of ", "").replace("Polishing Stone", "Polish").replace("the ", ""), 10, UI.DIM, "body", 600)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nl)
	b.add_child(v)
	b.tooltip_text = "%s\n%s\n\nCosts %d Dust at the bench (right-click to buy, Shift+right-click to buy 10)." % [rd.name, rd.desc, rd.cost]
	b.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			var n := 10 if e.shift_pressed else 1
			if Game.buy_rune(id, n):
				Sfx.play("coin")
				result_lbl.text = "Bought %d x %s." % [n, rd.name]
			else:
				Sfx.play("deny")
				result_lbl.text = "Not enough Dust: %s costs %d." % [rd.name, rd.cost * n])
	b.pressed.connect(func(): _use(id))
	rune_btns[id] = b
	return b


func _use(id: String) -> void:
	var it := Game.find_item(selected)
	var rd: Dictionary = Gear.RUNES[id]
	if it.is_empty():
		result_lbl.text = "Pick an item first."
		Sfx.play("deny")
		return
	if int(Game.gear.runes.get(id, 0)) <= 0:
		result_lbl.text = "You have no %s. Right-click it to buy one for %d Dust." % [rd.name, rd.cost]
		Sfx.play("deny")
		return
	var why := Gear.can_use(id, it)
	if why != "":
		result_lbl.text = why
		Sfx.play("deny")
		return
	var before: int = it.rarity
	var res := Game.use_rune(id, selected)
	Sfx.play("capsule_open" if id in ["chaos", "void", "ascend", "glory"] else "level_up", 1.0, -4.0)
	var c := detail_box.get_global_rect().get_center()
	main.fx.burst(c, Gear.RARITY[it.rarity].c, 30 if id != "void" else 60, 320.0, 0.8, true)
	if id == "void":
		main.screen_flash(UI.RED, 0.25)
	result_lbl.text = "%s: %s" % [rd.name, res if res != "Done" else "the item changed."]
	if it.rarity > before:
		result_lbl.text = "%s: it's now %s!" % [rd.name, Gear.RARITY[it.rarity].name]
	dirty = true


func _select(uid: int) -> void:
	selected = uid
	var it := Game.find_item(uid)
	if it.get("new", false):
		it.new = false
	Sfx.play("click")
	dirty = true


func _toggle_equip(uid: int) -> void:
	var sl := Game.equipped_slot(uid)
	if sl != "":
		if Game.unequip(sl):
			Sfx.play("place")
		else:
			Sfx.play("deny")
			main.toast("Your inventory is full", UI.RED, "1f392")
	else:
		if Game.equip(uid):
			Sfx.play("unlock", 1.2, -6.0)
	selected = uid
	dirty = true


func _sort() -> void:
	Game.gear.bag.sort_custom(func(a, b):
		if a.rarity != b.rarity:
			return a.rarity > b.rarity
		if Gear.kind_of(a) != Gear.kind_of(b):
			return Gear.KINDS.find(Gear.kind_of(a)) < Gear.KINDS.find(Gear.kind_of(b))
		return Gear.score(a) > Gear.score(b))
	Sfx.play("shuffle")
	dirty = true


func refresh() -> void:
	dust_lbl.text = "%s Dust" % UI.comma(int(Game.gear.dust))
	for id in rune_btns:
		var b: Button = rune_btns[id]
		var cnt: Label = b.find_child("Count", true, false)
		var n := int(Game.gear.runes.get(id, 0))
		cnt.text = str(n)
		cnt.add_theme_color_override("font_color", UI.TEXT if n > 0 else UI.FAINT)
	if not dirty:
		return
	dirty = false
	var bag: Array = Game.gear.bag
	bag_lbl.text = "%d / %d" % [bag.size(), Game.BAG_SIZE]
	for i in bag_cells.size():
		var c: Control = bag_cells[i]
		c.set_item(int(bag[i].uid) if i < bag.size() else -1)
		c.selected = c.uid == selected and selected >= 0
	for sl in slot_cells:
		var c: Control = slot_cells[sl]
		var it: Dictionary = Game.gear.eq[sl]
		c.set_item(int(it.uid) if not it.is_empty() else -1)
		c.selected = c.uid == selected and selected >= 0
	_refresh_totals()
	_refresh_detail()


func _refresh_totals() -> void:
	UI.clear(totals_box)
	var tot := Game.gear_fx_total()
	if tot.is_empty():
		totals_box.add_child(UI.label("Nothing equipped yet.", 13, UI.FAINT))
		return
	var names := {
		"luck": "Luck", "coin": "Coins", "gem": "Gems", "manual": "Luck on your own rolls", "chance": "Charm fire chance",
		"mut": "Mutation chance", "rps": "Auto-roll speed", "meter": "Boon meter", "combo": "Combo bonus", "ember": "Embers",
		"cd": "Own-roll cooldown", "coin_per_charm": "Coins per charm on board", "omen_luck": "Luck during Omens",
		"boon_coin": "Coins per boon held", "power": "Charm power", "ifind": "Item rarity", "iqty": "Item drop chance",
		"runefind": "Rune drop chance", "star": "Shooting stars", "loop": "Free roll chance", "double": "Charms fire twice",
		"blessed": "Jump 3 rarities", "omen": "Omen frequency", "floor": "Lowest rarity", "rift": "Rift damage",
		"again": "Aether gain", "curseward": "Curse resistance", "chainx": "Chain speed",
	}
	for k in tot:
		var v: float = tot[k]
		var txt := ""
		if k in ["luck", "coin", "gem", "manual", "chance", "mut", "rps", "meter", "combo", "ember", "cd", "coin_per_charm", "omen_luck", "boon_coin", "rift", "again"]:
			txt = "x" + Gear._x(v)
		elif k == "floor":
			txt = "+%d" % int(v)
		elif k.begins_with("tag:"):
			txt = "+" + Gear._p(v)
			names[k] = "%s charm power" % Defs.TAGS[k.substr(4)].name
		elif k in ["stakes", "sevens", "compound", "choices", "per_trial", "twin"]:
			continue
		else:
			txt = "+" + Gear._p(v)
		var h := UI.hbox(6)
		var a := UI.label(names.get(k, k), 13, UI.DIM)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UI.label(txt, 13, UI.CYAN.lerp(Color.WHITE, 0.4), "body", 700))
		totals_box.add_child(h)


func _refresh_detail() -> void:
	UI.clear(detail_box)
	UI.clear(actions)
	var it := Game.find_item(selected)
	if it.is_empty():
		selected = -1
		var l := UI.label("Select an item to see its details, compare it and craft on it.", 14, UI.FAINT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_box.add_child(l)
		return
	detail_box.add_child(ItemCard.build(it, "", 336.0))
	var sl := Game.equipped_slot(selected)
	if sl == "":
		for s in Game.slots_for(it):
			var e: Dictionary = Game.gear.eq[s]
			if not e.is_empty():
				var c := ItemCard.build(e, "CURRENTLY EQUIPPED", 336.0)
				c.modulate.a = 0.85
				detail_box.add_child(c)
	var eb := UI.button("Take off" if sl != "" else "Equip", UI.GREEN, 14)
	eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eb.pressed.connect(func(): _toggle_equip(selected))
	actions.add_child(eb)
	var lk := UI.button("Unlock" if it.get("lock", false) else "Lock", UI.VIOLET, 14)
	lk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.tip(lk, "Locked items are never salvaged.")
	lk.pressed.connect(func():
		it.lock = not it.get("lock", false)
		Sfx.play("click")
		dirty = true)
	actions.add_child(lk)
	var sv := UI.button("Salvage (%d)" % Gear.salvage_value(it), UI.PINK, 14)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.disabled = sl != "" or it.get("lock", false)
	sv.pressed.connect(func():
		var got := Game.salvage(selected)
		if got > 0:
			Sfx.play("shuffle")
			result_lbl.text = "Salvaged for %d Dust." % got
			selected = -1)
	actions.add_child(sv)


func on_show() -> void:
	dirty = true
	refresh()


func badge() -> bool:
	for it in Game.gear.bag:
		if it.get("new", false) and Game._is_upgrade(it):
			return true
	return false
