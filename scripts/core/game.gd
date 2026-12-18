extends Node
## Luckforge 2.0 rules and state. No UI code lives here, so the same logic runs
## in the game and in the headless balance simulator (tools/sim.gd).

signal rolled(result: Dictionary)
signal changed
signal notify(text: String, color: Color, icon: String)
signal draft_ready
signal capsule_opened(result: Dictionary)
signal prestiged(kind: String)
signal omen_changed
signal star_spawned
signal feat_unlocked(id: String)
signal discovered(tier: int, mut: int)
signal board_changed
signal item_dropped(item: Dictionary)
signal rune_dropped(id: String, n: int)
signal gear_changed
signal chain_burst(level: int)
signal rift_ended(success: bool, tier: int, loot: Array)

const SAVE_PATH := "user://luckforge2.save"
const BACKUP_PATH := "user://luckforge2.bak"
const OLD_SAVES := ["user://save.json"]
const SAVE_VERSION := 1
const MAX_VISIBLE_RPS := 12.0
const BASE_CD := 0.55
const REFORGE_REQ := 10.0
const REF_BASE := 0.5
const REF_DIV := 5.5
const ASC_DIV := 2.0
const ASC_BASE := 0.5
const ASCEND_REQ := 5.0
const OFFLINE_CAP := 86400.0
const BAG_SIZE := 60
const CHAIN_BURST_AT := 25
const RIFT_TIME := 90.0
const RIFT_UNLOCK_TIER := 10
const TRANS_REQ := 2.0
const TRANS_DIV := 2.5
const GEAR_UNLOCK_TIER := 4
const ITEM_RATE := 0.008
const RUNE_RATE := 0.008
const MAX_BUMP := 4
const EMBER_GLOW := 0.12  # luck exponent on Embers earned this Ascension
const EMBER_GLOW_COIN := 2.5
const STAR_GLOW := 0.3  # luck exponent on Starlight earned ever
const STAR_GLOW_COIN := 2.0

var rng := RandomNumberGenerator.new()
var headless := false

var cur := {}
var run := {}
var charms := {}
var board: Array = []
var cells_bought := 0
var forge := {}
var stars := {}
var aether := {}
var trials_done := {}
var feats := {}
var index := {}
var life := {}
var asc := {}
var omen := {}
var star := {}
var buffs: Array = []
var gear := {}
var rift := {}
var rifts := {}
var tr := {}
var settings := {}
var seen := {}
var S := {}  # derived stats
var time := 0.0
var manual_cd := 0.0
var auto_acc := 0.0
var autobuy_acc := 0.0
var feat_acc := 0.0
var save_acc := 0.0
var income_acc := 0.0
var income_win := N.ZERO
var gem_win := N.ZERO
var income_rate := N.ZERO
var gem_rate := N.ZERO
var offline_report := {}
var _pending_free := 0
var chaos_acc := 0.0
var _tier_cache_luck := -999.0
var _tier_cache: Array = []


func _ready() -> void:
	board_changed.connect(recompute)
	rng.randomize()
	new_game()
	if not headless:
		_remove_old_saves()
		load_game()


func new_game() -> void:
	cur = {"coins": N.ZERO, "gems": N.ZERO, "embers": N.ZERO, "starlight": N.ZERO, "aether": N.ZERO}
	aether = {}
	charms = {"shamrock": {"lv": 1, "xp": 0}}
	board = []
	for i in Defs.BOARD_W * Defs.BOARD_H:
		board.append("")
	board[Defs.CELL_ORDER[0]] = "shamrock"
	cells_bought = 0
	forge = {}
	stars = {}
	trials_done = {}
	feats = {}
	index = {}
	life = {
		"rolls": 0, "manual": 0, "coins": N.ZERO, "best_tier": 0, "best_mut": 0, "best_combo": 0,
		"best_roll": N.ZERO, "capsules": 0, "reforges": 0, "ascends": 0, "stars": 0, "boons": 0,
		"omens": 0, "time": 0.0, "tiers": [], "muts": [], "fires": 0, "embers": N.ZERO,
		"best_run": N.ZERO, "starlight": N.ZERO, "transcends": 0, "best_chain": 0, "bursts": 0, "aether": N.ZERO, "free_rolls": 0, "fastest_reforge": 0.0, "caps": {},
	}
	for i in Defs.RARITIES.size():
		life.tiers.append(0)
	for i in Defs.MUTATIONS.size():
		life.muts.append(0)
	asc = {"embers": N.ZERO, "coins": N.ZERO, "time": 0.0}
	omen = {"id": "", "left": 0.0, "dur": 0.0, "timer": 300.0}
	star = {"active": false, "timer": 150.0, "left": 0.0}
	buffs = []
	gear = _new_gear()
	rift = {}
	rifts = {"best": 0, "clears": 0, "log": [], "found": {}}
	tr = {"embers": N.ZERO, "starlight": N.ZERO, "aether": N.ZERO}
	settings = {
		"master": 0.8, "music": 0.55, "sfx": 0.8, "notation": "short", "reveal_min": 4,
		"shake": 1.0, "particles": 1.0, "auto_on": true, "autobuy": true, "autocaps": "",
		"autoboon": false, "autoreforge": false, "autoreforge_mult": 3.0, "fullscreen": false,
		"cascade": true, "salvage": -1, "salvage_keep_better": true,
	}
	seen = {}
	time = 0.0
	manual_cd = 0.0
	income_rate = N.ZERO
	gem_rate = N.ZERO
	_new_run("")
	offline_report = {}


func _new_run(trial: String) -> void:
	run = {
		"coins": N.ZERO, "rolls": 0, "time": 0.0, "best_tier": 0, "best_roll": N.ZERO,
		"up": {}, "boons": [], "meter": 0.0, "boon_n": 0, "pending": 0, "draft": [], "rerolls": 0,
		"snow": 0, "momentum": 0, "piggy": N.ZERO, "chronos": 0, "recent": [], "trial": trial,
		"best_combo": 0, "chain": 0, "burst": 0, "next_burst": 25,
	}
	cur.coins = N.ZERO
	buffs = buffs.filter(func(b): return b.get("keep", false))
	recompute()
	if S.start > 0.0:
		cur.coins = S.start
	if trial != "ascetic":
		for i in int(S.startboon):
			run.pending += 1
	_offer_draft()


func _remove_old_saves() -> void:
	for p in OLD_SAVES:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ================================================================== stats

func _addfx(s: Dictionary, fx: Dictionary, times: float = 1.0) -> void:
	for k in fx:
		var v: float = fx[k]
		match k:
			"luck", "coin", "gem", "chance", "mut", "combo", "meter", "rps", "manual", "ember", "cd", "rift", "sgain", "again":
				s[k] += N.log10(v) * times
			_:
				if k.begins_with("tag:"):
					s.tags[k.substr(4)] = s.tags.get(k.substr(4), 0.0) + v * times
				else:
					s[k] = s.get(k, 0.0) + v * times


func recompute() -> void:
	var s := {
		"luck": 0.0, "coin": 0.0, "gem": 0.0, "chance": 0.0, "mut": 0.0, "combo": 0.0, "meter": 0.0,
		"rps": 0.0, "manual": 0.0, "ember": 0.0, "cd": 0.0, "power": 1.0, "cells": 0.0, "floor": 0.0,
		"start": 0.0, "auto": 0.0, "tags": {}, "choices": 0.0, "reroll": 0.0, "startboon": 0.0,
		"omen": 0.0, "star": 0.0, "xp": 0.0, "autobuy": 0.0, "autocaps": 0.0, "autoboon": 0.0,
		"autoreforge": 0.0, "astral": 0.0, "mythic_caps": 0.0, "m_void": 0.0, "m_celestial": 0.0,
		"trials": 0.0, "keepauto": 0.0, "boonluck": 0.0, "discount": 0.0, "stakes": 0.0,
		"sevens": 0.0, "double": 0.0, "blessed": 0.0, "compound": 0.0, "seed": 0.0, "loop": 0.0, "cell": 0.0,
		"ifind": 0.0, "iqty": 0.0, "runefind": 0.0, "rift": 0.0, "sgain": 0.0, "again": 0.0,
		"chainpow": 0.0, "chainx": 0.0, "curseward": 0.0, "keepstars": 0.0, "burstlen": 0.0,
	}
	# run upgrades
	for id in run.up:
		var lv: int = run.up[id]
		if lv <= 0:
			continue
		var u: Dictionary = Defs.UPGRADES[id]
		var lin: Dictionary = u.get("lin", {})
		for k in lin:
			s[k] += N.log10(1.0 + lin[k] * lv)
		_addfx(s, u.get("mul", {}), lv)
		var ms: Dictionary = u.get("ms", {})
		var hit := milestones_hit(lv)
		if hit > 0:
			_addfx(s, ms, hit)
	# boons
	for b in run.boons:
		_addfx(s, Defs.BOONS[b].fx)
	# forge and stars
	for id in forge:
		_addfx(s, Defs.FORGE[id].fx, forge[id])
	for id in stars:
		_addfx(s, Defs.STARS[id].fx, stars[id])
	for id in trials_done:
		_addfx(s, Defs.TRIALS[id].reward)
	for id in aether:
		_addfx(s, Defs.AETHER[id].fx, aether[id])
	# glow: every Ember earned this Ascension and all Starlight ever earned boost you passively
	s.luck += ember_glow_luck()
	s.coin += ember_glow_luck() * EMBER_GLOW_COIN
	s.luck += star_glow_luck()
	s.coin += star_glow_luck() * STAR_GLOW_COIN
	# feats and index
	s.luck += feats.size() * N.log10(1.04)
	var tiers_found := 0
	for t in Defs.RARITIES.size():
		if index.has("%d:0" % t) or _tier_seen(t):
			tiers_found += 1
	s.coin += tiers_found * N.log10(1.12)
	s.luck += index.size() * N.log10(1.01)
	_gear_stats(s)
	# omen and buffs
	if omen.id != "":
		_addfx(s, Defs.OMENS[omen.id].fx)
	for b in buffs:
		_addfx(s, b.fx)
	if not rift.is_empty():
		var k := 1.0 - minf(s.curseward, 0.75)
		for cid in rift_curses(int(rift.tier)):
			var cfx: Dictionary = Defs.CURSES[cid].fx
			for ck in cfx:
				if ck == "power":
					s.power = maxf(0.1, s.power + cfx[ck] * k)
				else:
					s[ck] += N.log10(cfx[ck]) * k
	s.double = minf(s.double, 0.6)
	s.loop = minf(s.loop, 0.4)
	s.blessed = minf(s.blessed, 0.2)
	S = s
	_tier_cache_luck = -999.0


func _tier_seen(t: int) -> bool:
	return life.tiers[t] > 0


func milestones_hit(lv: int) -> int:
	var n := 0
	for m in Defs.MILESTONES:
		if lv >= m:
			n += 1
	return n


func cells_open() -> int:
	if run.trial == "lone":
		return 1
	return mini(Defs.START_CELLS + cells_bought + int(S.cells) + int(S.cell), Defs.BOARD_W * Defs.BOARD_H)


func cell_open(cell: int) -> bool:
	var k := Defs.CELL_ORDER.find(cell)
	return k >= 0 and k < cells_open()


func luck_log(manual: bool = false) -> float:
	var l: float = S.luck
	if manual:
		l += S.manual
	if run.chronos > 0:
		l += N.log10(Defs.charm_val("chronos", charm_lv("chronos"), 1.0))
	if S.seed > 0.0:
		l += run.boons.size() * N.log10(1.25)
	if run.trial == "cursed":
		l *= 0.5
	return l


func auto_unlocked() -> bool:
	return up_lv("auto") > 0 and run.trial != "still"


func rps() -> float:
	if not auto_unlocked():
		return 0.0
	return N.val(S.rps)


func roll_cooldown() -> float:
	return BASE_CD * N.val(S.cd)


func boon_choices() -> int:
	return 3 + int(S.choices)


# ================================================================== rolling

## Lowest rarity you can roll at this luck (every rarity at or below it is a sure hit).
func floor_tier(ll: float) -> int:
	var f := 0
	for i in range(Defs.TOP - 1, -1, -1):
		if ll >= Defs.RARITIES[i].n:
			f = i
			break
	return mini(f + int(S.floor), Defs.TOP - 1)


## Chance to land exactly on each rarity at this luck (log10 luck).
func tier_odds(ll: float) -> Array:
	if absf(ll - _tier_cache_luck) < 1.0e-9 and not _tier_cache.is_empty():
		return _tier_cache
	var out := []
	out.resize(Defs.RARITIES.size())
	out.fill(0.0)
	var fl := floor_tier(ll)
	var rest := 1.0
	for i in range(Defs.TOP, fl, -1):
		var p := minf(1.0, pow(10.0, ll - Defs.RARITIES[i].n))
		out[i] = rest * p
		rest *= 1.0 - p
		if rest <= 0.0:
			break
	out[fl] += maxf(rest, 0.0)
	_tier_cache_luck = ll
	_tier_cache = out
	return out


func sample_tier(ll: float) -> int:
	var fl := floor_tier(ll)
	for i in range(Defs.TOP, fl, -1):
		var d: float = ll - Defs.RARITIES[i].n
		if d < -17.0:
			continue
		if rng.randf() < pow(10.0, d):
			return i
	return fl


func sample_mut() -> int:
	if run.trial == "dull":
		return 0
	var m: float = S.mut
	for i in range(Defs.MUTATIONS.size() - 1, 0, -1):
		var md: Dictionary = Defs.MUTATIONS[i]
		if md.has("lock") and S.get(md.lock, 0.0) <= 0.0:
			continue
		if rng.randf() < minf(1.0, pow(10.0, m - md.n)):
			return i
	return 0


func mut_unlocked(i: int) -> bool:
	var md: Dictionary = Defs.MUTATIONS[i]
	return not md.has("lock") or S.get(md.lock, 0.0) > 0.0


func max_mut() -> int:
	var m := 0
	for i in Defs.MUTATIONS.size():
		if mut_unlocked(i):
			m = i
	return m


func try_manual_roll() -> bool:
	if manual_cd > 0.0:
		return false
	manual_cd = roll_cooldown()
	life.manual += 1
	roll(true)
	return true


func charm_lv(id: String) -> int:
	return int(charms.get(id, {}).get("lv", 0))


func _neighbors(cell: int) -> Array:
	var out := []
	var x := cell % Defs.BOARD_W
	var y := cell / Defs.BOARD_W
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx >= 0 and ny >= 0 and nx < Defs.BOARD_W and ny < Defs.BOARD_H:
			out.append(ny * Defs.BOARD_W + nx)
	return out


func neighbors(cell: int) -> Array:
	return _neighbors(cell)


## Cells that hold a charm and work this run, in reading order.
func active_cells() -> Array:
	var out := []
	if run.trial == "barren":
		return out
	for c in board.size():
		if board[c] != "" and cell_open(c) and charms.has(board[c]):
			out.append(c)
	return out


## Fire chance and strength of each placed charm after auras, boons and tags.
func board_stats() -> Dictionary:
	var cells := active_cells()
	var chance := {}
	var power := {}
	var has_crown := false
	for c in cells:
		if board[c] == "crown":
			has_crown = true
	for c in cells:
		var id: String = board[c]
		var cd: Dictionary = Defs.CHARMS[id]
		var lv := charm_lv(id)
		var ch := Defs.charm_chance(id, lv) * N.val(S.chance)
		var pw: float = S.power
		var tb: float = S.tags.get(cd.tag, 0.0)
		if tb > 0.0:
			ch *= pow(1.3, tb)
			pw += 0.5 * tb
		for nb in _neighbors(c):
			if not (nb in cells):
				continue
			var nid: String = board[nb]
			match Defs.CHARMS[nid].kind:
				"aura_chance":
					ch *= Defs.charm_val(nid, charm_lv(nid))
				"aura_power":
					pw += Defs.charm_val(nid, charm_lv(nid))
				"blackcat":
					ch *= 0.75
					pw += Defs.charm_val(nid, charm_lv(nid))
		if has_crown and cd.tag == "gold" and id != "crown":
			pw += Defs.charm_val("crown", charm_lv("crown"))
		if Defs.CHARMS[id].chance >= 1.0:
			ch = 1.0
		chance[c] = minf(ch, Defs.MAX_CHANCE) if Defs.CHARMS[id].chance < 1.0 else 1.0
		power[c] = pw
	return {"cells": cells, "chance": chance, "power": power}


func roll(manual: bool = false, bonus_log: float = 0.0, depth: int = 0) -> Dictionary:
	var ll := luck_log(manual)
	var tier := sample_tier(ll)
	var natural := tier
	var fl := floor_tier(ll)
	var mut := sample_mut()
	var bs := board_stats()
	var cells: Array = bs.cells
	var fired := {}  # cell -> times
	var seq: Array = []  # {cell, id, text, from}
	var links: Array = []
	var queue: Array = []
	var add := 0.0
	var mult := 0.0
	var gem_mult := 0.0
	var bumps := 0
	var rerolls: Array = []
	var mut_steps := 0
	var free := 0
	var piggy_pay := N.ZERO
	var deferred: Array = []
	var roll_no: int = run.rolls + 1
	# first pass: every charm checks its own chance
	for c in cells:
		var id: String = board[c]
		var kind: String = Defs.CHARMS[id].kind
		if kind in ["aura_chance", "aura_power", "blackcat", "mirror", "crown", "momentum"]:
			continue
		if kind == "metronome":
			if roll_no % 10 == 0:
				queue.append([c, -1])
			continue
		if kind == "phoenix" and tier != fl:
			continue
		if rng.randf() < bs.chance[c] * (1.5 if run.burst > 0 else 1.0):
			queue.append([c, -1])
	var guard := 0
	while not queue.is_empty() and guard < 200:
		guard += 1
		var item: Array = queue.pop_front()
		var c: int = item[0]
		if fired.has(c):
			continue
		var reps := 1
		if S.double > 0.0 and rng.randf() < S.double:
			reps = 2
		fired[c] = reps
		if item[1] >= 0:
			links.append([item[1], c])
		var id: String = board[c]
		for _r in reps:
			var eff := _apply(c, id, bs, cells, fired, queue, tier, fl)
			add += eff.add
			mult += eff.mult
			gem_mult += eff.gem
			bumps += eff.bump
			mut_steps += eff.mut
			free += eff.free
			if eff.has("reroll"):
				rerolls.append(eff.reroll)
			if eff.has("piggy"):
				piggy_pay = N.add(piggy_pay, eff.piggy)
			if eff.get("defer", false):
				deferred.append(c)
			seq.append({"cell": c, "id": id, "text": eff.text, "from": item[1]})
			# a Mirror to the right copies whatever just fired
			var mc := c + 1
			while mc % Defs.BOARD_W != 0 and mc in cells and board[mc] == "mirror" and not fired.has(mc):
				fired[mc] = 1
				links.append([c, mc])
				var meff := _apply(mc, id, bs, cells, fired, queue, tier, fl, bs.power[mc])
				add += meff.add
				mult += meff.mult
				gem_mult += meff.gem
				bumps += meff.bump
				mut_steps += meff.mut
				free += meff.free
				if meff.has("reroll"):
					rerolls.append(meff.reroll)
				if meff.get("defer", false):
					deferred.append(mc)
				seq.append({"cell": mc, "id": "mirror", "text": "COPY " + meff.text, "from": c})
				mc += 1
	# count fires (passives do not count)
	var count := 0
	var tag_count := {}
	for c in fired:
		count += fired[c]
		var tg: String = Defs.CHARMS[board[c]].tag
		tag_count[tg] = tag_count.get(tg, 0) + fired[c]
	# deferred effects that need the full picture
	for c in deferred:
		var id: String = board[c]
		if board[c] == "mirror":
			continue
		var v := Defs.charm_val(id, charm_lv(id), bs.power[c])
		var m := 0.0
		match Defs.CHARMS[id].kind:
			"bloom":
				m = tag_count.get("nature", 0) * N.log10(v)
			"prism":
				m = N.log10(1.0 + v * tag_count.size())
			"eye":
				var idle := 0
				for oc in cells:
					if not fired.has(oc) and not Defs.is_passive(board[oc]):
						idle += 1
				m = idle * N.log10(v)
		mult += m
		for e in seq:
			if e.cell == c and e.text == "":
				e.text = N.fmt_mult(m)
	# always-on time charms
	for c in cells:
		var id: String = board[c]
		match Defs.CHARMS[id].kind:
			"momentum":
				if count >= 3:
					run.momentum = mini(int(run.momentum) + 1, 60)
				elif count == 0:
					run.momentum = 0
				if run.momentum > 0:
					var mv: float = 1.0 + Defs.charm_val(id, charm_lv(id), bs.power[c]) * run.momentum
					mult += N.log10(mv)
					seq.append({"cell": c, "id": id, "text": N.fmt_mult(N.log10(mv)), "from": -1, "passive": true})
			"snowball":
				if run.snow > 0:
					var sv: float = 1.0 + Defs.charm_val(id, charm_lv(id), bs.power[c]) * run.snow
					mult += N.log10(sv)
	# rarity changes
	for r in rerolls:
		tier = maxi(tier, r)
	if bumps > 0:
		tier = maxi(tier, mini(tier + mini(bumps, MAX_BUMP), Defs.TOP - 1))
	if S.blessed > 0.0 and rng.randf() < S.blessed:
		tier = maxi(tier, mini(tier + 3, Defs.TOP - 1))
	tier = maxi(tier, natural)
	mut = mini(mut + mut_steps, max_mut())
	if run.trial == "dull":
		mut = 0
	# combo and synergies
	var combo := 0.0
	if count >= 2:
		combo = maxf(0.0, N.log10(1.0 + 0.3 * pow(count - 1, 1.5)) + S.combo)
	var syn := []
	var syn_log := 0.0
	for tg in tag_count:
		var n: int = tag_count[tg]
		if n >= 3:
			var sm := pow(1.6, n - 2)
			syn_log += N.log10(sm)
			syn.append({"tag": tg, "mult": sm})
	# chain reaction: streaks of rolls with 2+ charms build a chain that boosts coins
	var burst_now: bool = run.burst > 0
	var chain_log := 0.0
	var need_c: int = 2 + int(run.chain) / 40
	if count >= need_c or burst_now:
		run.chain = int(run.chain) + (2 if S.chainx > 0.0 else 1)
		if not burst_now and int(run.chain) >= int(run.get("next_burst", CHAIN_BURST_AT)):
			run.next_burst = int(run.chain) * 2
			run.burst = 5 + int(S.burstlen)
			life.bursts = int(life.bursts) + 1
			chain_burst.emit(int(run.chain))
	elif depth == 0:
		run.chain = int(int(run.chain) * 0.5)
		run.next_burst = maxi(CHAIN_BURST_AT, int(run.chain) * 2)
	life.best_chain = maxi(int(life.best_chain), int(run.chain))
	chain_log = N.log10(chain_mult())
	if burst_now:
		chain_log += N.log10(3.0)
		if depth == 0:
			run.burst = int(run.burst) - 1
	mult += chain_log
	# value
	var base: float = Defs.VALUE_POW * Defs.RARITIES[tier].n
	var stakes: bool = S.stakes > 0.0
	var coins := N.ZERO
	var extra := 0.0
	if S.sevens > 0.0 and roll_no % 7 == 0:
		extra += N.log10(S.sevens)
	if S.compound > 0.0:
		extra += N.log10(1.15) * (run.time / 60.0)
	if not (stakes and tier < 3):
		if stakes:
			extra += N.log10(12.0)
		var mutm: float = N.log10(Defs.MUTATIONS[mut].mult)
		coins = softcap(base + N.log10(1.0 + add) + mult + combo + syn_log + mutm + S.coin + extra) + bonus_log
	if not N.is_zero(piggy_pay):
		coins = N.add(coins, piggy_pay + bonus_log)
	# Piggy Bank saves part of every roll
	if "piggy" in board and cell_open(board.find("piggy")) and not N.is_zero(coins) and run.trial != "barren":
		run.piggy = N.add(run.piggy, coins + N.log10(0.15))
	var gems := N.ZERO
	if tier >= 1:
		gems = N.log10(0.25 * pow(tier, 1.3)) + S.gem + gem_mult + N.log10(1.0 + mut) + bonus_log
	_gain("coins", coins)
	_gain("gems", gems)
	if not rift.is_empty() and not N.is_zero(coins):
		rift.dmg = N.add(rift.dmg, coins + S.rift)
	# boon meter
	if run.trial != "ascetic":
		run.meter += (1.0 + 0.5 * tier) * N.val(S.meter) * N.val(bonus_log)
		while run.meter >= meter_need():
			run.meter -= meter_need()
			run.boon_n += 1
			run.pending += 1
			if run.pending > 6:
				run.pending = 6
				run.meter = 0.0
	# bookkeeping
	run.rolls += 1
	life.rolls += 1
	life.tiers[tier] += 1
	life.muts[mut] += 1
	life.fires += count
	run.recent.append(natural)
	if run.recent.size() > 20:
		run.recent.pop_front()
	if run.chronos > 0:
		run.chronos -= 1
	var new_tier := false
	if tier > life.best_tier:
		life.best_tier = tier
	if life.tiers[tier] == 1:
		new_tier = true
	run.best_tier = maxi(run.best_tier, tier)
	life.best_mut = maxi(life.best_mut, mut)
	life.best_combo = maxi(life.best_combo, count)
	run.best_combo = maxi(run.best_combo, count)
	if coins > life.best_roll:
		life.best_roll = coins
	if coins > run.best_roll:
		run.best_roll = coins
	var key := "%d:%d" % [tier, mut]
	var new_entry := false
	if not index.has(key):
		index[key] = true
		new_entry = true
		recompute()
	if S.loop > 0.0 and rng.randf() < S.loop:
		free += 1
	_roll_drops(tier, manual, new_tier)
	var result := {
		"tier": tier, "natural": natural, "floor": fl, "mut": mut, "seq": seq, "links": links,
		"count": count, "combo": combo, "syn": syn, "coins": coins, "gems": gems, "base": base,
		"add": add, "mult": mult, "manual": manual, "free": depth > 0, "new_tier": new_tier,
		"new_entry": new_entry, "luck": ll, "stakes_zero": stakes and tier < 3, "bonus": bonus_log,
		"piggy": piggy_pay, "chain": run.chain, "burst": burst_now,
	}
	if run.pending > 0 and run.draft.is_empty():
		_offer_draft()
	if new_entry:
		discovered.emit(tier, mut)
	rolled.emit(result)
	if free > 0 and depth < 3:
		life.free_rolls += 1
		roll(manual, bonus_log, depth + 1)
	return result


## Applies one charm firing. Returns its contributions.
func _apply(c: int, id: String, bs: Dictionary, cells: Array, fired: Dictionary, queue: Array,
		tier: int, fl: int, power_override: float = -1.0) -> Dictionary:
	var cd: Dictionary = Defs.CHARMS[id]
	var pw: float = bs.power[c] if power_override < 0.0 else power_override
	var lv := charm_lv(id)
	var v := Defs.charm_val(id, lv, pw)
	var e := {"add": 0.0, "mult": 0.0, "gem": 0.0, "bump": 0, "mut": 0, "free": 0, "text": ""}
	match cd.kind:
		"mult", "metronome":
			e.mult = N.log10(v)
			e.text = N.fmt_mult(e.mult)
		"add":
			e.add = v
			e.text = "+%s%%" % Defs.fnum(v * 100.0)
		"gems":
			e.gem = N.log10(v)
			e.text = "GEMS " + N.fmt_mult(e.gem)
		"luckroll":
			e.reroll = sample_tier(luck_log() + N.log10(v))
			e.text = "REROLL"
		"bump", "phoenix":
			e.bump = int(cd.val)
			e.text = "+%d TIER%s" % [e.bump, "S" if e.bump > 1 else ""]
		"gaia":
			e.bump = 2
			e.mult = N.log10(v)
			e.text = "+2 TIERS " + N.fmt_mult(e.mult)
		"bloom", "prism", "eye":
			e.defer = true
		"wildfire":
			e.mult = N.log10(v)
			e.text = N.fmt_mult(e.mult)
			for nb in _neighbors(c):
				if nb in cells and not fired.has(nb) and Defs.CHARMS[board[nb]].tag == "fire" and not Defs.is_passive(board[nb]):
					queue.append([nb, c])
		"spark":
			var opts := []
			for nb in _neighbors(c):
				if nb in cells and not fired.has(nb) and not Defs.is_passive(board[nb]):
					opts.append(nb)
			if not opts.is_empty():
				queue.append([opts[rng.randi() % opts.size()], c])
			e.text = "SPARK"
		"lightning":
			var r := c + 1
			if r % Defs.BOARD_W != 0 and r in cells and not fired.has(r) and not Defs.is_passive(board[r]):
				queue.append([r, c])
			e.text = "ZAP"
		"singularity":
			e.mult = N.log10(v)
			e.text = N.fmt_mult(e.mult)
			for oc in cells:
				if not fired.has(oc) and not Defs.is_passive(board[oc]):
					queue.append([oc, c])
		"surge":
			e.text = "SURGE"
			for oc in cells:
				if not fired.has(oc) and not Defs.is_passive(board[oc]) and rng.randf() < bs.chance[oc]:
					queue.append([oc, c])
		"mutagen":
			e.mut = 1
			e.text = "MUTATE"
		"freeroll":
			e.free = 1
			e.text = "FREE ROLL"
		"piggy":
			if not N.is_zero(run.piggy):
				e.piggy = run.piggy + N.log10(v)
				e.text = "SMASH +" + N.fmt(e.piggy)
				run.piggy = N.ZERO
			else:
				e.text = "EMPTY"
		"snowball":
			run.snow += 1
			e.text = "GROW %d" % run.snow
		"dejavu":
			var best := 0
			for t in run.recent:
				best = maxi(best, t)
			e.reroll = best
			e.text = "DEJA VU"
		"chronos":
			run.chronos = 15
			e.text = "TIME x%s LUCK" % Defs.fnum(v)
	return e


## Past 1e12 per roll, extra multipliers count for less, and less again past
## 1e30 and 1e60, so big numbers keep growing without running away.
static func softcap(c: float) -> float:
	if c > 12.0:
		c = 12.0 + (c - 12.0) * 0.6
	if c > 30.0:
		c = 30.0 + (c - 30.0) * 0.45
	if c > 60.0:
		c = 60.0 + (c - 60.0) * 0.3
	return c


func meter_need() -> float:
	return 120.0 * pow(1.5, run.boon_n)


func _gain(c: String, amount: float) -> void:
	if N.is_zero(amount):
		return
	cur[c] = N.add(cur[c], amount)
	if c == "coins":
		run.coins = N.add(run.coins, amount)
		life.coins = N.add(life.coins, amount)
		income_win = N.add(income_win, amount)
		if run.coins > life.best_run:
			life.best_run = run.coins
		if run.trial == "":
			asc.coins = N.add(asc.coins, amount)
	elif c == "gems":
		gem_win = N.add(gem_win, amount)
	elif c == "embers":
		asc.embers = N.add(asc.embers, amount)
		life.embers = N.add(life.embers, amount)
		tr.embers = N.add(tr.embers, amount)
	elif c == "starlight":
		life.starlight = N.add(life.starlight, amount)
		tr.starlight = N.add(tr.starlight, amount)
	elif c == "aether":
		life.aether = N.add(life.aether, amount)


func gain(c: String, amount: float) -> void:
	_gain(c, amount)


# ================================================================== loop

func _process(delta: float) -> void:
	if headless:
		return
	tick(delta)
	save_acc += delta
	if save_acc >= 20.0:
		save_acc = 0.0
		save_game()


func tick(delta: float) -> void:
	time += delta
	run.time += delta
	life.time += delta
	asc.time += delta
	manual_cd = maxf(0.0, manual_cd - delta)
	if not rift.is_empty():
		_tick_rift(delta)
	# buffs
	var changed_buffs := false
	for i in range(buffs.size() - 1, -1, -1):
		buffs[i].left -= delta
		if buffs[i].left <= 0.0:
			buffs.remove_at(i)
			changed_buffs = true
	if changed_buffs:
		recompute()
	_tick_omen(delta)
	_tick_star(delta)
	# auto roll
	var r := rps()
	if r > 0.0 and settings.auto_on:
		var eff := minf(r, MAX_VISIBLE_RPS)
		var bonus := N.log10(r / eff)
		auto_acc += delta * eff
		var n := 0
		while auto_acc >= 1.0 and n < 30:
			auto_acc -= 1.0
			roll(false, bonus)
			n += 1
		auto_acc = minf(auto_acc, 2.0)
	# automation
	autobuy_acc += delta
	if autobuy_acc >= 0.5:
		autobuy_acc = 0.0
		if S.autobuy > 0.0 and settings.autobuy:
			autobuy()
		if S.autocaps > 0.0 and settings.autocaps != "":
			if can_open(settings.autocaps):
				open_capsule(settings.autocaps)
		if S.autoboon > 0.0 and settings.autoboon and not run.draft.is_empty():
			pick_boon(_best_boon_index())
		if S.autoreforge > 0.0 and settings.autoreforge and run.trial == "" and run.time > 10.0:
			var g := reforge_gain()
			if not N.is_zero(g) and g >= N.add(cur.embers, 0.0) + N.log10(maxf(settings.autoreforge_mult, 1.0)) - 1.0e-6:
				reforge()
	# trial checks
	if run.trial != "":
		if run.trial == "chaos":
			chaos_acc += delta
			if chaos_acc >= 20.0:
				chaos_acc = 0.0
				_shuffle_board()
		if run.coins >= Defs.TRIALS[run.trial].goal:
			_complete_trial()
	# feats
	feat_acc += delta
	if feat_acc >= 1.0:
		feat_acc = 0.0
		check_feats()
	# income tracking
	income_acc += delta
	if income_acc >= 4.0:
		income_rate = _ema(income_rate, income_win, income_acc)
		gem_rate = _ema(gem_rate, gem_win, income_acc)
		income_win = N.ZERO
		gem_win = N.ZERO
		income_acc = 0.0


func _ema(rate: float, win: float, dt: float) -> float:
	var sample := N.ZERO if N.is_zero(win) else win - N.log10(dt)
	if N.is_zero(rate):
		return sample
	if N.is_zero(sample):
		return rate + N.log10(0.6)
	return N.add(rate + N.log10(0.6), sample + N.log10(0.4))


# ================================================================== upgrades

func up_lv(id: String) -> int:
	return int(run.up.get(id, 0))


func up_visible(id: String) -> bool:
	var u: Dictionary = Defs.UPGRADES[id]
	if u.has("need") and up_lv(u.need) <= 0:
		return false
	if u.get("need_board", false) and life.capsules <= 0 and life.reforges <= 0:
		return false
	if u.get("need_boons", false) and life.boons <= 0 and life.reforges <= 0:
		return false
	return true


func up_cost(id: String, lv: int = -1) -> float:
	if lv < 0:
		lv = up_lv(id)
	var u: Dictionary = Defs.UPGRADES[id]
	var g: float = u.grow
	if run.trial == "inflation":
		g *= 2.0
	var c: float = u.cost + lv * g + lv * lv * 0.0025
	return c - S.discount


func up_maxed(id: String) -> bool:
	var m: int = Defs.UPGRADES[id].max
	return m > 0 and up_lv(id) >= m


func can_buy_up(id: String) -> bool:
	return up_visible(id) and not up_maxed(id) and cur.coins >= up_cost(id) - 1.0e-9


func buy_up(id: String, silent: bool = false) -> bool:
	if not can_buy_up(id):
		return false
	cur.coins = N.sub(cur.coins, up_cost(id))
	run.up[id] = up_lv(id) + 1
	recompute()
	if not silent:
		changed.emit()
	return true


func buy_up_n(id: String, n: int) -> int:
	var k := 0
	while k < n and buy_up(id, true):
		k += 1
	if k > 0:
		changed.emit()
	return k


func autobuy() -> void:
	var bought := 0
	for _i in 20:
		var best := ""
		var best_c := 1.0e300
		for id in Defs.UPGRADE_ORDER:
			if can_buy_up(id):
				var c := up_cost(id)
				if c < best_c:
					best_c = c
					best = id
		if best == "":
			break
		buy_up(best, true)
		bought += 1
	if bought > 0:
		changed.emit()


# ================================================================== charms

func next_cell_cost() -> float:
	if cells_bought >= Defs.CELL_COSTS.size():
		return -1.0
	return Defs.CELL_COSTS[cells_bought]


func buy_cell() -> bool:
	var c := next_cell_cost()
	if c < 0.0 or cur.gems < c - 1.0e-9 or cells_open() >= Defs.BOARD_W * Defs.BOARD_H:
		return false
	cur.gems = N.sub(cur.gems, c)
	cells_bought += 1
	board_changed.emit()
	changed.emit()
	return true


func capsule_unlocked(t: String) -> bool:
	var cp: Dictionary = Defs.CAPSULES[t]
	return not cp.has("lock") or S.get(cp.lock, 0.0) > 0.0


func capsule_cost(t: String) -> float:
	return Defs.CAPSULES[t].cost + int(life.caps.get(t, 0)) * 0.035


func can_open(t: String) -> bool:
	return capsule_unlocked(t) and cur.gems >= capsule_cost(t) - 1.0e-9


func open_capsule(t: String) -> Dictionary:
	if not can_open(t):
		return {}
	var cp: Dictionary = Defs.CAPSULES[t]
	var price := capsule_cost(t)
	cur.gems = N.sub(cur.gems, price)
	life.caps[t] = int(life.caps.get(t, 0)) + 1
	var w: Array = cp.w
	var total := 0.0
	for x in w:
		total += x
	var pick := rng.randf() * total
	var r := 0
	for i in w.size():
		pick -= w[i]
		if pick <= 0.0:
			r = i
			break
	var pool := []
	for id in Defs.CHARM_ORDER:
		if Defs.CHARMS[id].r == r:
			pool.append(id)
	var id: String = pool[rng.randi() % pool.size()]
	var res := {"id": id, "capsule": t, "new": false, "lv": 1, "up": false, "max": false}
	if not charms.has(id):
		charms[id] = {"lv": 1, "xp": 0}
		res.new = true
		_auto_place(id)
	else:
		var ch: Dictionary = charms[id]
		if ch.lv >= Defs.CHARM_MAX_LV:
			res.max = true
			_gain("gems", price + N.log10(0.3))
		else:
			ch.xp += 2 if S.xp > 0.0 else 1
			while ch.lv < Defs.CHARM_MAX_LV and ch.xp >= Defs.CHARM_XP[ch.lv - 1]:
				ch.xp -= Defs.CHARM_XP[ch.lv - 1]
				ch.lv += 1
				res.up = true
			if ch.lv >= Defs.CHARM_MAX_LV:
				ch.xp = 0
		res.lv = charms[id].lv
	life.capsules += 1
	capsule_opened.emit(res)
	board_changed.emit()
	changed.emit()
	return res


func _auto_place(id: String) -> void:
	for c in Defs.CELL_ORDER:
		if cell_open(c) and board[c] == "":
			board[c] = id
			return


func place(id: String, cell: int) -> void:
	if not charms.has(id) or not cell_open(cell):
		return
	var old := board.find(id)
	var there: String = board[cell]
	if old >= 0:
		board[old] = there
	board[cell] = id
	board_changed.emit()
	changed.emit()


func unplace(cell: int) -> void:
	board[cell] = ""
	board_changed.emit()
	changed.emit()


func swap_cells(a: int, b: int) -> void:
	if not cell_open(a) or not cell_open(b):
		return
	var t: String = board[a]
	board[a] = board[b]
	board[b] = t
	board_changed.emit()
	changed.emit()


func _shuffle_board() -> void:
	var open := []
	var items := []
	for c in board.size():
		if cell_open(c):
			open.append(c)
			items.append(board[c])
	items.shuffle()
	for i in open.size():
		board[open[i]] = items[i]
	board_changed.emit()
	notify.emit("The board shuffles!", Color("ff8ff0"), "1f300")


func charm_xp_need(id: String) -> int:
	var lv := charm_lv(id)
	if lv <= 0 or lv >= Defs.CHARM_MAX_LV:
		return 0
	return Defs.CHARM_XP[lv - 1]


# ================================================================== boons

func _offer_draft() -> void:
	if run.pending <= 0 or not run.draft.is_empty():
		return
	run.pending -= 1
	run.rerolls = int(S.reroll)
	run.draft = _roll_boons(boon_choices())
	draft_ready.emit()


func _roll_boons(n: int) -> Array:
	var pool := []
	var weights := []
	var has_board: bool = active_cells().size() > 0 or life.capsules > 0
	for id in Defs.BOONS:
		var b: Dictionary = Defs.BOONS[id]
		if id in Defs.BOON_UNIQUE and id in run.boons:
			continue
		if b.get("board", false) and not has_board:
			continue
		var w: float = Defs.BOON_RARITY[b.r].w
		if b.r >= 2:
			w *= 1.0 + S.boonluck
		pool.append(id)
		weights.append(w)
	var out := []
	for _i in n:
		if pool.is_empty():
			break
		var total := 0.0
		for w in weights:
			total += w
		var x := rng.randf() * total
		for k in pool.size():
			x -= weights[k]
			if x <= 0.0:
				out.append(pool[k])
				pool.remove_at(k)
				weights.remove_at(k)
				break
	return out


func reroll_draft() -> bool:
	if run.draft.is_empty() or run.rerolls <= 0:
		return false
	run.rerolls -= 1
	run.draft = _roll_boons(run.draft.size())
	draft_ready.emit()
	return true


func pick_boon(i: int) -> void:
	if i < 0 or i >= run.draft.size():
		return
	var id: String = run.draft[i]
	run.boons.append(id)
	run.draft = []
	life.boons += 1
	recompute()
	var b: Dictionary = Defs.BOONS[id]
	notify.emit("Boon: %s" % b.name, Defs.BOON_RARITY[b.r].c, b.icon)
	board_changed.emit()
	changed.emit()
	_offer_draft()


func _best_boon_index() -> int:
	var best := 0
	var br := -1
	for i in run.draft.size():
		var r: int = Defs.BOONS[run.draft[i]].r
		if r > br:
			br = r
			best = i
	return best


# ================================================================== omens / stars / buffs

func _tick_omen(delta: float) -> void:
	if headless or run.trial == "dull":
		return
	if omen.id == "":
		if life.time < 240.0:
			return
		omen.timer -= delta
		if omen.timer <= 0.0:
			start_omen(Defs.OMEN_ORDER[rng.randi() % Defs.OMEN_ORDER.size()])
	else:
		omen.left -= delta
		if omen.left <= 0.0:
			omen.id = ""
			omen.timer = rng.randf_range(240.0, 420.0) / (1.0 + 0.2 * S.omen)
			life.omens += 1
			recompute()
			omen_changed.emit()


func start_omen(id: String) -> void:
	omen.id = id
	omen.dur = 90.0 * (1.0 + 0.2 * S.omen)
	omen.left = omen.dur
	recompute()
	var o: Dictionary = Defs.OMENS[id]
	notify.emit("%s: %s" % [o.name, o.desc], o.c, o.icon)
	omen_changed.emit()


func _tick_star(delta: float) -> void:
	if headless or run.trial == "dull":
		return
	if star.active:
		star.left -= delta
		if star.left <= 0.0:
			star.active = false
			star.timer = _star_interval()
		return
	if life.rolls < 60:
		return
	star.timer -= delta
	if star.timer <= 0.0:
		star.active = true
		star.left = 7.0
		star_spawned.emit()


func _star_interval() -> float:
	return rng.randf_range(110.0, 240.0) / (1.0 + 0.25 * S.star)


func catch_star() -> Dictionary:
	if not star.active:
		return {}
	star.active = false
	star.timer = _star_interval()
	life.stars += 1
	var m: float = 1.0 + S.star
	var roll_ := rng.randf()
	var out := {}
	if roll_ < 0.35:
		var amt: float = maxf(income_rate + N.log10(90.0 * m), cur.coins + N.log10(0.15 * m)) if not N.is_zero(income_rate) else N.log10(50.0 * m)
		_gain("coins", amt)
		out = {"text": "+%s Coins" % N.fmt(amt), "icon": "1fa99", "c": Color("ffc24a")}
	elif roll_ < 0.6:
		var g: float = maxf(gem_rate + N.log10(150.0 * m), N.log10(40.0 * m)) if not N.is_zero(gem_rate) else N.log10(40.0 * m)
		_gain("gems", g)
		out = {"text": "+%s Gems" % N.fmt(g), "icon": "1f48e", "c": Color("6fe3ff")}
	elif roll_ < 0.85:
		add_buff("star_luck", "Wish", "1f320", {"luck": 4.0}, 45.0 * m)
		out = {"text": "x4 Luck for %ds" % int(45.0 * m), "icon": "1f340", "c": Color("6ee7a8")}
	else:
		add_buff("star_chance", "Starlight Surge", "2728", {"chance": 1.5, "coin": 3.0}, 40.0 * m)
		out = {"text": "x1.5 charm fire chance and x3 Coins for %ds" % int(40.0 * m), "icon": "2728", "c": Color("ff9ce6")}
	notify.emit("Shooting star! " + out.text, out.c, out.icon)
	changed.emit()
	return out


func add_buff(id: String, name: String, icon: String, fx: Dictionary, dur: float) -> void:
	for b in buffs:
		if b.id == id:
			b.left = maxf(b.left, dur)
			b.dur = maxf(b.dur, dur)
			recompute()
			return
	buffs.append({"id": id, "name": name, "icon": icon, "fx": fx, "left": dur, "dur": dur})
	recompute()


# ================================================================== prestige

## Embers work like a running total: everything you earn this Ascension sets how
## many Embers you deserve, and a Reforge pays out the difference.
func ember_total() -> float:
	if N.is_zero(asc.coins) or asc.coins < REFORGE_REQ:
		return N.ZERO
	return _floor_log(REF_BASE + (asc.coins - REFORGE_REQ) / REF_DIV + S.ember)


func reforge_gain() -> float:
	if run.trial != "" or run.coins < REFORGE_REQ:
		return N.ZERO
	var g := N.sub(ember_total(), asc.embers)
	if g < -1.0e-6 or N.is_zero(g) or g < 0.0 - 1.0e-9:
		return N.ZERO
	return _floor_log(g)


## Coins needed this Ascension for the next whole Ember.
func next_ember_coins() -> float:
	var want := N.add(asc.embers, 0.0) if not N.is_zero(asc.embers) else 0.0
	want = maxf(want, 0.0)
	var target := N.log10(floorf(N.val(want)) + 1.0) if want < 15.0 else want + 1.0e-6
	return REFORGE_REQ + (target - REF_BASE - S.ember) * REF_DIV


static func _floor_log(g: float) -> float:
	if N.is_zero(g):
		return g
	if g < 0.0:
		return N.ZERO
	if g < 15.0:
		var v := floorf(pow(10.0, g) + 1.0e-6)
		return N.of(v)
	return g


func reforge() -> bool:
	var g := reforge_gain()
	if N.is_zero(g):
		return false
	_gain("embers", g)
	life.reforges += 1
	if life.fastest_reforge <= 0.0 or run.time < life.fastest_reforge:
		life.fastest_reforge = run.time
	_new_run("")
	income_rate = N.ZERO
	prestiged.emit("reforge")
	notify.emit("Reforged! +%s Embers" % N.fmt(g), Color("ff8a4c"), "1f525")
	changed.emit()
	board_changed.emit()
	save_game()
	return true


func forge_cost(id: String) -> float:
	var f: Dictionary = Defs.FORGE[id]
	var lv := int(forge.get(id, 0))
	return f.cost + lv * f.grow + 0.05 * lv * lv


func tree_owned(tree: Dictionary, id: String) -> int:
	return int(tree.get(id, 0))


func node_available(defs: Dictionary, tree: Dictionary, id: String) -> bool:
	var req: Array = defs[id].req
	if req.is_empty():
		return true
	for p in req:
		if int(tree.get(p, 0)) > 0:
			return true
	return false


func can_buy_forge(id: String) -> bool:
	var f: Dictionary = Defs.FORGE[id]
	return int(forge.get(id, 0)) < f.max and node_available(Defs.FORGE, forge, id) and cur.embers >= forge_cost(id) - 1.0e-9


func buy_forge(id: String) -> bool:
	if not can_buy_forge(id):
		return false
	cur.embers = N.sub(cur.embers, forge_cost(id))
	forge[id] = int(forge.get(id, 0)) + 1
	recompute()
	board_changed.emit()
	changed.emit()
	return true


func ember_glow_luck() -> float:
	if asc.is_empty() or N.is_zero(asc.embers) or asc.embers <= 0.0:
		return 0.0
	return EMBER_GLOW * maxf(asc.embers, 0.0)


func star_glow_luck() -> float:
	if life.is_empty() or N.is_zero(life.starlight) or life.starlight <= 0.0:
		return 0.0
	return STAR_GLOW * maxf(life.starlight, 0.0)


func ascend_unlocked() -> bool:
	return life.ascends > 0 or life.embers >= ASCEND_REQ - 1.0


func starlight_total() -> float:
	if N.is_zero(tr.embers) or tr.embers < ASCEND_REQ - 0.5:
		return N.ZERO
	return _floor_log(ASC_BASE + (tr.embers - ASCEND_REQ) / ASC_DIV + S.get("sgain", 0.0))


func ascend_gain() -> float:
	if run.trial != "" or asc.embers < ASCEND_REQ - 0.5:
		return N.ZERO
	var g := N.sub(starlight_total(), tr.starlight)
	if N.is_zero(g) or g < 0.0:
		return N.ZERO
	return _floor_log(g)


func ascend() -> bool:
	var g := ascend_gain()
	if N.is_zero(g):
		return false
	_gain("starlight", g)
	life.ascends += 1
	var keep := {}
	if stars.get("eternal", 0) > 0:
		for id in ["autobuy", "autocaps", "autoboon", "autoreforge", "clock"]:
			if forge.has(id):
				keep[id] = forge[id]
		# their parents too, so the tree stays connected
		if not keep.is_empty():
			keep["kindle"] = 1
	forge = keep
	cur.embers = N.ZERO
	asc = {"embers": N.ZERO, "coins": N.ZERO, "time": 0.0}
	_new_run("")
	income_rate = N.ZERO
	prestiged.emit("ascend")
	notify.emit("Ascended! +%s Starlight" % N.fmt(g), Color("8ff8ff"), "2b50")
	changed.emit()
	board_changed.emit()
	save_game()
	return true


func star_cost(id: String) -> float:
	var f: Dictionary = Defs.STARS[id]
	var lv := int(stars.get(id, 0))
	return f.cost + lv * f.grow + 0.02 * lv * lv


func can_buy_star(id: String) -> bool:
	var f: Dictionary = Defs.STARS[id]
	return int(stars.get(id, 0)) < f.max and node_available(Defs.STARS, stars, id) and cur.starlight >= star_cost(id) - 1.0e-9


func buy_star(id: String) -> bool:
	if not can_buy_star(id):
		return false
	cur.starlight = N.sub(cur.starlight, star_cost(id))
	stars[id] = int(stars.get(id, 0)) + 1
	recompute()
	board_changed.emit()
	changed.emit()
	return true


# ================================================================== trials

func trials_unlocked() -> bool:
	return S.trials > 0.0


func start_trial(id: String) -> void:
	if not trials_unlocked() or run.trial != "":
		return
	chaos_acc = 0.0
	_new_run(id)
	income_rate = N.ZERO
	prestiged.emit("trial")
	var t: Dictionary = Defs.TRIALS[id]
	notify.emit("Trial started: %s" % t.name, Color("ffc24a"), t.icon)
	changed.emit()
	board_changed.emit()


func leave_trial() -> void:
	if run.trial == "":
		return
	_new_run("")
	income_rate = N.ZERO
	prestiged.emit("trial")
	changed.emit()
	board_changed.emit()


func _complete_trial() -> void:
	var id: String = run.trial
	trials_done[id] = true
	var t: Dictionary = Defs.TRIALS[id]
	_new_run("")
	income_rate = N.ZERO
	notify.emit("Trial complete: %s! Reward: %s" % [t.name, t.rdesc], Color("ffc24a"), "1f3c6")
	prestiged.emit("trial_done")
	changed.emit()
	board_changed.emit()
	save_game()


# ================================================================== feats

func feat_progress(f: Dictionary) -> float:
	match f.type:
		"rolls": return life.rolls
		"best_tier": return life.best_tier
		"best_mut": return life.best_mut
		"best_combo": return life.best_combo
		"charms": return charms.size()
		"charm_lv":
			var m := 0
			for id in charms:
				m = maxi(m, int(charms[id].lv))
			return m
		"capsules": return life.capsules
		"run_coins": return maxf(life.best_run, 0.0)
		"reforges": return life.reforges
		"ascends": return life.ascends
		"trials": return trials_done.size()
		"stars": return life.stars
		"boons": return life.boons
		"omens": return life.omens
		"index": return index.size()
		"cells": return cells_open()
		"drops": return gear.get("drops", 0)
		"uniques": return gear.get("found", {}).size()
		"crafts": return gear.get("crafts", 0)
		"rift": return rifts.get("best", 0)
		"chain": return life.get("best_chain", 0)
		"transcends": return life.get("transcends", 0)
	return 0.0


func check_feats() -> void:
	var any := false
	for f in Defs.feats():
		if feats.has(f.id):
			continue
		if feat_progress(f) >= f.target:
			feats[f.id] = true
			any = true
			feat_unlocked.emit(f.id)
	if any:
		recompute()
		changed.emit()


# ================================================================== save

func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "saved_at": Time.get_unix_time_from_system(), "cur": cur,
		"run": run, "charms": charms, "board": board, "cells_bought": cells_bought, "forge": forge,
		"stars": stars, "trials_done": trials_done, "feats": feats, "index": index, "life": life,
		"asc": asc, "omen": omen, "star": {"timer": star.timer}, "buffs": buffs,
		"settings": settings, "seen": seen, "time": time, "income_rate": income_rate,
		"gem_rate": gem_rate, "gear": gear, "rift": rift, "rifts": rifts, "tr": tr, "aether": aether,
	}


func save_game() -> void:
	if headless:
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


func export_string() -> String:
	return "LF2:" + Marshalls.utf8_to_base64(JSON.stringify(to_dict()))


func import_string(s: String) -> bool:
	s = s.strip_edges()
	if not s.begins_with("LF2:"):
		return false
	var txt := Marshalls.base64_to_utf8(s.substr(4))
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		return false
	new_game()
	_apply_save(d, false)
	save_game()
	prestiged.emit("load")
	changed.emit()
	board_changed.emit()
	return true


func load_game() -> void:
	var path := SAVE_PATH
	if not FileAccess.file_exists(path):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY and FileAccess.file_exists(BACKUP_PATH):
		d = JSON.parse_string(FileAccess.get_file_as_string(BACKUP_PATH))
	if typeof(d) != TYPE_DICTIONARY:
		return
	_apply_save(d, true)


func _apply_save(d: Dictionary, offline: bool) -> void:
	_merge(cur, d.get("cur", {}))
	var r: Dictionary = d.get("run", {})
	_merge(run, r)
	for k in ["rolls", "best_tier", "boon_n", "pending", "rerolls", "snow", "momentum", "chronos", "best_combo", "chain", "burst", "next_burst"]:
		run[k] = int(run[k])
	var up := {}
	for k in run.up:
		if Defs.UPGRADES.has(k):
			up[k] = int(run.up[k])
	run.up = up
	run.boons = run.boons.filter(func(b): return Defs.BOONS.has(b))
	run.draft = run.draft.filter(func(b): return Defs.BOONS.has(b))
	var rec := []
	for t in run.recent:
		rec.append(int(t))
	run.recent = rec
	if run.trial != "" and not Defs.TRIALS.has(run.trial):
		run.trial = ""
	charms = {}
	var ch: Dictionary = d.get("charms", {"shamrock": {"lv": 1, "xp": 0}})
	for k in ch:
		if Defs.CHARMS.has(k):
			charms[k] = {"lv": int(ch[k].lv), "xp": int(ch[k].xp)}
	var b: Array = d.get("board", [])
	for i in mini(b.size(), board.size()):
		board[i] = b[i] if (b[i] is String and charms.has(b[i])) else ""
	cells_bought = int(d.get("cells_bought", 0))
	_load_gear(d.get("gear", {}))
	rift = d.get("rift", {})
	if not rift.is_empty():
		rift.tier = int(rift.tier)
	var rs: Dictionary = d.get("rifts", {})
	rifts.best = int(rs.get("best", 0))
	rifts.clears = int(rs.get("clears", 0))
	rifts.log = rs.get("log", [])
	rifts.found = rs.get("found", {})
	aether = _ints(d.get("aether", {}), Defs.AETHER)
	forge = _ints(d.get("forge", {}), Defs.FORGE)
	stars = _ints(d.get("stars", {}), Defs.STARS)
	trials_done = {}
	for k in d.get("trials_done", {}):
		if Defs.TRIALS.has(k):
			trials_done[k] = true
	feats = {}
	for k in d.get("feats", {}):
		feats[k] = true
	index = {}
	for k in d.get("index", {}):
		index[k] = true
	_merge(life, d.get("life", {}))
	var trd: Dictionary = d.get("tr", {})
	if trd.is_empty():
		tr = {"embers": life.embers, "starlight": life.starlight, "aether": N.ZERO}
	else:
		_merge(tr, trd)
	for k in ["rolls", "manual", "best_tier", "best_mut", "best_combo", "capsules", "reforges", "ascends", "stars", "boons", "omens", "fires", "free_rolls", "transcends", "best_chain", "bursts"]:
		life[k] = int(life[k])
	var lt := []
	for i in Defs.RARITIES.size():
		lt.append(int(life.tiers[i]) if i < life.tiers.size() else 0)
	life.tiers = lt
	var lm := []
	for i in Defs.MUTATIONS.size():
		lm.append(int(life.muts[i]) if i < life.muts.size() else 0)
	life.muts = lm
	_merge(asc, d.get("asc", {}))
	_merge(omen, d.get("omen", {}))
	if omen.id != "" and not Defs.OMENS.has(omen.id):
		omen.id = ""
	star.timer = float(d.get("star", {}).get("timer", 150.0))
	buffs = []
	for bf in d.get("buffs", []):
		if bf is Dictionary and bf.has("fx"):
			buffs.append(bf)
	_merge(settings, d.get("settings", {}))
	settings.reveal_min = int(settings.reveal_min)
	seen = d.get("seen", {})
	time = float(d.get("time", 0.0))
	income_rate = float(d.get("income_rate", N.ZERO))
	gem_rate = float(d.get("gem_rate", N.ZERO))
	recompute()
	if offline:
		var away: float = Time.get_unix_time_from_system() - float(d.get("saved_at", Time.get_unix_time_from_system()))
		_offline(clampf(away, 0.0, OFFLINE_CAP))


func _offline(away: float) -> void:
	if away < 60.0:
		return
	var eff := 0.5
	var rep := {"away": away, "coins": N.ZERO, "gems": N.ZERO, "rolls": 0, "best": -1, "found": []}
	if not N.is_zero(income_rate):
		rep.coins = income_rate + N.log10(away * eff)
		_gain("coins", rep.coins)
	if not N.is_zero(gem_rate):
		rep.gems = gem_rate + N.log10(away * eff)
		_gain("gems", rep.gems)
	var r := rps()
	if r > 0.0 and settings.auto_on:
		var n := r * away * eff
		rep.rolls = int(n)
		var odds := tier_odds(luck_log())
		for t in range(Defs.TOP, -1, -1):
			var expct: float = odds[t] * n
			var hits := 0
			if expct >= 1.0:
				hits = int(expct)
			elif rng.randf() < expct:
				hits = 1
			if hits > 0:
				life.tiers[t] += hits
				life.rolls += hits
				if rep.best < 0:
					rep.best = t
				if not index.has("%d:0" % t):
					index["%d:0" % t] = true
					rep.found.append(t)
				life.best_tier = maxi(life.best_tier, t)
	omen.left = minf(float(omen.left), 0.0) if omen.id != "" else 0.0
	if omen.id != "":
		omen.id = ""
	recompute()
	offline_report = rep


func _ints(from: Dictionary, defs: Dictionary) -> Dictionary:
	var out := {}
	for k in from:
		if defs.has(k):
			out[k] = int(from[k])
	return out


func _merge(into: Dictionary, from: Dictionary) -> void:
	for k in from:
		if into.has(k):
			into[k] = from[k]


func hard_reset() -> void:
	for p in [SAVE_PATH, BACKUP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var keep_settings := settings.duplicate()
	new_game()
	settings = keep_settings
	prestiged.emit("reset")
	changed.emit()
	board_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not headless:
		save_game()


# ================================================================== gear

func _new_gear() -> Dictionary:
	var eq := {}
	for sl in Gear.SLOTS:
		eq[sl] = {}
	return {"eq": eq, "bag": [], "runes": {}, "dust": 0, "uid": 0, "found": {}, "drops": 0, "crafts": 0}


func chain_mult() -> float:
	return 1.0 + 0.05 * pow(float(run.get("chain", 0)), 0.6) * (1.0 + S.get("chainpow", 0.0))


func chain_need() -> int:
	return 2 + int(run.get("chain", 0)) / 40


func gear_unlocked() -> bool:
	return life.best_tier >= GEAR_UNLOCK_TIER or gear.drops > 0


func _gear_stats(s: Dictionary) -> void:
	var twins := 0
	for sl in Gear.SLOTS:
		var it: Dictionary = gear.eq[sl]
		if it.is_empty():
			continue
		if it.get("uniq", "") == "twinfate":
			twins += 1
		var fx := Gear.item_fx(it)
		for k in fx:
			var v: float = fx[k]
			match k:
				"coin_per_charm":
					s.coin += N.log10(v) * active_cells().size()
				"omen_luck":
					if omen.get("id", "") != "":
						s.luck += N.log10(v)
				"boon_coin":
					s.coin += N.log10(v) * run.get("boons", []).size()
				"per_trial":
					s.luck += N.log10(v) * trials_done.size()
				"twin":
					pass
				_:
					_addfx(s, {k: v})
	if twins >= 2:
		s.luck += N.log10(Gear.UNIQUES.twinfate.fx.twin)


func gear_fx_total() -> Dictionary:
	## Sum of all equipped gear as display multipliers (for the Gear screen summary).
	var tot := {}
	for sl in Gear.SLOTS:
		var it: Dictionary = gear.eq[sl]
		if it.is_empty():
			continue
		var fx := Gear.item_fx(it)
		for k in fx:
			match k:
				"luck", "coin", "gem", "manual", "chance", "mut", "rps", "meter", "combo", "ember", "cd", "coin_per_charm", "omen_luck", "boon_coin", "rift", "again":
					tot[k] = tot.get(k, 1.0) * fx[k]
				_:
					tot[k] = tot.get(k, 0.0) + fx[k]
	return tot


func _next_uid() -> int:
	gear.uid = int(gear.uid) + 1
	return gear.uid


func _roll_drops(tier: int, manual: bool, new_tier: bool) -> void:
	if not gear_unlocked() or headless_nodrops:
		return
	var div := 1.0 if manual else maxf(1.0, rps())
	var p: float = ITEM_RATE * (1.0 + S.iqty) * (1.0 + 0.08 * tier) / div
	if new_tier and tier >= GEAR_UNLOCK_TIER:
		p = 1.0
	if rng.randf() < p:
		drop_item(tier)
	var pr: float = RUNE_RATE * (1.0 + S.runefind) * (1.0 + 0.05 * tier) / div
	if rng.randf() < pr:
		drop_rune()


var headless_nodrops := false


func drop_ilvl(tier: int) -> int:
	return clampi(int(round(tier * 3.2)) + rng.randi_range(-3, 3), 1, Gear.MAX_ILVL)


func drop_rarity(tier: int) -> int:
	var f: float = 1.0 + S.ifind
	var w := [55.0, 32.0 * f, 10.0 * pow(f, 1.2) * (1.0 + tier / 20.0), 0.3 * pow(f, 1.4) * (1.0 + tier / 15.0)]
	var tot := 0.0
	for x in w:
		tot += x
	var pick := rng.randf() * tot
	for i in w.size():
		pick -= w[i]
		if pick <= 0.0:
			return i
	return 0


func drop_item(tier: int, rarity: int = -1) -> Dictionary:
	var r := rarity if rarity >= 0 else drop_rarity(tier)
	var it := Gear.new_item(rng, drop_ilvl(tier), r, "", _next_uid())
	gear.drops = int(gear.drops) + 1
	if it.rarity == Gear.UNIQUE:
		gear.found[it.uniq] = true
	# auto-salvage
	var keep_better: bool = settings.get("salvage_keep_better", true)
	var thr: int = int(settings.get("salvage", -1))
	var better := keep_better and _is_upgrade(it)
	if (it.rarity <= thr and not better) or gear.bag.size() >= BAG_SIZE:
		gear.dust = int(gear.dust) + Gear.salvage_value(it)
		it["salvaged"] = true
	else:
		gear.bag.append(it)
	item_dropped.emit(it)
	gear_changed.emit()
	return it


func drop_rune(id: String = "", n: int = 1) -> void:
	if id == "":
		var tot := 0.0
		for k in Gear.RUNES:
			tot += Gear.RUNES[k].w
		var pick := rng.randf() * tot
		id = Gear.RUNE_ORDER[0]
		for k in Gear.RUNE_ORDER:
			pick -= Gear.RUNES[k].w
			if pick <= 0.0:
				id = k
				break
	gear.runes[id] = int(gear.runes.get(id, 0)) + n
	rune_dropped.emit(id, n)
	gear_changed.emit()


func _is_upgrade(it: Dictionary) -> bool:
	var sc := Gear.score(it)
	for sl in slots_for(it):
		var cur_it: Dictionary = gear.eq[sl]
		if cur_it.is_empty() or Gear.score(cur_it) < sc:
			return true
	return false


func slots_for(it: Dictionary) -> Array:
	var k := Gear.kind_of(it)
	if k == "ring":
		return ["ring1", "ring2"]
	return [k]


func find_item(uid: int) -> Dictionary:
	for it in gear.bag:
		if int(it.uid) == uid:
			return it
	for sl in Gear.SLOTS:
		if not gear.eq[sl].is_empty() and int(gear.eq[sl].uid) == uid:
			return gear.eq[sl]
	return {}


func equipped_slot(uid: int) -> String:
	for sl in Gear.SLOTS:
		if not gear.eq[sl].is_empty() and int(gear.eq[sl].uid) == uid:
			return sl
	return ""


func equip(uid: int, slot: String = "") -> bool:
	var it := find_item(uid)
	if it.is_empty() or equipped_slot(uid) != "":
		return false
	var options := slots_for(it)
	if slot == "" or not slot in options:
		slot = options[0]
		for sl in options:
			if gear.eq[sl].is_empty():
				slot = sl
				break
		if options.size() > 1 and not gear.eq[options[0]].is_empty() and not gear.eq[options[1]].is_empty():
			# replace the weaker ring
			slot = options[0] if Gear.score(gear.eq[options[0]]) <= Gear.score(gear.eq[options[1]]) else options[1]
	gear.bag.erase(it)
	var old: Dictionary = gear.eq[slot]
	if not old.is_empty():
		gear.bag.append(old)
	it.new = false
	gear.eq[slot] = it
	recompute()
	gear_changed.emit()
	changed.emit()
	return true


func unequip(slot: String) -> bool:
	var it: Dictionary = gear.eq[slot]
	if it.is_empty() or gear.bag.size() >= BAG_SIZE:
		return false
	gear.bag.append(it)
	gear.eq[slot] = {}
	recompute()
	gear_changed.emit()
	changed.emit()
	return true


func salvage(uid: int) -> int:
	var it := find_item(uid)
	if it.is_empty() or equipped_slot(uid) != "" or it.get("lock", false):
		return 0
	var v := Gear.salvage_value(it)
	gear.bag.erase(it)
	gear.dust = int(gear.dust) + v
	gear_changed.emit()
	return v


func salvage_all(max_rarity: int) -> int:
	var total := 0
	for it in gear.bag.duplicate():
		if it.rarity <= max_rarity and not it.get("lock", false):
			total += salvage(int(it.uid))
	return total


func buy_rune(id: String, n: int = 1) -> bool:
	var cost: int = Gear.RUNES[id].cost * n
	if int(gear.dust) < cost:
		return false
	gear.dust = int(gear.dust) - cost
	gear.runes[id] = int(gear.runes.get(id, 0)) + n
	gear_changed.emit()
	return true


func use_rune(id: String, uid: int) -> String:
	## Returns "" on failure (check Gear.can_use first) or the result text.
	var it := find_item(uid)
	if it.is_empty() or int(gear.runes.get(id, 0)) <= 0:
		return ""
	if Gear.can_use(id, it) != "":
		return ""
	gear.runes[id] = int(gear.runes[id]) - 1
	var res := Gear.apply_rune(rng, id, it)
	gear.crafts = int(gear.crafts) + 1
	recompute()
	gear_changed.emit()
	changed.emit()
	return res


func _load_gear(d: Dictionary) -> void:
	gear = _new_gear()
	if d.is_empty():
		return
	gear.dust = int(d.get("dust", 0))
	gear.uid = int(d.get("uid", 0))
	gear.drops = int(d.get("drops", 0))
	gear.crafts = int(d.get("crafts", 0))
	for k in d.get("runes", {}):
		if Gear.RUNES.has(k):
			gear.runes[k] = int(d.runes[k])
	for k in d.get("found", {}):
		gear.found[k] = true
	for raw in d.get("bag", []):
		var it := _clean_item(raw)
		if not it.is_empty():
			gear.bag.append(it)
	var eq: Dictionary = d.get("eq", {})
	for sl in Gear.SLOTS:
		gear.eq[sl] = _clean_item(eq.get(sl, {}))


func _clean_item(raw) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY or raw.is_empty() or not Gear.BASES.has(raw.get("base", "")):
		return {}
	var it: Dictionary = raw.duplicate(true)
	for k in ["uid", "rarity", "ilvl", "q"]:
		it[k] = int(it.get(k, 0))
	if it.rarity == Gear.UNIQUE and not Gear.UNIQUES.has(it.get("uniq", "")):
		return {}
	var mods := []
	for m in it.get("mods", []):
		if Gear.AFFIXES.has(m.get("a", "")):
			mods.append({"a": m.a, "t": clampi(int(m.get("t", 7)), 0, 7), "r": float(m.get("r", 0.5)), "lk": bool(m.get("lk", false))})
	it.mods = mods
	for k in ["corrupt", "lock", "new", "seventh"]:
		it[k] = bool(it.get(k, false))
	return it


# ================================================================== rifts

func rift_unlocked() -> bool:
	return gear_unlocked() and (life.best_tier >= RIFT_UNLOCK_TIER or int(rifts.get("clears", 0)) > 0)


static func rift_hp(t: int) -> float:
	## Total Coins (log10) you must earn inside the Rift to clear tier t.
	return 8.0 + t * 1.6 + pow(maxf(t - 30, 0.0), 1.35) * 0.5


static func rift_curses(t: int) -> Array:
	var out := []
	if t < 3:
		return out
	var n := 1 + (t - 3) / 5
	var keys: Array = Defs.CURSE_ORDER
	for i in n:
		out.append(keys[(t * 7 + i * 3) % keys.size()])
	return out


func start_rift(t: int) -> bool:
	if not rift_unlocked() or not rift.is_empty() or t < 1 or t > int(rifts.best) + 1:
		return false
	rift = {"tier": t, "hp": rift_hp(t), "dmg": N.ZERO, "left": RIFT_TIME, "dur": RIFT_TIME, "time": 0.0}
	recompute()
	notify.emit("Rift tier %d opened! Earn %s Coins in %d seconds." % [t, N.fmt(rift.hp), int(RIFT_TIME)], Color("b48cff"), "1f300")
	changed.emit()
	return true


func leave_rift() -> void:
	if rift.is_empty():
		return
	_end_rift(false)


func rift_progress() -> float:
	if rift.is_empty() or N.is_zero(rift.dmg):
		return 0.0
	return clampf(pow(10.0, rift.dmg - rift.hp), 0.0, 1.0)


func _tick_rift(delta: float) -> void:
	rift.left -= delta
	rift.time += delta
	if rift.dmg >= rift.hp:
		_end_rift(true)
	elif rift.left <= 0.0:
		_end_rift(false)


func _end_rift(success: bool) -> void:
	var t: int = int(rift.tier)
	var used: float = rift.time
	rift = {}
	var loot := []
	if success:
		rifts.best = maxi(int(rifts.best), t)
		rifts.clears = int(rifts.clears) + 1
		var entry := {"tier": t, "time": snappedf(used, 0.1), "date": Time.get_date_string_from_system()}
		rifts.log.append(entry)
		rifts.log.sort_custom(func(a, b): return a.tier > b.tier if a.tier != b.tier else a.time < b.time)
		if rifts.log.size() > 10:
			rifts.log.resize(10)
		var n := 1 + t / 8
		for i in n:
			var it := _rift_item(t)
			loot.append(it)
		for i in 1 + t / 5:
			drop_rune()
		if t >= 10 and rng.randf() < 0.25 + t * 0.01:
			drop_rune(["glory", "void", "bind", "fate"][rng.randi() % 4])
	recompute()
	rift_ended.emit(success, t, loot)
	changed.emit()


func _rift_item(t: int) -> Dictionary:
	var ilvl := clampi(25 + t * 3 + rng.randi_range(0, 4), 1, Gear.MAX_ILVL)
	var r := drop_rarity(t + 10)
	r = maxi(r, Gear.MAGIC)
	# rift-only uniques
	var ru := []
	for id in Gear.UNIQUES:
		if Gear.UNIQUES[id].get("rift", 0) > 0 and t >= Gear.UNIQUES[id].rift:
			ru.append(id)
	var it := {}
	if not ru.is_empty() and rng.randf() < 0.06 + 0.004 * t:
		it = Gear.make_unique(rng, ru[rng.randi() % ru.size()], ilvl, _next_uid())
		rifts.found[it.uniq] = true
	else:
		it = Gear.new_item(rng, ilvl, r, "", _next_uid())
	gear.drops = int(gear.drops) + 1
	if it.rarity == Gear.UNIQUE:
		gear.found[it.uniq] = true
	if gear.bag.size() < BAG_SIZE:
		gear.bag.append(it)
	else:
		gear.dust = int(gear.dust) + Gear.salvage_value(it)
		it["salvaged"] = true
	item_dropped.emit(it)
	gear_changed.emit()
	return it


# ================================================================== transcend

func transcend_unlocked() -> bool:
	return int(life.transcends) > 0 or tr.starlight >= TRANS_REQ - 1.0


func aether_total() -> float:
	if N.is_zero(tr.starlight) or tr.starlight < TRANS_REQ:
		return N.ZERO
	return _floor_log(0.3 + (tr.starlight - TRANS_REQ) / TRANS_DIV + S.again)


func transcend_gain() -> float:
	if run.trial != "" or not rift.is_empty():
		return N.ZERO
	var g := N.sub(aether_total(), tr.aether)
	if N.is_zero(g) or g < 0.0:
		return N.ZERO
	return _floor_log(g)


func transcend() -> bool:
	var g := transcend_gain()
	if N.is_zero(g):
		return false
	_gain("aether", g)
	tr.aether = N.add(tr.aether, g)
	life.transcends = int(life.transcends) + 1
	# the whole Ascension layer resets; Aether, charms, gear, trials, Index and feats stay
	var keep_auto := {}
	if aether.has("keepauto"):
		for id in ["autobuy", "autocaps", "autoboon", "autoreforge", "clock", "kindle"]:
			if forge.has(id):
				keep_auto[id] = forge[id]
	forge = keep_auto
	if not aether.has("keepstars"):
		stars = {}
	cur.embers = N.ZERO
	cur.starlight = N.ZERO
	asc = {"embers": N.ZERO, "coins": N.ZERO, "time": 0.0}
	var keep_a: float = tr.aether
	tr = {"embers": N.ZERO, "starlight": N.ZERO, "aether": keep_a}
	# keep Aether counted from lifetime Starlight: reset the tracker but remember aether paid
	tr.aether = N.ZERO
	life.trans_aether = N.add(life.get("trans_aether", N.ZERO), g)
	_new_run("")
	income_rate = N.ZERO
	prestiged.emit("transcend")
	notify.emit("Transcended! +%s Aether" % N.fmt(g), Color("ffffff"), "1f30c")
	changed.emit()
	board_changed.emit()
	save_game()
	return true


func aether_cost(id: String) -> float:
	var f: Dictionary = Defs.AETHER[id]
	var lv := int(aether.get(id, 0))
	return f.cost + lv * f.grow + 0.02 * lv * lv


func can_buy_aether(id: String) -> bool:
	var f: Dictionary = Defs.AETHER[id]
	return int(aether.get(id, 0)) < f.max and node_available(Defs.AETHER, aether, id) and cur.aether >= aether_cost(id) - 1.0e-9


func buy_aether(id: String) -> bool:
	if not can_buy_aether(id):
		return false
	cur.aether = N.sub(cur.aether, aether_cost(id))
	aether[id] = int(aether.get(id, 0)) + 1
	recompute()
	board_changed.emit()
	changed.emit()
	return true
