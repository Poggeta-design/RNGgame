class_name Gear
## Gear: item bases, affix pools with tiers, uniques, runes (crafting) and all item logic.
## Items are plain Dictionaries so they save as JSON:
## {uid, base, slot, rarity, ilvl, q (quality 0-20), imp: [mod], mods: [mod], uniq, name, corrupt, lock}
## A mod is {a: affix id, t: tier index (0 = best), r: roll 0..1, lk: locked (crafting)}

const RARITY := [
	{"name": "Normal", "c": Color("c8c8d4")},
	{"name": "Magic", "c": Color("6f9dff")},
	{"name": "Rare", "c": Color("ffd75a")},
	{"name": "Unique", "c": Color("ff8a3c")},
]
const NORMAL := 0
const MAGIC := 1
const RARE := 2
const UNIQUE := 3

const SLOTS := ["crown", "amulet", "relic", "talisman", "gloves", "ring1", "ring2", "boots"]
const SLOT_INFO := {
	"crown": {"name": "Crown", "icon": "1f451", "kind": "crown"},
	"amulet": {"name": "Amulet", "icon": "1f4ff", "kind": "amulet"},
	"relic": {"name": "Relic", "icon": "1f52e", "kind": "relic"},
	"talisman": {"name": "Talisman", "icon": "1f9ff", "kind": "talisman"},
	"gloves": {"name": "Gloves", "icon": "1f9e4", "kind": "gloves"},
	"ring1": {"name": "Ring", "icon": "1f48d", "kind": "ring"},
	"ring2": {"name": "Ring", "icon": "1f48d", "kind": "ring"},
	"boots": {"name": "Boots", "icon": "1f97e", "kind": "boots"},
}
const KINDS := ["crown", "amulet", "relic", "talisman", "gloves", "ring", "boots"]

## Item levels at which each affix tier unlocks (index 0 = tier 1, the best).
const TIER_ILVL := [84, 70, 56, 44, 32, 20, 10, 1]
## Share of the affix's top value each tier reaches (log-share for multipliers).
const TIER_SHARE := [1.0, 0.78, 0.6, 0.45, 0.33, 0.23, 0.15, 0.09]
const MAX_ILVL := 100
const MAX_QUALITY := 20

## Bases. lvl = minimum item level to drop. imp = implicit {stat: [min, max]} using the same kinds as affixes.
const BASES := {
	"circlet": {"name": "Tin Circlet", "kind": "crown", "lvl": 1, "icon": "1f451", "imp": {"luck": [1.04, 1.08]}},
	"diadem": {"name": "Silver Diadem", "kind": "crown", "lvl": 30, "icon": "1f451", "imp": {"luck": [1.12, 1.2]}},
	"starcrown": {"name": "Starforged Crown", "kind": "crown", "lvl": 65, "icon": "1f451", "imp": {"luck": [1.25, 1.4]}},
	"pendant": {"name": "Copper Pendant", "kind": "amulet", "lvl": 1, "icon": "1f4ff", "imp": {"coin": [1.3, 1.6]}},
	"locket": {"name": "Gilded Locket", "kind": "amulet", "lvl": 28, "icon": "1f4ff", "imp": {"coin": [2.0, 3.0]}},
	"talon": {"name": "Dragon Talon", "kind": "amulet", "lvl": 62, "icon": "1f4ff", "imp": {"coin": [4.0, 6.0]}},
	"rune": {"name": "Carved Rune", "kind": "relic", "lvl": 1, "icon": "1f52e", "imp": {"power": [0.03, 0.06]}},
	"orb": {"name": "Seer's Orb", "kind": "relic", "lvl": 30, "icon": "1f52e", "imp": {"power": [0.08, 0.12]}},
	"heartstone": {"name": "Heartstone", "kind": "relic", "lvl": 66, "icon": "1f52e", "imp": {"power": [0.15, 0.22]}},
	"token": {"name": "Wooden Token", "kind": "talisman", "lvl": 1, "icon": "1f9ff", "imp": {"meter": [1.05, 1.12]}},
	"idol": {"name": "Jade Idol", "kind": "talisman", "lvl": 30, "icon": "1f9ff", "imp": {"meter": [1.15, 1.3]}},
	"sigil": {"name": "Astral Sigil", "kind": "talisman", "lvl": 64, "icon": "1f9ff", "imp": {"meter": [1.35, 1.6]}},
	"mitts": {"name": "Cloth Mitts", "kind": "gloves", "lvl": 1, "icon": "1f9e4", "imp": {"manual": [1.2, 1.5]}},
	"gauntlets": {"name": "Brass Gauntlets", "kind": "gloves", "lvl": 30, "icon": "1f9e4", "imp": {"manual": [1.6, 2.2]}},
	"grips": {"name": "Fateweave Grips", "kind": "gloves", "lvl": 64, "icon": "1f9e4", "imp": {"manual": [2.5, 3.5]}},
	"band": {"name": "Iron Band", "kind": "ring", "lvl": 1, "icon": "1f48d", "imp": {"chance": [1.03, 1.06]}},
	"opal": {"name": "Opal Ring", "kind": "ring", "lvl": 15, "icon": "1f48d", "imp": {"mut": [1.1, 1.25]}},
	"moonstone": {"name": "Moonstone Ring", "kind": "ring", "lvl": 35, "icon": "1f48d", "imp": {"gem": [1.3, 1.7]}},
	"voidring": {"name": "Void Ring", "kind": "ring", "lvl": 70, "icon": "1f48d", "imp": {"luck": [1.1, 1.18]}},
	"sandals": {"name": "Sandals", "kind": "boots", "lvl": 1, "icon": "1f97e", "imp": {"rps": [1.02, 1.04]}},
	"striders": {"name": "Leather Striders", "kind": "boots", "lvl": 30, "icon": "1f97e", "imp": {"rps": [1.05, 1.08]}},
	"skyboots": {"name": "Skywalkers", "kind": "boots", "lvl": 66, "icon": "1f97e", "imp": {"rps": [1.08, 1.12]}},
}

## Affixes. kind: mul = multiplier (top = best tier-1 max), add = additive amount, cond = conditional multiplier.
## kinds limits which item kinds can roll it (empty = all). w = weight. g = group (one per item).
## pre/suf name used for Magic item names.
const AFFIXES := {
	# ---------------- prefixes
	"p_luck": {"type": "pre", "stat": "luck", "kind": "mul", "top": 2.5, "w": 100, "name": "Lucky", "text": "x{v} Luck"},
	"p_coin": {"type": "pre", "stat": "coin", "kind": "mul", "top": 60.0, "w": 100, "name": "Gilded", "text": "x{v} Coins"},
	"p_gem": {"type": "pre", "stat": "gem", "kind": "mul", "top": 20.0, "w": 80, "name": "Glittering", "text": "x{v} Gems"},
	"p_manual": {"type": "pre", "stat": "manual", "kind": "mul", "top": 10.0, "w": 60, "name": "Deft", "text": "x{v} Luck on rolls you make yourself",
		"kinds": ["gloves", "ring", "amulet", "crown"]},
	"p_hybrid": {"type": "pre", "stat": "hybrid", "kind": "mul", "top": 1.8, "w": 50, "name": "Fortunate", "text": "x{v} Luck and x{v2} Coins"},
	"p_power": {"type": "pre", "stat": "power", "kind": "add", "top": 0.4, "w": 70, "name": "Empowered", "text": "+{p} charm power",
		"kinds": ["relic", "talisman", "amulet", "ring"]},
	"p_tag_nature": {"type": "pre", "stat": "tag:nature", "kind": "add", "top": 0.8, "w": 25, "g": "tag", "name": "Verdant", "text": "+{p} power for Nature charms"},
	"p_tag_gold": {"type": "pre", "stat": "tag:gold", "kind": "add", "top": 0.8, "w": 25, "g": "tag", "name": "Golden", "text": "+{p} power for Gold charms"},
	"p_tag_fire": {"type": "pre", "stat": "tag:fire", "kind": "add", "top": 0.8, "w": 25, "g": "tag", "name": "Blazing", "text": "+{p} power for Fire charms"},
	"p_tag_arcane": {"type": "pre", "stat": "tag:arcane", "kind": "add", "top": 0.8, "w": 25, "g": "tag", "name": "Arcane", "text": "+{p} power for Arcane charms"},
	"p_tag_void": {"type": "pre", "stat": "tag:void", "kind": "add", "top": 0.8, "w": 25, "g": "tag", "name": "Abyssal", "text": "+{p} power for Void charms"},
	"p_tag_time": {"type": "pre", "stat": "tag:time", "kind": "add", "top": 0.8, "w": 25, "g": "tag", "name": "Timeless", "text": "+{p} power for Time charms"},
	"p_percharm": {"type": "pre", "stat": "coin_per_charm", "kind": "cond", "top": 1.35, "w": 40, "name": "Collector's", "text": "x{v} Coins for each charm on your board"},
	"p_ember": {"type": "pre", "stat": "ember", "kind": "mul", "top": 1.8, "w": 40, "name": "Smouldering", "text": "x{v} Embers from Reforging",
		"kinds": ["relic", "amulet", "crown", "talisman"]},
	"p_omen": {"type": "pre", "stat": "omen_luck", "kind": "cond", "top": 12.0, "w": 40, "name": "Ominous", "text": "x{v} Luck while an Omen is active"},
	"p_boon": {"type": "pre", "stat": "boon_coin", "kind": "cond", "top": 1.25, "w": 40, "name": "Blessed", "text": "x{v} Coins for each boon you hold"},
	# ---------------- suffixes
	"s_chance": {"type": "suf", "stat": "chance", "kind": "mul", "top": 1.6, "w": 90, "name": "of Sparks", "text": "x{v} charm fire chance"},
	"s_mut": {"type": "suf", "stat": "mut", "kind": "mul", "top": 4.0, "w": 80, "name": "of Mutation", "text": "x{v} mutation chance"},
	"s_rps": {"type": "suf", "stat": "rps", "kind": "mul", "top": 1.25, "w": 70, "name": "of Haste", "text": "x{v} auto-roll speed",
		"kinds": ["boots", "gloves", "ring", "talisman"]},
	"s_cd": {"type": "suf", "stat": "cd", "kind": "red", "top": 0.3, "w": 50, "name": "of Quickness", "text": "-{p} cooldown on rolls you make yourself",
		"kinds": ["gloves", "boots", "ring"]},
	"s_meter": {"type": "suf", "stat": "meter", "kind": "mul", "top": 2.5, "w": 70, "name": "of Boons", "text": "x{v} boon meter speed"},
	"s_combo": {"type": "suf", "stat": "combo", "kind": "mul", "top": 3.0, "w": 60, "name": "of Chains", "text": "x{v} combo bonus"},
	"s_ifind": {"type": "suf", "stat": "ifind", "kind": "add", "top": 0.6, "w": 60, "name": "of Plunder", "text": "+{p} rarity of items found"},
	"s_iqty": {"type": "suf", "stat": "iqty", "kind": "add", "top": 0.4, "w": 50, "name": "of Bounty", "text": "+{p} chance to find items"},
	"s_rune": {"type": "suf", "stat": "runefind", "kind": "add", "top": 0.6, "w": 45, "name": "of Runes", "text": "+{p} chance to find runes"},
	"s_star": {"type": "suf", "stat": "star", "kind": "add", "top": 0.8, "w": 40, "name": "of Comets", "text": "+{p} more shooting stars and star rewards"},
	"s_free": {"type": "suf", "stat": "loop", "kind": "add", "top": 0.06, "w": 30, "name": "of Echoes", "text": "{p} chance for a free extra roll"},
	"s_double": {"type": "suf", "stat": "double", "kind": "add", "top": 0.08, "w": 30, "name": "of Twins", "text": "{p} chance for charms to fire twice",
		"kinds": ["relic", "talisman", "ring", "amulet"]},
	"s_blessed": {"type": "suf", "stat": "blessed", "kind": "add", "top": 0.03, "w": 25, "name": "of Miracles", "text": "{p} chance for a roll to jump up 3 rarities"},
	"s_rift": {"type": "suf", "stat": "rift", "kind": "mul", "top": 30.0, "w": 40, "name": "of Riftbreaking", "text": "x{v} damage in Rifts"},
	"s_omen": {"type": "suf", "stat": "omen", "kind": "add", "top": 1.5, "w": 30, "name": "of Portents", "text": "+{p} Omen frequency and length"},
}

## Corrupted implicits, granted by the Void rune.
const CORRUPT_IMPS := [
	{"luck": [1.5, 3.0]}, {"coin": [20.0, 100.0]}, {"chance": [1.08, 1.15]}, {"mut": [1.5, 2.5]},
	{"meter": [1.3, 1.6]}, {"power": [0.1, 0.2]}, {"ifind": [0.2, 0.4]}, {"double": [0.02, 0.04]},
	{"blessed": [0.005, 0.01]}, {"floor": [1.0, 1.0]},
]

## Uniques: fixed base, fixed mod ranges (stat: [min,max]) and a special line.
const UNIQUES := {
	"gambler": {"name": "The Gambler's Last Coin", "base": "locket", "lvl": 20, "mods": {"coin": [30.0, 80.0]},
		"fx": {"stakes": 1.0}, "special": "Rolls below Rare pay nothing. Rolls of Rare or better pay x12 more.", "lore": "Heads I win. Tails, I flip again."},
	"sevenstars": {"name": "Crown of Seven Stars", "base": "diadem", "lvl": 30, "mods": {"luck": [1.4, 1.8]},
		"fx": {"sevens": 7.0}, "special": "Every 7th roll pays x7 Coins.", "lore": "Seven lights, one crown."},
	"ouroboros": {"name": "Ouroboros Band", "base": "band", "lvl": 25, "mods": {"chance": [1.05, 1.12]},
		"fx": {"loop": 0.08}, "special": "8% chance for a free extra roll.", "lore": "It ends where it began."},
	"mirrorhands": {"name": "Mirrorglass Gauntlets", "base": "gauntlets", "lvl": 35, "mods": {"manual": [3.0, 6.0]},
		"fx": {"double": 0.15}, "special": "Charms have a 15% chance to fire twice.", "lore": "Every gesture, twice."},
	"forgeheart": {"name": "Heart of the Forge", "base": "heartstone", "lvl": 60, "mods": {"power": [0.3, 0.5]},
		"fx": {"ember": 2.0}, "special": "x2 Embers from Reforging.", "lore": "Still warm."},
	"fatebinder": {"name": "Fatebinder", "base": "idol", "lvl": 40, "mods": {"meter": [1.2, 1.5]},
		"fx": {"floor": 1.0}, "special": "Your lowest possible rarity is one tier higher.", "lore": "No thread falls below the knot."},
	"comet": {"name": "Boots of the Comet", "base": "striders", "lvl": 30, "mods": {"rps": [1.3, 1.5]},
		"fx": {"star": 1.0}, "special": "Shooting stars come twice as often and give more.", "lore": "Leave a trail."},
	"storm": {"name": "Eye of the Storm", "base": "orb", "lvl": 45, "mods": {"combo": [2.0, 3.5]},
		"fx": {"blessed": 0.03}, "special": "3% chance for a roll to jump up 3 rarities.", "lore": "Calm, at the centre."},
	"midas": {"name": "Midas Loop", "base": "moonstone", "lvl": 40, "mods": {"gem": [2.0, 4.0]},
		"fx": {"tag:gold": 1.0}, "special": "Gold charms have +100% power.", "lore": "Everything it touches."},
	"voidheart": {"name": "Voidheart", "base": "talon", "lvl": 70, "mods": {"mut": [4.0, 8.0], "luck": [1.3, 1.6]},
		"fx": {}, "special": "x4 to x8 mutation chance.", "lore": "It hums in the dark."},
	"hourglass": {"name": "Sands of Patience", "base": "sigil", "lvl": 65, "mods": {"meter": [1.2, 1.4]},
		"fx": {"compound": 1.0}, "special": "Coins grow by 15% for every minute of your run.", "lore": "Wait. Then wait more."},
	"prism": {"name": "Prism Diadem", "base": "starcrown", "lvl": 70, "mods": {"meter": [1.5, 2.0], "luck": [1.3, 1.6]},
		"fx": {"choices": 1.0}, "special": "+1 boon to choose from.", "lore": "One light, many paths."},
	"seeker": {"name": "Seeker's Grasp", "base": "mitts", "lvl": 10, "mods": {"manual": [4.0, 7.0], "cd": [0.6, 0.7]},
		"fx": {}, "special": "Huge Luck and speed on rolls you make yourself.", "lore": "Fortune favours the hand that reaches."},
	"treads": {"name": "Cartographer's Treads", "base": "sandals", "lvl": 15, "mods": {"rps": [1.05, 1.1]},
		"fx": {"ifind": 1.0, "iqty": 0.5}, "special": "+100% rarity and +50% chance of items found.", "lore": "Every road leads to treasure."},
	"infinity": {"name": "Shard of Infinity", "base": "rune", "lvl": 80, "mods": {"power": [0.1, 0.2]},
		"fx": {"per_trial": 1.5}, "special": "x1.5 Luck for every Trial you have completed.", "lore": "A splinter of the last rarity."},
	"twinfate": {"name": "Twin Fates", "base": "opal", "lvl": 50, "mods": {"luck": [1.3, 1.6]},
		"fx": {"twin": 3.0}, "special": "x3 Luck if you wear two Twin Fates.", "lore": "Two halves of one promise."},
	# ---- Rift-only uniques ("rift" = lowest Rift tier that can drop it)
	"riftwalker": {"name": "Riftwalker's Stride", "base": "skyboots", "lvl": 1, "rift": 5, "mods": {"rps": [1.2, 1.4]},
		"fx": {"rift": 100.0}, "special": "x100 damage in Rifts.", "lore": "The walls between worlds are thin here."},
	"curseeater": {"name": "Curse Eater", "base": "talon", "lvl": 1, "rift": 12, "mods": {"coin": [20.0, 60.0]},
		"fx": {"curseward": 0.5}, "special": "Rift curses are 50% weaker.", "lore": "It grows fat on misfortune."},
	"chainloop": {"name": "Chain of Infinity", "base": "voidring", "lvl": 1, "rift": 20, "mods": {"combo": [2.0, 3.0]},
		"fx": {"chainx": 1.0}, "special": "Your chain grows twice as fast.", "lore": "Every link holds the next."},
	"aetherlens": {"name": "Aether Lens", "base": "starcrown", "lvl": 1, "rift": 30, "mods": {"luck": [1.5, 2.2]},
		"fx": {"again": 3.0}, "special": "x3 Aether from Transcending.", "lore": "See what lies past the stars."},
}

## Runes: crafting currency. cost = Dust price at the bench.
const RUNES := {
	"kindle": {"name": "Rune of Kindling", "icon": "1f56f", "cost": 4, "w": 30, "desc": "Turns a Normal item into a Magic item with 1 or 2 affixes."},
	"flux": {"name": "Rune of Flux", "icon": "1f504", "cost": 3, "w": 30, "desc": "Rerolls all affixes on a Magic item."},
	"growth": {"name": "Rune of Growth", "icon": "1f331", "cost": 3, "w": 26, "desc": "Adds an affix to a Magic item with only one."},
	"ascend": {"name": "Rune of Ascendance", "icon": "2b06", "cost": 12, "w": 12, "desc": "Turns a Magic item into a Rare item and adds an affix."},
	"chaos": {"name": "Rune of Chaos", "icon": "1f300", "cost": 14, "w": 10, "desc": "Rerolls a Rare item with 4 to 6 new affixes. Locked affixes stay."},
	"glory": {"name": "Rune of Glory", "icon": "1f31f", "cost": 60, "w": 2.5, "desc": "Adds a new affix to a Rare item."},
	"erase": {"name": "Rune of Erasure", "icon": "1f9f9", "cost": 18, "w": 8, "desc": "Removes a random affix. Locked affixes stay."},
	"fate": {"name": "Rune of Fate", "icon": "1f3b2", "cost": 30, "w": 5, "desc": "Rerolls the values of every affix within their tiers."},
	"cleanse": {"name": "Rune of Cleansing", "icon": "1f4a7", "cost": 2, "w": 20, "desc": "Strips a Magic or Rare item back to Normal."},
	"polish": {"name": "Polishing Stone", "icon": "1faa8", "cost": 5, "w": 22, "desc": "Adds 1 to 5% quality, up to 20%. Quality strengthens every mod."},
	"bind": {"name": "Rune of Binding", "icon": "1f512", "cost": 45, "w": 3, "desc": "Locks a random unlocked affix so Chaos and Erasure leave it alone. One lock per item."},
	"void": {"name": "Rune of the Void", "icon": "1f573", "cost": 80, "w": 1.5, "desc": "Corrupts the item. Unpredictable: a powerful corrupted implicit, an upgraded tier, a 7th affix, or nothing. Corrupted items can't be crafted again."},
}
const RUNE_ORDER := ["kindle", "flux", "growth", "ascend", "chaos", "glory", "erase", "fate", "cleanse", "polish", "bind", "void"]

const RARE_A := ["Doom", "Storm", "Grim", "Star", "Fate", "Rune", "Gloom", "Ember", "Void", "Dusk", "Dawn", "Soul", "Hex", "Wraith", "Gold", "Dread", "Mind", "Bone", "Sky", "Thorn", "Glyph", "Moon", "Sun", "Ash"]
const RARE_B := {
	"crown": ["Crest", "Halo", "Visage", "Brow", "Coronet"],
	"amulet": ["Charm", "Heart", "Torc", "Locket", "Beads"],
	"relic": ["Core", "Eye", "Idol", "Shard", "Relic"],
	"talisman": ["Totem", "Ward", "Fetish", "Sigil", "Mark"],
	"gloves": ["Grasp", "Touch", "Fist", "Palm", "Clutch"],
	"ring": ["Loop", "Coil", "Band", "Circle", "Knot"],
	"boots": ["Stride", "Tread", "Spur", "Trail", "Step"],
}


# ================================================================== helpers

static func base_of(it: Dictionary) -> Dictionary:
	return BASES[it.base]


static func kind_of(it: Dictionary) -> String:
	return BASES[it.base].kind


static func max_tier_for(ilvl: int) -> int:
	## Returns the best tier index this item level can roll.
	for i in TIER_ILVL.size():
		if ilvl >= TIER_ILVL[i]:
			return i
	return TIER_ILVL.size() - 1


static func affix_range(aid: String, t: int) -> Array:
	var a: Dictionary = AFFIXES[aid]
	var share: float = TIER_SHARE[t]
	var top: float = a.top
	match a.kind:
		"mul", "cond":
			var hi := pow(top, share)
			var lo := pow(top, share * 0.72)
			return [lo, hi]
		"red":
			return [top * share * 0.65, top * share]
		_:
			return [top * share * 0.65, top * share]


static func mod_value(m: Dictionary, q: int) -> float:
	var rg := affix_range(m.a, m.t)
	var v: float = lerpf(rg[0], rg[1], m.r)
	return _qual(AFFIXES[m.a].kind, v, q)


static func _qual(kind: String, v: float, q: int) -> float:
	var k := 1.0 + q / 100.0
	match kind:
		"mul", "cond":
			return pow(v, k)
		"red":
			return minf(v * k, 0.6)
		"cdmul":
			return pow(v, k)
		_:
			return v * k


static func imp_value(imp: Dictionary, q: int) -> float:
	var rg: Array = imp.rg
	var v: float = lerpf(rg[0], rg[1], imp.r)
	return _qual(_stat_kind(imp.s), v, q)


static func _stat_kind(stat: String) -> String:
	match stat:
		"luck", "coin", "gem", "manual", "chance", "mut", "rps", "meter", "combo", "ember":
			return "mul"
		"cd":
			return "cdmul"
	return "add"


# ================================================================== generation

static func roll_base(rng: RandomNumberGenerator, ilvl: int, kind: String = "") -> String:
	var pool := []
	for id in BASES:
		var b: Dictionary = BASES[id]
		if b.lvl <= ilvl and (kind == "" or b.kind == kind):
			pool.append(id)
	if pool.is_empty():
		return "circlet"
	# newer bases are a bit more common at high ilvl
	var best := ""
	var best_w := -1.0
	for id in pool:
		var w: float = rng.randf() * (1.0 + BASES[id].lvl / 60.0)
		if w > best_w:
			best_w = w
			best = id
	return best


static func new_item(rng: RandomNumberGenerator, ilvl: int, rarity: int, kind: String = "", uid: int = 0) -> Dictionary:
	ilvl = clampi(ilvl, 1, MAX_ILVL)
	if rarity == UNIQUE:
		var u := roll_unique(rng, ilvl, kind)
		if u != "":
			return make_unique(rng, u, ilvl, uid)
		rarity = RARE
	var base := roll_base(rng, ilvl, kind)
	var it := {"uid": uid, "base": base, "rarity": NORMAL, "ilvl": ilvl, "q": 0, "imp": [], "mods": [],
		"uniq": "", "name": "", "corrupt": false, "lock": false, "new": true}
	var b: Dictionary = BASES[base]
	for s in b.imp:
		it.imp.append({"s": s, "rg": b.imp[s], "r": rng.randf()})
	if rarity >= MAGIC:
		it.rarity = MAGIC
		add_mod(rng, it)
		if rng.randf() < 0.55:
			add_mod(rng, it)
	if rarity >= RARE:
		it.rarity = RARE
		var target := 3 + (1 if rng.randf() < 0.6 else 0) + (1 if rng.randf() < 0.35 else 0) + (1 if rng.randf() < 0.15 else 0)
		while it.mods.size() < target:
			if not add_mod(rng, it):
				break
	rename(rng, it)
	return it


static func roll_unique(rng: RandomNumberGenerator, ilvl: int, kind: String = "") -> String:
	var pool := []
	for id in UNIQUES:
		var u: Dictionary = UNIQUES[id]
		if u.lvl <= ilvl and u.get("rift", 0) == 0 and (kind == "" or BASES[u.base].kind == kind):
			pool.append(id)
	if pool.is_empty():
		return ""
	return pool[rng.randi() % pool.size()]


static func make_unique(rng: RandomNumberGenerator, uid_name: String, ilvl: int, uid: int = 0) -> Dictionary:
	var u: Dictionary = UNIQUES[uid_name]
	var b: Dictionary = BASES[u.base]
	var it := {"uid": uid, "base": u.base, "rarity": UNIQUE, "ilvl": ilvl, "q": 0, "imp": [], "mods": [],
		"uniq": uid_name, "name": u.name, "corrupt": false, "lock": false, "new": true, "urolls": {}}
	for s in b.imp:
		it.imp.append({"s": s, "rg": b.imp[s], "r": rng.randf()})
	for s in u.mods:
		it.urolls[s] = rng.randf()
	return it


static func count_type(it: Dictionary, type: String) -> int:
	var n := 0
	for m in it.mods:
		if AFFIXES[m.a].type == type:
			n += 1
	return n


static func limits(it: Dictionary) -> Array:
	## [max prefixes, max suffixes]
	if it.rarity == MAGIC:
		return [1, 1]
	if it.rarity == RARE:
		return [3, 3]
	return [0, 0]


static func add_mod(rng: RandomNumberGenerator, it: Dictionary, force_type: String = "") -> bool:
	var lim := limits(it)
	var can_pre: bool = count_type(it, "pre") < lim[0]
	var can_suf: bool = count_type(it, "suf") < lim[1]
	if it.get("seventh", false):
		can_pre = can_pre or count_type(it, "pre") < 4
		can_suf = can_suf or count_type(it, "suf") < 4
		if it.mods.size() >= 7:
			return false
	if force_type == "pre":
		can_suf = false
	elif force_type == "suf":
		can_pre = false
	if not can_pre and not can_suf:
		return false
	var kind := kind_of(it)
	var taken := {}
	var groups := {}
	for m in it.mods:
		taken[m.a] = true
		var g: String = AFFIXES[m.a].get("g", "")
		if g != "":
			groups[g] = true
	var pool := []
	var total := 0.0
	for aid in AFFIXES:
		var a: Dictionary = AFFIXES[aid]
		if taken.has(aid):
			continue
		if a.type == "pre" and not can_pre:
			continue
		if a.type == "suf" and not can_suf:
			continue
		if a.has("kinds") and not kind in a.kinds:
			continue
		if a.get("g", "") != "" and groups.has(a.g):
			continue
		pool.append(aid)
		total += a.w
	if pool.is_empty():
		return false
	var pick := rng.randf() * total
	var chosen: String = pool[0]
	for aid in pool:
		pick -= AFFIXES[aid].w
		if pick <= 0.0:
			chosen = aid
			break
	it.mods.append({"a": chosen, "t": roll_tier(rng, it.ilvl), "r": rng.randf(), "lk": false})
	_sort_mods(it)
	return true


static func roll_tier(rng: RandomNumberGenerator, ilvl: int) -> int:
	## Higher tiers are rarer: weight doubles for each tier you go down.
	var best := max_tier_for(ilvl)
	var total := 0.0
	var ws := []
	for t in range(best, TIER_ILVL.size()):
		var w := pow(1.9, t - best)
		ws.append([t, w])
		total += w
	var pick := rng.randf() * total
	for e in ws:
		pick -= e[1]
		if pick <= 0.0:
			return e[0]
	return TIER_ILVL.size() - 1


static func _sort_mods(it: Dictionary) -> void:
	it.mods.sort_custom(func(a, b):
		var ta: String = AFFIXES[a.a].type
		var tb: String = AFFIXES[b.a].type
		if ta != tb:
			return ta == "pre"
		return a.t < b.t)


static func rename(rng: RandomNumberGenerator, it: Dictionary) -> void:
	var bn: String = BASES[it.base].name
	match it.rarity:
		NORMAL:
			it.name = bn
		MAGIC:
			var pre := ""
			var suf := ""
			for m in it.mods:
				if AFFIXES[m.a].type == "pre":
					pre = AFFIXES[m.a].name + " "
				else:
					suf = " " + AFFIXES[m.a].name
			it.name = pre + bn + suf
		RARE:
			var list: Array = RARE_B[kind_of(it)]
			it.name = "%s %s" % [RARE_A[rng.randi() % RARE_A.size()], list[rng.randi() % list.size()]]


# ================================================================== stats

## Every stat line of an item as [{s: stat, v: value, kind}], used for both fx and tooltips.
static func lines(it: Dictionary) -> Array:
	var out := []
	var q: int = it.q
	for imp in it.imp:
		out.append({"s": imp.s, "v": imp_value(imp, q), "imp": true})
	if it.rarity == UNIQUE:
		var u: Dictionary = UNIQUES[it.uniq]
		for s in u.mods:
			var rg: Array = u.mods[s]
			var v := lerpf(rg[0], rg[1], it.urolls.get(s, 0.5))
			out.append({"s": s, "v": _qual(_stat_kind(s), v, q)})
	for m in it.mods:
		var a: Dictionary = AFFIXES[m.a]
		out.append({"s": a.stat, "v": mod_value(m, q), "a": m.a, "t": m.t})
	return out


## The item's contribution as an fx dict for Game._addfx (plus conditional keys Game handles).
static func item_fx(it: Dictionary) -> Dictionary:
	var fx := {}
	for l in lines(it):
		var s: String = l.s
		var v: float = l.v
		match s:
			"hybrid":
				_mulfx(fx, "luck", v)
				_mulfx(fx, "coin", pow(v, 2.5))
			"luck", "coin", "gem", "manual", "chance", "mut", "rps", "meter", "combo", "ember", "cd":
				_mulfx(fx, s, v if s != "cd" or l.has("imp") or not l.has("a") else 1.0 - v)
			"rift":
				_mulfx(fx, s, v)
			"coin_per_charm", "omen_luck", "boon_coin":
				_mulfx(fx, s, v)
			_:
				fx[s] = fx.get(s, 0.0) + v
	if it.rarity == UNIQUE:
		var u: Dictionary = UNIQUES[it.uniq]
		for k in u.fx:
			match k:
				"ember", "luck", "coin", "rift", "again":
					_mulfx(fx, k, u.fx[k])
				_:
					fx[k] = fx.get(k, 0.0) + u.fx[k]
	return fx


static func _mulfx(fx: Dictionary, k: String, v: float) -> void:
	fx[k] = fx.get(k, 1.0) * v


## Text for one stat line.
static func line_text(l: Dictionary) -> String:
	var v: float = l.v
	if l.has("a"):
		var a: Dictionary = AFFIXES[l.a]
		var t: String = a.text
		return t.replace("{v2}", _x(pow(v, 2.5))).replace("{v}", _x(v)).replace("{p}", _p(v))
	match l.s:
		"luck": return "x%s Luck" % _x(v)
		"coin": return "x%s Coins" % _x(v)
		"gem": return "x%s Gems" % _x(v)
		"manual": return "x%s Luck on rolls you make yourself" % _x(v)
		"chance": return "x%s charm fire chance" % _x(v)
		"mut": return "x%s mutation chance" % _x(v)
		"rps": return "x%s auto-roll speed" % _x(v)
		"meter": return "x%s boon meter speed" % _x(v)
		"combo": return "x%s combo bonus" % _x(v)
		"ember": return "x%s Embers" % _x(v)
		"cd": return "x%s cooldown on rolls you make yourself" % _x(v)
		"power": return "+%s charm power" % _p(v)
		"ifind": return "+%s rarity of items found" % _p(v)
		"double": return "%s chance for charms to fire twice" % _p(v)
		"blessed": return "%s chance to jump up 3 rarities" % _p(v)
		"floor": return "Lowest possible rarity +%d" % int(v)
	return "%s %s" % [l.s, _x(v)]


static func _x(v: float) -> String:
	if v >= 1000.0:
		return Defs.fnum(v)
	if v >= 100.0:
		return "%d" % int(round(v))
	if v >= 10.0:
		return "%.1f" % v
	return "%.2f" % v


static func _p(v: float) -> String:
	var p := v * 100.0
	if p >= 10.0:
		return "%d%%" % int(round(p))
	return "%.1f%%" % p


## A rough single number for comparing items (sum of log-multipliers, weighted).
static func score(it: Dictionary) -> float:
	var fx := item_fx(it)
	var sc := 0.0
	for k in fx:
		var v: float = fx[k]
		match k:
			"luck": sc += log(v) / log(10.0) * 3.0
			"coin": sc += log(v) / log(10.0) * 0.6
			"gem": sc += log(v) / log(10.0) * 0.8
			"manual": sc += log(v) / log(10.0) * 1.0
			"chance": sc += log(v) / log(10.0) * 6.0
			"mut", "meter", "combo", "ember": sc += log(v) / log(10.0) * 1.5
			"rps": sc += log(v) / log(10.0) * 5.0
			"cd": sc += -log(v) / log(10.0) * 2.0
			"coin_per_charm", "boon_coin": sc += log(v) / log(10.0) * 3.0
			"omen_luck": sc += log(v) / log(10.0) * 0.8
			"power": sc += v * 4.0
			"double", "loop": sc += v * 20.0
			"blessed": sc += v * 60.0
			"floor": sc += 3.0
			_: sc += v * 1.0
	if it.rarity == UNIQUE:
		sc += 0.5
	return sc


static func salvage_value(it: Dictionary) -> int:
	var base: int = [1, 3, 8, 20][it.rarity]
	return int(ceil(base * (1.0 + it.ilvl / 25.0)))


# ================================================================== crafting

## Applies a rune. Returns "" on success or a reason it can't be used.
static func can_use(rune: String, it: Dictionary) -> String:
	if it.corrupt:
		return "Corrupted items can't be changed."
	if it.rarity == UNIQUE and not rune in ["fate", "polish", "void"]:
		return "Uniques can only take Fate, Polishing and Void."
	match rune:
		"kindle":
			return "" if it.rarity == NORMAL else "Needs a Normal item."
		"flux":
			return "" if it.rarity == MAGIC else "Needs a Magic item."
		"growth":
			return "" if it.rarity == MAGIC and it.mods.size() < 2 else "Needs a Magic item with one affix."
		"ascend":
			return "" if it.rarity == MAGIC else "Needs a Magic item."
		"chaos":
			return "" if it.rarity == RARE else "Needs a Rare item."
		"glory":
			if it.rarity != RARE:
				return "Needs a Rare item."
			return "" if it.mods.size() < 6 else "This item has no room for another affix."
		"erase":
			if it.rarity == NORMAL:
				return "This item has no affixes."
			for m in it.mods:
				if not m.get("lk", false):
					return ""
			return "Every affix is locked."
		"fate":
			return "" if it.mods.size() > 0 or it.rarity == UNIQUE else "This item has no affixes."
		"cleanse":
			return "" if it.rarity in [MAGIC, RARE] else "Needs a Magic or Rare item."
		"polish":
			return "" if it.q < MAX_QUALITY else "Already at 20% quality."
		"bind":
			if it.rarity == NORMAL or it.mods.is_empty():
				return "This item has no affixes."
			for m in it.mods:
				if m.get("lk", false):
					return "This item already has a locked affix."
			return ""
		"void":
			return ""
	return "Unknown rune."


## Returns a short description of what happened.
static func apply_rune(rng: RandomNumberGenerator, rune: String, it: Dictionary) -> String:
	match rune:
		"kindle":
			it.rarity = MAGIC
			add_mod(rng, it)
			if rng.randf() < 0.5:
				add_mod(rng, it)
		"flux":
			it.mods.clear()
			add_mod(rng, it)
			if rng.randf() < 0.5:
				add_mod(rng, it)
		"growth":
			add_mod(rng, it)
		"ascend":
			it.rarity = RARE
			add_mod(rng, it)
		"chaos":
			var keep: Array = it.mods.filter(func(m): return m.get("lk", false))
			it.mods = keep
			var target := 4 + (1 if rng.randf() < 0.45 else 0) + (1 if rng.randf() < 0.2 else 0)
			while it.mods.size() < target:
				if not add_mod(rng, it):
					break
		"glory":
			add_mod(rng, it)
		"erase":
			var idx := []
			for i in it.mods.size():
				if not it.mods[i].get("lk", false):
					idx.append(i)
			if not idx.is_empty():
				var m: Dictionary = it.mods[idx[rng.randi() % idx.size()]]
				it.mods.erase(m)
				rename(rng, it)
				return "Removed: " + line_text({"s": AFFIXES[m.a].stat, "v": mod_value(m, it.q), "a": m.a})
		"fate":
			for m in it.mods:
				m.r = rng.randf()
			for imp in it.imp:
				imp.r = rng.randf()
			if it.rarity == UNIQUE:
				for k in it.urolls:
					it.urolls[k] = rng.randf()
		"cleanse":
			it.mods.clear()
			it.rarity = NORMAL
		"polish":
			it.q = mini(MAX_QUALITY, it.q + rng.randi_range(1, 5))
			return "Quality is now %d%%" % it.q
		"bind":
			var free: Array = it.mods.filter(func(m): return not m.get("lk", false))
			if not free.is_empty():
				var m: Dictionary = free[rng.randi() % free.size()]
				m.lk = true
				return "Locked: " + line_text({"s": AFFIXES[m.a].stat, "v": mod_value(m, it.q), "a": m.a})
		"void":
			it.corrupt = true
			var r := rng.randf()
			if r < 0.3:
				var c: Dictionary = CORRUPT_IMPS[rng.randi() % CORRUPT_IMPS.size()]
				var s: String = c.keys()[0]
				it.imp.append({"s": s, "rg": c[s], "r": rng.randf(), "cor": true})
				return "Corrupted: gained a new implicit!"
			elif r < 0.5 and not it.mods.is_empty():
				var m: Dictionary = it.mods[rng.randi() % it.mods.size()]
				if m.t > 0:
					m.t -= 1
					return "Corrupted: an affix rose a tier!"
				return "Corrupted: the Void found nothing to improve."
			elif r < 0.65 and it.rarity == RARE:
				it.seventh = true
				add_mod(rng, it)
				return "Corrupted: a seventh affix!"
			return "Corrupted. Nothing else happened."
	if it.rarity != UNIQUE:
		rename(rng, it)
	return "Done"
