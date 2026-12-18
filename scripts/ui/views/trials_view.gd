extends Control
## Trials: harder runs with a twist. Reach the coin goal to earn a permanent reward.

var main
var grid: GridContainer
var status: Label
var leave_btn: Button
var prog: ProgressBar
var cards := {}


func setup(m) -> void:
	main = m
	var root := UI.vbox(14)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var top := UI.panel(18)
	var h := UI.hbox(24)
	top.add_child(h)
	h.add_child(UI.icon("1f3c6", 60))
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t := UI.label("TRIALS", 34, UI.GOLD, "display", 900)
	UI.glow(t, UI.GOLD, 0.35)
	v.add_child(t)
	status = UI.label("", 15, UI.DIM)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status)
	prog = UI.bar(UI.GOLD, 10)
	v.add_child(prog)
	h.add_child(v)
	leave_btn = UI.button("Abandon Trial", UI.RED, 16)
	leave_btn.custom_minimum_size = Vector2(220, 50)
	leave_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	leave_btn.pressed.connect(func():
		main.confirm("Abandon the Trial?", "Your current Trial run ends and you start a normal run. You keep everything you would keep after a Reforge, and you lose no Embers.", "Abandon", UI.RED, func(): Game.leave_trial()))
	h.add_child(leave_btn)
	root.add_child(top)
	var sc := UI.scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	sc.add_child(grid)
	root.add_child(sc)
	for id in Defs.TRIAL_ORDER:
		var c := _card(id)
		grid.add_child(c)
		cards[id] = c


func _card(id: String) -> PanelContainer:
	var td: Dictionary = Defs.TRIALS[id]
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size = Vector2(0, 300)
	var v := UI.vbox(8)
	p.add_child(v)
	var h := UI.hbox(10)
	h.add_child(UI.icon(td.icon, 44))
	var nv := UI.vbox(-2)
	nv.add_child(UI.label(td.name, 19, UI.TEXT, "display", 800))
	var st := UI.label("", 13, UI.DIM, "body", 700)
	st.name = "State"
	nv.add_child(st)
	h.add_child(nv)
	v.add_child(h)
	v.add_child(UI.heading("RULE", UI.RED, 12))
	var r := UI.label(td.rule, 14, UI.TEXT)
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(r)
	v.add_child(UI.heading("GOAL", UI.CYAN, 12))
	v.add_child(UI.label("Earn %s Coins in the Trial" % UI.num(td.goal), 14, UI.TEXT))
	v.add_child(UI.heading("REWARD", UI.GREEN, 12))
	var rw := UI.label(td.rdesc, 14, UI.GREEN.lerp(Color.WHITE, 0.3), "body", 650)
	rw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(rw)
	v.add_child(UI.spacer(false))
	var b := UI.button("Start Trial", UI.GOLD, 15)
	b.name = "Btn"
	b.custom_minimum_size = Vector2(0, 42)
	b.pressed.connect(func():
		main.confirm("Start %s?" % td.name, "Starting a Trial resets your current run like a Reforge, but gives no Embers.\n\nRule: %s\nGoal: %s Coins\nReward: %s" % [td.rule, UI.num(td.goal), td.rdesc],
			"Begin", UI.GOLD, func(): Game.start_trial(id)))
	v.add_child(b)
	return p


func refresh() -> void:
	var active: String = Game.run.trial
	leave_btn.visible = active != ""
	prog.visible = active != ""
	if active != "":
		var td: Dictionary = Defs.TRIALS[active]
		status.text = "In Trial: %s. %s Reach %s Coins to win (you have %s)." % [td.name, td.rule, UI.num(td.goal), UI.num(Game.run.coins)]
		prog.value = clampf(maxf(Game.run.coins, 0.0) / td.goal, 0.0, 1.0) * 100.0
	elif not Game.trials_unlocked():
		status.text = "Trials unlock from the Forge tree."
	else:
		status.text = "Each Trial is a run with a harsh rule. Beat the coin goal once to keep its reward forever. Completed: %d / %d." % [Game.trials_done.size(), Defs.TRIAL_ORDER.size()]
	for id in cards:
		var p: PanelContainer = cards[id]
		var done: bool = Game.trials_done.has(id)
		var is_active: bool = id == active
		var col := UI.GREEN if done else (UI.GOLD if is_active else UI.VIOLET)
		p.add_theme_stylebox_override("panel", UI.box(Color(col, 0.07 if (done or is_active) else 0.03), Color(col, 0.55 if is_active else (0.35 if done else 0.14)), 16, 2 if is_active else 1, 16.0))
		var st: Label = p.find_child("State", true, false)
		st.text = "COMPLETED" if done else ("IN PROGRESS" if is_active else "Not completed")
		st.add_theme_color_override("font_color", UI.GREEN if done else (UI.GOLD if is_active else UI.FAINT))
		var b: Button = p.find_child("Btn", true, false)
		b.disabled = active != "" or not Game.trials_unlocked()
		b.text = "Replay Trial" if done else "Start Trial"
		if is_active:
			b.text = "In progress"


func on_show() -> void:
	refresh()


func badge() -> bool:
	return false
