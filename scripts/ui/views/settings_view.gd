extends Control
## Settings: sound, visuals, numbers, saves and credits.

var main
var save_box: TextEdit


func setup(m) -> void:
	main = m
	var root := UI.hbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	# column 1: audio + visuals
	var c1 := UI.panel(20)
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v1 := UI.vbox(10)
	c1.add_child(v1)
	v1.add_child(UI.heading("Sound", UI.CYAN, 18))
	v1.add_child(_slider("Master volume", "master"))
	v1.add_child(_slider("Music", "music"))
	v1.add_child(_slider("Sound effects", "sfx"))
	v1.add_child(UI.gap(10))
	v1.add_child(UI.heading("Visuals", UI.VIOLET, 18))
	v1.add_child(_slider("Screen shake", "shake"))
	v1.add_child(_slider("Particles", "particles"))
	v1.add_child(_toggle("Show charm chain animations", "cascade"))
	v1.add_child(_toggle("Fullscreen (F11)", "fullscreen", func(_on): main._toggle_fullscreen()))
	v1.add_child(UI.gap(10))
	v1.add_child(UI.heading("Rolling", UI.GOLD, 18))
	var rv := ["Never", "New rarities only", "New rarities + 1 in 100,000 finds", "New rarities + 1 in 1,000 finds", "New rarities + 1 in 500 finds"]
	v1.add_child(_choice("Big reveal animation", "reveal_min", rv, [0, 1, 2, 3, 4]))
	v1.add_child(_choice("Number style", "notation", ["Short (1.2M, 3.4Qa)", "Scientific (1.2e6)", "Engineering (1.20e6)"], ["short", "sci", "eng"]))
	root.add_child(c1)
	# column 2: saves + keys + credits
	var c2 := UI.panel(20)
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v2 := UI.vbox(10)
	c2.add_child(v2)
	v2.add_child(UI.heading("Save", UI.GREEN, 18))
	var sl := UI.label("The game saves itself every few seconds and when you close it. You can copy a backup code here and paste it back later.", 14, UI.DIM)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v2.add_child(sl)
	save_box = TextEdit.new()
	save_box.custom_minimum_size = Vector2(0, 90)
	save_box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	save_box.placeholder_text = "Paste a save code here and press Import"
	save_box.add_theme_font_size_override("font_size", 12)
	v2.add_child(save_box)
	var row := UI.hbox(10)
	var ex := UI.button("Export (copy)", UI.GREEN, 14)
	ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ex.pressed.connect(func():
		var s := Game.export_string()
		save_box.text = s
		DisplayServer.clipboard_set(s)
		main.toast("Save code copied to the clipboard", UI.GREEN, "1f4cb"))
	row.add_child(ex)
	var im := UI.button("Import", UI.CYAN, 14)
	im.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	im.pressed.connect(func():
		var s := save_box.text.strip_edges()
		if s == "":
			s = DisplayServer.clipboard_get().strip_edges()
		main.confirm("Import this save?", "Your current progress will be replaced by the save code.", "Import", UI.CYAN, func():
			if Game.import_string(s):
				main.toast("Save imported", UI.CYAN, "2705")
			else:
				main.toast("That save code didn't work", UI.RED, "274c")))
	row.add_child(im)
	var sv := UI.button("Save now", UI.VIOLET, 14)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.pressed.connect(func():
		Game.save_game()
		main.toast("Saved", UI.VIOLET, "1f4be"))
	row.add_child(sv)
	v2.add_child(row)
	var rs := UI.button("Erase all progress", UI.RED, 14)
	rs.pressed.connect(func():
		main.confirm("Erase everything?", "This deletes your save and starts the game over from nothing. It can't be undone.", "Erase", UI.RED, func():
			Game.hard_reset()
			main.toast("Progress erased. A fresh start!", UI.RED, "1f331")))
	v2.add_child(rs)
	v2.add_child(UI.gap(8))
	v2.add_child(UI.heading("Keys", UI.GOLD, 18))
	var keys := [["Space (hold)", "Roll"], ["A", "Turn auto-roll on or off"], ["B", "Open the boon choice"], ["1 - 0", "Switch screens"], ["F11", "Fullscreen"], ["Esc", "Close a window"]]
	for k in keys:
		var h := UI.hbox(10)
		var kl := UI.label(k[0], 14, UI.GOLD, "body", 750)
		kl.custom_minimum_size = Vector2(130, 0)
		h.add_child(kl)
		h.add_child(UI.label(k[1], 14, UI.TEXT))
		v2.add_child(h)
	v2.add_child(UI.spacer(false))
	v2.add_child(UI.heading("Credits", UI.PINK, 16))
	var cr := UI.label("Luckforge 2.0. Made with Godot Engine.\nIcons: Twemoji by Twitter and contributors, CC-BY 4.0.\nFonts: Cinzel and Outfit (SIL Open Font License), DejaVu Sans.\nSound and music made for this game.", 13, UI.DIM)
	cr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v2.add_child(cr)
	root.add_child(c2)


func _slider(text: String, key: String) -> Control:
	var h := UI.hbox(12)
	var l := UI.label(text, 15, UI.TEXT)
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Game.settings.get(key, 1.0))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	var pct := UI.label("%d%%" % int(s.value * 100), 14, UI.DIM, "body", 650)
	pct.custom_minimum_size = Vector2(50, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v):
		Game.settings[key] = v
		pct.text = "%d%%" % int(v * 100)
		if key in ["master", "music", "sfx"]:
			Sfx.update_volume()
			if key != "music":
				Sfx.play("ping", 1.0 + v * 0.5, 0.0, 0.08))
	h.add_child(s)
	h.add_child(pct)
	return h


func _toggle(text: String, key: String, extra: Callable = Callable()) -> Control:
	var c := CheckButton.new()
	c.text = text
	c.focus_mode = Control.FOCUS_NONE
	c.button_pressed = bool(Game.settings.get(key, false))
	c.add_theme_font_size_override("font_size", 15)
	c.toggled.connect(func(on):
		Sfx.play("click")
		if extra.is_valid():
			extra.call(on)
		else:
			Game.settings[key] = on)
	c.set_meta("key", key)
	return c


func _choice(text: String, key: String, labels: Array, values: Array) -> Control:
	var h := UI.hbox(12)
	var l := UI.label(text, 15, UI.TEXT)
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.add_theme_font_size_override("font_size", 14)
	for s in labels:
		o.add_item(s)
	var idx := values.find(Game.settings.get(key))
	o.select(maxi(idx, 0))
	o.item_selected.connect(func(i):
		Sfx.play("click")
		Game.settings[key] = values[i]
		Game.changed.emit())
	h.add_child(o)
	return h


func refresh() -> void:
	pass


func on_show() -> void:
	for c in find_children("*", "CheckButton", true, false):
		var key: String = c.get_meta("key", "")
		if key != "":
			c.set_pressed_no_signal(bool(Game.settings.get(key, false)))


func badge() -> bool:
	return false
