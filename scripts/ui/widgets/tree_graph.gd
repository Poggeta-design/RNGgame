extends Control
## A pannable, zoomable skill tree. Used by the Forge tree (Embers)
## and the Star Chart (Starlight).

signal bought(id: String)

var defs: Dictionary
var kind := "forge"  # forge | stars
var color := UI.EMBER
var spacing := 150.0
var pan := Vector2.ZERO
var zoom := 1.0
var dragging := false
var drag_moved := 0.0
var hover := ""
var t := 0.0
var font_b: Font
var font_s: Font
var flash := {}


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	font_b = UI.font("body", 750)
	font_s = UI.font("body", 600)


func owned() -> Dictionary:
	if kind == "aether":
		return Game.aether
	return Game.forge if kind == "forge" else Game.stars


func lv(id: String) -> int:
	return int(owned().get(id, 0))


func cost(id: String) -> float:
	if kind == "aether":
		return Game.aether_cost(id)
	return Game.forge_cost(id) if kind == "forge" else Game.star_cost(id)


func can_buy(id: String) -> bool:
	if kind == "aether":
		return Game.can_buy_aether(id)
	return Game.can_buy_forge(id) if kind == "forge" else Game.can_buy_star(id)


func available(id: String) -> bool:
	return Game.node_available(defs, owned(), id)


func buy(id: String) -> bool:
	if kind == "aether":
		return Game.buy_aether(id)
	return Game.buy_forge(id) if kind == "forge" else Game.buy_star(id)


func cur_name() -> String:
	if kind == "aether":
		return "Aether"
	return "Embers" if kind == "forge" else "Starlight"


func node_pos(id: String) -> Vector2:
	return size / 2.0 + pan + defs[id].pos * spacing * zoom


func node_radius(id: String) -> float:
	return (40.0 if defs[id].req.is_empty() else 32.0) * zoom


func _process(delta: float) -> void:
	t += delta
	for k in flash.keys():
		flash[k] -= delta
		if flash[k] <= 0.0:
			flash.erase(k)
	queue_redraw()


func _draw() -> void:
	# edges
	for id in defs:
		for p in defs[id].req:
			var a := node_pos(p)
			var b := node_pos(id)
			var lit := lv(p) > 0 and lv(id) > 0
			var reach := lv(p) > 0
			var c := Color(color, 0.75) if lit else (Color(color, 0.3) if reach else Color(1, 1, 1, 0.07))
			draw_line(a, b, c, (4.0 if lit else 2.0) * zoom, true)
			if lit:
				var k := fmod(t * 0.6 + a.x * 0.001, 1.0)
				draw_circle(a.lerp(b, k), 3.0 * zoom, Color(color.lightened(0.5), 0.8), true, -1.0, true)
	# nodes
	for id in defs:
		var d: Dictionary = defs[id]
		var p := node_pos(id)
		var r := node_radius(id)
		var l := lv(id)
		var avail := available(id)
		var maxed := l >= int(d.max)
		var affordable := can_buy(id)
		if not avail and l == 0:
			draw_circle(p, r * 0.7, Color(1, 1, 1, 0.03), true, -1.0, true)
			draw_arc(p, r * 0.7, 0, TAU, 48, Color(1, 1, 1, 0.08), 1.5, true)
			draw_string(font_b, p + Vector2(-r, 6 * zoom), "?", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(18 * zoom), Color(1, 1, 1, 0.2))
			continue
		var fill := Color(0.08, 0.06, 0.14, 0.95)
		var ring := Color(1, 1, 1, 0.15)
		if l > 0:
			fill = Color(color.darkened(0.7), 0.95)
			ring = color
		if affordable:
			ring = UI.GREEN
		if maxed:
			ring = UI.GOLD
		if id == hover:
			r *= 1.08
		var glow := 0.0
		if affordable:
			glow = 0.25 + 0.15 * sin(t * 4.0)
		if flash.has(id):
			glow = 1.0 * flash[id] / 0.5
		if glow > 0.0:
			draw_circle(p, r * 1.35, Color(ring, glow * 0.35), true, -1.0, true)
		draw_circle(p, r, fill, true, -1.0, true)
		draw_arc(p, r, 0, TAU, 64, ring, 3.0 * zoom, true)
		# level progress arc
		if int(d.max) > 1 and l > 0:
			var frac := float(l) / float(d.max)
			draw_arc(p, r + 6 * zoom, -PI / 2.0, -PI / 2.0 + TAU * frac, 64, Color(UI.GOLD, 0.9), 3.0 * zoom, true)
		var ic := Defs.icon(d.icon)
		if ic:
			var isz := r * 1.1
			draw_texture_rect(ic, Rect2(p - Vector2(isz, isz) / 2.0, Vector2(isz, isz)), false, Color(1, 1, 1, 1.0 if l > 0 or affordable else 0.55))
		# name and level under the node
		if zoom >= 0.6:
			var fs := int(14 * zoom)
			var nm: String = d.name
			draw_string_outline(font_b, p + Vector2(-90, r + 20 * zoom), nm, HORIZONTAL_ALIGNMENT_CENTER, 180, fs, 4, Color(0.02, 0.01, 0.05, 0.9))
			draw_string(font_b, p + Vector2(-90, r + 20 * zoom), nm, HORIZONTAL_ALIGNMENT_CENTER, 180, fs, UI.TEXT if l > 0 else UI.DIM)
			var sub := "MAX" if maxed else ("%d/%d" % [l, d.max] if int(d.max) > 1 else "")
			if not maxed:
				sub += ("   " if sub != "" else "") + UI.num(cost(id))
			draw_string(font_s, p + Vector2(-90, r + 36 * zoom), sub, HORIZONTAL_ALIGNMENT_CENTER, 180, int(12 * zoom), UI.GREEN if affordable else (UI.GOLD if maxed else UI.FAINT))


func node_at(pos: Vector2) -> String:
	for id in defs:
		if pos.distance_to(node_pos(id)) <= node_radius(id) * 1.1:
			return id
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom_at(e.position, 1.1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom_at(e.position, 1.0 / 1.1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				dragging = true
				drag_moved = 0.0
			else:
				dragging = false
				if drag_moved < 6.0:
					var id := node_at(e.position)
					if id != "":
						_try_buy(id, e.shift_pressed)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			pan = Vector2.ZERO
			zoom = 1.0
	elif e is InputEventMouseMotion:
		if dragging:
			pan += e.relative
			drag_moved += e.relative.length()
		var h := node_at(e.position)
		if h != hover:
			hover = h
			tooltip_text = _tip(h) if h != "" else ""


func _zoom_at(p: Vector2, f: float) -> void:
	var nz := clampf(zoom * f, 0.45, 1.8)
	var k := nz / zoom
	pan = (pan + size / 2.0 - p) * k - size / 2.0 + p
	zoom = nz


func _try_buy(id: String, all: bool) -> void:
	var n := 0
	while buy(id):
		n += 1
		if not all:
			break
	if n > 0:
		flash[id] = 0.5
		Sfx.play("buy", 0.9 + 0.05 * lv(id), -2.0)
		bought.emit(id)
		tooltip_text = _tip(id)
	else:
		Sfx.play("deny", 1.0, -8.0, 0.1)


func _tip(id: String) -> String:
	var d: Dictionary = defs[id]
	if not available(id) and lv(id) == 0:
		return "Unlock a connected node first."
	var lines := [d.name, d.desc]
	var l := lv(id)
	if int(d.max) > 1:
		lines.append("Level %d / %d" % [l, d.max])
	if l < int(d.max):
		lines.append("Cost: %s %s" % [UI.num(cost(id)), cur_name()])
		lines.append("Click to buy, Shift+click to buy as many as you can")
	else:
		lines.append("Maxed")
	return "\n".join(lines)


func center_view() -> void:
	pan = Vector2.ZERO
	zoom = 1.0
