extends SceneTree
## Headless balance simulator.
## Run: godot --headless -s tools/sim.gd -- [hours] [seed]
## Plays the game with a simple greedy strategy and prints progress milestones.

var g


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var hours := float(args[0]) if args.size() > 0 else 6.0
	var seed_ := int(args[1]) if args.size() > 1 else 1
	g = load("res://scripts/core/game.gd").new()
	g.headless = true
	root.add_child(g)
	g.rng.seed = seed_
	g.new_game()
	g.settings.autoprestige = false
	var dt := 0.1
	var t := 0.0
	var manual_acc := 0.0
	var buy_acc := 0.0
	var report_acc := 0.0
	var next_report := 60.0
	var milestones := {}
	var end := hours * 3600.0
	while t < end:
		t += dt
		g.tick(dt)
		# a player clicking ~4 times a second while active
		manual_acc += dt * 4.0
		while manual_acc >= 1.0:
			manual_acc -= 1.0
			g.roll(true)
		if g.cards.state == "dealt" and g.cards.timer < 10.0:
			g.auto_hold()
			g.draw_hand()
		buy_acc += dt
		if buy_acc >= 1.0:
			buy_acc = 0.0
			greedy_buy()
			try_prestige(milestones, t)
		for i in Data.TIERS.size():
			var key := "tier_%d" % i
			if g.life.best_tier >= i and not milestones.has(key):
				milestones[key] = t
				print("[%s] first %s" % [N.fmt_time(t), Data.TIERS[i].name])
		report_acc += dt
		if t >= next_report:
			next_report *= 1.6
			print("[%s] coins %s | run %s | luck %.2f | rps %.1f | nodes %d | fortune %s fate %s destiny %s | prest %s" % [
				N.fmt_time(t), N.fmt(g.cur.coins), N.fmt(g.run.coins), g.luck_now(), g.auto_rps(),
				g.levels.size(), N.fmt(g.cur.fortune), N.fmt(g.cur.fate), N.fmt(g.cur.destiny), str(g.life.prestiges)])
	print("done. best tier %s, best combo %d, rolls %d" % [Data.TIERS[g.life.best_tier].name, g.life.best_combo, g.life.rolls])
	quit()


func greedy_buy() -> void:
	for _i in 30:
		var best := ""
		var best_rel := 1.0e300
		for id in Data.nodes():
			var nd: Dictionary = Data.nodes()[id]
			if not g.tree_unlocked(nd.tree) or nd.kind == "keystone":
				continue
			if g.can_buy(id):
				var rel: float = g.node_cost(id) - g.cur[nd.cur]
				# unlock nodes first
				if nd.kind == "notable":
					rel -= 5.0
				if rel < best_rel:
					best_rel = rel
					best = id
		if best == "":
			return
		g.buy(best)


func try_prestige(milestones: Dictionary, t: float) -> void:
	for layer in [2, 1, 0]:
		if not g.layer_unlocked(layer) or not g.can_prestige(layer):
			continue
		var gain: float = g.prestige_gain(layer)
		var have: float = g.cur[g.LAYERS[layer].gain]
		var ok := false
		if layer > 0 and gain < 1.0:
			ok = false  # wait for at least 10 of the higher currency
		elif N.is_zero(have):
			ok = true
		elif gain >= have + N.log10(2.0):
			ok = true
		elif layer == 0 and g.run.time > 600.0 and gain >= have - 0.5:
			ok = true  # a patient player cashes out after a while even for smaller gains
		if ok:
			var key := "layer_%d_%d" % [layer, g.life.prestiges[layer]]
			if not milestones.has(key):
				milestones[key] = t
			print("[%s] PRESTIGE %s +%s (run %s)" % [N.fmt_time(t), g.LAYERS[layer].name, N.fmt(gain), N.fmt_time(g.run.time)])
			print("      coinstat %.1f buffcoin %.1f combo %.1f power %.2f chance %.2f luck %.2f mods %d hand %s best %.1f" % [g.stat("coin"), g.buff_sum("coin"), g.stat("combo"), g.stat("power"), g.stat("chance"), g.luck_now(), g.owned_mods().size(), str(g.cards.last.get("rank", -1)), g.life.best_roll])
			var parts := []
			for id in g.levels:
				if Data.nodes()[id].tree != "main":
					parts.append("%s:%d" % [id, g.levels[id]])
			print("      ", ", ".join(parts))
			g.prestige(layer)
			return
