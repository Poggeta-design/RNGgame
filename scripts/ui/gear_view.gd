extends Control
## Gear: equip items that dropped from rolls. Click an item to inspect it, then equip,
## lock or salvage it. Equipped stats apply through every prestige.

var main
var slot_boxes := {}
var inv_grid: GridContainer
var detail: VBoxContainer
var totals: Label
var count_label: Label
var auto_btn: OptionButton
var selected := -1  # item id, or -100 - slot index for an equipped item
var dirty := true
var acc := 0.0


func setup(m) -> void:
	main = m
	var h := UI.hbox(24)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(h)
	# ---- left: equipped slots + totals
	var left := UI.vbox(10)
	left.custom_minimum_size = Vector2(380, 0)
	h.add_child(left)
	left.add_child(UI.title("EQUIPPED", 18, UI.GOLD))
	for sl in Data.GEAR_SLOTS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 64)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.add_theme_font_override("font", UI.font("title", 600))
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func():
			selected = -100 - Data.GEAR_SLOTS.find(sl)
			Sfx.play("tick")
			dirty = true)
		left.add_child(b)
		slot_boxes[sl] = b
	left.add_child(UI.title("GEAR BONUSES", 15, UI.CYAN))
	totals = UI.label("", 14, UI.TEXT)
	totals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(totals)
	# ---- middle: inventory
	var mid := UI.vbox(10)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(mid)
	var mh := UI.hbox(10)
	mh.add_child(UI.title("CARGO HOLD", 18, UI.MAGENTA))
	count_label = UI.label("", 14, UI.DIM)
	mh.add_child(count_label)
	mh.add_child(UI.spacer())
	mh.add_child(UI.label("Auto-salvage:", 14, UI.DIM))
	auto_btn = OptionButton.new()
	auto_btn.focus_mode = Control.FOCUS_NONE
	auto_btn.add_item("Off", 0)
	for r in 4:
		auto_btn.add_item("%s and below" % Data.GEAR_RARITIES[r].name, r + 1)
	auto_btn.item_selected.connect(func(i):
		Game.gear.autosalvage = i - 1
		Sfx.play("tick"))
	mh.add_child(auto_btn)
	mid.add_child(mh)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(scroll)
	inv_grid = GridContainer.new()
	inv_grid.columns = 6
	inv_grid.add_theme_constant_override("h_separation", 8)
	inv_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(inv_grid)
	var hint := UI.label("Items drop from rolls (rarer rolls drop better gear) and from Cargo Pod events. Gear is kept through every prestige.", 13, UI.FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid.add_child(hint)
	# ---- right: details
	var right := UI.vbox(10)
	right.custom_minimum_size = Vector2(340, 0)
	h.add_child(right)
	right.add_child(UI.title("DETAILS", 18, UI.CYAN))
	detail = UI.vbox(8)
	right.add_child(detail)
	Game.item_dropped.connect(func(_it): dirty = true)
	Game.changed.connect(func(): dirty = true)


func on_show() -> void:
	dirty = true


func _process(delta: float) -> void:
	if not visible:
		return
	acc += delta
	if dirty or acc > 1.0:
		acc = 0.0
		dirty = false
		_rebuild()


func _item_by_sel() -> Dictionary:
	if selected <= -100:
		var sl: String = Data.GEAR_SLOTS[-100 - selected]
		return Game.gear.equipped.get(sl, {})
	var i := Game.find_item(selected)
	return Game.gear.inv[i] if i >= 0 else {}


func _rebuild() -> void:
	auto_btn.select(int(Game.gear.autosalvage) + 1)
	for sl in Data.GEAR_SLOTS:
		var b: Button = slot_boxes[sl]
		var it: Dictionary = Game.gear.equipped.get(sl, {})
		var sb := UI.box(Color(0.06, 0.09, 0.2, 0.5), Color.TRANSPARENT, 6, 0, 0.0, 12.0)
		sb.border_width_left = 3
		if it.is_empty():
			b.text = "%s  %s  ·  empty" % [Data.GEAR_SLOT_GLYPH[sl], Data.GEAR_SLOT_NAMES[sl]]
			b.add_theme_color_override("font_color", UI.FAINT)
			sb.border_color = Color(UI.FAINT, 0.6)
		else:
			var col: Color = Data.GEAR_RARITIES[it.rarity].color
			b.text = "%s  %s" % [Data.GEAR_SLOT_GLYPH[sl], it.name]
			b.add_theme_color_override("font_color", col)
			b.add_theme_color_override("font_hover_color", col.lightened(0.3))
			sb.border_color = col
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, sb)
	# totals
	var sum := {}
	for sl in Game.gear.equipped:
		for k in Game.gear.equipped[sl].stats:
			var v: float = Game.gear.equipped[sl].stats[k]
			if Data.GEAR_STATS[k].kind == "mul":
				sum[k] = sum.get(k, 1.0) * v
			else:
				sum[k] = sum.get(k, 0.0) + v
	var lines := []
	for k in sum:
		lines.append(Data.gear_stat_text(k, sum[k]))
	totals.text = "\n".join(lines) if not lines.is_empty() else "Nothing equipped yet."
	# inventory
	for c in inv_grid.get_children():
		c.queue_free()
	var inv: Array = Game.gear.inv.duplicate()
	inv.sort_custom(func(a, b): return a.rarity > b.rarity or (a.rarity == b.rarity and a.id > b.id))
	count_label.text = "%d / %d" % [inv.size(), Data.GEAR_INV_MAX]
	for it in inv:
		inv_grid.add_child(_tile(it))
	_detail()


func _tile(it: Dictionary) -> Control:
	var col: Color = Data.GEAR_RARITIES[it.rarity].color
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(86, 86)
	b.text = Data.GEAR_SLOT_GLYPH[it.slot] + ("\n🔒" if it.locked else "")
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_hover_color", col.lightened(0.3))
	b.tooltip_text = it.name
	var sel: bool = int(it.id) == selected
	var better := _better_than_equipped(it)
	var n := UI.box(Color(col, 0.10 if not sel else 0.28), Color(col, 0.9 if sel else 0.45), 8, 2 if sel else 1, 0.0, 6.0)
	var hv := UI.box(Color(col, 0.2), col, 8, 1, 0.0, 6.0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.pressed.connect(func():
		selected = int(it.id)
		Sfx.play("tick")
		dirty = true)
	if better:
		var up := UI.label("▲", 14, UI.GREEN, "body", 700)
		up.position = Vector2(66, 2)
		b.add_child(up)
	return b


func _better_than_equipped(it: Dictionary) -> bool:
	var cur: Dictionary = Game.gear.equipped.get(it.slot, {})
	return cur.is_empty() or Game.item_score(it) > Game.item_score(cur) + 0.0001


func _detail() -> void:
	for c in detail.get_children():
		c.queue_free()
	var it := _item_by_sel()
	if it.is_empty():
		var msg := "Click an item to see its stats."
		if Game.gear.inv.is_empty() and Game.gear.equipped.is_empty():
			if Game.life.prestiges[0] < 1:
				msg = "Your cargo bay opens after your first Cash Out. After that, rolls can drop gear (rarer rolls drop better items)."
			else:
				msg = "No gear yet. Keep rolling: any roll can drop an item (at most one every 2 minutes), and rarer rolls drop better gear. Cargo Pod events give guaranteed loot."
		var l := UI.label(msg, 14, UI.DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.add_child(l)
		return
	var col: Color = Data.GEAR_RARITIES[it.rarity].color
	var nm := UI.label(it.name, 20, col, "title", 800, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(nm)
	detail.add_child(UI.label("%s %s" % [Data.GEAR_RARITIES[it.rarity].name, Data.GEAR_SLOT_NAMES[it.slot]], 14, UI.DIM, "title", 600))
	for k in it.stats:
		detail.add_child(UI.label("• " + Data.gear_stat_text(k, it.stats[k]), 15, UI.TEXT))
	var equipped: bool = selected <= -100
	if not equipped:
		var cur: Dictionary = Game.gear.equipped.get(it.slot, {})
		if not cur.is_empty():
			detail.add_child(UI.label("Currently equipped:", 13, UI.FAINT))
			var cl := UI.label(cur.name, 14, Data.GEAR_RARITIES[cur.rarity].color, "title", 600)
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail.add_child(cl)
			for k in cur.stats:
				detail.add_child(UI.label("  " + Data.gear_stat_text(k, cur.stats[k]), 13, UI.DIM))
		var verdict := UI.label("▲ Upgrade" if _better_than_equipped(it) else "▼ Weaker than what you have", 14, UI.GREEN if _better_than_equipped(it) else UI.RED, "title", 700)
		detail.add_child(verdict)
	var row := UI.hbox(8)
	detail.add_child(row)
	if equipped:
		var ub := UI.button("Unequip", UI.MAGENTA, 15)
		ub.pressed.connect(func():
			Game.unequip(it.slot)
			selected = int(it.id)
			Sfx.play("tick"))
		row.add_child(ub)
	else:
		var eb := UI.button("Equip", UI.GREEN, 15)
		eb.pressed.connect(func():
			Game.equip(int(it.id))
			selected = -100 - Data.GEAR_SLOTS.find(it.slot)
			Sfx.play("unlock", 1.1))
		row.add_child(eb)
		var lb := UI.button("Unlock" if it.locked else "Lock", UI.GOLD, 15)
		lb.pressed.connect(func():
			it.locked = not it.locked
			Sfx.play("tick")
			dirty = true)
		row.add_child(lb)
		if not it.locked:
			var sb := UI.button("Salvage (+%s Shards)" % N.fmt(Game.salvage_value(it)), UI.RED, 15)
			sb.pressed.connect(func():
				Game.salvage(int(it.id))
				selected = -1
				Sfx.play("coin"))
			detail.add_child(sb)
