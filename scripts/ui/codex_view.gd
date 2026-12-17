extends Control
## The Codex: everything you've discovered. Undiscovered entries stay hidden.

var main
var summary: Label
var grids := {}
var acc := 0.0

const SECTIONS := [
	["rarities", "RARITIES", "Roll each rarity at least once."],
	["constellations", "CONSTELLATIONS", "Fire every modifier of a constellation on the same roll."],
	["systems", "STAR SYSTEMS", "Visit systems by Ascending and choosing where to warp."],
	["events", "SPACE EVENTS", "Answer random events while you play."],
	["mods", "MODIFIERS", "Trigger each modifier at least once."],
]


func setup(m) -> void:
	main = m
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var v := UI.vbox(18)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var head := UI.hbox(12)
	head.add_child(UI.title("CODEX", 26, UI.MAGENTA))
	head.add_child(UI.spacer())
	summary = UI.label("", 16, UI.DIM, "title", 600)
	head.add_child(summary)
	v.add_child(head)
	for sec in SECTIONS:
		var sv := UI.vbox(8)
		var sh := UI.hbox(10)
		sh.add_child(UI.title(sec[1], 16, UI.CYAN))
		var hint := UI.label(sec[2], 13, UI.FAINT)
		sh.add_child(hint)
		sv.add_child(sh)
		var g := GridContainer.new()
		g.columns = 4
		g.add_theme_constant_override("h_separation", 10)
		g.add_theme_constant_override("v_separation", 10)
		sv.add_child(g)
		v.add_child(sv)
		grids[sec[0]] = g


func on_show() -> void:
	_rebuild()


func _process(delta: float) -> void:
	if not visible:
		return
	acc += delta
	if acc > 2.0:
		acc = 0.0
		_rebuild()


func _entries(sec: String) -> Array:
	var out := []
	match sec:
		"rarities":
			for i in Data.TIERS.size():
				var n: int = Game.life.tiers[i]
				out.append({"found": n > 0, "name": Data.TIERS[i].name, "desc": "Rolled %s times" % N.fmt(N.log10(maxf(n, 1))) if n >= 1000 else "Rolled %d times" % n, "color": Data.tier_color(i)})
		"constellations":
			for id in Data.CONSTELLATION_ORDER:
				var c: Dictionary = Data.CONSTELLATIONS[id]
				var n: int = int(Game.life.constellations.get(id, 0))
				var names := []
				for mid in c.mods:
					names.append(Data.MODS[mid].name if Game.life.mods.has(mid) else "???")
				out.append({"found": n > 0, "name": c.name, "desc": "%s\n%s  ·  lit %d times" % [c.desc, " + ".join(names), n],
					"hint": "%d modifiers in a pattern" % c.mods.size(), "color": c.color})
		"systems":
			for id in Data.SYSTEM_ORDER:
				var sdef: Dictionary = Data.SYSTEMS[id]
				var n: int = int(Game.life.systems.get(id, 0))
				var here := " (you are here)" if Game.space.system == id else ""
				out.append({"found": n > 0, "name": sdef.name + here, "desc": sdef.desc, "hint": "Uncharted system", "color": sdef.color})
		"events":
			for id in Data.EVENT_ORDER:
				var e: Dictionary = Data.EVENTS[id]
				var n: int = int(Game.life.events.get(id, 0))
				out.append({"found": n > 0, "name": e.name, "desc": "%s\nAnswered %d times" % [e.text, n], "hint": "Unknown signal", "color": UI.GOLD})
		"mods":
			for id in Data.MOD_ORDER:
				var m: Dictionary = Data.MODS[id]
				var n: int = int(Game.life.mods.get(id, 0))
				out.append({"found": n > 0, "name": m.name, "desc": "%s\nTriggered %s times" % [m.desc, N.fmt(N.log10(maxf(n, 1))) if n >= 1000 else str(n)], "color": Data.TAGS[m.tag]})
	return out


func _rebuild() -> void:
	var found := 0
	var total := 0
	for sec in SECTIONS:
		var g: GridContainer = grids[sec[0]]
		for c in g.get_children():
			c.queue_free()
		for e in _entries(sec[0]):
			total += 1
			if e.found:
				found += 1
			g.add_child(_card(e))
	summary.text = "%d / %d discovered" % [found, total]


func _card(e: Dictionary) -> Control:
	var p := PanelContainer.new()
	var col: Color = e.color
	var sb := UI.box(Color(col, 0.07) if e.found else Color(1, 1, 1, 0.02), Color.TRANSPARENT, 6, 0, 0.0, 12.0)
	sb.border_color = Color(col, 0.8) if e.found else Color(UI.FAINT, 0.6)
	sb.border_width_left = 3
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(300, 74)
	var v := UI.vbox(2)
	p.add_child(v)
	if e.found:
		v.add_child(UI.label(e.name, 17, col, "title", 700))
		var d := UI.label(e.desc, 13, UI.DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
	else:
		v.add_child(UI.label("???", 17, UI.FAINT, "title", 700))
		var d := UI.label(e.get("hint", "Not discovered yet"), 13, UI.FAINT)
		v.add_child(d)
	return p
