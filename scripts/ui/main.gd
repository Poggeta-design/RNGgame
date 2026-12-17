extends Control
## Root of the game screen: background, top bar, navigation, views and effects.

const VIEWS := [
	{"id": "roll", "name": "ROLL", "glyph": "⚄", "script": "res://scripts/ui/roll_view.gd"},
	{"id": "tree", "name": "TREE", "glyph": "✶", "script": "res://scripts/ui/tree_view.gd"},
	{"id": "cards", "name": "CARDS", "glyph": "♠", "script": "res://scripts/ui/cards_view.gd"},
	{"id": "slots", "name": "SLOTS", "glyph": "7", "script": "res://scripts/ui/slots_view.gd"},
	{"id": "wheel", "name": "WHEEL", "glyph": "◎", "script": "res://scripts/ui/wheel_view.gd"},
	{"id": "prestige", "name": "PRESTIGE", "glyph": "✦", "script": "res://scripts/ui/prestige_view.gd"},
	{"id": "gear", "name": "GEAR", "glyph": "⬢", "script": "res://scripts/ui/gear_view.gd"},
	{"id": "codex", "name": "CODEX", "glyph": "✧", "script": "res://scripts/ui/codex_view.gd"},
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
var buff_holder: Control
var stat_luck: Label
var stat_speed: Label
var stat_system: Label
var shake := 0.0
var flash := 0.0
var refresh_acc := 0.0
var known_unlocks := {}
var modal: Control
var last_float := 0.0
var last_burst := 0.0
var last_callout := 0.0
var last_callout_power := 0
var holding := false
var last_hold := -10.0
var shown := {}  # currency -> displayed log value (for smooth tick-ups)
var event_card: Control
var new_gear := false
signal revealed(r: Dictionary, show: bool)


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
	Game.constellation.connect(_on_constellation)
	Game.system_choice.connect(func(): _show_systems.call_deferred())
	Game.event_changed.connect(_on_event_changed)
	Game.item_dropped.connect(_on_item)
	for id in Game.owned_mods():
		known_unlocks[id] = true
	show_view("roll")
	refresh()
	if not Game.offline_report.is_empty():
		_show_offline.call_deferred()
	elif Game.life.rolls == 0:
		_show_welcome.call_deferred()
	if not Game.space.choices.is_empty():
		_show_systems.call_deferred()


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
	# buffs sit in a clipped strip so a pile of them can never push the layout wider
	buff_holder = Control.new()
	buff_holder.clip_contents = true
	buff_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buff_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(buff_holder)
	buff_row = UI.hbox(6)
	buff_holder.add_child(buff_row)
	# live run stats on the right edge of the bar
	var sep2 := VSeparator.new()
	sep2.add_theme_stylebox_override("separator", UI.box(UI.LINE, Color.TRANSPARENT, 0, 0, 0.0, 0.0))
	h.add_child(sep2)
	stat_system = UI.label("", 18, UI.TEXT, "title", 700)
	var ssv := UI.vbox(-4)
	ssv.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_system.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ssv.add_child(stat_system)
	var sscap := UI.label("Star system", 12, UI.DIM, "body", 500)
	sscap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ssv.add_child(sscap)
	ssv.custom_minimum_size = Vector2(120, 0)
	h.add_child(ssv)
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
	if id == "gear":
		new_gear = false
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
		"codex": return Game.life.rolls >= 20
		"gear": return int(Game.gear.found) > 0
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
	# numbers roll up smoothly toward their real value
	for c in cur_labels:
		var target: float = Game.cur[c]
		var have: float = shown.get(c, target)
		if N.is_zero(target) or N.is_zero(have) or absf(target - have) > 3.0 or target < have:
			have = target
		else:
			have = lerpf(have, target, minf(1.0, delta * 9.0))
			if absf(target - have) < 0.0005:
				have = target
		shown[c] = have
		cur_labels[c].text = N.fmt(have)
	if event_card and not Game.space.event.is_empty():
		event_card.get_meta("bar").value = Game.space.event.left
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
	var sysd: Dictionary = Game.current_system()
	stat_system.text = sysd.name
	stat_system.add_theme_color_override("font_color", sysd.color)
	stat_system.get_parent().visible = Game.life.prestiges[1] > 0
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
	nav_badges["gear"].visible = new_gear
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
		var l := UI.label("", 13, Color.WHITE, "body", 600)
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
			"shard": what = "%s Shards" % N.fmt_mult(N.log10(b.val))
		l.text = ("%s  %s  %ds" % [b.name, what, int(ceil(left))]) if n <= 2 else ("%s %ds" % [what, int(ceil(left))])
		chip.tooltip_text = b.name
	# right-align the strip inside its clipped holder
	buff_row.reset_size()
	buff_row.position = Vector2(maxf(0.0, buff_holder.size.x - buff_row.size.x), (buff_holder.size.y - buff_row.size.y) / 2.0)


# ------------------------------------------------------------------ events

func orb_center() -> Vector2:
	var rv = views.get("roll")
	if rv and rv.visible and rv.has_method("orb_global_center"):
		return rv.orb_global_center()
	return get_rect().size / 2.0


## Big rolls get a beat of anticipation: the planet charges up, the stars slow,
## then the result lands (with a supernova from Legendary up).
func _on_rolled(r: Dictionary) -> void:
	if r.manual:
		Sfx.play("roll", randf_range(0.9, 1.15), -4.0, 0.02)
	if holding:
		revealed.emit(r, false)
		return
	var tier: int = r.tier
	var now := Time.get_ticks_msec() / 1000.0
	var big: bool = current == "roll" and tier >= 4 and tier >= Game.life.best_tier - 2 \
		and (r.manual or tier >= Game.life.best_tier - 1) and now - last_hold > 2.5
	if big:
		holding = true
		last_hold = now
		var dur := 0.45 + 0.07 * minf(tier, 10)
		Sfx.play("charge", 0.9 + 0.3 * (1.0 - dur), -3.0, 0.1)
		var rv = views.get("roll")
		if rv and rv.has_method("charge_up"):
			rv.charge_up(dur, Data.tier_color(tier))
		var tw := create_tween()
		tw.tween_method(func(v): bg_mat.set_shader_parameter("speed", v), 1.0, 0.15, dur * 0.8)
		tw.tween_interval(dur * 0.2)
		tw.tween_callback(func():
			bg_mat.set_shader_parameter("speed", 1.0)
			holding = false
			revealed.emit(r, true)
			_reveal(r, true))
		return
	revealed.emit(r, true)
	_reveal(r, false)


func _reveal(r: Dictionary, charged: bool) -> void:
	var tier: int = r.tier
	var col := Data.tier_color(tier, Time.get_ticks_msec() / 1000.0)
	var on_roll := current == "roll"
	var center := orb_center()
	var popups: bool = Game.settings.popups
	if charged and tier >= 4:
		Sfx.play("nova", 1.1 - minf(tier, 10) * 0.03, 0.0, 0.3)
		fx.supernova(center, col, 0.6 + minf(tier, 10) * 0.08)
		flash = maxf(flash, 0.6 + tier * 0.04)
		bg_mat.set_shader_parameter("flash_color", col)
		if Game.settings.shake:
			shake = maxf(shake, 8.0 + tier * 1.5)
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
	if (charged or tier >= maxi(6, Game.life.best_tier - 2)) and can_call and (on_roll or record):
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
	var lvp := float(Game.node_level(id)) / maxf(1.0, float(nd.max))
	Sfx.play("unlock" if new_mod else "buy", 0.92 + 0.3 * lvp + randf_range(-0.02, 0.02), -2.0, 0.04)
	if Game.node_level(id) >= nd.max and nd.max > 1:
		toast("MAXED  ·  %s" % nd.name, UI.GOLD)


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
	var rolls: float = Game.auto_rps() * r.away * Game.stat("offline")
	var lines := "You were away for %s.\n\nYour auto-rollers made about %s rolls at %d%% efficiency and earned\n\n+%s Coins" % [
		N.fmt_time(r.away), N.fmt(N.log10(maxf(rolls, 1.0))), int(Game.stat("offline") * 100.0), N.fmt(r.coins)]
	if not N.is_zero(Game.cur.coins) and r.coins > Game.cur.coins - 6.0:
		lines += "\n(%s of what you now hold)" % ("%d%%" % int(clampf(pow(10.0, r.coins - Game.cur.coins), 0.0, 1.0) * 100.0))
	if Game.life.prestiges[1] > 0:
		lines += "\n\nStill orbiting in %s." % Game.current_system().name
	show_modal("WELCOME BACK", lines, UI.GOLD, [["Collect", Callable()]])
	Game.offline_report = {}


func _show_welcome() -> void:
	show_modal("LUCKFORGE", "Every roll is a gamble.\n\nClick the orb or press SPACE to roll for Coins. Spend them in the TREE to unlock modifiers that can all trigger on the same roll. Stack enough at once for huge combos.\n\nThe rarer the roll, the bigger the payout.",
		UI.MAGENTA, [["Let's roll", Callable()]])


func _show_infinite() -> void:
	Sfx.play("jackpot")
	show_modal("∞  INFINITE  ∞", "You rolled the Infinite tier, the rarest roll in the game.\n\nYou've beaten Luckforge. Keep pushing for more Destiny, bigger combos and more Infinite rolls.",
		Color.from_hsv(fmod(Time.get_ticks_msec() / 3000.0, 1.0), 0.6, 1.0), [["Keep rolling", Callable()]])



# ------------------------------------------------------------------ space features

func _on_constellation(ids: Array, first: Array) -> void:
	var cdef: Dictionary = Data.CONSTELLATIONS[ids[-1]]
	if current == "roll" or not first.is_empty():
		Sfx.play("constellation", randf_range(0.97, 1.03), -1.0, 0.6)
		var now := Time.get_ticks_msec() / 1000.0
		if now - last_callout > 0.8 or not first.is_empty():
			last_callout = now
			fx.callout("✦ " + cdef.name.to_upper() + " ✦", cdef.desc, cdef.color, 60)
	for id in first:
		toast("NEW CONSTELLATION  ·  %s  ·  added to the Codex" % Data.CONSTELLATIONS[id].name, Data.CONSTELLATIONS[id].color)


func _show_systems() -> void:
	if Game.space.choices.is_empty():
		return
	close_modal()
	Sfx.play("warp", 1.0, -1.0, 0.5)
	modal = ColorRect.new()
	modal.color = Color(0.01, 0.02, 0.05, 0.85)
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var v := UI.vbox(22)
	center.add_child(v)
	var t := UI.title("CHOOSE YOUR NEXT STAR SYSTEM", 30, UI.CYAN)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sub := UI.label("Its rules last until your next Ascend.", 16, UI.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var row := UI.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	for id in Game.space.choices:
		var sdef: Dictionary = Data.SYSTEMS[id]
		var col: Color = sdef.color
		var p := PanelContainer.new()
		var sb := UI.box(Color(0.04, 0.07, 0.16, 0.95), Color(col, 0.5), 10, 1, 0.0, 20.0)
		p.add_theme_stylebox_override("panel", sb)
		p.custom_minimum_size = Vector2(300, 300)
		row.add_child(p)
		var cv := UI.vbox(12)
		p.add_child(cv)
		var star := UI.label("✺" if id != "nebula" else "☁", 64, col, "body", 600, true)
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(star)
		var nm := UI.label(sdef.name.to_upper(), 22, col, "title", 800, true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(nm)
		var d := UI.label(sdef.desc, 15, UI.TEXT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cv.add_child(d)
		var seen := int(Game.life.systems.get(id, 0))
		var tag := UI.label("NEW SYSTEM" if seen == 0 else "visited %d times" % seen, 12, UI.GOLD if seen == 0 else UI.FAINT, "title", 600)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(tag)
		var b := UI.button("WARP HERE", col, 17)
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(func():
			close_modal()
			Game.choose_system(id)
			Sfx.play("unlock")
			flash = 1.0
			bg_mat.set_shader_parameter("flash_color", col)
			fx.callout(sdef.name.to_upper(), sdef.desc, col, 64))
		cv.add_child(b)


func _on_event_changed() -> void:
	if event_card:
		event_card.queue_free()
		event_card = null
	var ev: Dictionary = Game.space.event
	if ev.is_empty():
		return
	var e: Dictionary = Data.EVENTS[ev.id]
	Sfx.play("event", 1.0, -2.0, 1.0)
	var p := PanelContainer.new()
	var sb := UI.box(Color(0.03, 0.06, 0.15, 0.96), Color(UI.GOLD, 0.6), 10, 1, 0.0, 16.0)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(380, 0)
	p.z_index = 20
	add_child(p)
	event_card = p
	var v := UI.vbox(8)
	p.add_child(v)
	var hh := UI.hbox(8)
	hh.add_child(UI.label("☄", 22, UI.GOLD, "body", 700, true))
	hh.add_child(UI.label(e.name.to_upper(), 18, UI.GOLD, "title", 800, true))
	v.add_child(hh)
	var tx := UI.label(e.text, 14, UI.TEXT)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size = Vector2(348, 0)
	v.add_child(tx)
	var bar := UI.bar(UI.GOLD, 4)
	bar.max_value = 30.0
	bar.value = 30.0
	v.add_child(bar)
	for k in ["a", "b"]:
		var opt: Dictionary = e[k]
		var odds := "" if float(opt.odds) >= 1.0 else "  (%d%%)" % int(float(opt.odds) * 100.0)
		var b := UI.button(opt.label + odds, UI.GOLD if k == "a" else UI.RED, 15)
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(func():
			var res := Game.resolve_event(k)
			if res.is_empty():
				return
			Sfx.play("unlock" if res.ok else "bad", 1.0, -1.0, 0.2)
			toast("%s  ·  %s" % [res.name, res.text], UI.GREEN if res.ok else UI.RED)
			if res.ok:
				fx.burst(b.global_position + b.size / 2.0, UI.GOLD, 60, 500.0))
		v.add_child(b)
	p.set_meta("bar", bar)
	var vp := get_viewport_rect().size
	p.position = Vector2(vp.x - 380 - 28, vp.y)
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	p.reset_size()
	create_tween().tween_property(p, "position:y", vp.y - p.size.y - 28, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_item(it: Dictionary) -> void:
	var r: Dictionary = Data.GEAR_RARITIES[it.rarity]
	if it.get("salvaged", false):
		toast("Auto-salvaged %s %s" % [r.name, it.name], Color(r.color, 0.7))
		return
	new_gear = true
	Sfx.play("legend" if it.rarity >= 4 else ("epic" if it.rarity >= 3 else "unlock"), 1.15, -2.0, 0.3)
	toast("LOOT  ·  %s %s  ·  check the GEAR tab" % [r.name.to_upper(), it.name], r.color)
	if it.rarity >= 3:
		fx.callout(r.name.to_upper() + " LOOT", it.name, r.color, 54)
	if current == "roll":
		fx.burst(orb_center(), r.color, 40 + it.rarity * 20, 500.0)
