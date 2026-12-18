class_name ItemCard
## Builds the ARPG-style item description card used in tooltips and the Gear screen.


static func rarity_color(it: Dictionary) -> Color:
	return Gear.RARITY[it.rarity].c


static func build(it: Dictionary, header: String = "", width: float = 360.0) -> PanelContainer:
	var rc := rarity_color(it)
	var p := PanelContainer.new()
	var st := UI.box(Color(0.05, 0.035, 0.1, 0.97), Color(rc, 0.6), 12, 1, 14.0, 12.0)
	if it.get("corrupt", false):
		st.border_color = Color(UI.RED, 0.7)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(width, 0)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UI.vbox(3)
	p.add_child(v)
	if header != "":
		var hl := UI.label(header, 11, UI.DIM, "body", 800)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(hl)
	var nm := UI.label(it.name, 20, rc.lerp(Color.WHITE, 0.15), "display", 800)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if it.rarity >= Gear.RARE:
		UI.glow(nm, rc, 0.3)
	v.add_child(nm)
	var b: Dictionary = Gear.BASES[it.base]
	if it.rarity == Gear.RARE or it.rarity == Gear.UNIQUE:
		var bl := UI.label(b.name, 14, rc.lerp(UI.DIM, 0.4), "body", 650)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(bl)
	var meta := "%s %s  ·  Item Level %d" % [Gear.RARITY[it.rarity].name, Gear.SLOT_INFO.get(b.kind, {"name": b.kind.capitalize()}).name if b.kind != "ring" else "Ring", it.ilvl]
	if it.q > 0:
		meta += "  ·  Quality +%d%%" % it.q
	var ml := UI.label(meta, 12, UI.FAINT, "body", 600)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ml)
	var lines := Gear.lines(it)
	var imps := lines.filter(func(l): return l.has("imp"))
	var rest := lines.filter(func(l): return not l.has("imp"))
	if not imps.is_empty():
		v.add_child(_sep(rc))
		for l in imps:
			var t := UI.label(Gear.line_text(l), 14, Color("9fc3ff"), "body", 600)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(t)
	if not rest.is_empty():
		v.add_child(_sep(rc))
		var mods: Array = it.mods
		for l in rest:
			var h := UI.hbox(6)
			if l.has("a"):
				var a: Dictionary = Gear.AFFIXES[l.a]
				var tier: int = l.t + 1
				var tc := UI.GOLD if tier <= 2 else (UI.CYAN if tier <= 4 else UI.FAINT)
				var badge := UI.label("%s%d" % ["P" if a.type == "pre" else "S", tier], 10, tc, "body", 800)
				badge.custom_minimum_size = Vector2(24, 0)
				badge.tooltip_text = "%s, tier %d of 8" % ["Prefix" if a.type == "pre" else "Suffix", tier]
				h.add_child(badge)
			var t := UI.label(Gear.line_text(l), 14, Color("e9e4ff") if it.rarity != Gear.UNIQUE else Color("ffd2a8"), "body", 600)
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(t)
			if l.has("a"):
				for m in mods:
					if m.a == l.a and m.get("lk", false):
						h.add_child(UI.icon("1f512", 14))
				var rg := Gear.affix_range(l.a, l.t)
				t.tooltip_text = "Tier %d range: %s to %s" % [l.t + 1, _short(rg[0], l.a), _short(rg[1], l.a)]
				t.mouse_filter = Control.MOUSE_FILTER_PASS
			v.add_child(h)
	if it.rarity == Gear.UNIQUE:
		var u: Dictionary = Gear.UNIQUES[it.uniq]
		v.add_child(_sep(rc))
		var sp := UI.label(u.special, 14, UI.EMBER.lerp(Color.WHITE, 0.3), "body", 700)
		sp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sp)
		var lo := UI.label("\"%s\"" % u.lore, 13, Color(rc, 0.7), "body", 500)
		lo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(lo)
	if it.get("corrupt", false):
		var c := UI.label("Corrupted", 14, UI.RED, "display", 800)
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(c)
	return p


static func _short(x: float, aid: String) -> String:
	var k: String = Gear.AFFIXES[aid].kind
	if k == "mul" or k == "cond":
		return Gear._x(x)
	return Gear._p(x)


static func _sep(c: Color) -> Control:
	var r := ColorRect.new()
	r.color = Color(c, 0.25)
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_top", 4)
	m.add_theme_constant_override("margin_bottom", 4)
	m.add_child(r)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


## Tooltip with the item and, for a bag item, what it would replace.
static func tooltip(it: Dictionary) -> Control:
	var h := UI.hbox(8)
	h.add_child(build(it))
	if Game.equipped_slot(int(it.uid)) == "":
		for sl in Game.slots_for(it):
			var e: Dictionary = Game.gear.eq[sl]
			if not e.is_empty():
				var c := build(e, "EQUIPPED", 320.0)
				c.modulate.a = 0.92
				h.add_child(c)
	return h
