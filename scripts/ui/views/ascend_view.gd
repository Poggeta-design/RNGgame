extends Control
## Ascend: trade your Embers and Forge tree for Starlight and the Star Chart.

var main
var tree
var gain_lbl: Label
var info_lbl: Label
var go_btn: Button
var star_lbl: Label


func setup(m) -> void:
	main = m
	var root := UI.vbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var top := UI.panel(18)
	var h := UI.hbox(24)
	top.add_child(h)
	h.add_child(UI.icon("1f31f", 64))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("ASCEND", 34, UI.STAR, "display", 900)
	UI.glow(t, UI.STAR, 0.35)
	v.add_child(t)
	info_lbl = UI.label("", 15, UI.DIM)
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_lbl)
	h.add_child(v)
	var gv := UI.vbox(6)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gain_lbl = UI.label("", 26, UI.STAR, "body", 800)
	gain_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gv.add_child(gain_lbl)
	go_btn = UI.button("Ascend", UI.STAR, 20)
	UI.tint(go_btn, UI.STAR, true)
	go_btn.add_theme_font_override("font", UI.font("display", 900))
	go_btn.custom_minimum_size = Vector2(260, 54)
	go_btn.pressed.connect(_confirm)
	gv.add_child(go_btn)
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
	tree.defs = Defs.STARS
	tree.kind = "stars"
	tree.color = UI.STAR
	tree.spacing = 140.0
	tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.bought.connect(func(_id): refresh())
	tv.add_child(tree)
	var head := UI.hbox(10)
	head.position = Vector2(18, 14)
	head.add_child(UI.heading("The Star Chart", UI.STAR, 17))
	star_lbl = UI.label("", 15, UI.STAR, "body", 700)
	head.add_child(star_lbl)
	tv.add_child(head)


func _confirm() -> void:
	var g := Game.ascend_gain()
	if N.is_zero(g):
		Sfx.play("deny")
		return
	main.confirm("Ascend?", "You will gain %s Starlight.\n\nEverything a Reforge resets, plus your Embers and the Forge tree, resets. Charms, gems, the board, the Index, Feats and the Star Chart stay." % UI.num(g),
		"Ascend", UI.STAR, func(): Game.ascend())


func refresh() -> void:
	var g := Game.ascend_gain()
	star_lbl.text = "%s Starlight" % UI.num(Game.cur.starlight)
	if Game.run.trial != "":
		info_lbl.text = "You can't Ascend during a Trial."
		gain_lbl.text = ""
		go_btn.disabled = true
		return
	var gl := Game.star_glow_luck()
	info_lbl.text = "Starlight is based on every Ember you have earned since you last Transcended (%s). Ascending pays out what you have earned since last time.\nYou need %s Embers earned this Ascension to Ascend (you have %s).   Starlight glow: %s Luck, %s Coins." % [UI.num(Game.tr.embers), UI.num(Game.ASCEND_REQ - 0.5), UI.num(Game.asc.embers), N.fmt_mult(gl), N.fmt_mult(gl * Game.STAR_GLOW_COIN)]
	gain_lbl.text = "+%s Starlight" % UI.num(g) if not N.is_zero(g) else "No Starlight yet"
	go_btn.disabled = N.is_zero(g)


func on_show() -> void:
	refresh()


func badge() -> bool:
	for id in Defs.STARS:
		if Game.can_buy_star(id):
			return true
	return false
