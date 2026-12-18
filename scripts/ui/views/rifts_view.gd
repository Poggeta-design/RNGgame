extends Control
## Rifts: timed challenges with scaling tiers and curses. Clear a tier to unlock the next and win loot.

const COL := Color("b48cff")

var main
var tier_spin: SpinBox
var go_btn: Button
var info_lbl: Label
var best_lbl: Label
var hp_bar: ProgressBar
var time_bar: ProgressBar
var hp_lbl: Label
var time_lbl: Label
var live_box: VBoxContainer
var curse_box: VBoxContainer
var reward_lbl: Label
var board_box: VBoxContainer
var last_log := -1


func setup(m) -> void:
	main = m
	var root := UI.hbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var left := UI.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(left)
	# header
	var top := UI.panel(18)
	var h := UI.hbox(20)
	top.add_child(h)
	h.add_child(UI.icon("1f300", 64))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("RIFTS", 34, COL, "display", 900)
	UI.glow(t, COL, 0.4)
	v.add_child(t)
	info_lbl = UI.label("Open a Rift and earn its Coin target within %d seconds. Every Coin you earn while it is open hits the Rift. Higher tiers need far more Coins and add curses. Clear a tier to unlock the next one and win items, runes and Rift-only Uniques." % int(Game.RIFT_TIME), 14, UI.DIM)
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_lbl)
	best_lbl = UI.label("", 17, COL.lerp(Color.WHITE, 0.4), "body", 750)
	v.add_child(best_lbl)
	h.add_child(v)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(top)
	# control + live
	var cp := UI.panel(18)
	cp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cv := UI.vbox(12)
	cp.add_child(cv)
	var row := UI.hbox(12)
	row.add_child(UI.label("Tier", 18, UI.TEXT, "display", 800))
	tier_spin = SpinBox.new()
	tier_spin.min_value = 1
	tier_spin.max_value = 1
	tier_spin.custom_minimum_size = Vector2(120, 0)
	tier_spin.value_changed.connect(func(_x): _refresh_preview())
	row.add_child(tier_spin)
	row.add_child(UI.spacer())
	go_btn = UI.button("Open Rift", COL, 18)
	UI.tint(go_btn, COL, true)
	go_btn.custom_minimum_size = Vector2(240, 50)
	go_btn.pressed.connect(_go)
	row.add_child(go_btn)
	cv.add_child(row)
	live_box = UI.vbox(6)
	hp_lbl = UI.label("", 15, UI.TEXT, "body", 700)
	live_box.add_child(hp_lbl)
	hp_bar = UI.bar(COL, 16)
	live_box.add_child(hp_bar)
	time_lbl = UI.label("", 15, UI.TEXT, "body", 700)
	live_box.add_child(time_lbl)
	time_bar = UI.bar(UI.GOLD, 8)
	live_box.add_child(time_bar)
	cv.add_child(live_box)
	cv.add_child(UI.heading("Curses at this tier", UI.RED, 15))
	curse_box = UI.vbox(4)
	cv.add_child(curse_box)
	cv.add_child(UI.heading("Rewards", UI.GREEN, 15))
	reward_lbl = UI.label("", 14, UI.TEXT)
	reward_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(reward_lbl)
	left.add_child(cp)
	# leaderboard
	var lp := UI.panel(18)
	lp.custom_minimum_size = Vector2(420, 0)
	var lv := UI.vbox(8)
	lp.add_child(lv)
	lv.add_child(UI.heading("Best Rift clears", UI.GOLD, 17))
	board_box = UI.vbox(4)
	lv.add_child(board_box)
	lv.add_child(UI.spacer(false))
	lv.add_child(UI.heading("Rift-only Uniques", UI.EMBER, 15))
	for id in Gear.UNIQUES:
		var u: Dictionary = Gear.UNIQUES[id]
		if u.get("rift", 0) <= 0:
			continue
		var uh := UI.hbox(8)
		uh.add_child(UI.icon(Gear.BASES[u.base].icon, 26))
		var ul := UI.label("", 13, UI.DIM)
		ul.name = "U_" + id
		ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		uh.add_child(ul)
		lv.add_child(uh)
	root.add_child(lp)


func _go() -> void:
	if not Game.rift.is_empty():
		main.confirm("Close the Rift?", "You will fail this Rift and get no rewards.", "Close it", UI.RED, func(): Game.leave_rift())
		return
	if Game.start_rift(int(tier_spin.value)):
		Sfx.play("omen", 1.2, -2.0)
		main.screen_flash(COL, 0.3)
		main.show_view("forge")
	else:
		Sfx.play("deny")


func _refresh_preview() -> void:
	var t := int(tier_spin.value) if Game.rift.is_empty() else int(Game.rift.tier)
	UI.clear(curse_box)
	var cs := Game.rift_curses(t)
	if cs.is_empty():
		curse_box.add_child(UI.label("None. Curses start at tier 3, and another joins every 5 tiers.", 14, UI.FAINT))
	for cid in cs:
		var cd: Dictionary = Defs.CURSES[cid]
		var ch := UI.hbox(8)
		ch.add_child(UI.icon(cd.icon, 22))
		ch.add_child(UI.label("%s: %s" % [cd.name, cd.desc], 14, UI.RED.lerp(Color.WHITE, 0.3), "body", 650))
		curse_box.add_child(ch)
	var n := 1 + t / 8
	reward_lbl.text = "%d item%s of item level %d to %d (Magic or better), %d rune%s%s. Chance for a Rift-only Unique: %d%%." % [
		n, "s" if n > 1 else "", clampi(25 + t * 3, 1, 100), clampi(29 + t * 3, 1, 100), 1 + t / 5, "s" if 1 + t / 5 > 1 else "",
		", and a chance at a rare rune" if t >= 10 else "", int(round((0.06 + 0.004 * t) * 100.0))]
	if Game.rift.is_empty():
		hp_lbl.text = "Target: %s Coins inside the Rift" % UI.num(Game.rift_hp(t))


func refresh() -> void:
	var best := int(Game.rifts.get("best", 0))
	best_lbl.text = "Best tier cleared: %d   ·   Clears: %d" % [best, int(Game.rifts.get("clears", 0))]
	tier_spin.max_value = best + 1
	var active := not Game.rift.is_empty()
	tier_spin.editable = not active
	if active:
		tier_spin.max_value = maxi(best + 1, int(Game.rift.tier))
		tier_spin.set_value_no_signal(int(Game.rift.tier))
	go_btn.text = "Close Rift" if active else "Open Rift"
	go_btn.disabled = not active and (Game.run.trial != "")
	live_box.visible = true
	if active:
		var rf: Dictionary = Game.rift
		var p := Game.rift_progress()
		hp_bar.value = p
		hp_lbl.text = "Rift %d: %s / %s Coins  (%d%%)" % [rf.tier, UI.num(rf.dmg) if not N.is_zero(rf.dmg) else "0", UI.num(rf.hp), int(p * 100.0)]
		time_bar.value = rf.left / rf.dur
		time_lbl.text = "%d seconds left" % int(ceil(rf.left))
	else:
		hp_bar.value = 0.0
		time_bar.value = 1.0
		time_lbl.text = "%d seconds once opened" % int(Game.RIFT_TIME)
		_refresh_preview()
	if active:
		_refresh_preview()
	var log_n: int = Game.rifts.get("log", []).size() * 1000 + best
	if log_n != last_log:
		last_log = log_n
		UI.clear(board_box)
		var lg: Array = Game.rifts.get("log", [])
		if lg.is_empty():
			board_box.add_child(UI.label("No Rifts cleared yet.", 14, UI.FAINT))
		for i in lg.size():
			var e: Dictionary = lg[i]
			var r := UI.hbox(10)
			r.add_child(UI.label("#%d" % (i + 1), 15, UI.GOLD if i == 0 else UI.DIM, "display", 800))
			var tl := UI.label("Tier %d" % int(e.tier), 15, COL.lerp(Color.WHITE, 0.4), "body", 750)
			tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(tl)
			r.add_child(UI.label("%.1fs" % float(e.time), 14, UI.TEXT))
			r.add_child(UI.label(str(e.get("date", "")), 12, UI.FAINT))
			board_box.add_child(r)
	for id in Gear.UNIQUES:
		var u: Dictionary = Gear.UNIQUES[id]
		if u.get("rift", 0) <= 0:
			continue
		var ul: Label = find_child("U_" + id, true, false)
		if ul:
			var found: bool = Game.rifts.get("found", {}).has(id)
			ul.text = "%s  (tier %d+)\n%s" % [u.name if found else "???", u.rift, u.special if found else "Not found yet"]
			ul.add_theme_color_override("font_color", UI.EMBER.lerp(Color.WHITE, 0.3) if found else UI.FAINT)


func on_show() -> void:
	if Game.rift.is_empty():
		tier_spin.value = int(Game.rifts.get("best", 0)) + 1
	refresh()


func badge() -> bool:
	return false
