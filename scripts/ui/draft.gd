extends PanelContainer
## The boon draft: pick one of several boons for this run.

var main
var cards: HBoxContainer
var reroll_btn: Button


func setup(m) -> void:
	main = m
	add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.05, 0.13, 0.97), Color(UI.PINK, 0.45), 22, 1, 28.0, 30.0))
	var v := UI.vbox(16)
	add_child(v)
	var t := UI.label("CHOOSE A BOON", 34, UI.PINK, "display", 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.glow(t, UI.PINK, 0.4)
	v.add_child(t)
	var s := UI.label("Boons last until you Reforge.", 16, UI.DIM)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	cards = UI.hbox(16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(cards)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	reroll_btn = UI.button("Reroll", UI.CYAN, 15)
	reroll_btn.custom_minimum_size = Vector2(160, 42)
	reroll_btn.pressed.connect(func():
		if Game.reroll_draft():
			Sfx.play("shuffle")
			_build())
	row.add_child(reroll_btn)
	var later := UI.button("Decide later", Color.TRANSPARENT, 15)
	later.custom_minimum_size = Vector2(160, 42)
	later.pressed.connect(func(): main.close_modal())
	row.add_child(later)
	v.add_child(row)
	_build()


func _build() -> void:
	UI.clear(cards)
	var i := 0
	for id in Game.run.draft:
		cards.add_child(_card(id, i))
		i += 1
	reroll_btn.visible = Game.run.rerolls > 0
	reroll_btn.text = "Reroll (%d)" % Game.run.rerolls
	var k := 0
	for c in cards.get_children():
		c.modulate.a = 0.0
		c.position.y += 20
		var tw := create_tween().set_parallel(true)
		tw.tween_property(c, "modulate:a", 1.0, 0.25).set_delay(0.06 * k)
		k += 1


func _card(id: String, idx: int) -> Control:
	var b: Dictionary = Defs.BOONS[id]
	var rc: Color = Defs.BOON_RARITY[b.r].c
	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(230, 300)
	var n := UI.box(Color(rc, 0.08), Color(rc, 0.5), 18, 2, 0.0, 12.0)
	var h := UI.box(Color(rc, 0.16), Color(rc, 0.95), 18, 2, 0.0, 22.0)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	var v := UI.vbox(10)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_right = -16
	v.offset_top = 18
	v.offset_bottom = -16
	var r := UI.label(Defs.BOON_RARITY[b.r].name.to_upper(), 13, rc, "display", 800)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(r)
	var ic := UI.icon(b.icon, 84)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var nm := UI.label(b.name, 22, Color.WHITE, "display", 800)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nm)
	var d := UI.label(b.desc, 15, UI.TEXT, "body", 550)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	var have: int = Game.run.boons.count(id)
	if have > 0:
		var hl := UI.label("You have %d. Stacks." % have, 13, UI.DIM)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hl)
	btn.add_child(v)
	btn.mouse_entered.connect(func():
		Sfx.play("hover", 1.1, -10.0, 0.04)
		btn.pivot_offset = btn.size / 2.0
		create_tween().tween_property(btn, "scale", Vector2(1.04, 1.04), 0.12))
	btn.mouse_exited.connect(func(): create_tween().tween_property(btn, "scale", Vector2.ONE, 0.12))
	btn.pressed.connect(func():
		var gp := btn.get_global_rect().get_center()
		Game.pick_boon(idx)
		Sfx.play("boon_pick", 1.0 + 0.08 * b.r)
		main.fx.burst(gp, rc, 50, 420.0, 1.0, true, 1.1)
		main.close_modal()
		if not Game.run.draft.is_empty():
			main.open_draft.call_deferred())
	return btn
