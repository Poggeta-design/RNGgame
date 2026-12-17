extends Control
## Prestige screen: three reset layers, each wiping more for a stronger currency.

const DESCS := [
	"Reset Coins, Shards and the Upgrade Tree.\nGain Fortune: spend it in the permanent Fortune Tree. Unspent Fortune also boosts Coins.",
	"Reset everything above plus Fortune and the Fortune Tree.\nGain Fate: unlocks the Slots machine and the Fate Tree.",
	"Reset everything above plus Fate and the Fate Tree.\nGain Destiny: unlocks the Wheel of Destiny and the Destiny Tree.",
]
const SRC_NAMES := ["Coins earned this run", "Fortune earned since last Ascend", "Fate earned since last Transcend"]

var main
var cards := []
var auto_row: HBoxContainer
var auto_btn: Button
var auto_mult: SpinBox


func setup(m) -> void:
	main = m
	var v := UI.vbox(14)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(v)
	var h := UI.hbox(14)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(h)
	for i in 3:
		var L: Dictionary = Game.LAYERS[i]
		var col: Color = L.color
		var p := UI.panel(col, 0.5, 20.0)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(p)
		var pv := UI.vbox(14)
		p.add_child(pv)
		var t := UI.title(L.name.to_upper(), 30, col)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(t)
		var glyph := UI.label(UI.CUR_GLYPH[L.gain], 80, col, "body", 700, true)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(glyph)
		var d := UI.label(DESCS[i], 15, UI.TEXT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(d)
		pv.add_child(UI.spacer())
		var src := UI.label("", 15, UI.DIM)
		src.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(src)
		var bar := UI.bar(col, 10)
		pv.add_child(bar)
		var gain := UI.label("", 26, col, "title", 800, true)
		gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pv.add_child(gain)
		var btn := UI.button(L.name.to_upper(), col, 22)
		btn.custom_minimum_size = Vector2(0, 58)
		btn.add_theme_font_override("font", UI.font("title", 900))
		var layer := i
		btn.pressed.connect(func(): _confirm(layer))
		pv.add_child(btn)
		var lock := UI.label("", 15, UI.FAINT)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(lock)
		cards.append({"panel": p, "src": src, "bar": bar, "gain": gain, "btn": btn, "lock": lock, "glyph": glyph, "title": t, "desc": d})
	auto_row = UI.hbox(12)
	var ap := UI.panel(UI.PURPLE, 0.3, 10.0)
	ap.add_child(auto_row)
	v.add_child(ap)
	auto_row.add_child(UI.title("AUTO CASH OUT", 16, UI.PURPLE))
	auto_btn = UI.button("OFF", UI.PURPLE, 15)
	auto_btn.pressed.connect(func():
		Game.settings.autoprestige = not Game.settings.autoprestige
		Sfx.play("tick"))
	auto_row.add_child(auto_btn)
	auto_row.add_child(UI.label("when the Fortune gain is at least", 15, UI.TEXT))
	auto_mult = SpinBox.new()
	auto_mult.min_value = 1.0
	auto_mult.max_value = 1000.0
	auto_mult.step = 0.5
	auto_mult.value = Game.settings.autoprestige_mult
	auto_mult.suffix = "x"
	auto_mult.value_changed.connect(func(x): Game.settings.autoprestige_mult = x)
	auto_row.add_child(auto_mult)
	auto_row.add_child(UI.label("your current Fortune", 15, UI.TEXT))


func _confirm(layer: int) -> void:
	var L: Dictionary = Game.LAYERS[layer]
	var g := Game.prestige_gain(layer)
	main.show_modal(L.name.to_upper() + "?", "%s\n\nYou will gain +%s %s." % [DESCS[layer], N.fmt(g), UI.CUR_NAMES[L.gain]], L.color,
		[[L.name, func(): Game.prestige(layer)], ["Not yet", Callable(), UI.FAINT]])


func refresh() -> void:
	for i in 3:
		var c: Dictionary = cards[i]
		var L: Dictionary = Game.LAYERS[i]
		var unlocked := Game.layer_unlocked(i)
		c.btn.visible = unlocked
		c.bar.visible = unlocked
		c.gain.visible = unlocked
		c.src.visible = unlocked
		c.desc.visible = unlocked
		c.panel.modulate = Color.WHITE if unlocked else Color(1, 1, 1, 0.45)
		c.title.text = L.name.to_upper() if unlocked else "???"
		if not unlocked:
			c.lock.text = "Locked. %s once to reveal." % Game.LAYERS[i - 1].name
			continue
		c.lock.text = ""
		var src := Game.prestige_source(i)
		c.src.text = "%s: %s  /  need %s" % [SRC_NAMES[i], N.fmt(src), N.fmt(L.req)]
		c.bar.max_value = 1.0
		c.bar.value = clampf((src if not N.is_zero(src) else 0.0) / L.req, 0.0, 1.0)
		var g := Game.prestige_gain(i)
		if N.is_zero(g):
			c.gain.text = "+0 %s" % UI.CUR_NAMES[L.gain]
			c.btn.disabled = true
		else:
			c.gain.text = "+%s %s" % [N.fmt(g), UI.CUR_NAMES[L.gain]]
			c.btn.disabled = false
	auto_row.get_parent().visible = Game.stat("autoprestige") > 0.0
	auto_btn.text = "ON" if Game.settings.autoprestige else "OFF"
