extends Control
## One inventory or equipment cell. Shows an item (or an empty slot) and emits picked.

signal picked(uid: int)
signal activated(uid: int)
signal slot_clicked(slot: String)

var uid := -1
var slot := ""  # set for equipment cells
var selected := false
var hover := false
var t := 0.0
var cell := 56.0


func setup(px: float, slot_id: String = "") -> void:
	cell = px
	slot = slot_id
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = " "
	mouse_entered.connect(func():
		hover = true
		queue_redraw())
	mouse_exited.connect(func():
		hover = false
		queue_redraw())


func item() -> Dictionary:
	if uid < 0:
		return {}
	return Game.find_item(uid)


func set_item(u: int) -> void:
	uid = u
	queue_redraw()


func _make_custom_tooltip(_for_text: String) -> Object:
	var it := item()
	if it.is_empty():
		if slot != "":
			return UI.label("Empty %s slot" % Gear.SLOT_INFO[slot].name, 14, UI.DIM)
		return null
	return ItemCard.tooltip(it)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.double_click and uid >= 0:
				activated.emit(uid)
			elif uid >= 0:
				picked.emit(uid)
			elif slot != "":
				slot_clicked.emit(slot)
		elif e.button_index == MOUSE_BUTTON_RIGHT and uid >= 0:
			activated.emit(uid)


func _process(delta: float) -> void:
	t += delta
	var it := item()
	if selected or (not it.is_empty() and it.rarity == Gear.UNIQUE):
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var it := item()
	if it.is_empty():
		draw_style_box(UI.box(Color(1, 1, 1, 0.025 if not hover else 0.05), UI.LINE, 10, 1), r)
		if slot != "":
			var tex := Defs.icon(Gear.SLOT_INFO[slot].icon)
			var s := size.x * 0.46
			draw_texture_rect(tex, Rect2((size - Vector2(s, s)) / 2.0, Vector2(s, s)), false, Color(0.5, 0.45, 0.7, 0.22))
		return
	var rc: Color = Gear.RARITY[it.rarity].c
	var bg := Color(rc, 0.09 if not hover else 0.16)
	var bw := 2 if selected else 1
	draw_style_box(UI.box(bg, Color(rc, 0.95 if selected else 0.5), 10, bw), r)
	if it.rarity == Gear.UNIQUE:
		draw_rect(r.grow(-3), Color(rc, 0.1 + 0.08 * sin(t * 2.5)), false, 2.0)
	if it.get("corrupt", false):
		draw_rect(Rect2(Vector2(3, size.y - 5), Vector2(size.x - 6, 2)), Color(UI.RED, 0.8))
	var tex2 := Defs.icon(Gear.BASES[it.base].icon)
	var s2 := size.x * 0.62
	draw_texture_rect(tex2, Rect2((size - Vector2(s2, s2)) / 2.0, Vector2(s2, s2)), false)
	if it.get("new", false):
		draw_circle(Vector2(size.x - 8, 8), 4, UI.GOLD)
	if it.get("lock", false):
		var lk := Defs.icon("1f512")
		draw_texture_rect(lk, Rect2(Vector2(3, 3), Vector2(14, 14)), false)
	if slot == "" and Game.equipped_slot(uid) == "" and Game._is_upgrade(it):
		var f := UI.font("body", 900)
		draw_string(f, Vector2(4, size.y - 5), "▲", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UI.GREEN)
