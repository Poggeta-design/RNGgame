extends SceneTree
## Headless balance simulator.
## Run: godot --headless -s tools/sim.gd -- [hours] [seed] [clicks_per_sec]
## Plays with a simple greedy strategy and prints when each milestone happens.

var g
var hours := 3.0
var cps := 2.0
var ms := {}
var t := 0.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		hours = float(args[0])
	var seed_ := int(args[1]) if args.size() > 1 else 1
	if args.size() > 2:
		cps = float(args[2])
	g = load("res://scripts/core/game.gd").new()
	g.headless = true
	root.add_child(g)
	g.rng.seed = seed_
	g.new_game()
	g.rolled.connect(_on_roll)
	var dt := 0.1
	var click_acc := 0.0
	var act_acc := 0.0
	var rep := 0.0
	var end := hours * 3600.0
	while t < end:
		t += dt
		g.tick(dt)
		click_acc += dt * cps
		while click_acc >= 1.0:
			click_acc -= 1.0
			g.try_manual_roll()
		act_acc += dt
		if act_acc >= 1.0:
			act_acc = 0.0
			act()
		rep += dt
		if OS.has_environment("SIMDBG") and fmod(t, 3.0) < dt:
			print("%.0f coins %s gems %s luck %s Scoin %.2f Sgem %.2f boons %s up %s cells %d charms %d rolls %d" % [t, N.fmt(g.cur.coins), N.fmt(g.cur.gems), N.fmt(g.luck_log()), g.S.coin, g.S.gem, str(g.run.boons), str(g.run.up), g.cells_open(), g.charms.size(), g.run.rolls])
		if rep >= 600.0:
			rep = 0.0
			report()
	report()
	print("--- milestones ---")
	var keys := ms.keys()
	keys.sort_custom(func(a, b): return ms[a] < ms[b])
	for k in keys:
		print("%8s  %s" % [N.fmt_time(ms[k]), k])
	quit()


var shown := 0
func _on_roll(r: Dictionary) -> void:
	if OS.has_environment("SIMROLL") and r.coins > 15.0 and shown < 6:
		shown += 1
		var txt := []
		for e in r.seq:
			txt.append("%s:%s" % [e.id, e.text])
		print("BIG ROLL t=%.0f tier %s nat %s mut %d coins %s base %.1f add %.1f mult %.1f combo %.1f count %d luck %.1f Scoin %.1f bonus %.1f piggy %s | %s" % [t, Defs.rarity_name(r.tier), Defs.rarity_name(r.natural), r.mut, N.fmt(r.coins), r.base, r.add, r.mult, r.combo, r.count, r.luck, g.S.coin, r.bonus, N.fmt(r.piggy), " ".join(txt)])
		print("   board ", g.board, " boons ", g.run.boons, " snow ", g.run.snow, " mom ", g.run.momentum)


func mark(k: String) -> void:
	if not ms.has(k):
		ms[k] = t


var rift_cd := 0.0


func act() -> void:
	# rifts: try the next tier every 10 minutes, back off after a fail
	rift_cd -= 5.0
	if g.rift_unlocked() and g.rift.is_empty() and rift_cd <= 0.0 and g.run.trial == "":
		var tt: int = int(g.rifts.best) + 1
		g.start_rift(tt)
		rift_cd = 600.0
	# transcend when it at least doubles Aether
	var tg: float = g.transcend_gain()
	if not N.is_zero(tg) and tg >= N.add(g.life.aether, 0.0) - 0.01:
		g.transcend()
		print("[%s] Transcend #%d +%s aether" % [N.fmt_time(t), g.life.transcends, N.fmt(tg)])
	for _i in 30:
		var best_a := ""
		var bca := 1.0e300
		for id in Defs.AETHER:
			if g.can_buy_aether(id) and g.aether_cost(id) < bca:
				bca = g.aether_cost(id)
				best_a = id
		if best_a == "":
			break
		g.buy_aether(best_a)
	# gear: equip upgrades, salvage junk, chaos-craft the weakest rare slot
	for it in g.gear.bag.duplicate():
		if g._is_upgrade(it):
			g.equip(int(it.uid))
	if g.gear.bag.size() > 30:
		g.salvage_all(2)
	if int(g.gear.dust) >= 60:
		for sl in Gear.SLOTS:
			var e: Dictionary = g.gear.eq[sl]
			if not e.is_empty() and e.rarity == Gear.RARE and Gear.score(e) < 6.0:
				if g.buy_rune("chaos"):
					var before: Dictionary = e.duplicate(true)
					g.use_rune("chaos", int(e.uid))
					if Gear.score(e) < Gear.score(before):
						e.mods = before.mods
				break
	# boons: take the rarest
	while not g.run.draft.is_empty():
		g.pick_boon(g._best_boon_index())
		mark("first boon")
	# upgrades: cheapest first
	for _i in 50:
		var best := ""
		var bc := 1.0e300
		for id in Defs.UPGRADE_ORDER:
			if g.can_buy_up(id) and g.up_cost(id) < bc:
				bc = g.up_cost(id)
				best = id
		if best == "":
			break
		g.buy_up(best, true)
		if best == "auto":
			mark("auto-roller")
	# cells vs capsules
	var full := true
	for c in Defs.CELL_ORDER.slice(0, g.cells_open()):
		if g.board[c] == "":
			full = false
	var cc: float = g.next_cell_cost()
	if full and cc > 0.0 and g.cur.gems >= cc:
		g.buy_cell()
		mark("cell %d" % g.cells_open())
	for t_ in ["mythic", "astral", "basic"]:
		while g.can_open(t_):
			var r: Dictionary = g.open_capsule(t_)
			mark("first capsule")
			if r.new:
				mark("charm x%d" % g.charms.size())
				if g.board.find(r.id) < 0:
					_replace_weakest(r.id)
	# prestige
	var gain: float = g.reforge_gain()
	if not N.is_zero(gain):
		var earned := N.add(g.asc.embers, 0.0)
		var good: bool = (N.is_zero(earned) and g.run.time > 60.0) or gain >= earned or (g.run.time > 900.0 and gain >= earned - 1.0)
		if good and g.run.rolls > 50:
			print("[%s] Reforge #%d  +%s embers  (run %s, best %s)" % [N.fmt_time(t), g.life.reforges + 1, N.fmt(gain), N.fmt_time(g.run.time), Defs.rarity_name(g.run.best_tier)])
			g.reforge()
			mark("reforge %d" % g.life.reforges)
			_spend_forge()
			if OS.has_environment("SIMFORGE"):
				print("   forge ", g.forge, " Scoin %.1f luck %.1f ember %.1f" % [g.S.coin, g.S.luck, g.S.ember])
	var ag: float = g.ascend_gain()
	if not N.is_zero(ag):
		var so := N.add(g.tr.starlight, 0.0)
		if N.is_zero(so) or ag >= so:
			print("[%s] ASCEND #%d +%s starlight" % [N.fmt_time(t), g.life.ascends + 1, N.fmt(ag)])
			g.ascend()
			mark("ascend %d" % g.life.ascends)
			_spend_stars()
			_spend_forge()
	if g.trials_unlocked() and g.run.trial == "":
		pass
	for i in Defs.RARITIES.size():
		if g.life.tiers[i] > 0:
			mark("tier %02d %s" % [i, Defs.rarity_name(i)])
	g.check_feats()


func _replace_weakest(id: String) -> void:
	var worst := -1
	var wr := 99
	for c in Defs.CELL_ORDER.slice(0, g.cells_open()):
		var cid: String = g.board[c]
		if cid == "":
			g.place(id, c)
			return
		var r: int = Defs.CHARMS[cid].r
		if r < wr:
			wr = r
			worst = c
	if worst >= 0 and wr < Defs.CHARMS[id].r:
		g.place(id, worst)


func _spend_forge() -> void:
	for _i in 200:
		var best := ""
		var bc := 1.0e300
		for id in Defs.FORGE:
			if g.can_buy_forge(id) and g.forge_cost(id) < bc:
				bc = g.forge_cost(id)
				best = id
		if best == "":
			return
		g.buy_forge(best)
		if best in ["autobuy", "autocaps"]:
			g.settings.autobuy = true


func _spend_stars() -> void:
	for _i in 200:
		var best := ""
		var bc := 1.0e300
		for id in Defs.STARS:
			if g.can_buy_star(id) and g.star_cost(id) < bc:
				bc = g.star_cost(id)
				best = id
		if best == "":
			return
		g.buy_star(best)


func report() -> void:
	var ll: float = g.luck_log()
	print("[%s] coins %s (run %s) gems %s embers %s (life %s) star %s | luck x%s rps %.1f | best %s | cells %d charms %d | boons %d | gear %s | upg %s" % [
		N.fmt_time(t), N.fmt(g.cur.coins), N.fmt(g.run.coins), N.fmt(g.cur.gems), N.fmt(g.cur.embers), N.fmt(g.life.embers),
		N.fmt(g.cur.starlight), N.fmt(ll), g.rps(), Defs.rarity_name(g.life.best_tier), g.cells_open(),
		g.charms.size(), g.run.boons.size(), _gear_str(), str(g.run.up)])


func _gear_str() -> String:
	var parts := []
	for sl in Gear.SLOTS:
		var e: Dictionary = g.gear.eq[sl]
		parts.append("-" if e.is_empty() else "%s%d" % ["NMRU"[e.rarity], e.ilvl])
	return "%s drops %d | rift %d chain %d bursts %d trans %d aether %s" % [" ".join(parts), g.gear.drops, g.rifts.best, g.life.best_chain, g.life.bursts, g.life.transcends, N.fmt(g.cur.aether)]
