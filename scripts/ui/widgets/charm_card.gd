extends Control
## One tile in the charm collection. Click to select, drag onto the board.

signal picked(id: String)

var id := ""
var selected := false
var hover := false
var tex: Texture2D
var t := 0.0
var pop := 0.0


func setup(cid: String) -> void:
	id = cid
	custom_minimum_size = Vector2(90, 106)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tex = Defs.icon(Defs.CHARMS[id].icon)
	mouse_entered.connect(func():
		hover = true
		Sfx.play("hover", randf_range(0.95, 1.1), -14.0)
		queue_redraw())
	mouse_exited.connect(func():
		hover = false
		queue_redraw())
	refresh()


func refresh() -> void:
	var owned := Game.charms.has(id)
	if owned:
		tooltip_text = Defs.charm_text(id, Game.charm_lv(id))
	else:
		tooltip_text = "Undiscovered %s charm" % Defs.CHARM_RARITY[Defs.CHARMS[id].r].name
	queue_redraw()


func set_selected(v: bool) -> void:
	if v != selected:
		selected = v
		if v:
			pop = 0.2
		queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	t += delta
	if pop > 0.0:
		pop = maxf(pop - delta, 0.0)
	if selected or pop > 0.0 or (Game.charms.has(id) and Defs.CHARMS[id].r >= 3):
		queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(id)


func _get_drag_data(_p: Vector2) -> Variant:
	if not Game.charms.has(id):
		return null
	var prev := UI.icon(Defs.CHARMS[id].icon, 64)
	prev.modulate.a = 0.85
	set_drag_preview(prev)
	picked.emit(id)
	return {"type": "charm", "id": id}


func _draw() -> void:
	var cd: Dictionary = Defs.CHARMS[id]
	var rc: Color = Defs.CHARM_RARITY[cd.r].c
	var owned := Game.charms.has(id)
	var r := Rect2(Vector2.ZERO, size)
	var s := 1.0 + pop * 0.3
	var bg := Color(rc, 0.10 if owned else 0.03)
	if hover:
		bg = Color(rc, 0.18 if owned else 0.06)
	var sb := UI.box(bg, Color(rc, (0.95 if selected else (0.45 if owned else 0.12))), 12, 2 if selected else 1)
	draw_style_box(sb, r)
	if owned and cd.r >= 3:
		var a := 0.12 + 0.08 * sin(t * 2.4)
		draw_rect(r.grow(-3), Color(rc, a), false, 2.0)
	var isz := 52.0 * s
	var ip := Vector2((size.x - isz) / 2.0, 12 + (52.0 - isz) / 2.0)
	if owned:
		draw_texture_rect(tex, Rect2(ip, Vector2(isz, isz)), false)
	else:
		draw_texture_rect(tex, Rect2(ip, Vector2(isz, isz)), false, Color(0.12, 0.1, 0.2, 0.9))
		var f := UI.font("display", 800)
		draw_string(f, Vector2(0, 46), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(rc, 0.5))
	var f2 := UI.font("body", 650)
	var nm: String = cd.name if owned else "???"
	draw_string(f2, Vector2(4, 82), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 12, UI.TEXT if owned else UI.FAINT)
	if owned:
		var lv := Game.charm_lv(id)
		var lvt := "MAX" if lv >= Defs.CHARM_MAX_LV else "Lv %d" % lv
		draw_string(f2, Vector2(4, 99), lvt, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, 11, rc.lerp(Color.WHITE, 0.3))
		# xp bar
		if lv < Defs.CHARM_MAX_LV:
			var need := Game.charm_xp_need(id)
			var fr := clampf(float(Game.charms[id].xp) / maxf(need, 1.0), 0.0, 1.0)
			draw_rect(Rect2(14, size.y - 5, size.x - 28, 2), Color(1, 1, 1, 0.08))
			draw_rect(Rect2(14, size.y - 5, (size.x - 28) * fr, 2), rc)
		if Game.board.has(id):
			draw_circle(Vector2(size.x - 12, 12), 5, UI.GREEN)
			draw_arc(Vector2(size.x - 12, 12), 7, 0, TAU, 16, Color(UI.GREEN, 0.4), 1.5)
