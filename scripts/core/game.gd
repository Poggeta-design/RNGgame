extends Node
## Game state and rules. No UI code lives here, so the same logic runs in
## the game and in the headless balance simulator (tools/sim.gd).

signal rolled(result: Dictionary)
signal changed
signal notify(text: String, color: Color)
signal prestiged(layer: int)
signal hand_dealt
signal hand_resolved(result: Dictionary)
signal slot_spun(result: Dictionary)
signal wheel_spun(result: Dictionary)
signal bought(node_id: String)
signal event_changed
signal item_dropped(item: Dictionary)
signal system_choice
signal constellation(ids: Array, first: Array)

const SAVE_PATH := "user://save.json"
## Bumped to 2 with the rebalance: older saves are discarded so everyone starts fresh.
const SAVE_VERSION := 2
const UI_GOLD := Color("ffc65c")
const UI_GREEN := Color("7ef0b0")
const UI_PURPLE := Color("a98bff")
const UI_CYAN := Color("6fe3ff")
const MAX_VISIBLE_RPS := 20.0

## Prestige layers: requirement (log10 of the source amount) and divisor.
const LAYERS := [
	{"name": "Cash Out", "gain": "fortune", "src": "run_coins", "req": 10.0, "div": 5.0, "color": Color("a98bff")},
	{"name": "Ascend", "gain": "fate", "src": "asc_fortune", "req": 1.5, "div": 2.0, "color": Color("6fe3ff")},
	{"name": "Transcend", "gain": "destiny", "src": "trn_fate", "req": 1.0, "div": 2.0, "color": Color("ffc65c")},
]

var rng := RandomNumberGenerator.new()
var headless := false  # set by the simulator to skip saving

# currencies, all log10
var cur := {}
var levels := {}  # node id -> level
var stats := {}  # derived from levels, recomputed on change
var time := 0.0
var buffs: Array = []  # {id, name, type, val, until, color}
var streak := 0
var charge := 0
var super_rolls := 0
var auto_acc := 0.0
var autobuy_acc := 0.0
var income_acc := 0.0
var income_window := N.ZERO
var income_rate := N.ZERO  # log10 coins per second, smoothed
var run := {}
var asc := {}
var trn := {}
var life := {}
const CONSTELLATION_CD := 60.0
var const_last := {}
var gear := {}  # equipped items, inventory, drop timer
var space := {}  # current star system, pending system choice, live event
var settings := {}
var cards := {}
var slots := {}
var wheel := {}
var save_acc := 0.0
var offline_report := {}


func _ready() -> void:
	rng.randomize()
	new_game()
	if not headless:
		load_game()


func new_game() -> void:
	income_rate = N.ZERO
	income_window = N.ZERO
	income_acc = 0.0
	offline_report = {}
	cur = {"coins": N.ZERO, "shards": N.ZERO, "fortune": N.ZERO, "fate": N.ZERO, "destiny": N.ZERO}
	levels = {}
	time = 0.0
	buffs = []
	streak = 0
	charge = 0
	super_rolls = 0
	run = {"coins": N.ZERO, "rolls": 0, "time": 0.0, "best_tier": 0, "best_combo": 0, "best_roll": N.ZERO}
	asc = {"fortune": N.ZERO}
	trn = {"fate": N.ZERO}
	space = {"system": "home", "choices": [], "event": {}, "event_timer": 240.0}
	gear = {"equipped": {}, "inv": [], "next_id": 1, "autosalvage": -1, "drop_cd": 0.0, "found": 0}
	life = {
		"rolls": 0, "coins": N.ZERO, "best_tier": 0, "best_combo": 0, "best_roll": N.ZERO,
		"tiers": [], "mods": {}, "prestiges": [0, 0, 0], "time": 0.0, "infinite": false,
		"hands": 0, "best_hand": -1, "spins": 0, "jackpots": 0, "wheel_spins": 0,
		"constellations": {}, "systems": {"home": 1}, "events": {},
	}
	for i in Data.TIERS.size():
		life.tiers.append(0)
	settings = {"sfx": 0.7, "shake": true, "popups": true, "autobuy": true, "autoprestige": false,
		"autoprestige_mult": 2.0, "auto_on": true}
	cards = {"progress": 0, "state": "idle", "hand": [], "held": [false, false, false, false, false],
		"deck": [], "timer": 0.0, "last": {}}
	slots = {"timer": 20.0, "reels": [0, 1, 2], "last": {}}
	wheel = {"timer": 45.0, "segments": ["coins", "luck", "chance", "combo", "shards", "respin"],
		"stacks": {}, "last": -1}
	recompute()


# ================================================================== stats

func recompute() -> void:
	var s := Data.BASE_STATS.duplicate()
	var all := Data.nodes()
	for id in levels:
		var lv: int = levels[id]
		if lv <= 0 or not all.has(id):
			continue
		var node: Dictionary = all[id]
		for k in node.fx:
			var v: float = node.fx[k]
			if k in Data.MUL_STATS or k.begins_with("chance:"):
				s[k] = s.get(k, 0.0) + lv * N.log10(v)
			else:
				s[k] = s.get(k, 0.0) + v * lv
	# passive bonuses from prestige currencies (unspent)
	s.coin += 0.5 * N.log1p_k(cur.fortune, 0.05)
	s.coin += 0.5 * N.log1p_k(cur.fate, 1.0)
	s.coin += 0.5 * N.log1p_k(cur.destiny, 10.0)
	s.fortune += 0.3 * N.log1p_k(cur.fate, 0.2)
	s.fate += 0.3 * N.log1p_k(cur.destiny, 0.2)
	s.luck += N.log10(1.0 + 0.1 * N.log1p_k(cur.destiny, 1.0))
	# wheel stacks (reset every run)
	var wp := N.val(s.wheel_power)
	var st: Dictionary = wheel.stacks
	s.coin += st.get("coins", 0) * N.log10(1.0 + wp)
	s.luck += st.get("luck", 0) * N.log10(1.0 + 0.05 * wp)
	s.chance += st.get("chance", 0) * N.log10(1.0 + 0.05 * wp)
	s.combo += st.get("combo", 0) * N.log10(1.0 + 0.5 * wp)
	s.shard += st.get("shards", 0) * N.log10(1.0 + wp)
	s.fortune += st.get("fortune", 0) * N.log10(1.0 + 0.25 * wp)
	# star system rules
	var sys: Dictionary = Data.SYSTEMS.get(space.get("system", "home"), Data.SYSTEMS.home).fx
	for k in ["coin", "luck", "shard", "chance", "combo", "fortune", "fate"]:
		if sys.has(k):
			s[k] += N.log10(sys[k])
	s.streak_cap += sys.get("streak_cap", 0.0)
	s.speed *= sys.get("speed_mult", 1.0)
	s["cd_mult"] = sys.get("cd_mult", 1.0)
	s["tier_bonus_chance"] = sys.get("tier_bonus_chance", 0.0)
	# equipped gear
	for sl in gear.get("equipped", {}):
		var it: Dictionary = gear.equipped[sl]
		for k in it.stats:
			var v: float = it.stats[k]
			if k == "speed_mult":
				s.speed *= v
			elif Data.GEAR_STATS[k].kind == "mul":
				s[k] = s.get(k, 0.0) + N.log10(v)
			else:
				s[k] = s.get(k, 0.0) + v
	stats = s


func stat(key: String) -> float:
	return stats.get(key, 0.0)


func has_mod(id: String) -> bool:
	return stat("unlock:" + id) > 0.0


func owned_mods() -> Array:
	var out := []
	for id in Data.MOD_ORDER:
		if has_mod(id):
			out.append(id)
	return out


func buff_sum(type: String) -> float:
	# coin/chance/combo buffs multiply (log sum); luck adds
	var total := 0.0
	for b in buffs:
		if b.type == type:
			total += N.log10(b.val)
	return total


## Current luck as a plain multiplier.
func luck_now() -> float:
	return N.val(stat("luck") + buff_sum("luck"))


func mod_chance(id: String) -> float:
	var m: Dictionary = Data.MODS[id]
	var c: float = m.chance * N.val(stat("chance") + stat("chance:" + id) + buff_sum("chance"))
	return minf(c, Data.MAX_CHANCE)


func mod_mult(val: float) -> float:
	return 1.0 + (val - 1.0) * stat("power")


func auto_rps() -> float:
	if stat("auto") <= 0.0:
		return 0.0
	return stat("speed")


func charge_need() -> int:
	return Data.BATTERY_NEED


## Probability of each tier at the given luck.
func tier_odds(luck: float) -> Array:
	var ll := N.log10(maxf(luck, 0.001))
	var logs := []
	var top := -1.0e300
	for i in Data.TIERS.size():
		var w := ll * i - (Data.TIER_A * i + Data.TIER_B * i * i)
		logs.append(w)
		top = maxf(top, w)
	var weights := []
	var total := 0.0
	for w in logs:
		var x := pow(10.0, maxf(w - top, -300.0))
		weights.append(x)
		total += x
	for i in weights.size():
		weights[i] /= total
	return weights


func sample_tier(luck: float) -> int:
	var odds := tier_odds(luck)
	var x := rng.randf()
	for i in odds.size():
		x -= odds[i]
		if x <= 0.0:
			return i
	return odds.size() - 1


func tier_value(t: int) -> float:
	return t * Data.TIER_VALUE_STEP


# ================================================================== rolling

## Manual rolls (click / Space) have a cooldown so mashing can't outpace the economy.
const BASE_ROLL_CD := 0.8
var manual_cd := 0.0


func roll_cooldown() -> float:
	var m := stat("cd_mult")
	if m <= 0.0:
		m = 1.0
	return BASE_ROLL_CD * m / (1.0 + stat("quick"))


func cooldown_frac() -> float:
	return clampf(manual_cd / roll_cooldown(), 0.0, 1.0)


func try_manual_roll() -> bool:
	if manual_cd > 0.0:
		return false
	manual_cd = roll_cooldown()
	roll(true)
	return true


func roll(manual: bool = false, bonus_log: float = 0.0) -> Dictionary:
	var luck := luck_now()
	var tier := sample_tier(luck)
	var base_tier := tier
	var owned := owned_mods()
	var fired: Array = []
	var superroll := super_rolls > 0
	if superroll:
		super_rolls -= 1
	for id in owned:
		var m: Dictionary = Data.MODS[id]
		if m.kind == "charge":
			continue
		if superroll or rng.randf() < mod_chance(id):
			fired.append(id)
	if "battery" in owned:
		charge += 1
		if charge >= charge_need():
			charge = 0
			fired.append("battery")
	if "surge" in fired:
		for id in owned:
			if id in fired or Data.MODS[id].kind == "charge":
				continue
			if rng.randf() < mod_chance(id):
				fired.append(id)
	var chains := fired.count("chain")
	for _i in chains:
		var pool := []
		for id in owned:
			if not (id in fired) and Data.MODS[id].kind != "charge" and id != "chain":
				pool.append(id)
		if pool.is_empty():
			break
		fired.append(pool[rng.randi() % pool.size()])
	# constellations: named sets of modifiers that all fired together
	var lit := []
	var first_lit := []
	for cid in Data.CONSTELLATION_ORDER:
		var cdef: Dictionary = Data.CONSTELLATIONS[cid]
		var all_in := true
		for mid in cdef.mods:
			if not (mid in fired):
				all_in = false
				break
		# each constellation can only light up once a minute, so it stays a moment, not a constant buff
		if all_in and time - float(const_last.get(cid, -1000.0)) >= CONSTELLATION_CD:
			const_last[cid] = time
			lit.append(cid)
			if int(life.constellations.get(cid, 0)) == 0:
				first_lit.append(cid)
			life.constellations[cid] = int(life.constellations.get(cid, 0)) + 1
	# rarity changes
	for id in fired:
		var m: Dictionary = Data.MODS[id]
		if m.kind == "reroll":
			tier = maxi(tier, sample_tier(luck))
		elif m.kind == "luckroll":
			tier = maxi(tier, sample_tier(luck * m.val))
	# bumps can push up to Primordial; Infinite only comes from a natural roll
	var natural := tier
	for id in fired:
		var m: Dictionary = Data.MODS[id]
		if m.kind == "bump":
			tier += int(m.val)
		elif m.kind == "phoenix" and tier <= 1:
			tier = 3
	for cid in lit:
		tier += int(Data.CONSTELLATIONS[cid].fx.get("tier", 0))
	if stat("tier_bonus_chance") > 0.0 and rng.randf() < stat("tier_bonus_chance"):
		tier += 1
	if tier > natural:
		tier = mini(tier, Data.TIERS.size() - 2)
	tier = maxi(tier, natural)
	# payout multipliers
	var mult := 0.0
	var shard_mult := 0.0
	var count := fired.size()
	var streak_add := 0
	for id in fired:
		var m: Dictionary = Data.MODS[id]
		match m.kind:
			"mult", "echo", "charge":
				mult += N.log10(mod_mult(m.val))
			"shard":
				shard_mult += N.log10(mod_mult(m.val))
			"streak":
				streak_add += int(m.val)
			"wild":
				count += int(m.val)
			"singularity":
				mult += N.log10(mod_mult(m.val))
				count += 5
	for cid in lit:
		var cfx: Dictionary = Data.CONSTELLATIONS[cid].fx
		var ccol: Color = Data.CONSTELLATIONS[cid].color
		if cfx.has("coin"):
			mult += N.log10(cfx.coin)
		if cfx.has("shard"):
			shard_mult += N.log10(cfx.shard)
		count += int(cfx.get("combo", 0))
		streak_add += int(cfx.get("streak", 0))
		super_rolls += int(cfx.get("super", 0))
		for bk in ["buff_coin", "buff_luck", "buff_chance"]:
			if cfx.has(bk):
				add_buff("c_" + cid, Data.CONSTELLATIONS[cid].name, bk.substr(5), cfx[bk][0], cfx[bk][1], ccol)
	var combo := 0.0
	if count >= 2:
		combo = N.log10(1.0 + 0.25 * pow(count - 1, 2.0)) + stat("combo") + buff_sum("combo")
		combo = maxf(combo, 0.0)
	# synergies
	var tag_count := {}
	for id in fired:
		var tag: String = Data.MODS[id].tag
		tag_count[tag] = tag_count.get(tag, 0) + 1
	var synergies := []
	var syn := 0.0
	for tag in tag_count:
		var n: int = tag_count[tag]
		if n >= 2:
			var sm := 1.5 if n == 2 else 3.0 * (n - 2)
			syn += N.log10(sm)
			synergies.append({"name": Data.SYNERGY_NAMES[tag], "tag": tag, "mult": sm})
	if tag_count.size() >= 4:
		syn += N.log10(5.0)
		synergies.append({"name": "PRISM", "tag": "", "mult": 5.0})
	# streak
	if fired.size() > 0:
		streak += 1 + streak_add
	else:
		streak = 0
	var streak_mult := 1.0 + 0.05 * minf(streak, stat("streak_cap"))
	# value
	var base := tier_value(tier)
	if stat("highroller") > 0.0:
		if tier < 2:
			base = N.ZERO
		else:
			base += N.log10(8.0)
	var coins := N.ZERO
	if not N.is_zero(base):
		var boost: float = stat("coin") + mult + combo + syn + N.log10(streak_mult) + buff_sum("coin") + bonus_log
		coins = base + coin_softcap(boost)
	var shards := N.ZERO
	if tier >= 2:
		shards = 1.5 * N.log10(tier - 1.0) + stat("shard") + shard_mult + buff_sum("shard")
	gain("coins", coins)
	gain("shards", shards)
	# bookkeeping
	run.rolls += 1
	life.rolls += 1
	life.tiers[tier] += 1
	if tier > life.best_tier:
		life.best_tier = tier
	if fired.size() > 0 and count > life.best_combo:
		life.best_combo = count
	if coins > life.best_roll:
		life.best_roll = coins
	run.best_tier = maxi(int(run.best_tier), tier)
	if fired.size() > 0:
		run.best_combo = maxi(int(run.best_combo), count)
	if coins > run.best_roll:
		run.best_roll = coins
	for id in fired:
		life.mods[id] = life.mods.get(id, 0) + 1
	_try_drop(tier, manual)
	var first_infinite := false
	if tier == Data.TIERS.size() - 1 and not life.infinite:
		life.infinite = true
		first_infinite = true
	if stat("cards") > 0.0 and cards.state == "idle":
		cards.progress += 1
		if cards.progress >= hand_need():
			deal_hand()
	var result := {
		"tier": tier, "base_tier": base_tier, "fired": fired, "count": count,
		"combo": Data.combo_name(count) if count >= 2 else "", "combo_mult": combo,
		"synergies": synergies, "coins": coins, "shards": shards, "streak": streak,
		"manual": manual, "super": superroll, "first_infinite": first_infinite,
		"constellations": lit, "first_constellations": first_lit,
	}
	if not lit.is_empty():
		constellation.emit(lit, first_lit)
	rolled.emit(result)
	return result


## Coin multipliers past x1e12 are weakened, and again past x1e30, so the
## upgrade trees grow steadily instead of snowballing.
static func coin_softcap(m: float) -> float:
	if m > 12.0:
		m = 12.0 + (m - 12.0) * 0.6
	if m > 30.0:
		m = 30.0 + (m - 30.0) * 0.4
	return m


func gain(c: String, amount: float) -> void:
	if N.is_zero(amount):
		return
	cur[c] = N.add(cur[c], amount)
	if c == "coins":
		run.coins = N.add(run.coins, amount)
		life.coins = N.add(life.coins, amount)
		income_window = N.add(income_window, amount)
	elif c == "fortune":
		asc.fortune = N.add(asc.fortune, amount)
	elif c == "fate":
		trn.fate = N.add(trn.fate, amount)


# ================================================================== loop

func _process(delta: float) -> void:
	if headless:
		return
	tick(delta)
	save_acc += delta
	if save_acc >= 30.0:
		save_acc = 0.0
		save_game()


func tick(delta: float) -> void:
	time += delta
	manual_cd = maxf(0.0, manual_cd - delta)
	_tick_events(delta)
	run.time += delta
	life.time += delta
	# buffs
	var i := buffs.size() - 1
	while i >= 0:
		if buffs[i].until <= time:
			buffs.remove_at(i)
		i -= 1
	# auto roll
	var rps := auto_rps()
	if rps > 0.0 and settings.auto_on:
		var eff := minf(rps, MAX_VISIBLE_RPS)
		var bonus := N.log10(rps / eff)
		auto_acc += delta * eff
		var n := 0
		while auto_acc >= 1.0 and n < 40:
			auto_acc -= 1.0
			roll(false, bonus)
			n += 1
		auto_acc = minf(auto_acc, 2.0)
	# cards
	if cards.state == "dealt":
		cards.timer -= delta
		if cards.timer <= 0.0:
			if stat("cards_auto") > 0.0:
				auto_hold()
				draw_hand()
			else:
				resolve_hand()
	# slots
	if stat("slots") > 0.0:
		slots.timer -= delta
		if slots.timer <= 0.0:
			spin_slots()
	# wheel
	if stat("wheel") > 0.0:
		wheel.timer -= delta
		if wheel.timer <= 0.0:
			spin_wheel()
	# autobuy
	if stat("autobuy") > 0.0 and settings.autobuy:
		autobuy_acc += delta
		if autobuy_acc >= 1.0:
			autobuy_acc = 0.0
			autobuy(1)
	# auto prestige
	if stat("autoprestige") > 0.0 and settings.autoprestige:
		var g := prestige_gain(0)
		var target := maxf(cur.fortune, 0.0) + N.log10(maxf(settings.autoprestige_mult, 1.0))
		if not N.is_zero(g) and g >= target - 0.0001:
			prestige(0)
	# income tracking
	income_acc += delta
	if income_acc >= 5.0:
		var sample := income_window - N.log10(income_acc)
		if N.is_zero(income_window):
			sample = N.ZERO
		income_rate = N.add(income_rate + N.log10(0.7), sample + N.log10(0.3)) if not N.is_zero(income_rate) else sample
		income_window = N.ZERO
		income_acc = 0.0


# ================================================================== tree

func node_level(id: String) -> int:
	return levels.get(id, 0)


func node_cost(id: String) -> float:
	var nd: Dictionary = Data.nodes()[id]
	return nd.cost + node_level(id) * N.log10(nd.growth)


func node_revealed(id: String) -> bool:
	var nd: Dictionary = Data.nodes()[id]
	for k in nd.reveal:
		if life.get(k, 0) < nd.reveal[k]:
			return false
	return true


func node_available(id: String) -> bool:
	var nd: Dictionary = Data.nodes()[id]
	if nd.parent != "" and node_level(nd.parent) <= 0:
		return false
	return node_revealed(id)


func can_buy(id: String) -> bool:
	var nd: Dictionary = Data.nodes()[id]
	if node_level(id) >= nd.max or not node_available(id):
		return false
	return cur[nd.cur] >= node_cost(id) - 1.0e-9


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	var nd: Dictionary = Data.nodes()[id]
	cur[nd.cur] = N.sub(cur[nd.cur], node_cost(id))
	levels[id] = node_level(id) + 1
	recompute()
	bought.emit(id)
	changed.emit()
	return true


func buy_max(id: String) -> int:
	var n := 0
	while n < 1000 and buy(id):
		n += 1
	return n


func autobuy(max_buys: int) -> void:
	for _i in max_buys:
		var best := ""
		var best_cost := 1.0e300
		for id in Data.nodes():
			var nd: Dictionary = Data.nodes()[id]
			# Auto-Buy only handles small stat nodes, never unlocks or keystones,
			# and never spends more than a tenth of what you hold on one level.
			if nd.tree != "main" or nd.kind != "small":
				continue
			if can_buy(id) and node_cost(id) <= cur[nd.cur] - 1.0:
				# compare costs relative to what the currency holds
				var rel: float = node_cost(id) - cur[nd.cur]
				if rel < best_cost:
					best_cost = rel
					best = id
		if best == "":
			return
		buy(best)


func tree_unlocked(tree: String) -> bool:
	match tree:
		"main": return true
		"fortune": return life.prestiges[0] > 0 or not N.is_zero(cur.fortune)
		"fate": return life.prestiges[1] > 0 or not N.is_zero(cur.fate)
		"destiny": return life.prestiges[2] > 0 or not N.is_zero(cur.destiny)
	return false


# ================================================================== prestige

func prestige_source(layer: int) -> float:
	match layer:
		0: return run.coins
		1: return asc.fortune
		2: return trn.fate
	return N.ZERO


func prestige_gain(layer: int) -> float:
	var L: Dictionary = LAYERS[layer]
	var src := prestige_source(layer)
	if src < L.req:
		return N.ZERO
	var g: float = (src - L.req) / L.div + stat(L.gain)
	g = softcap(g)
	if g < 6.0:
		var v := floorf(pow(10.0, g) + 1.0e-6)
		return N.of(maxf(v, 1.0))
	return g


## Prestige gains past 1000 (and again past 1e9) grow at half speed, so
## stacking resets can't snowball out of control.
static func softcap(g: float) -> float:
	if g > 3.0:
		g = 3.0 + (g - 3.0) * 0.5
	if g > 6.0:
		g = 6.0 + (g - 6.0) * 0.5
	return g


func can_prestige(layer: int) -> bool:
	return not N.is_zero(prestige_gain(layer))


func layer_unlocked(layer: int) -> bool:
	if layer == 0:
		return true
	if layer == 1:
		return life.prestiges[0] >= 1 or life.prestiges[1] > 0
	return life.prestiges[1] >= 1 or life.prestiges[2] > 0


func prestige(layer: int) -> bool:
	if not can_prestige(layer):
		return false
	var g := prestige_gain(layer)
	var L: Dictionary = LAYERS[layer]
	# income is measured again from scratch, so offline gains follow the new run
	income_rate = N.ZERO
	income_window = N.ZERO
	income_acc = 0.0
	# wipe everything at or below this layer
	var wipe_trees := ["main"]
	if layer >= 1:
		wipe_trees.append("fortune")
		cur.fortune = N.ZERO
		asc.fortune = N.ZERO
	if layer >= 2:
		wipe_trees.append("fate")
		cur.fate = N.ZERO
		trn.fate = N.ZERO
	for id in levels.keys():
		if Data.nodes()[id].tree in wipe_trees:
			levels.erase(id)
	cur.coins = N.ZERO
	cur.shards = N.ZERO
	run = {"coins": N.ZERO, "rolls": 0, "time": 0.0, "best_tier": 0, "best_combo": 0, "best_roll": N.ZERO}
	buffs.clear()
	streak = 0
	charge = 0
	super_rolls = 0
	wheel.stacks = {}
	cards.state = "idle"
	cards.progress = 0
	gain(L.gain, g)
	life.prestiges[layer] += 1
	recompute()
	if stat("start") > 0.0:
		cur.coins = stat("start")
	if layer >= 1:
		_offer_systems()
	prestiged.emit(layer)
	notify.emit("%s! +%s %s" % [L.name.to_upper(), N.fmt(g), L.gain.capitalize()], L.color)
	changed.emit()
	if not headless:
		save_game()
	return true


# ================================================================== gear

func _fix_item(it: Dictionary) -> void:
	it.id = int(it.id)
	it.rarity = int(it.rarity)


func _try_drop(tier: int, manual: bool) -> void:
	# the cargo bay opens after your first Cash Out
	if time < float(gear.drop_cd) or life.prestiges[0] < 1:
		return
	var p := (0.002 if manual else 0.0002) * (1.0 + tier * 0.4) * (1.0 + stat("drop"))
	if rng.randf() >= p:
		return
	gear.drop_cd = time + 120.0
	add_item(make_item(tier))


func make_item(tier: int, min_rarity: int = 0) -> Dictionary:
	var weights := []
	var total := 0.0
	for r in Data.GEAR_RARITIES.size():
		var w: float = Data.GEAR_RARITIES[r].weight * pow(1.0 + tier / 10.0, r)
		if r < min_rarity:
			w = 0.0
		weights.append(w)
		total += w
	var pick := rng.randf() * total
	var rarity := 0
	for r in weights.size():
		pick -= weights[r]
		if pick <= 0.0:
			rarity = r
			break
	var slot: String = Data.GEAR_SLOTS[rng.randi() % Data.GEAR_SLOTS.size()]
	var pool: Array = Data.GEAR_POOLS[slot].duplicate()
	pool.shuffle()
	var stats := {}
	var n: int = Data.GEAR_RARITIES[rarity].affixes
	for i in n:
		var key: String = pool[i % pool.size()]
		var st: Dictionary = Data.GEAR_STATS[key]
		var q: float = Data.GEAR_QUALITY[rarity] * rng.randf_range(0.6, 1.0)
		var add: float = st.per * q
		if st.get("round", false):
			add = maxf(1.0, roundf(add))
		if st.kind == "mul":
			stats[key] = stats.get(key, 1.0) * (1.0 + add)
		else:
			stats[key] = stats.get(key, 0.0) + add
	var top: String = pool[0]
	var prefixes: Array = Data.GEAR_PREFIX[rarity]
	var bases: Array = Data.GEAR_BASES[slot]
	var name := "%s %s %s" % [prefixes[rng.randi() % prefixes.size()], bases[rng.randi() % bases.size()], Data.GEAR_SUFFIX[top]]
	var it := {"id": int(gear.next_id), "slot": slot, "rarity": rarity, "name": name, "stats": stats, "locked": false}
	gear.next_id = int(gear.next_id) + 1
	return it


func add_item(it: Dictionary) -> void:
	gear.found = int(gear.found) + 1
	if it.rarity <= int(gear.autosalvage):
		_salvage_value(it)
		item_dropped.emit(it.merged({"salvaged": true}))
		return
	gear.inv.append(it)
	while gear.inv.size() > Data.GEAR_INV_MAX:
		var worst := -1
		for i in gear.inv.size():
			if gear.inv[i].locked:
				continue
			if worst < 0 or item_score(gear.inv[i]) < item_score(gear.inv[worst]):
				worst = i
		if worst < 0:
			break
		_salvage_value(gear.inv[worst])
		gear.inv.remove_at(worst)
	if headless:
		_auto_equip(it)
	item_dropped.emit(it)
	changed.emit()


func item_score(it: Dictionary) -> float:
	var sc := 0.0
	for k in it.stats:
		var v: float = it.stats[k]
		if Data.GEAR_STATS[k].kind == "mul":
			sc += N.log10(v) * (3.0 if k in ["luck", "chance"] else 1.0)
		else:
			sc += v * {"quick": 1.0, "streak_cap": 0.01, "offline": 0.5, "drop": 0.5}.get(k, 0.1)
	return sc


func _auto_equip(it: Dictionary) -> void:
	var cur_it: Dictionary = gear.equipped.get(it.slot, {})
	if cur_it.is_empty() or item_score(it) > item_score(cur_it):
		equip(it.id)


func find_item(id: int) -> int:
	for i in gear.inv.size():
		if int(gear.inv[i].id) == id:
			return i
	return -1


func equip(id: int) -> void:
	var i := find_item(id)
	if i < 0:
		return
	var it: Dictionary = gear.inv[i]
	gear.inv.remove_at(i)
	if gear.equipped.has(it.slot):
		gear.inv.append(gear.equipped[it.slot])
	gear.equipped[it.slot] = it
	recompute()
	changed.emit()


func unequip(slot: String) -> void:
	if not gear.equipped.has(slot):
		return
	gear.inv.append(gear.equipped[slot])
	gear.equipped.erase(slot)
	recompute()
	changed.emit()


func salvage(id: int) -> float:
	var i := find_item(id)
	if i < 0 or gear.inv[i].locked:
		return N.ZERO
	var v := _salvage_value(gear.inv[i])
	gear.inv.remove_at(i)
	changed.emit()
	return v


func salvage_value(it: Dictionary) -> float:
	var r: int = it.rarity
	var flat := float(r + 1) * 1.0 + 1.0
	var rel: float = cur.shards + N.log10(0.01 * (r + 1)) if not N.is_zero(cur.shards) else N.ZERO
	return maxf(flat, rel)


func _salvage_value(it: Dictionary) -> float:
	var v := salvage_value(it)
	gain("shards", v)
	return v


# ================================================================== star systems

func _offer_systems() -> void:
	var pool: Array = Data.SYSTEM_ORDER.duplicate()
	pool.erase("home")
	pool.erase(space.system)
	pool.shuffle()
	space.choices = pool.slice(0, 3)
	if headless:
		choose_system(space.choices[0])
	else:
		system_choice.emit()


func choose_system(id: String) -> void:
	if not Data.SYSTEMS.has(id):
		return
	space.system = id
	space.choices = []
	life.systems[id] = int(life.systems.get(id, 0)) + 1
	recompute()
	var sdef: Dictionary = Data.SYSTEMS[id]
	notify.emit("Arrived at %s: %s" % [sdef.name, sdef.desc], sdef.color)
	changed.emit()


func current_system() -> Dictionary:
	return Data.SYSTEMS.get(space.system, Data.SYSTEMS.home)


# ================================================================== events

func _tick_events(delta: float) -> void:
	if headless or life.rolls < 100:
		return
	if space.event.is_empty():
		space.event_timer -= delta
		if space.event_timer <= 0.0:
			space.event_timer = rng.randf_range(180.0, 360.0)
			var id: String = Data.EVENT_ORDER[rng.randi() % Data.EVENT_ORDER.size()]
			space.event = {"id": id, "left": 30.0}
			event_changed.emit()
	else:
		space.event.left -= delta
		if space.event.left <= 0.0:
			space.event = {}
			event_changed.emit()


func resolve_event(choice: String) -> Dictionary:
	if space.event.is_empty():
		return {}
	var id: String = space.event.id
	var ev: Dictionary = Data.EVENTS[id]
	var opt: Dictionary = ev[choice]
	var ok := rng.randf() < float(opt.odds)
	var out: Dictionary = opt.win if ok else opt.get("lose", {"text": "Nothing happens."})
	_apply_outcome(out, ev.name)
	life.events[id] = int(life.events.get(id, 0)) + 1
	space.event = {}
	event_changed.emit()
	changed.emit()
	return {"ok": ok, "text": out.get("text", ""), "name": ev.name}


func _apply_outcome(o: Dictionary, src: String) -> void:
	if o.has("coins_pct"):
		var p: float = o.coins_pct
		if p > 0.0 and not N.is_zero(cur.coins):
			gain("coins", cur.coins + N.log10(p))
		elif p < 0.0:
			cur.coins = cur.coins + N.log10(1.0 + p)
	if o.has("shards_pct"):
		var q: float = o.shards_pct
		if q > 0.0 and not N.is_zero(cur.shards):
			gain("shards", cur.shards + N.log10(q))
		elif q < 0.0:
			cur.shards = cur.shards + N.log10(1.0 + q)
	if o.has("income_s") and not N.is_zero(income_rate):
		gain("coins", income_rate + N.log10(o.income_s))
	super_rolls += int(o.get("super", 0))
	if o.has("item"):
		add_item(make_item(int(life.best_tier), int(o.item)))
	var cols := {"coin": UI_GOLD, "luck": UI_GREEN, "chance": UI_PURPLE, "shard": UI_CYAN}
	for bk in ["buff_coin", "buff_luck", "buff_chance", "buff_shard"]:
		if o.has(bk):
			var ty: String = bk.substr(5)
			add_buff("ev_" + ty, src, ty, o[bk][0], o[bk][1], cols[ty])


# ================================================================== buffs

func add_buff(id: String, name: String, type: String, val: float, dur: float, color: Color) -> void:
	for b in buffs:
		if b.id == id:
			buffs.erase(b)
			break
	buffs.append({"id": id, "name": name, "type": type, "val": val, "until": time + dur,
		"dur": dur, "color": color})


# ================================================================== cards

func hand_need() -> int:
	return maxi(10, 50 - int(stat("card_speed")))


func deal_hand() -> void:
	var deck := []
	for s in 4:
		for r in range(2, 15):
			deck.append({"r": r, "s": s})
	for k in range(deck.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var t = deck[k]
		deck[k] = deck[j]
		deck[j] = t
	cards.hand = deck.slice(0, 5)
	cards.deck = deck.slice(5)
	cards.held = [false, false, false, false, false]
	cards.state = "dealt"
	cards.timer = 12.0
	cards.progress = 0
	hand_dealt.emit()


func toggle_hold(i: int) -> void:
	if cards.state == "dealt":
		cards.held[i] = not cards.held[i]


func draw_hand() -> void:
	if cards.state != "dealt":
		return
	for i in 5:
		if not cards.held[i] and not cards.deck.is_empty():
			cards.hand[i] = cards.deck.pop_back()
	resolve_hand()


func resolve_hand() -> void:
	var rank := eval_hand(cards.hand)
	var mult: float = Data.HAND_MULTS[rank] * N.val(stat("hand_mult"))
	var dur := stat("hand_dur")
	add_buff("cards", Data.HAND_NAMES[rank], "coin", mult, dur, Color("ff6f88"))
	cards.state = "idle"
	cards.last = {"rank": rank, "mult": mult, "hand": cards.hand.duplicate()}
	life.hands += 1
	if rank > life.best_hand:
		life.best_hand = rank
	hand_resolved.emit(cards.last)


## Holds the cards most likely to make a good hand.
func auto_hold() -> void:
	var hand: Array = cards.hand
	var counts := {}
	var suits := {}
	for c in hand:
		counts[c.r] = counts.get(c.r, 0) + 1
		suits[c.s] = suits.get(c.s, 0) + 1
	var held := [false, false, false, false, false]
	var current := eval_hand(hand)
	if current >= 4:  # straight or better: keep all
		held = [true, true, true, true, true]
	else:
		var flush_suit := -1
		for s in suits:
			if suits[s] >= 4:
				flush_suit = s
		var any := false
		for i in 5:
			if counts[hand[i].r] >= 2:
				held[i] = true
				any = true
		if not any and flush_suit >= 0:
			for i in 5:
				held[i] = hand[i].s == flush_suit
		elif not any:
			for i in 5:
				held[i] = hand[i].r >= 11
	cards.held = held


static func eval_hand(hand: Array) -> int:
	var ranks := []
	var suits := {}
	var counts := {}
	for c in hand:
		ranks.append(c.r)
		suits[c.s] = true
		counts[c.r] = counts.get(c.r, 0) + 1
	ranks.sort()
	var flush := suits.size() == 1
	var straight: bool = counts.size() == 5 and (ranks[4] - ranks[0] == 4 or ranks == [2, 3, 4, 5, 14])
	var groups: Array = counts.values()
	groups.sort()
	groups.reverse()
	if straight and flush:
		return 9 if ranks[0] == 10 else 8
	if groups[0] == 4:
		return 7
	if groups[0] == 3 and groups[1] == 2:
		return 6
	if flush:
		return 5
	if straight:
		return 4
	if groups[0] == 3:
		return 3
	if groups[0] == 2 and groups[1] == 2:
		return 2
	if groups[0] == 2:
		return 1
	return 0


# ================================================================== slots

func slot_interval() -> float:
	return maxf(4.0, 20.0 - stat("slot_speed"))


func slot_pick() -> int:
	var luck := stat("slot_luck")
	var total := 0.0
	var ws := []
	for i in Data.SLOT_SYMBOLS.size():
		var w: float = Data.SLOT_SYMBOLS[i].w * pow(1.0 + luck, i * 0.5)
		ws.append(w)
		total += w
	var x := rng.randf() * total
	for i in ws.size():
		x -= ws[i]
		if x <= 0.0:
			return i
	return ws.size() - 1


func spin_slots() -> void:
	slots.timer = slot_interval()
	var reels := [slot_pick(), slot_pick(), slot_pick()]
	slots.reels = reels
	life.spins += 1
	var result := {"reels": reels, "match": 0, "name": "", "symbol": ""}
	var sm := N.val(stat("slot_mult"))
	if reels[0] == reels[1] and reels[1] == reels[2]:
		var sym: Dictionary = Data.SLOT_SYMBOLS[reels[0]]
		var p: Dictionary = Data.SLOT_PAYOUTS[sym.id]
		result.match = 3
		result.name = p.name
		result.symbol = sym.id
		# coin and combo payouts scale fully with slot power; luck and chance only gently
		var soft := 1.0 + 0.25 * N.log10(sm)
		match p.type:
			"coin", "combo":
				add_buff("slot_" + sym.id, p.name, p.type, 1.0 + (p.val - 1.0) * sm, p.dur, sym.color)
			"chance", "luck":
				add_buff("slot_" + sym.id, p.name, p.type, p.val * soft, p.dur, sym.color)
			"super":
				super_rolls += int(p.val)
			"shards":
				gain("shards", N.log10(p.val * sm) + stat("shard"))
		if sym.id == "seven":
			life.jackpots += 1
	elif reels[0] == reels[1] or reels[1] == reels[2] or reels[0] == reels[2]:
		result.match = 2
		result.name = "Pair"
		add_buff("slot_pair", "Slot Pair", "coin", 1.0 + 1.0 * sm, 15.0, Color("ffc65c"))
	slots.last = result
	slot_spun.emit(result)


# ================================================================== wheel

func wheel_interval() -> float:
	return maxf(8.0, 45.0 - stat("wheel_speed"))


func wheel_size() -> int:
	return 6 + int(stat("wheel_slots"))


func ensure_wheel_size() -> void:
	var n := wheel_size()
	while wheel.segments.size() < n:
		wheel.segments.append(Data.WHEEL_ORDER[wheel.segments.size() % (Data.WHEEL_ORDER.size() - 1)])
	while wheel.segments.size() > n:
		wheel.segments.pop_back()


func cycle_segment(i: int) -> void:
	var t: String = wheel.segments[i]
	var k := Data.WHEEL_ORDER.find(t)
	wheel.segments[i] = Data.WHEEL_ORDER[(k + 1) % Data.WHEEL_ORDER.size()]
	changed.emit()


func spin_wheel(depth: int = 0) -> void:
	ensure_wheel_size()
	wheel.timer = wheel_interval()
	var idx: int = rng.randi() % wheel.segments.size()
	var t: String = wheel.segments[idx]
	wheel.last = idx
	life.wheel_spins += 1
	if t != "respin":
		wheel.stacks[t] = wheel.stacks.get(t, 0) + 1
		recompute()
	wheel_spun.emit({"index": idx, "type": t, "depth": depth})
	if t == "respin" and depth < 2:
		spin_wheel(depth + 1)


# ================================================================== save

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "saved_at": Time.get_unix_time_from_system(),
		"cur": cur, "levels": levels, "time": time, "streak": streak, "charge": charge,
		"super_rolls": super_rolls, "run": run, "asc": asc, "trn": trn, "life": life,
		"settings": settings, "cards": {"progress": cards.progress}, "wheel": wheel,
		"income_rate": income_rate, "space": space, "gear": gear,
	}


func save_game() -> void:
	if headless:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		return
	if int(d.get("version", 0)) < SAVE_VERSION:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		return
	_merge(cur, d.get("cur", {}))
	levels = {}
	var lv: Dictionary = d.get("levels", {})
	for k in lv:
		if Data.nodes().has(k):
			levels[k] = int(lv[k])
	time = float(d.get("time", 0.0))
	streak = int(d.get("streak", 0))
	charge = int(d.get("charge", 0))
	super_rolls = int(d.get("super_rolls", 0))
	_merge(run, d.get("run", {}))
	run.rolls = int(run.rolls)
	run.best_tier = int(run.best_tier)
	run.best_combo = int(run.best_combo)
	_merge(asc, d.get("asc", {}))
	_merge(trn, d.get("trn", {}))
	_merge(life, d.get("life", {}))
	_merge(space, d.get("space", {}))
	if not Data.SYSTEMS.has(space.system):
		space.system = "home"
	space.event = {}
	_merge(gear, d.get("gear", {}))
	gear.next_id = int(gear.next_id)
	gear.autosalvage = int(gear.autosalvage)
	gear.found = int(gear.found)
	for it in gear.inv:
		_fix_item(it)
	for sl in gear.equipped:
		_fix_item(gear.equipped[sl])
	for k in ["rolls", "best_tier", "best_combo", "hands", "best_hand", "spins", "jackpots", "wheel_spins"]:
		life[k] = int(life[k])
	for i in life.tiers.size():
		life.tiers[i] = int(life.tiers[i])
	while life.tiers.size() < Data.TIERS.size():
		life.tiers.append(0)
	for i in 3:
		life.prestiges[i] = int(life.prestiges[i])
	for k in life.mods:
		life.mods[k] = int(life.mods[k])
	_merge(settings, d.get("settings", {}))
	cards.progress = int(d.get("cards", {}).get("progress", 0))
	var w: Dictionary = d.get("wheel", {})
	if w.has("segments"):
		wheel.segments = w.segments
	if w.has("stacks"):
		wheel.stacks = {}
		for k in w.stacks:
			wheel.stacks[k] = int(w.stacks[k])
	income_rate = float(d.get("income_rate", N.ZERO))
	recompute()
	# offline progress
	var away := Time.get_unix_time_from_system() - float(d.get("saved_at", Time.get_unix_time_from_system()))
	away = clampf(away, 0.0, 86400.0)
	if away > 60.0 and not N.is_zero(income_rate):
		var earned := income_rate + N.log10(away * stat("offline"))
		gain("coins", earned)
		offline_report = {"away": away, "coins": earned}


func _merge(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		if into.has(k):
			into[k] = from[k]


func hard_reset() -> void:
	new_game()
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	changed.emit()
	prestiged.emit(-1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not headless:
		save_game()
