extends SceneTree
## Screenshot harness used during development:
## xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver opengl3 -s tools/shot.gd -- <out_dir> <scenario>
## Scenarios: fresh, early, mid, late, modals

var out := "/tmp/shots"
var scenario := "early"
var G
var main


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		scenario = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(150.0).timeout.connect(func():
		print("watchdog quit")
		quit(1))
	run.call_deferred()


func snap(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [out, scenario, name])
	print("saved ", name)


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func setup_state() -> void:
	G.new_game()
	G.rng.seed = 7
	G.settings.auto_on = false
	match scenario:
		"early":
			G.cur.coins = 4.3
			G.cur.gems = 1.7
			G.run.up = {"press": 12, "dice": 8, "auto": 1, "fate": 3}
			G.charms["acorn"] = {"lv": 2, "xp": 1}
			G.charms["coin"] = {"lv": 1, "xp": 0}
			G.board[7] = "acorn"
			G.board[8] = "coin"
			G.life.best_tier = 5
			G.run.best_tier = 5
			for t in 6:
				G.index["%d:0" % t] = true
				G.life.tiers[t] = 100 - t * 15
			G.index["2:1"] = true
			G.life.rolls = 480
			G.run.meter = 70.0
		"mid", "modals", "gear", "rift":
			G.cur.coins = 21.4
			G.cur.gems = 6.2
			G.cur.embers = 2.3
			G.run.up = {"press": 60, "dice": 45, "auto": 12, "gears": 20, "hands": 6, "fate": 25, "lens": 18, "polish": 8, "glimmer": 10, "combo": 6}
			var ids := ["acorn", "coin", "fourleaf", "candle", "spark", "bell", "piggy", "firedice", "blackcat", "hourglass", "bloom", "amp"]
			var cells := [6, 7, 8, 11, 12, 13, 5, 9, 10]
			for i in ids.size():
				G.charms[ids[i]] = {"lv": 1 + i % 4, "xp": 1}
				if i < cells.size():
					G.board[cells[i]] = ids[i]
			G.cells_bought = 6
			G.forge = {"kindle": 1, "bellows": 4, "headstart": 1, "molten": 2, "heart": 1, "thread": 3}
			G.life.reforges = 3
			G.life.embers = 2.5
			G.asc.embers = 2.5
			G.life.best_tier = 12
			G.run.best_tier = 11
			for t in 13:
				G.index["%d:0" % t] = true
				G.life.tiers[t] = 9000 / (t + 1)
			G.index["3:1"] = true
			G.index["5:2"] = true
			G.run.boons = ["b_luck1", "b_coin1"] if Defs.BOONS.has("b_luck1") else Defs.BOONS.keys().slice(0, 3)
			G.life.rolls = 42000
			G.run.meter = 40.0
			for i in 8:
				G.feats[Defs.feats()[i].id] = true
		"late":
			G.cur.coins = 34.0
			G.cur.gems = 14.0
			G.cur.embers = 9.0
			G.cur.starlight = 1.2
			G.run.up = {"press": 200, "dice": 150, "auto": 40, "gears": 90, "hands": 12, "fate": 80, "lens": 70, "polish": 25, "glimmer": 50, "combo": 40, "flow": 15, "cascade": 30}
			var cells := Defs.CELL_ORDER.slice(0, 16)
			var i := 0
			for id in Defs.CHARM_ORDER:
				if i % 5 == 4:
					i += 1
					continue
				G.charms[id] = {"lv": 3 + i % 8, "xp": 0}
				if cells.size() > 0:
					G.board[cells.pop_front()] = id
				i += 1
			G.cells_bought = 13
			for id in Defs.FORGE:
				G.forge[id] = 1
			G.stars = {"polaris": 1, "trials": 1, "m_void": 1, "starlit": 3}
			G.trials_done = {"barren": true, "cursed": true}
			G.life.reforges = 30
			G.life.ascends = 2
			G.life.best_tier = 22
			G.run.best_tier = 21
			G.life.best_mut = 4
			for t in 23:
				G.index["%d:0" % t] = true
				G.life.tiers[t] = 900000 / (t + 1)
				if t % 3 == 0:
					G.index["%d:%d" % [t, 1 + t % 4]] = true
			G.life.rolls = 2400000
			for f in Defs.feats().slice(0, 30):
				G.feats[f.id] = true
	G.recompute()


func run() -> void:
	G = root.get_node("Game")
	setup_state()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(0.6)
	if scenario == "fresh":
		await wait(0.6)
		await snap("welcome")
		main.close_modal()
		for i in 12:
			main._manual_roll()
			await wait(0.25)
		await snap("forge")
		quit()
		return
	main.close_modal()
	main.close_modal()
	# roll a bit for a lively screen
	for i in 25:
		G.roll(i % 3 == 0)
		await wait(0.06)
	await wait(0.5)
	await snap("forge")
	if scenario == "gear":
		for i in 45:
			G.drop_item(8 + i % 22, [0, 1, 1, 2, 2, 3][i % 6])
		for r in Gear.RUNE_ORDER:
			G.drop_rune(r, 3 + r.length())
		G.gear.dust = 340
		for it in G.gear.bag.duplicate():
			if G._is_upgrade(it):
				G.equip(int(it.uid))
		main.unlocked["gear"] = true
		main.show_view("gear")
		await wait(0.3)
		var gv = main.views.gear
		for it in G.gear.bag:
			if it.rarity == Gear.RARE:
				gv._select(int(it.uid))
				break
		await wait(0.6)
		await snap("gear")
		for it in G.gear.bag:
			if it.rarity == Gear.UNIQUE:
				gv._select(int(it.uid))
				break
		await wait(0.4)
		await snap("gear_unique")
		quit()
		return
	if scenario == "rift":
		G.rifts.best = 14
		G.rifts.clears = 22
		for k in 6:
			G.rifts.log.append({"tier": 14 - k, "time": 40.0 + k * 7, "at": 0})
		G.run.chain = 37
		G.run.next_burst = 50
		G.start_rift(15)
		G.rift.dmg = G.rift.hp - 0.4
		main.unlocked["rifts"] = true
		main.show_view("rifts")
		await wait(0.8)
		await snap("rifts")
		G.leave_rift()
		G.tr.starlight = 6.0
		G.cur.aether = 1.3
		G.aether = {"spark": 2, "endless": 1}
		G.recompute()
		main.unlocked["transcend"] = true
		main.show_view("transcend")
		await wait(0.8)
		await snap("transcend")
		quit()
		return
	if scenario == "modals":
		# reveal mid-animation
		var r: Dictionary = G.roll(true)
		r.tier = 14
		r.new_tier = true
		main.reveal.play(r, 1.0e-6)
		await wait(1.8)
		await snap("reveal_a")
		await wait(1.2)
		await snap("reveal_b")
		await wait(3.0)
		main.close_modal()
		main.reveal.active = false
		# capsule
		G.cur.gems = 8.0
		main.show_view("charms")
		await wait(0.4)
		main.views.charms._open("basic")
		await wait(0.5)
		await snap("capsule_a")
		await wait(2.5)
		await snap("capsule_b")
		main.close_modal()
		# draft
		G.run.pending = 1
		G._offer_draft()
		main.open_draft()
		await wait(0.6)
		await snap("draft")
		main.close_modal()
		main.confirm("Reforge?", "Test body text for the confirm dialog.", "Reforge", Color("ff8a4c"), func(): pass)
		await wait(0.5)
		await snap("confirm")
		quit()
		return
	for v in ["charms", "reforge", "ascend", "trials", "index", "feats", "stats", "settings"]:
		main.show_view(v)
		await wait(0.5)
		await snap(v)
	quit()
