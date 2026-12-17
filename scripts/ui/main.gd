extends Control
## Root of the game screen: background, top bar, navigation, views and effects.

const VIEWS := [
	{"id": "roll", "name": "ROLL", "glyph": "⚄", "script": "res://scripts/ui/roll_view.gd"},
	{"id": "tree", "name": "TREE", "glyph": "✶", "script": "res://scripts/ui/tree_view.gd"},
	{"id": "cards", "name": "CARDS", "glyph": "♠", "script": "res://scripts/ui/cards_view.gd"},
	{"id": "slots", "name": "SLOTS", "glyph": "7", "script": "res://scripts/ui/slots_view.gd"},
	{"id": "wheel", "name": "WHEEL", "glyph": "◎", "script": "res://scripts/ui/wheel_view.gd"},
	{"id": "prestige", "name": "PRESTIGE", "glyph": "✦", "script": "res://scripts/ui/prestige_view.gd"},
	{"id": "stats", "name": "STATS", "glyph": "≡", "script": "res://scripts/ui/stats_view.gd"},
	{"id": "settings", "name": "SETTINGS", "glyph": "⚙", "script": "res://scripts/ui/settings_view.gd"},
]

var bg: ColorRect
var bg_mat: ShaderMaterial
var shell: Control
var content: Control
var fx
var views := {}
var nav_buttons := {}
var nav_badges := {}
var current := ""
var cur_labels := {}
var cur_boxes := {}
var buff_row: HBoxContainer
var stat_luck: Label
var stat_speed: Label
var shake := 0.0
var flash := 0.0
var refresh_acc := 0.0
var known_unlocks := {}
var modal: Control
var last_float := 0.0
var last_burst := 0.0
var last_callout := 0.0
var last_callout_power := 0


func _ready() -> void:
	theme = UI.build_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# background
	bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/background.gdshader")
	bg.material = bg_mat
	add_child(bg)
	# shell (shakes)
	shell = Control.new()
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shell)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	shell.add_child(margin)
	var root := UI.vbox(12)
	margin.add_child(root)
	root.add_child(_build_top_bar())
	var body := UI.hbox(14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	body.add_child(_build_nav())
	content = Control.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(content)
	for v in VIEWS:
		var view: Control = load(v.script).new()
		view.name = v.id
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		view.visible = false
		content.add_child(view)
		views[v.id] = view
		if view.has_method("setup"):
			view.setup(self)
	# effects overlay
	fx = load("res://scripts/ui/fx.gd").new()
	add_child(fx)
	# signals
	Game.rolled.connect(_on_rolled)
	Game.notify.connect(func(text, color): toast(text, color))
	Game.prestiged.connect(_on_prestiged)
	Game.bought.connect(_on_bought)
	Game.hand_resolved.connect(_on_hand)
	Game.slot_spun.connect(_on_slots)
	Game.wheel_spun.connect(_on_wheel)
	for id in Game.owned_mods():
		known_unlocks[id] = true
	show_view("roll")
	refresh()
	if not Game.offline_report.is_empty():
		_show_offline.call_deferred()
	elif Game.life.rolls == 0:
		_show_welcome.call_deferred()


func _build_top_bar() -> Control:
	var bar := PanelContainer.new()
	var bs := UI.box(Color(0, 0, 0, 0), Color.TRANSPARENT, 0, 0, 0.0, 6.0)
	bs.border_color = UI.LINE
	bs.border_width_bottom = 1
	bs.content_margin_bottom = 12
	bar.add_theme_stylebox_override("panel", bs)
	bar.custom_minimum_size = Vector2(0, 58)
	var h := UI.hbox(18)
	bar.add_child(h)
	var logo := UI.label("LUCKFORGE", 26, UI.TEXT, "title", 800)
	UI.set_glow(logo, UI.MAGENTA, 1.2)
	logo.custom_minimum_size = Vector2(150, 0)
	h.add_child(logo)
	var sep := VSeparator.new()
	sep.add_theme_stylebox_override("separator", UI.box(UI.LINE, Color.TRANSPARENT, 0, 0, 0.0, 0.0))
	h.add_child(sep)
	for c in ["coins", "shards", "fortune", "fate", "destiny"]:
		var b := UI.hbox(6)
		var g := UI.label(UI.CUR_GLYPH[c], 16, UI.CUR_COLORS[c], "body", 700)
		b.add_child(g)
		var col := UI.vbox(-4)
		var amt := UI.label("0", 20, UI.TEXT, "title", 700)
		UI.set_glow(amt, UI.CUR_COLORS[c], 0.35)
		col.add_child(amt)
		col.add_child(UI.label(UI.CUR_NAMES[c], 12, UI.DIM, "body", 500))
		b.add_child(col)
		h.add_child(b)
		cur_labels[c] = amt
		cur_boxes[c] = b
	h.add_child(UI.spacer())
	buff_row = UI.hbox(8)
	h.add_child(buff_row)
	# live run stats on the right edge of the bar
	var sep2 := VSeparator.new()
	sep2.add_theme_stylebox_override("separator", UI.box(UI.LINE, Color.TRANSPARENT, 0, 0, 0.0, 0.0))
	h.add_child(sep2)
	for pair in [["Luck", UI.GREEN], ["Rolls / sec", UI.CYAN]]:
		var sv := UI.vbox(-4)
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		var val := UI.label("", 18, UI.TEXT, "title", 700)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UI.set_glow(val, pair[1], 0.3)
		sv.add_child(val)
		var cap := UI.label(pair[0], 12, UI.DIM, "body", 500)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sv.add_child(cap)
		sv.custom_minimum_size = Vector2(96, 0)
		h.add_child(sv)
		if pair[0] == "Luck":
			stat_luck = val
		else:
			stat_speed = val
	return bar


func _style_nav(b: Button) -> void:
	var n := UI.box(Color(0, 0, 0, 0), Color.TRANSPARENT, 4, 0, 0.0, 8.0)
	n.content_margin_left = 14
	var h := UI.box(Color(1, 1, 1, 0.04), Color.TRANSPARENT, 4, 0, 0.0, 8.0)
	h.content_margin_left = 14
	var on := UI.box(Color(UI.MAGENTA, 0.1), Color.TRANSPARENT, 0, 0, 0.0, 8.0)
	on.border_color = UI.MAGENTA
	on.border_width_left = 3
	on.content_margin_left = 11
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", UI.DIM)
	b.add_theme_color_override("font_pressed_color", UI.TEXT)
	b.add_theme_color_override("font_hover_pressed_color", UI.TEXT)
	b.add_theme_font_override("font", UI.font("title", 600))


func _build_nav() -> Control:
	var p := PanelContainer.new()
	var ps := UI.box(Color(0, 0, 0, 0), Color.TRANSPARENT, 0, 0, 0.0, 0.0)
	ps.border_color = UI.LINE
	ps.border_width_right = 1
	ps.content_margin_right = 12
	p.add_theme_stylebox_override("panel", ps)
	p.custom_minimum_size = Vector2(160, 0)
	var v := UI.vbox(2)
	p.add_child(v)
	var group := ButtonGroup.new()
	for d in VIEWS:
		var b := UI.button(d.name, UI.MAGENTA, 15)
		_style_nav(b)
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 40)
		b.pressed.connect(func():
			Sfx.play("tick")
			show_view(d.id))
		var badge := Panel.new()
		badge.add_theme_stylebox_override("panel", UI.box(UI.GOLD, Color.TRANSPARENT, 4, 0, 0.0, 0.0))
		badge.custom_minimum_size = Vector2(7, 7)
		badge.size = Vector2(7, 7)
		badge.position = Vector2(134, 17)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		b.add_child(badge)
		v.add_child(b)
		nav_buttons[d.id] = b
		nav_badges[d.id] = badge
	v.add_child(UI.spacer())
	var hint := UI.label("Space to roll", 13, UI.FAINT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	return p


func show_view(id: String) -> void:
	if not views.has(id):
		return
	current = id
	for k in views:
		views[k].visible = k == id
	nav_buttons[id].button_pressed = true
	if views[id].has_method("on_show"):
		views[id].on_show()


func view_unlocked(id: String) -> bool:
	match id:
		"tree": return Game.life.rolls >= 3 or not Game.levels.is_empty()
		"cards": return Game.stat("cards") > 0.0
		"slots": return Game.stat("slots") > 0.0
		"wheel": return Game.stat("wheel") > 0.0
		"prestige": return Game.run.coins >= 7.0 or Game.life.prestiges[0] > 0
	return true


func _process(delta: float) -> void:
	# shake & flash
	if shake > 0.0:
		shake = move_toward(shake, 0.0, delta * 30.0)
		shell.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 0.7
	else:
		shell.position = Vector2.ZERO
	flash = move_toward(flash, 0.0, delta * 2.5)
	bg_mat.set_shader_parameter("flash", flash)
	bg_mat.set_shader_parameter("res", size)
	refresh_acc += delta
	if refresh_acc >= 0.1:
		refresh_acc = 0.0
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("roll") and not event.is_echo():
		if modal == null:
			manual_roll()
			get_viewport().set_input_as_handled()


func manual_roll() -> void:
	Game.try_manual_roll()


func refresh() -> void:
	for c in cur_labels:
		cur_labels[c].text = N.fmt(Game.cur[c])
	stat_luck.text = "x" + Data._num(Game.luck_now()) if Game.luck_now() < 1000.0 else N.fmt_mult(N.log10(Game.luck_now()))
	var manual_rate := 1.0 / Game.roll_cooldown()
	var auto := Game.auto_rps() if Game.settings.auto_on else 0.0
	stat_speed.text = "%s/s" % Data._num(snappedf(manual_rate + auto, 0.01))
	cur_boxes["shards"].visible = not N.is_zero(Game.life.coins) and (Game.life.best_tier >= 2)
	cur_boxes["fortune"].visible = Game.tree_unlocked("fortune")
	cur_boxes["fate"].visible = Game.tree_unlocked("fate")
	cur_boxes["destiny"].visible = Game.tree_unlocked("destiny")
	for d in VIEWS:
		nav_buttons[d.id].visible = view_unlocked(d.id)
	nav_badges["tree"].visible = _any_affordable()
	nav_badges["cards"].visible = Game.cards.state == "dealt"
	nav_badges["prestige"].visible = Game.can_prestige(0) and Game.prestige_gain(0) >= maxf(Game.cur.fortune, 0.0)
	_refresh_buffs()
	if views.has(current) and views[current].has_method("refresh"):
		views[current].refresh()


func _any_affordable() -> bool:
	for id in Data.nodes():
		var nd: Dictionary = Data.nodes()[id]
		if Game.tree_unlocked(nd.tree) and nd.kind != "small" and Game.can_buy(id):
			return true
		if nd.tree == "main" and Game.can_buy(id) and Game.stat("autobuy") <= 0.0:
			return true
	return false


func _refresh_buffs() -> void:
	var n := Game.buffs.size()
	while buff_row.get_child_count() < n:
		var chip := PanelContainer.new()
		var l := UI.label("", 14, Color.WHITE, "body", 700)
		chip.add_child(l)
		buff_row.add_child(chip)
	while buff_row.get_child_count() > n:
		var c := buff_row.get_child(buff_row.get_child_count() - 1)
		buff_row.remove_child(c)
		c.queue_free()
	for i in n:
		var b: Dictionary = Game.buffs[i]
		var chip: PanelContainer = buff_row.get_child(i)
		chip.add_theme_stylebox_override("panel", UI.box(Color(b.color, 0.12), Color.TRANSPARENT, 4, 0, 0.0, 6.0))
		var l: Label = chip.get_child(0)
		var left: float = b.until - Game.time
		var what := ""
		match b.type:
			"coin": what = "%s Coins" % N.fmt_mult(N.log10(b.val))
			"luck": what = "%s Luck" % N.fmt_mult(N.log10(b.val))
			"chance": what = "%s Triggers" % N.fmt_mult(N.log10(b.val))
			"combo": what = "%s Combos" % N.fmt_mult(N.log10(b.val))
		l.text = "%s  %s  %ds" % [b.name, what, int(ceil(left))]


# ------------------------------------------------------------------ events

func orb_center() -> Vector2:
	var rv = views.get("roll")
	if rv and rv.visible and rv.has_method("orb_global_center"):
		return rv.orb_global_center()
	return get_rect().size / 2.0


func _on_rolled(r: Dictionary) -> void:
	var tier: int = r.tier
	var col := Data.tier_color(tier, Time.get_ticks_msec() / 1000.0)
	var on_roll := current == "roll"
	var center := orb_center()
	var popups: bool = Game.settings.popups
	if r.manual:
		Sfx.play("roll", randf_range(0.9, 1.15), -4.0, 0.02)
	if tier >= 2 and (r.manual or tier >= 3):
		var snd := "coin"
		if tier >= 7:
			snd = "legend"
		elif tier >= 5:
			snd = "epic"
		elif tier >= 3:
			snd = "rare"
		Sfx.play(snd, 1.0, -2.0, 0.12)
	var now := Time.get_ticks_msec() / 1000.0
	# effects scale with how special the roll is compared to what you usually get
	var notable: bool = tier >= maxi(3, Game.life.best_tier - 3) or r.count >= maxi(3, Game.life.best_combo - 4)
	var gap := 0.12 if r.manual else 0.35
	if on_roll and popups and (r.manual or notable) and now - last_float > gap:
		if not N.is_zero(r.coins):
			last_float = now
			var side := -1.0 if randf() < 0.5 else 1.0
			var p := center + Vector2(side * randf_range(170, 260), randf_range(-80, 80))
			fx.float_text(p, "+" + N.fmt(r.coins), col.lightened(0.2), 18 + mini(tier, 8) * 2)
	if on_roll and tier >= 3 and notable and (r.manual or now - last_burst > 0.3 or tier >= Game.life.best_tier):
		last_burst = now
		fx.burst(center, col, 16 + tier * 10, 300.0 + tier * 45.0)
	var record: bool = tier >= Game.life.best_tier
	if tier >= 5 and (on_roll or record):
		shake = maxf(shake, 4.0 + tier * 1.5) if Game.settings.shake else 0.0
		flash = maxf(flash, 0.15 + tier * 0.05)
		bg_mat.set_shader_parameter("flash_color", col)
	# big callouts: rate-limited unless the new one is bigger than the last
	var power: int = tier * 3 + r.count
	var can_call: bool = now - last_callout > 1.4 or power > last_callout_power + 3
	if tier >= maxi(6, Game.life.best_tier - 2) and can_call and (on_roll or record):
		last_callout = now
		last_callout_power = power
		fx.callout(Data.TIERS[tier].name.to_upper(), "+" + N.fmt(r.coins) + " Coins", col, 70)
	elif on_roll and r.count >= maxi(4, Game.life.best_combo - 4) and r.combo != "" and can_call:
		last_callout = now
		last_callout_power = power
		var sub := "%s combo bonus" % N.fmt_mult(r.combo_mult)
		for s in r.synergies.slice(0, 3):
			sub += "  ·  %s x%s" % [s.name, Data._num(s.mult)]
		var cc: Color = [UI.CYAN, UI.MAGENTA, UI.GOLD, UI.ORANGE, UI.RED][clampi(r.count - 4, 0, 4)]
		fx.callout(r.combo + " COMBO", sub, cc, 54 + mini(r.count, 12) * 2)
		Sfx.play("combo", 1.0 + minf(r.count, 12) * 0.03, -1.0, 0.2)
		if Game.settings.shake:
			shake = maxf(shake, 3.0 + r.count)
	if r.first_infinite:
		_show_infinite.call_deferred()
	# newly unlocked modifiers via purchases are handled in _on_bought


func _on_bought(id: String) -> void:
	var nd: Dictionary = Data.nodes()[id]
	var new_mod := false
	for k in nd.fx:
		if k.begins_with("unlock:"):
			var mid: String = k.substr(7)
			if not known_unlocks.has(mid):
				known_unlocks[mid] = true
				if Game.life.mods.has(mid):
					continue  # seen in an earlier run, no need to announce again
				var m: Dictionary = Data.MODS[mid]
				toast("NEW MODIFIER  ·  %s  ·  %s" % [m.name, m.desc], Data.TAGS[m.tag])
				new_mod = true
		elif k in ["cards", "slots", "wheel"] and Game.node_level(id) == 1:
			toast("%s UNLOCKED! Check the new tab." % k.to_upper(), UI.GOLD)
			new_mod = true
		elif k == "auto" and Game.node_level(id) == 1 and nd.tree == "main" and Game.life.prestiges[0] == 0:
			toast("AUTO-ROLL ONLINE", UI.CYAN)
	Sfx.play("unlock" if new_mod else "buy", randf_range(0.95, 1.08), -2.0, 0.04)


func _on_prestiged(layer: int) -> void:
	if layer < 0:
		known_unlocks.clear()
		return
	known_unlocks.clear()
	for id in Game.owned_mods():
		known_unlocks[id] = true
	Sfx.play("prestige", 1.0, 0.0, 0.5)
	var col: Color = Game.LAYERS[layer].color
	flash = 1.0
	bg_mat.set_shader_parameter("flash_color", col)
	if Game.settings.shake:
		shake = 14.0
	fx.callout(Game.LAYERS[layer].name.to_upper(), "a new run begins", col, 80)
	fx.burst(get_rect().size / 2.0, col, 200, 700.0, 1.4)
	show_view("roll")


func _on_hand(res: Dictionary) -> void:
	Sfx.play("hand", 1.0 + res.rank * 0.04, -2.0, 0.2)
	if res.rank >= 4:
		fx.callout(Data.HAND_NAMES[res.rank].to_upper(), "%s Coins for %ds" % [N.fmt_mult(N.log10(res.mult)), int(Game.stat("hand_dur"))], UI.RED, 60)
	elif current != "cards":
		toast("%s  ·  %s Coins" % [Data.HAND_NAMES[res.rank], N.fmt_mult(N.log10(res.mult))], UI.RED)


func _on_slots(res: Dictionary) -> void:
	if current == "slots":
		return  # the slots view shows its own animation and result
	if res.match == 3:
		var sym: Dictionary = Data.SLOT_SYMBOLS[res.reels[0]]
		toast("SLOTS  ·  %s!" % res.name, sym.color)
		if sym.id == "seven":
			Sfx.play("jackpot")


func _on_wheel(res: Dictionary) -> void:
	if current == "wheel":
		return
	var w: Dictionary = Data.WHEEL_TYPES[res.type]
	toast("WHEEL  ·  %s" % w.name, w.color)


func toast(text: String, color: Color) -> void:
	fx.toast(text, color)


# ------------------------------------------------------------------ modals

func show_modal(title_text: String, body: String, color: Color, buttons: Array) -> void:
	close_modal()
	modal = ColorRect.new()
	modal.color = Color(0.01, 0.02, 0.05, 0.8)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color("0a1022"), Color(1, 1, 1, 0.08), 8, 1, 0.0, 28.0))
	p.custom_minimum_size = Vector2(560, 0)
	center.add_child(p)
	var v := UI.vbox(16)
	p.add_child(v)
	var t := UI.title(title_text, 30, color)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var b := UI.label(body, 18, UI.TEXT)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(500, 0)
	v.add_child(b)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for bd in buttons:
		var btn := UI.button(bd[0], bd[2] if bd.size() > 2 else color, 18)
		btn.custom_minimum_size = Vector2(160, 46)
		var cb: Callable = bd[1]
		btn.pressed.connect(func():
			close_modal()
			if cb.is_valid():
				cb.call())
		row.add_child(btn)
	p.scale = Vector2(0.9, 0.9)
	p.pivot_offset = Vector2(280, 120)
	create_tween().tween_property(p, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close_modal() -> void:
	if modal:
		modal.queue_free()
		modal = null


func _show_offline() -> void:
	var r: Dictionary = Game.offline_report
	show_modal("WELCOME BACK", "You were away for %s.\nYour machines kept rolling and earned\n\n+%s Coins" % [
		N.fmt_time(r.away), N.fmt(r.coins)], UI.GOLD, [["Collect", Callable()]])
	Game.offline_report = {}


func _show_welcome() -> void:
	show_modal("LUCKFORGE", "Every roll is a gamble.\n\nClick the orb or press SPACE to roll for Coins. Spend them in the TREE to unlock modifiers that can all trigger on the same roll. Stack enough at once for huge combos.\n\nThe rarer the roll, the bigger the payout.",
		UI.MAGENTA, [["Let's roll", Callable()]])


func _show_infinite() -> void:
	Sfx.play("jackpot")
	show_modal("∞  INFINITE  ∞", "You rolled the Infinite tier, the rarest roll in the game.\n\nYou've beaten Luckforge. Keep pushing for more Destiny, bigger combos and more Infinite rolls.",
		Color.from_hsv(fmod(Time.get_ticks_msec() / 3000.0, 1.0), 0.6, 1.0), [["Keep rolling", Callable()]])
