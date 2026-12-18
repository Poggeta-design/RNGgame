extends Control
## The charm board. Draws the 5x4 grid, the charms on it, and plays the
## cascade when charms fire. In edit mode charms can be dragged around.

signal cell_clicked(cell: int)
signal cell_dropped(cell: int, data: Dictionary)

var cell_size := 76.0
var gap := 8.0
var edit := false
var t := 0.0
var flashes := {}  # cell -> {t, c}
var pops := {}  # cell -> t
var bolts: Array = []  # {a, b, t, c}
var texts: Array = []  # {cell, text, t, c}
var stats := {}
var hover_cell := -1
var queue: Array = []  # pending cascade events {at, ev}
var clock := 0.0
var fx = null  # main fx layer for bursts
var pitch_step := 0
var drag_from := -1
var font_b: Font
var font_s: Font
var lock_tex: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	font_b = UI.font("body", 800)
	font_s = UI.font("body", 650)
	lock_tex = Defs.icon("1f512")
	refresh_stats()
	Game.board_changed.connect(refresh_stats)


func layout_size() -> Vector2:
	return Vector2(Defs.BOARD_W * cell_size + (Defs.BOARD_W - 1) * gap, Defs.BOARD_H * cell_size + (Defs.BOARD_H - 1) * gap)


func _get_minimum_size() -> Vector2:
	return layout_size()


func set_cell_size(px: float) -> void:
	cell_size = px
	gap = maxf(6.0, px * 0.1)
	update_minimum_size()


func refresh_stats() -> void:
	stats = Game.board_stats()
	queue_redraw()


func cell_rect(cell: int) -> Rect2:
	var off := (size - layout_size()) / 2.0
	var x := cell % Defs.BOARD_W
	var y := cell / Defs.BOARD_W
	return Rect2(off + Vector2(x * (cell_size + gap), y * (cell_size + gap)), Vector2(cell_size, cell_size))


func cell_at(p: Vector2) -> int:
	for c in Defs.BOARD_W * Defs.BOARD_H:
		if cell_rect(c).has_point(p):
			return c
	return -1


func cell_center_global(cell: int) -> Vector2:
	return get_global_transform() * cell_rect(cell).get_center()


## Queues the visual cascade of a roll.
func play(r: Dictionary, quick: bool) -> void:
	var seq: Array = r.seq
	if seq.is_empty():
		return
	var spacing := 0.0 if quick else clampf(0.55 / seq.size(), 0.05, 0.11)
	var start := clock
	if not queue.is_empty():
		queue.clear()
	pitch_step = 0
	for i in seq.size():
		queue.append({"at": start + i * spacing, "ev": seq[i], "quick": quick, "i": i, "n": seq.size()})


func _process(delta: float) -> void:
	t += delta
	clock += delta
	while not queue.is_empty() and queue[0].at <= clock:
		_fire(queue.pop_front())
	for k in flashes.keys():
		flashes[k].t -= delta
		if flashes[k].t <= 0.0:
			flashes.erase(k)
	for k in pops.keys():
		pops[k] -= delta
		if pops[k] <= 0.0:
			pops.erase(k)
	for b in bolts:
		b.t -= delta
	bolts = bolts.filter(func(b): return b.t > 0.0)
	for x in texts:
		x.t -= delta
	texts = texts.filter(func(x): return x.t > 0.0)
	var mp := get_local_mouse_position()
	var hc := cell_at(mp) if Rect2(Vector2.ZERO, size).has_point(mp) else -1
	if hc != hover_cell:
		hover_cell = hc
		_update_tooltip()
	queue_redraw()


func _fire(q: Dictionary) -> void:
	var ev: Dictionary = q.ev
	var cell: int = ev.cell
	var id: String = ev.id
	var cd: Dictionary = Defs.CHARMS.get(id, Defs.CHARMS.shamrock)
	var col: Color = Defs.TAGS[cd.tag].c
	flashes[cell] = {"t": 0.45, "c": col}
	pops[cell] = 0.25
	if ev.from >= 0:
		bolts.append({"a": ev.from, "b": cell, "t": 0.35, "c": col})
	if ev.text != "" and not ev.get("passive", false):
		texts.append({"cell": cell, "text": ev.text, "t": 0.9, "c": col})
	if not q.quick or q.i < 3:
		var pitch := pow(2.0, (q.i % 12) / 12.0 * 1.0)
		Sfx.play("ping", pitch * (0.95 if q.quick else 1.0), -8.0 if q.quick else -3.0, 0.0)
	if fx != null and not q.quick:
		fx.burst(cell_center_global(cell), col, 10, 160.0, 0.5, true, 0.7)


func _draw() -> void:
	var open := Game.cells_open()
	var next_cell := -1
	if open < Defs.CELL_ORDER.size():
		next_cell = Defs.CELL_ORDER[open]
	var active: Array = stats.get("cells", [])
	# auras between neighbours (passives)
	for c in active:
		var kind: String = Defs.CHARMS[Game.board[c]].kind
		if kind in ["aura_chance", "aura_power", "blackcat", "crown"]:
			var pc: Color = Defs.TAGS[Defs.CHARMS[Game.board[c]].tag].c
			for nb in Game.neighbors(c):
				if nb in active:
					var a := cell_rect(c).get_center()
					var b := cell_rect(nb).get_center()
					draw_line(a, b, Color(pc, 0.18 + 0.08 * sin(t * 3.0)), 6.0, true)
	for cell in Defs.BOARD_W * Defs.BOARD_H:
		var r := cell_rect(cell)
		var is_open := Game.cell_open(cell)
		var id: String = Game.board[cell]
		var pop: float = pops.get(cell, 0.0)
		if pop > 0.0:
			var k := pop / 0.25
			r = r.grow(sin(k * PI) * cell_size * 0.08)
		var radius := int(cell_size * 0.18)
		if not is_open:
			var sb := UI.box(Color(1, 1, 1, 0.015), Color(1, 1, 1, 0.05), radius, 1, 0.0)
			draw_style_box(sb, r)
			if cell == next_cell:
				var ic := r.get_center()
				draw_texture_rect(lock_tex, Rect2(ic - Vector2(12, 12), Vector2(24, 24)), false, Color(1, 1, 1, 0.35))
			continue
		var bgc := Color(0.1, 0.08, 0.18, 0.85)
		var border := Color(1, 1, 1, 0.1)
		if id != "" and Defs.CHARMS.has(id):
			var cd: Dictionary = Defs.CHARMS[id]
			var tc: Color = Defs.TAGS[cd.tag].c
			bgc = Color(tc.darkened(0.78), 0.92)
			border = Color(Defs.CHARM_RARITY[cd.r].c, 0.55)
		if cell == hover_cell:
			border = Color(UI.GOLD, 0.9)
		var sb2 := UI.box(bgc, border, radius, 2 if id != "" else 1, 0.0)
		draw_style_box(sb2, r)
		if flashes.has(cell):
			var f: Dictionary = flashes[cell]
			var a: float = f.t / 0.45
			draw_style_box(UI.box(Color(f.c, 0.55 * a), Color(f.c.lightened(0.4), a), radius, 3, 0.0), r)
		if id == "":
			draw_string(font_s, r.get_center() + Vector2(-cell_size * 0.5, 6), "+", HORIZONTAL_ALIGNMENT_CENTER, cell_size, int(cell_size * 0.3), Color(1, 1, 1, 0.12))
			continue
		var icon := Defs.icon(Defs.CHARMS[id].icon)
		var isz := cell_size * 0.56
		var ip := r.get_center() - Vector2(isz, isz) / 2.0 - Vector2(0, cell_size * 0.04)
		if icon:
			draw_texture_rect(icon, Rect2(ip, Vector2(isz, isz)), false)
		# level pips
		var lv := Game.charm_lv(id)
		var pip := maxf(2.0, cell_size * 0.035)
		var total_w := lv * pip * 2.6
		for i in lv:
			var pp := Vector2(r.get_center().x - total_w / 2.0 + i * pip * 2.6 + pip * 1.3, r.end.y - cell_size * 0.1)
			draw_circle(pp, pip, Color(UI.GOLD, 0.9), true, -1.0, true)
		# chance badge
		var ch: float = stats.get("chance", {}).get(cell, 0.0)
		if cell_size >= 60.0:
			var txt := "" if Defs.is_passive(id) else UI.pct(ch)
			if txt != "":
				draw_string(font_s, Vector2(r.position.x + 5, r.position.y + cell_size * 0.2), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell_size * 0.15), Color(1, 1, 1, 0.55))
	# lightning between linked cells
	for b in bolts:
		var a := cell_rect(b.a).get_center()
		var e := cell_rect(b.b).get_center()
		var pts := PackedVector2Array()
		pts.append(a)
		var segs := 7
		for i in range(1, segs):
			var k := float(i) / segs
			var n := (e - a).orthogonal().normalized() * randf_range(-8, 8)
			pts.append(a.lerp(e, k) + n)
		pts.append(e)
		var al: float = b.t / 0.35
		draw_polyline(pts, Color(b.c.lightened(0.5), al), 3.0, true)
		draw_polyline(pts, Color(b.c, al * 0.4), 8.0, true)
	# floating effect texts
	for x in texts:
		var r := cell_rect(x.cell)
		var k: float = 1.0 - x.t / 0.9
		var p := r.get_center() + Vector2(0, -cell_size * 0.55 - k * 26.0)
		var fs := int(clampf(cell_size * 0.22, 12, 22))
		var a := clampf(x.t / 0.3, 0.0, 1.0)
		var w := font_b.get_string_size(x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(font_b, p - Vector2(w / 2.0, 0), x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.01, 0.07, a))
		draw_string(font_b, p - Vector2(w / 2.0, 0), x.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(x.c.lightened(0.45), a))


func _update_tooltip() -> void:
	if hover_cell < 0:
		tooltip_text = ""
		return
	tooltip_text = cell_tooltip(hover_cell)


func cell_tooltip(cell: int) -> String:
	if not Game.cell_open(cell):
		var k := Defs.CELL_ORDER.find(cell)
		if k == Game.cells_open():
			var c := Game.next_cell_cost()
			if c >= 0.0:
				return "Locked cell.\nUnlock it in the Charms tab for %s Gems." % UI.num(c)
			return "Locked cell. More cells come from the Forge tree, the Star Chart and Trials."
		return "Locked cell."
	var id: String = Game.board[cell]
	if id == "":
		return "Empty cell." + ("\nDrag a charm here." if edit else "\nPlace charms in the Charms tab.")
	return charm_tooltip(id, cell)


func charm_tooltip(id: String, cell: int = -1) -> String:
	var cd: Dictionary = Defs.CHARMS[id]
	var lv := Game.charm_lv(id)
	var pw: float = Game.S.power
	var ch := Defs.charm_chance(id, maxi(lv, 1)) * N.val(Game.S.chance)
	if cell >= 0 and stats.get("power", {}).has(cell):
		pw = stats.power[cell]
		ch = stats.chance[cell]
	var lines := []
	lines.append("%s   (%s %s)" % [cd.name, Defs.CHARM_RARITY[cd.r].name, Defs.TAGS[cd.tag].name])
	lines.append(Defs.charm_text(id, maxi(lv, 1), pw))
	if not Defs.is_passive(id) and cd.kind != "metronome":
		lines.append("Fires %s of rolls" % UI.pct(minf(ch, Defs.MAX_CHANCE)))
	if lv > 0:
		var need := Game.charm_xp_need(id)
		if need > 0:
			lines.append("Level %d   (%d / %d duplicates to level up)" % [lv, Game.charms[id].xp, need])
		else:
			lines.append("Level %d (max)" % lv)
	return "\n".join(lines)


# ------------------------------------------------------------------ editing

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		var c := cell_at(e.position)
		if c < 0:
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			cell_clicked.emit(c)
		elif e.button_index == MOUSE_BUTTON_RIGHT and edit and Game.board[c] != "":
			Game.unplace(c)
			Sfx.play("click", 0.8)


func _get_drag_data(at_position: Vector2) -> Variant:
	if not edit:
		return null
	var c := cell_at(at_position)
	if c < 0 or Game.board[c] == "" or not Game.cell_open(c):
		return null
	var prev := UI.icon(Defs.CHARMS[Game.board[c]].icon, cell_size * 0.7)
	set_drag_preview(prev)
	return {"type": "cell", "cell": c, "id": Game.board[c]}


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if not edit or typeof(data) != TYPE_DICTIONARY:
		return false
	var c := cell_at(at_position)
	return c >= 0 and Game.cell_open(c)


func _drop_data(at_position: Vector2, data: Variant) -> void:
	var c := cell_at(at_position)
	if c < 0:
		return
	if data.type == "cell":
		Game.swap_cells(data.cell, c)
	else:
		Game.place(data.id, c)
	Sfx.play("place")
	cell_dropped.emit(c, data)
	pops[c] = 0.25
