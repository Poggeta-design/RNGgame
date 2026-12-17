extends Control
## Pannable, zoomable upgrade tree. Drag to pan, wheel to zoom,
## click a node to buy, Shift+click to buy max.

const STAT_GLYPH := {
	"coin": "$", "shard": "◆", "luck": "☘", "speed": "»", "auto": "⟳", "chance": "%",
	"power": "⚡", "combo": "✦", "streak_cap": "~", "offline": "☾", "autobuy": "⟳",
	"fortune": "✦", "fate": "☾", "destiny": "✺", "cards": "♠", "card_speed": "♠",
	"hand_mult": "♥", "hand_dur": "♦", "cards_auto": "♣", "slots": "7", "slot_speed": "7",
	"slot_luck": "★", "slot_mult": "7", "wheel": "◎", "wheel_speed": "◎", "wheel_power": "◎",
	"wheel_slots": "◎", "start": "▲", "highroller": "♛", "autoprestige": "⟳",
}

var main
var canvas: Control
var tree_id := "main"
var tab_row: HBoxContainer
var tab_buttons := {}
var cur_label: Label
var info_label: Label
var autobuy_btn: Button
var tooltip: PanelContainer
var tip_title: Label
var tip_body: Label
var tip_cost: Label
var offset := Vector2.ZERO
var zoom := 0.85
var dragging := false
var drag_moved := 0.0
var hovered := ""
var t := 0.0
var pops := {}  # node id -> pop time


func setup(m) -> void:
	main = m
	var v := UI.vbox(10)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	var top := UI.panel(UI.MAGENTA, 0.3, 10.0)
	v.add_child(top)
	var th := UI.hbox(10)
	top.add_child(th)
	tab_row = UI.hbox(8)
	th.add_child(tab_row)
	for k in Data.TREES:
		var tr: Dictionary = Data.TREES[k]
		var b := UI.button(tr.name.to_upper(), tr.color, 15)
		b.pressed.connect(func():
			tree_id = k
			Sfx.play("tick")
			_center())
		tab_row.add_child(b)
		tab_buttons[k] = b
	th.add_child(UI.spacer())
	cur_label = UI.label("", 18, UI.GOLD, "title", 700, true)
	th.add_child(cur_label)
	autobuy_btn = UI.button("AUTO-BUY: ON", UI.CYAN, 14)
	autobuy_btn.pressed.connect(func():
		Game.settings.autobuy = not Game.settings.autobuy
		Sfx.play("tick"))
	th.add_child(autobuy_btn)
	var frame := UI.panel(UI.MAGENTA, 0.2, 0.0)
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(frame)
	canvas = Control.new()
	canvas.clip_contents = true
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.draw.connect(_draw_tree)
	canvas.gui_input.connect(_on_input)
	canvas.mouse_exited.connect(func():
		hovered = ""
		tooltip.visible = false)
	frame.add_child(canvas)
	info_label = UI.label("Green + = buy now  ·  Gold arc = how close you are  ·  Drag to pan  ·  Wheel to zoom  ·  Click to buy  ·  Shift+Click to buy max  ·  Right-click to recenter", 13, UI.DIM)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info_label)
	# tooltip
	tooltip = PanelContainer.new()
	tooltip.add_theme_stylebox_override("panel", UI.box(Color("0b1226"), Color(1, 1, 1, 0.1), 6, 1, 0.0, 12.0))
	tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip.visible = false
	tooltip.z_index = 10
	var tv := UI.vbox(4)
	tooltip.add_child(tv)
	tip_title = UI.label("", 19, UI.TEXT, "title", 800, true)
	tv.add_child(tip_title)
	tip_body = UI.label("", 15, UI.TEXT)
	tip_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_body.custom_minimum_size = Vector2(300, 0)
	tv.add_child(tip_body)
	tip_cost = UI.label("", 16, UI.GOLD, "body", 700)
	tv.add_child(tip_cost)
	add_child(tooltip)
	Game.bought.connect(func(id): pops[id] = t)


func on_show() -> void:
	if offset == Vector2.ZERO:
		_center.call_deferred()


func _center() -> void:
	offset = canvas.size / 2.0
	zoom = 0.85 if tree_id == "main" else 1.1
	canvas.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	canvas.queue_redraw()


func refresh() -> void:
	var ready := {}
	for id in Data.nodes():
		var nd0: Dictionary = Data.nodes()[id]
		if Game.can_buy(id):
			ready[nd0.tree] = ready.get(nd0.tree, 0) + 1
	for k in tab_buttons:
		var n: int = ready.get(k, 0)
		tab_buttons[k].text = Data.TREES[k].name.to_upper() + ("  •%d" % n if n > 0 else "")
		tab_buttons[k].visible = Game.tree_unlocked(k)
		tab_buttons[k].modulate = Color.WHITE if k == tree_id else Color(1, 1, 1, 0.6)
	var tr: Dictionary = Data.TREES[tree_id]
	var c: String = tr.cur
	var text := "%s %s %s" % [UI.CUR_GLYPH[c], N.fmt(Game.cur[c]), UI.CUR_NAMES[c]]
	if tree_id == "main" and not N.is_zero(Game.cur.shards):
		text += "    %s %s Shards" % [UI.CUR_GLYPH.shards, N.fmt(Game.cur.shards)]
	var here: int = ready.get(tree_id, 0)
	text += "      " + ("%d upgrade%s ready" % [here, "" if here == 1 else "s"] if here > 0 else "nothing affordable yet")
	cur_label.text = text
	cur_label.add_theme_color_override("font_color", UI.CUR_COLORS[c])
	autobuy_btn.visible = Game.stat("autobuy") > 0.0 and tree_id == "main"
	autobuy_btn.text = "AUTO-BUY: ON" if Game.settings.autobuy else "AUTO-BUY: OFF"
	if hovered != "":
		_update_tooltip()


# ------------------------------------------------------------------ helpers

func _to_screen(p: Vector2) -> Vector2:
	return offset + p * zoom


func _radius(nd: Dictionary) -> float:
	match nd.kind:
		"keystone": return 34.0
		"notable": return 28.0
	return 21.0


func _state(id: String) -> String:
	var nd: Dictionary = Data.nodes()[id]
	var lv := Game.node_level(id)
	if lv >= nd.max:
		return "maxed"
	if nd.parent != "" and Game.node_level(nd.parent) <= 0:
		# visible as a silhouette only when its parent is reachable
		var pp: Dictionary = Data.nodes()[nd.parent]
		if pp.parent == "" or Game.node_level(pp.parent) > 0:
			return "locked"
		return "hidden"
	if not Game.node_revealed(id):
		return "secret"
	if lv > 0:
		return "owned_afford" if Game.can_buy(id) else "owned"
	return "afford" if Game.can_buy(id) else "available"


func _node_color(nd: Dictionary) -> Color:
	if nd.kind == "keystone":
		return UI.GOLD
	for k in nd.fx:
		if k.begins_with("unlock:"):
			return Data.TAGS[Data.MODS[k.substr(7)].tag]
	var tr: Dictionary = Data.TREES[nd.tree]
	if nd.cur == "shards":
		return UI.CYAN
	match nd.branch:
		"wealth": return UI.GOLD
		"odds": return UI.GREEN
		"mods": return UI.MAGENTA
		"combo": return UI.ORANGE
		"speed", "auto": return UI.CYAN
		"cards": return UI.RED
		"slots": return Color("ff8a4c")
		"wheel": return UI.ORANGE
		"power": return UI.PURPLE
		"gain": return Color("7ef0d8")
		"unlock": return Color("a98bff")
	return tr.color


func _glyph(nd: Dictionary) -> String:
	for k in nd.fx:
		if k.begins_with("unlock:"):
			return "◈"
		if k.begins_with("chance:"):
			return "%"
		if STAT_GLYPH.has(k):
			return STAT_GLYPH[k]
	return "•"


func _node_at(pos: Vector2) -> String:
	var best := ""
	var best_d := 1.0e9
	for id in Data.nodes():
		var nd: Dictionary = Data.nodes()[id]
		if nd.tree != tree_id:
			continue
		var st := _state(id)
		if st == "hidden":
			continue
		var d := pos.distance_to(_to_screen(nd.pos))
		if d < _radius(nd) * zoom + 4.0 and d < best_d:
			best_d = d
			best = id
	return best


# ------------------------------------------------------------------ input

func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			_zoom_at(e.position, 1.12)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			_zoom_at(e.position, 1.0 / 1.12)
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_center()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				dragging = true
				drag_moved = 0.0
			else:
				dragging = false
				if drag_moved < 6.0:
					var id := _node_at(e.position)
					if id != "":
						_try_buy(id, e.shift_pressed)
	elif e is InputEventMouseMotion:
		if dragging:
			offset += e.relative
			drag_moved += e.relative.length()
		var id := _node_at(e.position)
		if id != hovered:
			hovered = id
			if id != "":
				Sfx.play("tick", 1.4, -10.0, 0.05)
		if hovered != "":
			_update_tooltip()
			var p: Vector2 = get_local_mouse_position() + Vector2(22, 18)
			tooltip.reset_size()
			p.x = minf(p.x, size.x - tooltip.size.x - 6)
			p.y = minf(p.y, size.y - tooltip.size.y - 6)
			tooltip.position = p
			tooltip.visible = true
		else:
			tooltip.visible = false


func _zoom_at(p: Vector2, f: float) -> void:
	var nz := clampf(zoom * f, 0.3, 2.2)
	var world := (p - offset) / zoom
	zoom = nz
	offset = p - world * zoom


func _try_buy(id: String, all: bool) -> void:
	var nd: Dictionary = Data.nodes()[id]
	if nd.kind == "keystone" and Game.node_level(id) == 0 and Game.can_buy(id):
		main.show_modal("KEYSTONE", "%s\n\n%s\n\nKeystones change the rules and have a trade-off. Take it?" % [nd.name, _fx_lines(nd)], UI.GOLD,
			[["Take it", func(): Game.buy(id)], ["Cancel", Callable(), UI.FAINT]])
		return
	var n := Game.buy_max(id) if all else (1 if Game.buy(id) else 0)
	if n == 0:
		Sfx.play("deny", 1.0, -4.0, 0.1)
	else:
		main.fx.burst(get_global_mouse_position(), _node_color(nd), 14 + n * 2, 220.0, 0.6)


func _fx_lines(nd: Dictionary) -> String:
	var lines := []
	for k in nd.fx:
		lines.append(Data.fx_text(k, nd.fx[k]))
	return "\n".join(lines)


func _update_tooltip() -> void:
	if hovered == "":
		return
	var nd: Dictionary = Data.nodes()[hovered]
	var st := _state(hovered)
	var col := _node_color(nd)
	var lv := Game.node_level(hovered)
	if st == "locked" or st == "secret":
		tip_title.text = "???"
		tip_title.add_theme_color_override("font_color", UI.DIM)
		UI.set_glow(tip_title, UI.DIM, 0.2)
		if st == "secret":
			var conds := []
			for k in nd.reveal:
				match k:
					"best_tier": conds.append("roll a %s" % Data.TIERS[nd.reveal[k]].name)
					"best_combo": conds.append("hit a %d-modifier combo" % nd.reveal[k])
			tip_body.text = "Hidden. Revealed when you %s." % " and ".join(conds)
		else:
			tip_body.text = "Buy the node before this one to reveal it."
		tip_cost.text = ""
		return
	tip_title.text = nd.name + ("  ·  KEYSTONE" if nd.kind == "keystone" else "")
	tip_title.add_theme_color_override("font_color", col)
	UI.set_glow(tip_title, col, 0.5)
	var body := ""
	var max_lv: int = nd.max
	for k in nd.fx:
		var v: float = nd.fx[k]
		body += "• " + Data.fx_text(k, v)
		if max_lv > 1:
			body += "  per level"
		body += "\n"
	if max_lv > 1:
		body += "\nLevel %d / %d" % [lv, max_lv]
		var total := []
		for k in nd.fx:
			if k in Data.MUL_STATS or k.begins_with("chance:"):
				total.append("x%s" % Data._num(pow(nd.fx[k], lv)))
			elif not k.begins_with("unlock:"):
				total.append("+%s" % Data._num(nd.fx[k] * lv))
		if lv > 0 and not total.is_empty():
			body += "   (now %s)" % ", ".join(total)
	tip_body.text = body.strip_edges()
	if lv >= max_lv:
		tip_cost.text = "MAXED"
		tip_cost.add_theme_color_override("font_color", UI.GREEN)
	else:
		var c: String = nd.cur
		tip_cost.text = "Cost: %s %s" % [N.fmt(Game.node_cost(hovered)), UI.CUR_NAMES[c]]
		tip_cost.add_theme_color_override("font_color", UI.CUR_COLORS[c] if Game.can_buy(hovered) else UI.RED)


# ------------------------------------------------------------------ drawing

func _draw_tree() -> void:
	var nodes := Data.nodes()
	var f := UI.font("title", 700)
	var fb := UI.font("body", 700)
	# faint radial guides
	for i in range(1, 8):
		canvas.draw_arc(offset, i * 150.0 * zoom, 0, TAU, 96, Color(1, 1, 1, 0.025), 1.0, true)
	# branch labels
	var br: Dictionary = Data.BRANCHES[tree_id]
	var labels := []
	for b in br:
		var a := deg_to_rad(br[b]) + 0.32
		var p := _to_screen(Vector2.from_angle(a) * 125.0)
		labels.append([p, Data.BRANCH_NAMES.get(b, b).to_upper()])
	# edges
	for id in nodes:
		var nd: Dictionary = nodes[id]
		if nd.tree != tree_id or nd.parent == "":
			continue
		var st := _state(id)
		if st == "hidden":
			continue
		var a := _to_screen(nodes[nd.parent].pos)
		var b := _to_screen(nd.pos)
		var col := _node_color(nd)
		if Game.node_level(id) > 0:
			canvas.draw_line(a, b, Color(col, 0.18), 10.0 * zoom, true)
			canvas.draw_line(a, b, Color(col, 0.85), 2.5 * zoom, true)
			var k := fmod(t * 0.5 + nd.pos.length() * 0.001, 1.0)
			canvas.draw_circle(a.lerp(b, k), 2.5 * zoom, Color(col.lightened(0.6), 0.9))
			if st == "owned_afford":
				_flow(a, b, col)
		elif st == "afford":
			# a live path: energy flows from the owned parent toward the node you can buy
			canvas.draw_line(a, b, Color(col, 0.25), 6.0 * zoom, true)
			_flow(a, b, col)
		elif st == "locked" or st == "secret":
			canvas.draw_dashed_line(a, b, Color(UI.FAINT, 0.5), 1.5, 6.0 * zoom)
		else:
			canvas.draw_line(a, b, Color(col, 0.3), 1.5 * zoom, true)
	# nodes
	for id in nodes:
		var nd: Dictionary = nodes[id]
		if nd.tree != tree_id:
			continue
		var st := _state(id)
		if st == "hidden":
			continue
		var p := _to_screen(nd.pos)
		var r := _radius(nd) * zoom
		var col := _node_color(nd)
		var lv := Game.node_level(id)
		var max_lv: int = nd.max
		var pop := 0.0
		if pops.has(id):
			pop = maxf(0.0, 1.0 - (t - pops[id]) * 3.0)
		var can := st == "afford" or st == "owned_afford"
		var breathe := 0.5 + 0.5 * sin(t * 4.0 + nd.pos.x * 0.01)
		r *= 1.0 + pop * 0.3 + (0.05 * breathe if can else 0.0)
		if hovered == id:
			r *= 1.08
		if pop > 0.0:
			canvas.draw_arc(p, r * (1.0 + (1.0 - pop) * 1.2), 0, TAU, 48, Color(col, pop), 3.0 * pop, true)
		match st:
			"locked", "secret":
				canvas.draw_circle(p, r, Color(0.03, 0.05, 0.11, 0.95))
				canvas.draw_arc(p, r, 0, TAU, 40, Color(UI.FAINT, 0.7), 1.5, true)
				_center_text(fb, p, "?", int(r * 0.9), Color(UI.FAINT, 0.9))
				continue
		var fill := Color(0.03, 0.05, 0.12, 0.97)
		var ring := Color(col, 0.35)
		var text_col := Color(col, 0.45)
		var ring_w := 1.5
		match st:
			"maxed":
				fill = Color(col.r * 0.4, col.g * 0.4, col.b * 0.4, 1.0)
				ring = Color(col.lightened(0.5), 0.9)
				text_col = Color.WHITE
				ring_w = 2.0
			"owned", "owned_afford":
				fill = Color(col.r * 0.22, col.g * 0.22, col.b * 0.26, 1.0)
				ring = col
				text_col = col.lightened(0.45)
				ring_w = 2.0
			"afford":
				fill = Color(col.r * 0.12, col.g * 0.12, col.b * 0.18, 1.0)
				ring = col.lightened(0.3)
				text_col = col.lightened(0.5)
				ring_w = 3.0
		# buyable: sonar rings pulse outward and the node is ringed in white light
		if can:
			for i in 2:
				var k := fmod(t * 0.9 + i * 0.5, 1.0)
				canvas.draw_arc(p, r * (1.05 + k * 0.7), 0, TAU, 48, Color(col.lightened(0.3), (1.0 - k) * 0.55), 2.0, true)
			canvas.draw_circle(p, r * 1.25, Color(col, 0.10 + 0.08 * breathe))
		if nd.kind == "keystone":
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(p + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * r)
			canvas.draw_colored_polygon(pts, fill)
			pts.append(pts[0])
			canvas.draw_polyline(pts, ring, ring_w + 0.5, true)
		else:
			canvas.draw_circle(p, r, fill)
			# soft highlight so nodes read as little orbs
			canvas.draw_circle(p + Vector2(-r * 0.28, -r * 0.3), r * 0.45, Color(1, 1, 1, 0.04 if st == "available" else 0.08))
			canvas.draw_arc(p, r, 0, TAU, 48, ring, ring_w, true)
			if nd.kind == "notable":
				canvas.draw_arc(p, r + 5 * zoom, 0, TAU, 48, Color(ring, 0.4), 1.0, true)
		# not affordable yet: an arc fills up as you get closer to the price
		if (st == "available" or st == "owned") and lv < max_lv:
			var have: float = Game.cur[nd.cur]
			var frac := clampf(pow(10.0, have - Game.node_cost(id)), 0.0, 1.0) if not N.is_zero(have) else 0.0
			if frac > 0.01:
				canvas.draw_arc(p, r + 4.0 * zoom, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, Color(UI.GOLD, 0.75), 2.5 * zoom, true)
		# level progress arc inside the ring
		if max_lv > 1 and lv > 0:
			canvas.draw_arc(p, r - 4 * zoom, -PI / 2, -PI / 2 + TAU * lv / max_lv, 40, Color(Color.WHITE, 0.75), 2.5 * zoom, true)
		_center_text(fb, p, _glyph(nd), int(r * 0.95), text_col)
		# "+" badge on anything you can buy right now
		if can:
			var bp := p + Vector2(r * 0.75, -r * 0.75)
			var br2 := maxf(9.0, 10.0 * zoom)
			canvas.draw_circle(bp, br2 + 1.5, Color(0.02, 0.04, 0.1, 1.0))
			canvas.draw_circle(bp, br2, UI.GREEN)
			_center_text(fb, bp + Vector2(0, -0.5), "+", int(br2 * 1.7), Color(0.02, 0.08, 0.05))
		if st == "maxed" and nd.kind != "keystone":
			var bp := p + Vector2(r * 0.75, -r * 0.75)
			var br2 := maxf(6.0, 7.0 * zoom)
			canvas.draw_circle(bp, br2 + 1.5, Color(0.02, 0.04, 0.1, 1.0))
			canvas.draw_circle(bp, br2, Color(col.lightened(0.4), 1.0))
			_center_text(fb, bp, "✓", int(br2 * 1.5), Color(0.02, 0.04, 0.1))
		if zoom >= 0.6 and max_lv > 1:
			var lt := "%d/%d" % [lv, max_lv]
			var fs := int(11 * clampf(zoom, 0.8, 1.4))
			var w := fb.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var pill := Rect2(p + Vector2(-w / 2.0 - 5, r + 3), Vector2(w + 10, fs + 4))
			canvas.draw_style_box(UI.box(Color(0.03, 0.05, 0.11, 0.9), Color.TRANSPARENT, 4, 0, 0.0, 0.0), pill)
			canvas.draw_string(fb, p + Vector2(-w / 2.0, r + fs + 2), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(text_col, 0.95))
	if zoom >= 0.5:
		_draw_labels(labels)


func _draw_labels(labels: Array) -> void:
	var f := UI.font("title", 700)
	var fs := int(11 * clampf(zoom, 0.8, 1.4))
	for l in labels:
		var w := f.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var r := Rect2(l[0] - Vector2(w / 2.0 + 7, fs * 0.5 + 5), Vector2(w + 14, fs + 10))
		canvas.draw_style_box(UI.box(Color(0.03, 0.05, 0.11, 0.9), Color.TRANSPARENT, 4, 0, 0.0, 0.0), r)
		canvas.draw_string(f, l[0] + Vector2(-w / 2.0, fs * 0.38), l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UI.DIM, 0.9))


func _flow(a: Vector2, b: Vector2, col: Color) -> void:
	var len := a.distance_to(b)
	if len < 1.0:
		return
	var dir := (b - a) / len
	var step := 18.0 * zoom
	var shift := fmod(t * 60.0 * zoom, step)
	var d := shift
	while d < len:
		var q := a + dir * d
		var k := d / len
		canvas.draw_line(q, q + dir * step * 0.45, Color(col.lightened(0.5), 0.35 + 0.55 * k), 2.5 * zoom, true)
		d += step


func _center_text(f: Font, p: Vector2, txt: String, fs: int, col: Color) -> void:
	fs = maxi(fs, 8)
	var sz := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	canvas.draw_string(f, p + Vector2(-sz.x / 2.0, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
