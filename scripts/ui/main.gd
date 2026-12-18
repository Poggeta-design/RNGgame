extends Control
## Root of the game screen: backdrop, top bar, navigation, views, overlays.

const VIEWS := [
	{"id": "forge", "name": "Forge", "icon": "1f52e", "script": "res://scripts/ui/views/forge_view.gd", "key": KEY_1},
	{"id": "charms", "name": "Charms", "icon": "1f9ff", "script": "res://scripts/ui/views/charms_view.gd", "key": KEY_2},
	{"id": "gear", "name": "Gear", "icon": "2694", "script": "res://scripts/ui/views/gear_view.gd", "key": KEY_3},
	{"id": "rifts", "name": "Rifts", "icon": "1f300", "script": "res://scripts/ui/views/rifts_view.gd", "key": KEY_NONE},
	{"id": "reforge", "name": "Reforge", "icon": "1f525", "script": "res://scripts/ui/views/reforge_view.gd", "key": KEY_4},
	{"id": "ascend", "name": "Ascend", "icon": "1f31f", "script": "res://scripts/ui/views/ascend_view.gd", "key": KEY_5},
	{"id": "transcend", "name": "Transcend", "icon": "1f4a0", "script": "res://scripts/ui/views/transcend_view.gd", "key": KEY_NONE},
	{"id": "trials", "name": "Trials", "icon": "1f3c6", "script": "res://scripts/ui/views/trials_view.gd", "key": KEY_6},
	{"id": "index", "name": "Index", "icon": "1f4d6", "script": "res://scripts/ui/views/index_view.gd", "key": KEY_7},
	{"id": "feats", "name": "Feats", "icon": "1f3c5", "script": "res://scripts/ui/views/feats_view.gd", "key": KEY_8},
	{"id": "stats", "name": "Stats", "icon": "1f4c8", "script": "res://scripts/ui/views/stats_view.gd", "key": KEY_9},
	{"id": "settings", "name": "Settings", "icon": "2699", "script": "res://scripts/ui/views/settings_view.gd", "key": KEY_0},
]

var bg: ColorRect
var bg_mat: ShaderMaterial
var shell: Control
var content: Control
var fx: Node
var reveal: Control
var star_layer: Control
var modal_layer: Control
var toast_box: VBoxContainer
var views := {}
var nav := {}
var nav_badge := {}
var current := ""
var cur_boxes := {}
var cur_labels := {}
var shown := {}
var stat_luck: Label
var stat_rps: Label
var chip_row: HBoxContainer
var shake := 0.0
var flash := 0.0
var pulse := 0.0
var omen_amt := 0.0
var refresh_acc := 0.0
var modal: Control = null
var modal_queue: Array = []
var holding := false
var hold_acc := 0.0
var unlocked := {}
var last_reveal := -10.0
var bg_tint := Color(0.48, 0.3, 1.0)
var transition: ColorRect


func _ready() -> void:
	theme = UI.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg = ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/bg.gdshader")
	bg.material = bg_mat
	add_child(bg)
	shell = Control.new()
	shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shell)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(margin)
	var root := UI.vbox(14)
	margin.add_child(root)
	root.add_child(_build_top())
	var body := UI.hbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_nav())
	content = Control.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(content)
	for v in VIEWS:
		var view: Control = load(v.script).new()
		view.name = v.id
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		view.visible = false
		content.add_child(view)
		views[v.id] = view
		if view.has_method("setup"):
			view.setup(self)
	# overlays
	fx = load("res://scripts/ui/fx.gd").new()
	add_child(fx)
	star_layer = Control.new()
	star_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	star_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(star_layer)
	toast_box = UI.vbox(6)
	toast_box.anchor_left = 1.0
	toast_box.anchor_right = 1.0
	toast_box.anchor_top = 1.0
	toast_box.anchor_bottom = 1.0
	toast_box.offset_left = -400
	toast_box.offset_right = -24
	toast_box.offset_top = -420
	toast_box.offset_bottom = -24
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	reveal = load("res://scripts/ui/reveal.gd").new()
	add_child(reveal)
	reveal.setup(self)
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(modal_layer)
	transition = ColorRect.new()
	transition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	transition.color = Color(1, 1, 1, 0)
	transition.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(transition)
	# signals
	Game.rolled.connect(_on_rolled)
	Game.notify.connect(func(t, c, i): toast(t, c, i))
	Game.prestiged.connect(_on_prestiged)
	Game.draft_ready.connect(_on_draft)
	Game.omen_changed.connect(_on_omen)
	Game.star_spawned.connect(_spawn_star)
	Game.feat_unlocked.connect(_on_feat)
	Game.discovered.connect(_on_discovered)
	Game.item_dropped.connect(_on_item)
	Game.chain_burst.connect(func(lv):
		fx.banner("OVERLOAD", "Chain %d: charms fire 50%% more, x3 Coins" % lv, UI.PINK, "26a1")
		Sfx.play("hit1", 1.2, -6.0, 0.5)
		screen_flash(UI.PINK, 0.25))
	Game.rift_ended.connect(_on_rift_end)
	Game.rune_dropped.connect(_on_rune)
	for v in VIEWS:
		unlocked[v.id] = _view_unlocked(v.id)
	show_view("forge")
	_refresh_nav()
	refresh()
	_on_omen()
	Sfx.start_music()
	if not Game.offline_report.is_empty():
		_show_offline.call_deferred()
	elif Game.life.rolls == 0:
		_show_welcome.call_deferred()
	if Game.settings.get("fullscreen", false):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


# ================================================================== top bar

func _build_top() -> Control:
	var bar := PanelContainer.new()
	var st := UI.glass(10)
	st.content_margin_left = 20
	st.content_margin_right = 20
	bar.add_theme_stylebox_override("panel", st)
	bar.custom_minimum_size = Vector2(0, 66)
	var h := UI.hbox(22)
	bar.add_child(h)
	var logo_box := UI.vbox(-6)
	logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	var logo := UI.label("LUCKFORGE", 30, UI.GOLD, "display", 900)
	var lm := ShaderMaterial.new()
	lm.shader = UI.shader("res://shaders/rarity_text.gdshader")
	lm.set_shader_parameter("c1", Color("ffcf6b"))
	lm.set_shader_parameter("c2", Color("ff8a4c"))
	lm.set_shader_parameter("mode", 1)
	lm.set_shader_parameter("speed", 0.35)
	logo.material = lm
	logo.add_theme_color_override("font_color", Color.WHITE)
	UI.glow(logo, UI.EMBER, 0.35)
	logo_box.add_child(logo)
	h.add_child(logo_box)
	var sep := VSeparator.new()
	sep.add_theme_stylebox_override("separator", UI.box(UI.LINE, Color.TRANSPARENT, 0, 0, 0.0))
	sep.add_theme_constant_override("separation", 2)
	h.add_child(sep)
	for c in ["coins", "gems", "embers", "starlight", "aether"]:
		var b := UI.hbox(8)
		b.add_child(UI.icon(UI.CUR[c].icon, 26))
		var col := UI.vbox(-5)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		var amt := UI.label("0", 22, UI.TEXT, "body", 750)
		col.add_child(amt)
		col.add_child(UI.label(UI.CUR[c].name, 12, UI.CUR[c].c.lerp(UI.DIM, 0.4), "body", 600))
		b.add_child(col)
		b.custom_minimum_size = Vector2(120, 0)
		h.add_child(b)
		cur_boxes[c] = b
		cur_labels[c] = amt
		UI.tip(b, _cur_tip(c))
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	chip_row = UI.hbox(6)
	chip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_row.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(chip_row)
	for pair in [["Luck", UI.GREEN], ["Rolls / sec", UI.CYAN]]:
		var sv := UI.vbox(-5)
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		var val := UI.label("", 22, UI.TEXT, "body", 750)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sv.add_child(val)
		var cap := UI.label(pair[0], 12, pair[1].lerp(UI.DIM, 0.4), "body", 600)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sv.add_child(cap)
		sv.custom_minimum_size = Vector2(100, 0)
		h.add_child(sv)
		if pair[0] == "Luck":
			stat_luck = val
			UI.tip(sv, "Luck makes every rarity more likely.\nRarities rarer than 1 in [Luck] get easier; anything at or below it becomes your floor.")
			sv.mouse_filter = Control.MOUSE_FILTER_PASS
		else:
			stat_rps = val
	return bar


func _cur_tip(c: String) -> String:
	match c:
		"coins": return "Coins come from every roll. Spend them on upgrades. Reset by Reforge."
		"gems": return "Gems come from Uncommon and better rolls. Spend them on charm capsules and board cells. Never reset."
		"embers": return "Embers come from Reforging. Spend them in the Forge tree."
		"starlight": return "Starlight comes from Ascending. Spend it on the Star Chart."
		"aether": return "Aether comes from Transcending. Spend it in the Aether tree. Never reset."
	return ""


# ================================================================== nav

func _build_nav() -> Control:
	var p := PanelContainer.new()
	var st := UI.glass(10)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(196, 0)
	var v := UI.vbox(4)
	p.add_child(v)
	for vd in VIEWS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.custom_minimum_size = Vector2(0, 50)
		b.toggle_mode = true
		_style_nav(b)
		var row := UI.hbox(12)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 14
		row.offset_right = -10
		row.add_child(UI.icon(vd.icon, 24))
		var l := UI.label(vd.name, 17, UI.TEXT, "body", 650)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(l)
		var badge := Panel.new()
		badge.custom_minimum_size = Vector2(9, 9)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_theme_stylebox_override("panel", UI.box(UI.GOLD, Color.TRANSPARENT, 5, 0, 0.0))
		badge.visible = false
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(badge)
		b.add_child(row)
		b.pressed.connect(func():
			Sfx.play("click")
			show_view(vd.id))
		b.mouse_entered.connect(func(): Sfx.play("hover", 1.0, -16.0, 0.04))
		v.add_child(b)
		nav[vd.id] = b
		nav_badge[vd.id] = badge
	v.add_child(UI.spacer(false))
	var hint := UI.label("Space: roll   A: auto\nB: boons   1-0: tabs", 12, UI.FAINT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	return p


func _style_nav(b: Button) -> void:
	var n := UI.box(Color(0, 0, 0, 0), Color.TRANSPARENT, 10, 0, 0.0)
	var h := UI.box(Color(1, 1, 1, 0.05), Color.TRANSPARENT, 10, 0, 0.0)
	var on := UI.box(Color(UI.GOLD, 0.13), Color(UI.GOLD, 0.45), 10, 1, 0.0)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _view_unlocked(id: String) -> bool:
	match id:
		"forge", "settings", "stats": return true
		"charms": return Game.life.capsules > 0 or Game.cur.gems >= Game.capsule_cost("basic") - 0.5 or Game.life.reforges > 0
		"reforge": return Game.life.reforges > 0 or Game.asc.coins >= Game.REFORGE_REQ - 3.0 or Game.life.ascends > 0
		"ascend": return Game.ascend_unlocked()
		"trials": return Game.trials_unlocked()
		"index": return Game.life.rolls >= 25
		"feats": return Game.feats.size() > 0
		"gear": return Game.gear_unlocked()
		"rifts": return Game.rift_unlocked()
		"transcend": return Game.transcend_unlocked()
	return true


func _refresh_nav() -> void:
	for vd in VIEWS:
		var id: String = vd.id
		var ok := _view_unlocked(id)
		if ok and not unlocked.get(id, false):
			unlocked[id] = true
			if id != "feats":
				toast("New tab unlocked: %s" % vd.name, UI.GOLD, vd.icon)
				Sfx.play("unlock")
			Game.seen["new_" + id] = true
		nav[id].visible = unlocked.get(id, false)
		nav[id].button_pressed = id == current
		var badge := false
		if views[id].has_method("badge"):
			badge = views[id].badge()
		if Game.seen.get("new_" + id, false):
			badge = true
		nav_badge[id].visible = badge and id != current


func show_view(id: String) -> void:
	if not unlocked.get(id, false):
		return
	if current != "" and views.has(current):
		views[current].visible = false
		if views[current].has_method("on_hide"):
			views[current].on_hide()
	current = id
	Game.seen.erase("new_" + id)
	var v: Control = views[id]
	v.visible = true
	v.modulate.a = 0.0
	v.position.y = 8
	var tw := create_tween().set_parallel(true)
	tw.tween_property(v, "modulate:a", 1.0, 0.18)
	tw.tween_property(v, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if v.has_method("on_show"):
		v.on_show()
	_refresh_nav()


# ================================================================== frame

func _process(delta: float) -> void:
	# held Space keeps rolling as the cooldown allows
	if holding and modal == null and not reveal.active:
		hold_acc += delta
		if Game.manual_cd <= 0.0 and hold_acc > 0.05:
			_manual_roll()
	# screen shake and flashes
	var s: float = Game.settings.get("shake", 1.0)
	if shake > 0.0 and s > 0.0:
		shell.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 14.0 * s
		shake = maxf(0.0, shake - delta * 2.6)
	else:
		shell.position = Vector2.ZERO
	flash = maxf(0.0, flash - delta * 2.2)
	pulse = maxf(0.0, pulse - delta * 1.2)
	var target := 1.0 if Game.omen.id != "" else 0.0
	omen_amt = move_toward(omen_amt, target, delta * 0.5)
	bg_mat.set_shader_parameter("flash", flash * 0.55)
	bg_mat.set_shader_parameter("pulse", pulse)
	bg_mat.set_shader_parameter("omen_amt", omen_amt)
	bg_mat.set_shader_parameter("res", size)
	# smooth counters
	for c in cur_labels:
		var real: float = Game.cur[c]
		var prev: float = shown.get(c, real)
		if N.is_zero(real) or N.is_zero(prev) or absf(real - prev) > 3.0 or real < prev:
			shown[c] = real
		else:
			shown[c] = lerpf(prev, real, minf(1.0, delta * 9.0))
		cur_labels[c].text = UI.num(shown[c])
	refresh_acc += delta
	if refresh_acc >= 0.25:
		refresh_acc = 0.0
		refresh()


func refresh() -> void:
	cur_boxes.gems.visible = not N.is_zero(Game.cur.gems) or Game.life.capsules > 0
	cur_boxes.embers.visible = not N.is_zero(Game.life.embers)
	cur_boxes.starlight.visible = not N.is_zero(Game.life.starlight)
	cur_boxes.aether.visible = not N.is_zero(Game.life.aether)
	stat_luck.text = "x" + _short(Game.luck_log())
	stat_rps.text = Defs.fnum(snappedf(Game.rps(), 0.01)) if Game.auto_unlocked() else "manual"
	_refresh_chips()
	_refresh_nav()
	if views.has(current) and views[current].has_method("refresh"):
		views[current].refresh()


func _short(l: float) -> String:
	if l < 3.0:
		return Defs.fnum(snappedf(pow(10.0, l), 0.01))
	return UI.num(l)


func _refresh_chips() -> void:
	UI.clear(chip_row)
	if Game.run.trial != "":
		var t: Dictionary = Defs.TRIALS[Game.run.trial]
		chip_row.add_child(_chip(t.icon, "Trial: %s" % t.name, UI.GOLD, -1.0, "%s\nGoal: %s Coins this run" % [t.rule, UI.num(t.goal)]))
	if Game.omen.id != "":
		var o: Dictionary = Defs.OMENS[Game.omen.id]
		chip_row.add_child(_chip(o.icon, o.name, o.c, Game.omen.left / maxf(Game.omen.dur, 1.0), "%s\n%s left" % [o.desc, N.fmt_time(Game.omen.left)]))
	for b in Game.buffs:
		var txt := []
		for k in b.fx:
			txt.append("%s x%s" % [k.capitalize(), Defs.fnum(b.fx[k])])
		chip_row.add_child(_chip(b.icon, b.name, UI.PINK, b.left / maxf(b.dur, 1.0), "%s\n%s left" % [", ".join(txt), N.fmt_time(b.left)]))
	if not Game.rift.is_empty():
		var rf: Dictionary = Game.rift
		var names := []
		for cid in Game.rift_curses(int(rf.tier)):
			names.append(Defs.CURSES[cid].desc)
		chip_row.add_child(_chip("1f300", "Rift %d  %d%%  %ds" % [rf.tier, int(Game.rift_progress() * 100.0), int(ceil(rf.left))], Color("b48cff"), rf.left / rf.dur,
			"Earn %s Coins before time runs out.\nCurses: %s" % [UI.num(rf.hp), ", ".join(names) if not names.is_empty() else "none"]))
	if int(Game.run.chain) >= 3 or int(Game.run.burst) > 0:
		var ov: bool = int(Game.run.burst) > 0
		var cm: float = Game.chain_mult()
		chip_row.add_child(_chip("26d3", ("OVERLOAD x%d" % Game.run.burst) if ov else "Chain %d  x%s" % [Game.run.chain, Defs.fnum(cm)], UI.PINK if ov else UI.CYAN,
			-1.0, "Rolls where %d or more charms fire add a link to your chain (the bar rises as the chain grows). A roll below that halves it.\nOVERLOAD at %d links: for 5 rolls charms fire 50%% more often and Coins are x3. Each Overload doubles the next target." % [Game.chain_need(), Game.run.get("next_burst", 25)]))
	if Game.run.chronos > 0:
		chip_row.add_child(_chip("1f570", "Chronos x%d" % Game.run.chronos, UI.STAR, -1.0, "Your next %d rolls have boosted Luck" % Game.run.chronos))


func _chip(icon: String, text: String, color: Color, frac: float, tip: String) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(color, 0.14), Color(color, 0.45), 18, 1, 6.0))
	var h := UI.hbox(6)
	h.add_child(UI.icon(icon, 20))
	var l := UI.label(text, 14, color.lerp(Color.WHITE, 0.5), "body", 650)
	h.add_child(l)
	if frac >= 0.0:
		var b := UI.bar(color, 4)
		b.custom_minimum_size = Vector2(36, 4)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.value = frac
		h.add_child(b)
	p.add_child(h)
	p.tooltip_text = tip
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p


# ================================================================== input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SPACE and not event.echo:
		holding = event.pressed
		hold_acc = 0.0
		if event.pressed:
			if reveal.active:
				reveal.skip()
			elif modal == null:
				_manual_roll()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		if reveal.active:
			reveal.skip()
		elif modal != null and modal.get_meta("closable", true):
			close_modal()
		return
	if modal != null:
		return
	if event.keycode == KEY_A and Game.auto_unlocked():
		Game.settings.auto_on = not Game.settings.auto_on
		toast("Auto-roll %s" % ("on" if Game.settings.auto_on else "off"), UI.CYAN, "2699")
		refresh()
	elif event.keycode == KEY_B and not Game.run.draft.is_empty():
		open_draft()
	elif event.keycode == KEY_F11:
		_toggle_fullscreen()
	else:
		for vd in VIEWS:
			if event.keycode == vd.key and unlocked.get(vd.id, false):
				Sfx.play("click")
				show_view(vd.id)


func _toggle_fullscreen() -> void:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	Game.settings.fullscreen = not fs


func _manual_roll() -> void:
	hold_acc = 0.0
	if Game.try_manual_roll():
		pass
	elif Game.manual_cd > 0.0:
		pass


# ================================================================== events

func _on_rolled(r: Dictionary) -> void:
	var tier: int = r.tier
	# sound for the landing
	var rv := Defs.reveal_tier_for(tier)
	if r.manual or Game.rps() < 4.0 or rv >= 1:
		if tier >= 3:
			Sfx.play("land%d" % clampi(rv + 1, 1, 4), 1.0, -4.0 if r.manual else -8.0, 0.08)
		elif r.manual:
			Sfx.play("roll", randf_range(0.95, 1.08), -6.0, 0.03)
	if r.mut > 0 and (r.manual or r.mut >= 2):
		Sfx.play("shimmer", 1.0 + 0.1 * r.mut, -6.0, 0.15)
	# big reveals for rolls that are genuinely rare for you
	var odds: Array = Game.tier_odds(r.luck)
	var p: float = odds[tier] if tier < odds.size() else 0.0
	var want := _reveal_wanted(r, p)
	if want and not reveal.active and Time.get_ticks_msec() / 1000.0 - last_reveal > 1.5:
		last_reveal = Time.get_ticks_msec() / 1000.0
		reveal.play(r, p)
	elif tier >= 5 and r.coins > Game.run.best_roll - 0.01:
		pulse = minf(1.0, pulse + 0.4)
	if views.forge.visible:
		views.forge.on_roll(r, reveal.active)


func _reveal_wanted(r: Dictionary, p: float) -> bool:
	var mode: int = int(Game.settings.get("reveal_min", 4))
	if mode <= 0:
		return false
	if r.new_tier and r.tier >= 3:
		return true
	match mode:
		1: return r.new_tier and r.tier >= 3
		2: return r.tier >= 3 and p > 0.0 and p < 1.0e-5
		3: return r.tier >= 3 and p > 0.0 and p < 1.0e-3
		_: return r.tier >= 3 and p > 0.0 and p < 2.0e-3
	return false


func _on_prestiged(kind: String) -> void:
	var col := UI.EMBER
	match kind:
		"ascend": col = UI.STAR
		"transcend": col = Color.WHITE
		"trial", "trial_done": col = UI.GOLD
		"reset", "load": col = Color.WHITE
	transition.color = Color(col, 0.0)
	var tw := create_tween()
	tw.tween_property(transition, "color:a", 0.85, 0.12)
	tw.tween_property(transition, "color:a", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shake = 0.8
	if kind == "reforge":
		Sfx.play("reforge")
	elif kind == "ascend" or kind == "transcend":
		Sfx.play("ascend")
	elif kind == "trial_done":
		Sfx.play("feat")
	for v in views.values():
		if v.has_method("on_prestige"):
			v.on_prestige()
	refresh()


func _on_draft() -> void:
	Sfx.play("boon_ready", 1.0, -4.0, 0.5)
	if views.forge.has_method("on_draft"):
		views.forge.on_draft()


func _on_omen() -> void:
	if Game.omen.id != "":
		var o: Dictionary = Defs.OMENS[Game.omen.id]
		bg_mat.set_shader_parameter("omen", o.c)
		Sfx.play("omen")
		fx.banner(o.name.to_upper(), o.desc, o.c, o.icon)


func _on_feat(id: String) -> void:
	for f in Defs.feats():
		if f.id == id:
			toast("Feat unlocked: %s  (x1.04 Luck)" % f.name, UI.GOLD, f.icon, 5.0)
			Sfx.play("feat", 1.0, -4.0, 0.3)
			return


func _on_item(it: Dictionary) -> void:
	if Game.gear.drops == 1:
		toast("You found your first item! Open the Gear tab to equip it.", UI.GOLD, "1f392", 6.0)
		Sfx.play("unlock", 1.0, -4.0)
		return
	if it.get("salvaged", false):
		return
	if it.rarity == Gear.UNIQUE:
		toast("UNIQUE: %s" % it.name, Gear.RARITY[3].c, Gear.BASES[it.base].icon, 6.0)
		Sfx.play("charm_new", 0.9, -2.0, 0.3)
		screen_flash(Gear.RARITY[3].c, 0.2)
	elif it.rarity == Gear.RARE:
		toast("Rare item: %s" % it.name, Gear.RARITY[2].c, Gear.BASES[it.base].icon, 3.0)
		Sfx.play("coin", 0.8, -8.0, 0.3)


func _on_rift_end(success: bool, t: int, loot: Array) -> void:
	if success:
		fx.banner("RIFT %d CLEARED" % t, "%d items and runes dropped. Check the Gear tab." % loot.size(), Color("b48cff"), "1f300")
		Sfx.play("hit2", 1.0, -2.0, 0.5)
		screen_flash(Color("b48cff"), 0.35)
	else:
		toast("Rift %d failed. The Rift closed." % t, UI.RED, "1f300", 4.0)
		Sfx.play("deny")


func _on_rune(id: String, n: int) -> void:
	if Gear.RUNES[id].w <= 5.0:
		toast("Found %s" % Gear.RUNES[id].name, UI.PINK, Gear.RUNES[id].icon, 3.0)


func _on_discovered(tier: int, mut: int) -> void:
	if mut > 0:
		var md: Dictionary = Defs.MUTATIONS[mut]
		toast("Index: %s %s" % [md.name, Defs.rarity_name(tier)], md.c, "1f4d6", 3.0)
	elif tier >= 1 and not reveal.active:
		toast("New rarity: %s" % Defs.rarity_name(tier), Defs.rarity_color(tier), "1f4d6", 3.0)


# ================================================================== stars

func _spawn_star() -> void:
	var s: Control = load("res://scripts/ui/shooting_star.gd").new()
	star_layer.add_child(s)
	s.setup(self)
	Sfx.play("star_appear", 1.0, -6.0)


# ================================================================== toasts

func toast(text: String, color: Color = UI.GOLD, icon: String = "", dur: float = 3.5) -> void:
	if toast_box.get_child_count() >= 4:
		var old := toast_box.get_child(0)
		toast_box.remove_child(old)
		old.queue_free()
	var p := PanelContainer.new()
	var st := UI.box(Color(0.07, 0.05, 0.13, 0.95), Color(color, 0.5), 10, 1, 10.0, 8.0)
	st.border_width_left = 4
	p.add_theme_stylebox_override("panel", st)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UI.hbox(10)
	if icon != "":
		h.add_child(UI.icon(icon, 22))
	var l := UI.label(text, 14, color.lerp(Color.WHITE, 0.55), "body", 600)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(300, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	p.add_child(h)
	toast_box.add_child(p)
	p.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(dur)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


# ================================================================== modals

func open_modal(m: Control, closable: bool = true) -> void:
	if modal != null:
		modal_queue.append([m, closable])
		return
	modal = m
	m.set_meta("closable", closable)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.0, 0.03, 0.0)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.name = "Dim"
	modal_layer.add_child(dim)
	dim.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and closable:
			close_modal())
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.name = "Center"
	modal_layer.add_child(center)
	center.add_child(m)
	m.pivot_offset = m.get_combined_minimum_size() / 2.0
	m.scale = Vector2(0.92, 0.92)
	m.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(dim, "color:a", 0.72, 0.2)
	tw.tween_property(m, "modulate:a", 1.0, 0.18)
	tw.tween_property(m, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("open", 1.0, -8.0)


func close_modal() -> void:
	if modal == null:
		return
	UI.clear(modal_layer)
	modal = null
	if not modal_queue.is_empty():
		var next: Array = modal_queue.pop_front()
		open_modal(next[0], next[1])


func modal_card(title: String, color: Color = UI.GOLD, width: float = 560.0) -> Array:
	var p := PanelContainer.new()
	var st := UI.box(Color(0.08, 0.06, 0.15, 0.97), Color(color, 0.45), 20, 1, 28.0, 30.0)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(width, 0)
	var v := UI.vbox(14)
	p.add_child(v)
	if title != "":
		var t := UI.label(title, 30, color, "display", 800)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.glow(t, color, 0.35)
		v.add_child(t)
	return [p, v]


func confirm(title: String, body: String, ok_text: String, color: Color, on_ok: Callable) -> void:
	var mc := modal_card(title, color, 520)
	var v: VBoxContainer = mc[1]
	var l := UI.label(body, 17, UI.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var no := UI.button("Cancel")
	no.custom_minimum_size = Vector2(150, 46)
	no.pressed.connect(close_modal)
	var yes := UI.button(ok_text, color, 17)
	UI.tint(yes, color, true)
	yes.custom_minimum_size = Vector2(200, 46)
	yes.pressed.connect(func():
		close_modal()
		on_ok.call())
	row.add_child(no)
	row.add_child(yes)
	v.add_child(row)
	open_modal(mc[0])


func open_draft() -> void:
	if Game.run.draft.is_empty() or modal != null:
		return
	var m: Control = load("res://scripts/ui/draft.gd").new()
	m.setup(self)
	open_modal(m, true)


func _show_welcome() -> void:
	var mc := modal_card("Welcome to Luckforge", UI.GOLD, 620)
	var v: VBoxContainer = mc[1]
	var sub := UI.label("Roll fate. Forge luck.", 18, UI.DIM, "display", 700)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var lines := [
		["1f52e", "Click the Forge or hold Space to roll. Rarer results pay far more."],
		["1fa99", "Spend Coins on upgrades on the left. Luck makes rare rolls common."],
		["1f9ff", "Charms sit on your board and fire on their own every roll. Many can fire at once."],
		["1f320", "Fill the boon meter to pick a boon, and watch the sky for shooting stars."],
	]
	for ln in lines:
		var h := UI.hbox(14)
		h.add_child(UI.icon(ln[0], 34))
		var l := UI.label(ln[1], 16, UI.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		v.add_child(h)
	var b := UI.button("Start rolling", UI.GOLD, 18)
	UI.tint(b, UI.GOLD, true)
	b.custom_minimum_size = Vector2(240, 50)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		Sfx.play("click")
		close_modal())
	v.add_child(b)
	open_modal(mc[0])


func _show_offline() -> void:
	var r: Dictionary = Game.offline_report
	var mc := modal_card("Welcome back", UI.CYAN, 560)
	var v: VBoxContainer = mc[1]
	var sub := UI.label("You were away for %s. The forge kept rolling." % N.fmt_time(r.away), 16, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rows := []
	if not N.is_zero(r.coins):
		rows.append(["Coins", "+" + UI.num(r.coins), UI.GOLD])
	if not N.is_zero(r.gems):
		rows.append(["Gems", "+" + UI.num(r.gems), UI.CYAN])
	if r.rolls > 0:
		rows.append(["Rolls", UI.comma(r.rolls), UI.TEXT])
	if r.best >= 0:
		rows.append(["Best roll", Defs.rarity_name(r.best), Defs.rarity_color(r.best)])
	for row in rows:
		grid.add_child(UI.label(row[0], 17, UI.DIM))
		grid.add_child(UI.label(row[1], 20, row[2], "body", 750))
	v.add_child(grid)
	if not r.found.is_empty():
		var names := []
		for t in r.found:
			names.append(Defs.rarity_name(t))
		var f := UI.label("New discoveries: " + ", ".join(names), 16, UI.GOLD, "body", 650)
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(f)
	var b := UI.button("Collect", UI.CYAN, 18)
	UI.tint(b, UI.CYAN, true)
	b.custom_minimum_size = Vector2(200, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		Sfx.play("coin")
		close_modal())
	v.add_child(b)
	open_modal(mc[0])
	Game.offline_report = {}


func screen_flash(c: Color, amount: float) -> void:
	bg_mat.set_shader_parameter("flash_color", c)
	flash = maxf(flash, amount)
