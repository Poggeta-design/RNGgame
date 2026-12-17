extends Control
## Settings: sound, effects, saving and reset.

var main
var sfx_slider: HSlider
var shake_cb: CheckButton
var popups_cb: CheckButton
var full_cb: CheckButton
var io_text: TextEdit


func setup(m) -> void:
	main = m
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var p := UI.panel(UI.MAGENTA, 0.35, 24.0)
	p.custom_minimum_size = Vector2(720, 0)
	center.add_child(p)
	var v := UI.vbox(14)
	p.add_child(v)
	v.add_child(UI.title("SETTINGS", 26, UI.MAGENTA))
	var r := UI.hbox(12)
	r.add_child(UI.label("Sound effects", 17))
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.custom_minimum_size = Vector2(300, 24)
	sfx_slider.value = Game.settings.sfx
	sfx_slider.value_changed.connect(func(x):
		Game.settings.sfx = x
		Sfx.play("coin", 1.0, 0.0, 0.15))
	r.add_child(sfx_slider)
	v.add_child(r)
	shake_cb = CheckButton.new()
	shake_cb.text = "Screen shake"
	shake_cb.button_pressed = Game.settings.shake
	shake_cb.toggled.connect(func(x): Game.settings.shake = x)
	v.add_child(shake_cb)
	popups_cb = CheckButton.new()
	popups_cb.text = "Floating numbers"
	popups_cb.button_pressed = Game.settings.popups
	popups_cb.toggled.connect(func(x): Game.settings.popups = x)
	v.add_child(popups_cb)
	full_cb = CheckButton.new()
	full_cb.text = "Fullscreen"
	full_cb.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	full_cb.toggled.connect(func(x):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if x else DisplayServer.WINDOW_MODE_WINDOWED))
	v.add_child(full_cb)
	v.add_child(HSeparator.new())
	v.add_child(UI.title("SAVE", 18, UI.CYAN))
	v.add_child(UI.label("The game saves every 30 seconds and when you close it.", 14, UI.DIM))
	var sr := UI.hbox(10)
	var save := UI.button("Save now", UI.CYAN)
	save.pressed.connect(func():
		Game.save_game()
		main.toast("Game saved", UI.CYAN))
	sr.add_child(save)
	var exp := UI.button("Export to box", UI.CYAN)
	exp.pressed.connect(func():
		io_text.text = Marshalls.utf8_to_base64(JSON.stringify(Game.to_dict()))
		DisplayServer.clipboard_set(io_text.text)
		main.toast("Save exported and copied to clipboard", UI.CYAN))
	sr.add_child(exp)
	var imp := UI.button("Import from box", UI.CYAN)
	imp.pressed.connect(_import)
	sr.add_child(imp)
	v.add_child(sr)
	io_text = TextEdit.new()
	io_text.custom_minimum_size = Vector2(0, 80)
	io_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	io_text.placeholder_text = "Exported save text appears here. Paste a save here to import it."
	v.add_child(io_text)
	v.add_child(HSeparator.new())
	var reset := UI.button("Hard reset (delete everything)", UI.RED)
	reset.pressed.connect(func():
		main.show_modal("HARD RESET?", "This deletes your save completely. There is no undo.", UI.RED,
			[["Delete everything", func(): Game.hard_reset()], ["Cancel", Callable(), UI.FAINT]]))
	v.add_child(reset)
	var credit := UI.label("Luckforge  ·  made with Godot  ·  fonts: Orbitron, Exo 2 (OFL), DejaVu", 12, UI.FAINT)
	v.add_child(credit)


func _import() -> void:
	var txt := io_text.text.strip_edges()
	if txt == "":
		return
	var raw := Marshalls.base64_to_utf8(txt)
	var d = JSON.parse_string(raw)
	if typeof(d) != TYPE_DICTIONARY:
		main.toast("That save text is not valid", UI.RED)
		return
	var f := FileAccess.open(Game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(raw)
	f.close()
	Game.new_game()
	Game.load_game()
	Game.offline_report = {}
	Game.prestiged.emit(-1)
	main.toast("Save imported", UI.CYAN)


func refresh() -> void:
	pass
