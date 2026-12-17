extends SceneTree
## Screenshot harness used during development:
## xvfb-run godot -s tools/shot.gd -- <out_dir> [scenario]

var out := "/tmp/shots"
var scenario := "early"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		scenario = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(120.0).timeout.connect(func():
		print("watchdog quit")
		quit(1))
	run.call_deferred()


func snap(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("saved ", name)


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func run() -> void:
	var G = root.get_node("Game")
	G.new_game()
	G.rng.seed = 7
	if scenario == "late":
		G.cur.coins = 30.0
		G.cur.shards = 8.0
		G.cur.fortune = 6.0
		G.cur.fate = 4.0
		G.cur.destiny = 2.0
		G.life.prestiges = [12, 3, 1]
		for id in Data.nodes():
			var nd = Data.nodes()[id]
			if nd.kind != "keystone":
				G.levels[id] = mini(nd.max, 3 if nd.tree == "main" else 1)
		G.life.best_tier = 9
		G.life.best_combo = 9
		G.recompute()
	else:
		G.cur.coins = 3.2
		G.levels = {"origin": 2, "m1": 1, "m3": 1, "w1": 3, "a1": 1, "o1": 2, "c1": 1, "m4": 1}
		G.recompute()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(0.5)
	main.close_modal()
	for i in 40:
		G.roll(true)
		await process_frame
	await wait(0.2)
	await snap("roll_" + scenario)
	# force a big combo to capture the callout
	G.super_rolls = 1
	G.roll(true)
	await wait(0.25)
	await snap("combo_" + scenario)
	main.show_view("tree")
	await wait(0.6)
	var tv = main.views["tree"]
	tv.hovered = "m3"
	tv._update_tooltip()
	tv.tooltip.position = Vector2(700, 300)
	tv.tooltip.visible = true
	await wait(0.2)
	await snap("tree_" + scenario)
	tv.tooltip.visible = false
	main.show_view("prestige")
	await wait(0.3)
	await snap("prestige_" + scenario)
	if scenario == "late":
		main.show_view("cards")
		G.deal_hand()
		await wait(0.8)
		await snap("cards_" + scenario)
		main.show_view("slots")
		await wait(0.2)
		G.spin_slots()
		await wait(2.6)
		await snap("slots_" + scenario)
		main.show_view("wheel")
		await wait(0.2)
		G.spin_wheel()
		await wait(3.6)
		await snap("wheel_" + scenario)
		main.show_view("stats")
		await wait(0.3)
		await snap("stats_" + scenario)
		main.show_view("tree")
		main.views["tree"].tree_id = "fortune"
		main.views["tree"]._center()
		await wait(0.4)
		await snap("tree_fortune_" + scenario)
	if scenario == "late":
		main.show_view("roll")
		await wait(0.3)
		var big: Dictionary = G.roll(false)
		await wait(0.3)
		big.tier = 8
		big.manual = true
		main.holding = false
		main.last_hold = -10.0
		main._on_rolled(big)
		await wait(0.55)
		await snap("charge_" + scenario)
		await wait(0.6)
		await snap("nova_" + scenario)
		await wait(1.5)
		G.constellation.emit(["meteor"], ["meteor"])
		await wait(0.3)
		await snap("constellation_" + scenario)
		G.space.event = {"id": "comet", "left": 30.0}
		G.event_changed.emit()
		await wait(0.6)
		await snap("event_" + scenario)
		G.space.choices = ["dying", "pulsar", "twin"]
		main._show_systems()
		await wait(0.3)
		await snap("systems_" + scenario)
		main.close_modal()
		G.space.choices = []
		G.life.constellations = {"meteor": 3, "binary": 12}
		G.life.systems = {"home": 1, "dying": 2}
		G.life.events = {"comet": 1}
		main.show_view("codex")
		await wait(0.4)
		await snap("codex_" + scenario)
		for i in 14:
			G.add_item(G.make_item(9, i % 6))
		G.equip(G.gear.inv[0].id)
		G.equip(G.gear.inv[2].id)
		G.equip(G.gear.inv[5].id)
		main.show_view("gear")
		var gv = main.views["gear"]
		gv.selected = int(G.gear.inv[1].id)
		gv.dirty = true
		await wait(0.5)
		await snap("gear_" + scenario)
	main.show_view("settings")
	await wait(0.2)
	await snap("settings_" + scenario)
	# exercise the rest of the flows for runtime errors
	main.show_view("roll")
	await wait(3.0)
	await snap("roll_live_" + scenario)
	if G.can_prestige(0):
		G.prestige(0)
		await wait(1.0)
		await snap("after_prestige_" + scenario)
	main.views["tree"]._try_buy("w8", false)
	await wait(0.3)
	await snap("modal_" + scenario)
	main.close_modal()
	G.save_game()
	G.new_game()
	G.load_game()
	print("reload ok, coins ", N.fmt(G.cur.coins))
	quit()
