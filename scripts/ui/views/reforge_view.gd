extends Control
## Reforge: trade this run for Embers, then spend them in the Forge tree.

var main
var tree
var gain_lbl: Label
var info_lbl: Label
var go_btn: Button
var auto_row: HBoxContainer
var auto_btn: Button
var mult_spin: SpinBox
var embers_lbl: Label


func setup(m) -> void:
	main = m
	var root := UI.vbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var top := UI.panel(18)
	var h := UI.hbox(24)
	top.add_child(h)
	h.add_child(UI.icon("1f525", 64))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("REFORGE", 34, UI.EMBER, "display", 900)
	UI.glow(t, UI.EMBER, 0.35)
	v.add_child(t)
	info_lbl = UI.label("", 15, UI.DIM)
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_lbl)
	h.add_child(v)
	var gv := UI.vbox(6)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gain_lbl = UI.label("", 26, UI.EMBER, "body", 800)
	gain_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gv.add_child(gain_lbl)
	go_btn = UI.button("Reforge", UI.EMBER, 20)
	UI.tint(go_btn, UI.EMBER, true)
	go_btn.add_theme_font_override("font", UI.font("display", 900))
	go_btn.custom_minimum_size = Vector2(260, 54)
	go_btn.pressed.connect(_confirm)
	gv.add_child(go_btn)
	auto_row = UI.hbox(8)
	auto_btn = UI.button("Auto: OFF", UI.EMBER, 13)
	auto_btn.custom_minimum_size = Vector2(110, 30)
	auto_btn.pressed.connect(func():
		Game.settings.autoreforge = not Game.settings.autoreforge
		refresh())
	auto_row.add_child(auto_btn)
	auto_row.add_child(UI.label("when gain is", 13, UI.DIM))
	mult_spin = SpinBox.new()
	mult_spin.min_value = 1.0
	mult_spin.max_value = 1000.0
	mult_spin.step = 0.5
	mult_spin.value = Game.settings.autoreforge_mult
	mult_spin.suffix = "x"
	mult_spin.value_changed.connect(func(x): Game.settings.autoreforge_mult = x)
	auto_row.add_child(mult_spin)
	auto_row.add_child(UI.label("your Embers", 13, UI.DIM))
	gv.add_child(auto_row)
	h.add_child(gv)
	root.add_child(top)
	var tp := UI.panel(0)
	tp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tv := Control.new()
	tv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tv.clip_contents = true
	tp.add_child(tv)
	root.add_child(tp)
	tree = load("res://scripts/ui/widgets/tree_graph.gd").new()
	tree.defs = Defs.FORGE
	tree.kind = "forge"
	tree.color = UI.EMBER
	tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.bought.connect(func(_id): refresh())
	tv.add_child(tree)
	var head := UI.hbox(10)
	head.position = Vector2(18, 14)
	head.add_child(UI.heading("The Forge Tree", UI.EMBER, 17))
	embers_lbl = UI.label("", 15, UI.EMBER, "body", 700)
	head.add_child(embers_lbl)
	tv.add_child(head)
	var hint := UI.label("Drag to pan · Wheel to zoom · Click to buy · Shift+click to buy max · Right-click to recenter", 13, UI.FAINT)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(18, -30)
	tv.add_child(hint)
	tv.resized.connect(func(): hint.position = Vector2(18, tv.size.y - 30))


func _confirm() -> void:
	var g := Game.reforge_gain()
	if N.is_zero(g):
		Sfx.play("deny")
		return
	main.confirm("Reforge?", "You will gain %s Embers.\n\nCoins, upgrades and boons reset. Charms, gems, the board, the Index and the Forge tree stay." % UI.num(g),
		"Reforge", UI.EMBER, func(): Game.reforge())


func refresh() -> void:
	var g := Game.reforge_gain()
	embers_lbl.text = "%s Embers" % UI.num(Game.cur.embers)
	if Game.run.trial != "":
		info_lbl.text = "You can't Reforge during a Trial."
		gain_lbl.text = ""
		go_btn.disabled = true
	elif Game.asc.coins < Game.REFORGE_REQ:
		info_lbl.text = "Earn %s Coins in total (this Ascension) to Reforge. You have %s so far.\nReforging resets your run but gives Embers for permanent upgrades." % [UI.num(Game.REFORGE_REQ), UI.num(Game.asc.coins)]
		gain_lbl.text = ""
		go_btn.disabled = true
	else:
		var nxt := Game.next_ember_coins()
		var gl := Game.ember_glow_luck()
		info_lbl.text = "Embers are based on all the Coins you have earned this Ascension (%s). Each Reforge pays out what you have earned since the last one.\nNext Ember at %s total Coins.   Ember glow: %s Luck, %s Coins." % [UI.num(Game.asc.coins), UI.num(nxt), N.fmt_mult(gl), N.fmt_mult(gl * Game.EMBER_GLOW_COIN)]
		gain_lbl.text = "+%s Embers" % UI.num(g) if not N.is_zero(g) else "No Embers yet"
		go_btn.disabled = N.is_zero(g)
	auto_row.visible = Game.S.autoreforge > 0.0
	auto_btn.text = "Auto: %s" % ("ON" if Game.settings.autoreforge else "OFF")


func on_show() -> void:
	refresh()


func badge() -> bool:
	for id in Defs.FORGE:
		if Game.can_buy_forge(id):
			return true
	return false
