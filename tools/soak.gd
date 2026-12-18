extends SceneTree
## Soak test: drives the real UI through every system quickly, to surface runtime errors.
## xvfb-run -a godot --rendering-driver opengl3 -s tools/soak.gd

var G
var main


func _initialize() -> void:
	create_timer(240.0).timeout.connect(func():
		print("watchdog quit")
		quit(1))
	run.call_deferred()


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func run() -> void:
	G = root.get_node("Game")
	G.new_game()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await wait(0.5)
	main.close_modal()
	print("phase: manual rolls")
	for i in 30:
		main._manual_roll()
		await wait(0.05)
	print("phase: rich run")
	G.cur.coins = 12.0
	G.cur.gems = 9.0
	G.settings.auto_on = true
	Engine.time_scale = 8.0
	for v in main.VIEWS:
		main.unlocked[v.id] = true
	for k in 20:
		G.autobuy()
		await wait(0.5)
		if k % 4 == 0:
			main.show_view(main.VIEWS[k % main.VIEWS.size()].id)
	print("phase: capsules")
	main.show_view("charms")
	for i in 6:
		main.views.charms._open("basic")
		await wait(0.3)
		main.close_modal()
	print("phase: gear")
	for i in 40:
		G.drop_item(5 + i % 25, i % 4)
	for r in Gear.RUNE_ORDER:
		G.drop_rune(r, 5)
	G.gear.dust = 5000
	main.show_view("gear")
	await wait(0.4)
	for it in G.gear.bag.duplicate():
		if G._is_upgrade(it):
			G.equip(int(it.uid))
	var gv = main.views.gear
	for it in G.gear.bag.duplicate().slice(0, 8):
		gv._select(int(it.uid))
		for r in Gear.RUNE_ORDER:
			gv._use(r)
		await wait(0.05)
	gv._sort()
	G.buy_rune("chaos", 3)
	G.salvage_all(1)
	for sl in Gear.SLOTS:
		G.unequip(sl)
	for it in G.gear.bag.duplicate():
		if G._is_upgrade(it):
			G.equip(int(it.uid))
	await wait(0.5)
	print("gear drops ", G.gear.drops, " bag ", G.gear.bag.size(), " luck ", G.S.luck)
	print("phase: boons")
	G.run.pending = 2
	G._offer_draft()
	main.open_draft()
	await wait(0.3)
	if not G.run.draft.is_empty():
		G.pick_boon(0)
	main.close_modal()
	print("phase: star + omen")
	G.star.timer = 0.0
	await wait(1.0)
	if G.star.active:
		G.catch_star()
	G.start_omen(Defs.OMENS.keys()[0])
	await wait(1.0)
	print("phase: reforge")
	main.show_view("reforge")
	G.asc.coins = 20.0
	G.run.coins = 20.0
	G.cur.coins = 20.0
	print("ember gain ", G.reforge_gain())
	G.reforge()
	await wait(2.0)
	for id in Defs.FORGE:
		G.buy_forge(id)
	main.views.reforge.refresh()
	await wait(0.5)
	print("phase: trials")
	G.stars["trials"] = 1
	G.recompute()
	main.show_view("trials")
	for t in Defs.TRIAL_ORDER:
		G.start_trial(t)
		print("trial ", t, " active=", G.run.trial)
		await wait(0.4)
		G.leave_trial()
		await wait(0.2)
	print("phase: ascend")
	G.asc.embers = 8.0
	G.life.embers = 8.0
	print("star gain ", G.ascend_gain())
	G.ascend()
	await wait(2.5)
	main.show_view("ascend")
	for id in Defs.STARS:
		G.buy_star(id)
	await wait(0.5)
	print("phase: rifts")
	G.life.best_tier = 15
	main.unlocked["rifts"] = true
	main.show_view("rifts")
	print("rift start ", G.start_rift(1))
	await wait(0.5)
	G.rift.dmg = G.rift.hp + 1.0
	await wait(0.5)
	print("rift best ", G.rifts.best)
	G.start_rift(2)
	await wait(0.3)
	G.leave_rift()
	G.rifts.best = 30
	G.start_rift(31)
	G.rift.dmg = 200.0
	await wait(0.5)
	print("rift best ", G.rifts.best, " uniques ", G.rifts.found.keys())
	print("phase: chain")
	G.run.chain = 24
	G.run.next_burst = 25
	for i in 12:
		G.roll(true)
		await wait(0.05)
	print("chain ", G.run.chain, " bursts ", G.life.bursts)
	print("phase: transcend")
	G.tr.starlight = 5.0
	G.life.starlight = 5.0
	main.unlocked["transcend"] = true
	main.show_view("transcend")
	print("aether gain ", G.transcend_gain(), " ok ", G.transcend())
	await wait(2.0)
	for id in Defs.AETHER:
		G.buy_aether(id)
	print("aether owned ", G.aether)
	print("phase: views")
	for v in main.VIEWS:
		main.show_view(v.id)
		await wait(0.3)
	print("phase: save/load")
	var s: String = G.export_string()
	G.save_game()
	G.load_game()
	print("import ok ", G.import_string(s))
	await wait(1.0)
	print("phase: reset")
	G.hard_reset()
	await wait(1.0)
	Engine.time_scale = 1.0
	print("SOAK DONE")
	quit()
