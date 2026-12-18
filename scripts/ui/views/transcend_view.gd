extends Control
## Transcend: trade the whole Ascension layer for Aether and the Aether tree.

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
	h.add_child(UI.icon("1f4a0", 64))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("TRANSCEND", 34, Color("f4f0ff"), "display", 900)
	UI.glow(t, Color("f4f0ff"), 0.35)
	v.add_child(t)
	info_lbl = UI.label("", 15, UI.DIM)
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_lbl)
	h.add_child(v)
	var gv := UI.vbox(6)
	gv.alignment = BoxContainer.ALIGNMENT_CENTER
	gain_lbl = UI.label("", 26, Color("f4f0ff"), "body", 800)
	gain_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gv.add_child(gain_lbl)
	go_btn = UI.button("Transcend", Color("7fd4ff"), 20)
	UI.tint(go_btn, Color("7fd4ff"), true)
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
	tree.defs = Defs.AETHER
	tree.kind = "aether"
	tree.color = Color("f4f0ff")
	tree.spacing = 140.0
	tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree.bought.connect(func(_id): refresh())
	tv.add_child(tree)
	var head := UI.hbox(10)
	head.position = Vector2(18, 14)
	head.add_child(UI.heading("The Aether Tree", Color("f4f0ff"), 17))
	star_lbl = UI.label("", 15, Color("f4f0ff"), "body", 700)
	head.add_child(star_lbl)
	tv.add_child(head)


func _confirm() -> void:
	var g := Game.transcend_gain()
	if N.is_zero(g):
		Sfx.play("deny")
		return
	main.confirm("Transcend?", "You will gain %s Aether.\n\nEverything an Ascend resets, plus your Starlight and the Star Chart, resets. Charms, gems, gear, the board, Trials, the Index and Feats stay." % UI.num(g),
		"Transcend", Color("f4f0ff"), func(): Game.transcend())


func refresh() -> void:
	var g := Game.transcend_gain()
	star_lbl.text = "%s Aether" % UI.num(Game.cur.aether)
	if Game.run.trial != "" or not Game.rift.is_empty():
		info_lbl.text = "You can't Transcend during a Trial or a Rift."
		gain_lbl.text = ""
		go_btn.disabled = true
		return
	info_lbl.text = "Aether is based on the Starlight you have earned since you last Transcended (%s). You need %s Starlight to Transcend. Aether and the Aether tree are never reset." % [UI.num(Game.tr.starlight), UI.num(Game.TRANS_REQ)]
	gain_lbl.text = "+%s Aether" % UI.num(g) if not N.is_zero(g) else "No Aether yet"
	go_btn.disabled = N.is_zero(g)


func on_show() -> void:
	refresh()


func badge() -> bool:
	for id in Defs.AETHER:
		if Game.can_buy_aether(id):
			return true
	return false
