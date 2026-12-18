class_name Defs
extends RefCounted
## Every piece of game content lives here as plain data: rarities, mutations,
## charms, upgrades, boons, omens, the Forge and Star trees, trials and feats.
## Game rules read this; nothing here has behaviour of its own.

# =============================================================== rarities
## n = log10 of the base odds ("1 in 10^n"). style: solid / glow / shimmer /
## gradient / aurora / void / prism. c2/c3 are extra colours for the fancy styles.
const RARITIES := [
	{"name": "Common", "n": 0.0, "c": Color("aab4cc"), "style": "solid"},
	{"name": "Uncommon", "n": 0.60206, "c": Color("6ee7a8"), "style": "solid"},
	{"name": "Rare", "n": 1.20412, "c": Color("5aa9ff"), "style": "solid"},
	{"name": "Epic", "n": 1.80618, "c": Color("b07cff"), "style": "glow"},
	{"name": "Legendary", "n": 2.40824, "c": Color("ffc24a"), "style": "glow"},
	{"name": "Mythic", "n": 3.0, "c": Color("ff5d7a"), "style": "shimmer"},
	{"name": "Exalted", "n": 3.6, "c": Color("ffe9a6"), "c2": Color("ffb347"), "style": "gradient"},
	{"name": "Divine", "n": 4.2, "c": Color("fff6d8"), "c2": Color("8fe9ff"), "style": "gradient"},
	{"name": "Celestial", "n": 4.875, "c": Color("7fe3ff"), "c2": Color("b9a4ff"), "style": "gradient"},
	{"name": "Astral", "n": 5.5, "c": Color("9b8cff"), "c2": Color("ff9ce6"), "style": "gradient"},
	{"name": "Ethereal", "n": 6.2, "c": Color("ffb8f0"), "c2": Color("b8fff1"), "style": "aurora"},
	{"name": "Arcane", "n": 6.9, "c": Color("3ef2ff"), "c2": Color("5b6bff"), "style": "aurora"},
	{"name": "Eclipse", "n": 8.0, "c": Color("ffcf6b"), "c2": Color("1b0f2e"), "style": "void"},
	{"name": "Nebula", "n": 9.0, "c": Color("ff6fd8"), "c2": Color("6b7bff"), "c3": Color("3ef2ff"), "style": "aurora"},
	{"name": "Supernova", "n": 10.2, "c": Color("ffffff"), "c2": Color("ffb347"), "c3": Color("ff4d6d"), "style": "aurora"},
	{"name": "Starborn", "n": 11.5, "c": Color("fff3a0"), "c2": Color("9effa8"), "c3": Color("8fd3ff"), "style": "aurora"},
	{"name": "Voidborn", "n": 13.0, "c": Color("c08bff"), "c2": Color("0a0612"), "style": "void"},
	{"name": "Abyssal", "n": 14.5, "c": Color("3dffcf"), "c2": Color("02080a"), "style": "void"},
	{"name": "Chrono", "n": 16.0, "c": Color("8ff0ff"), "c2": Color("ffe28a"), "c3": Color("ffffff"), "style": "aurora"},
	{"name": "Paradox", "n": 18.0, "c": Color("ff4df0"), "c2": Color("4dfff3"), "c3": Color("fff04d"), "style": "prism"},
	{"name": "Quantum", "n": 20.0, "c": Color("7dffb2"), "c2": Color("7d9bff"), "c3": Color("ff7dd8"), "style": "prism"},
	{"name": "Singular", "n": 22.0, "c": Color("ffffff"), "c2": Color("000000"), "style": "void"},
	{"name": "Primordial", "n": 24.5, "c": Color("ff8a3d"), "c2": Color("ffd23d"), "c3": Color("ff3d6e"), "style": "prism"},
	{"name": "Genesis", "n": 27.0, "c": Color("d6ffe9"), "c2": Color("ffd6f5"), "c3": Color("d6e4ff"), "style": "prism"},
	{"name": "Omega", "n": 29.5, "c": Color("ff2e4d"), "c2": Color("120006"), "style": "void"},
	{"name": "Eternal", "n": 32.0, "c": Color("ffe9b0"), "c2": Color("ffffff"), "c3": Color("b0f0ff"), "style": "prism"},
	{"name": "Transcendent", "n": 35.0, "c": Color("b0ffef"), "c2": Color("f0b0ff"), "c3": Color("fff6b0"), "style": "prism"},
	{"name": "Mythos", "n": 38.0, "c": Color("ffd700"), "c2": Color("ff00aa"), "c3": Color("00e5ff"), "style": "prism"},
	{"name": "Absolute", "n": 42.0, "c": Color("ffffff"), "c2": Color("ff0040"), "c3": Color("0040ff"), "style": "prism"},
	{"name": "Infinity", "n": 50.0, "c": Color("ffffff"), "c2": Color("ffffff"), "c3": Color("ffffff"), "style": "rainbow"},
]
const TOP := 29  # Infinity: only from a natural roll
## Coin value of a rarity: base odds raised to this power.
const VALUE_POW := 0.75


static func rarity_color(i: int) -> Color:
	return RARITIES[clampi(i, 0, TOP)].c


static func rarity_name(i: int) -> String:
	return RARITIES[clampi(i, 0, TOP)].name


## Big rarity reveals play from Legendary up by default.
static func reveal_tier_for(i: int) -> int:
	if i >= 20:
		return 3
	if i >= 11:
		return 2
	if i >= 6:
		return 1
	return 0


# ============================================================== mutations
## Rolled on top of the rarity. Highest one hit wins. n = log10 odds.
const MUTATIONS := [
	{"id": "none", "name": "", "n": 0.0, "mult": 1.0, "c": Color.WHITE},
	{"id": "shiny", "name": "Shiny", "n": 1.6, "mult": 3.0, "c": Color("e8f4ff")},
	{"id": "golden", "name": "Golden", "n": 2.6, "mult": 12.0, "c": Color("ffcf4a")},
	{"id": "prismatic", "name": "Prismatic", "n": 3.7, "mult": 60.0, "c": Color("ff8ff0")},
	{"id": "void", "name": "Void", "n": 4.9, "mult": 400.0, "c": Color("9a6bff"), "lock": "m_void"},
	{"id": "celestial", "name": "Celestial", "n": 6.2, "mult": 3000.0, "c": Color("8ff8ff"), "lock": "m_celestial"},
]


# ================================================================= charms
const TAGS := {
	"nature": {"name": "Nature", "c": Color("6ee7a8")},
	"gold": {"name": "Gold", "c": Color("ffc24a")},
	"fire": {"name": "Fire", "c": Color("ff8a4c")},
	"arcane": {"name": "Arcane", "c": Color("4fd8ff")},
	"void": {"name": "Void", "c": Color("b07cff")},
	"time": {"name": "Time", "c": Color("c9d6ff")},
}
const CHARM_RARITY := [
	{"name": "Common", "c": Color("aab4cc")},
	{"name": "Rare", "c": Color("5aa9ff")},
	{"name": "Epic", "c": Color("b07cff")},
	{"name": "Legendary", "c": Color("ffc24a")},
	{"name": "Mythic", "c": Color("ff5d7a")},
]
## chance: per-roll trigger chance at level 1 (1.0 = always / special rule).
## kind decides the rule in Game._resolve. val = main number. icon = twemoji code.
const CHARMS := {
	# ---- nature
	"shamrock": {"name": "Shamrock", "tag": "nature", "r": 0, "chance": 0.25, "kind": "mult", "val": 2.0, "icon": "2618",
		"desc": "x{v} Coins"},
	"acorn": {"name": "Acorn", "tag": "nature", "r": 0, "chance": 0.35, "kind": "add", "val": 0.6, "icon": "1f330",
		"desc": "+{p} Coins"},
	"fourleaf": {"name": "Four-Leaf", "tag": "nature", "r": 1, "chance": 0.12, "kind": "luckroll", "val": 6.0, "icon": "1f340",
		"desc": "Rerolls the rarity with x{v} Luck and keeps the better one"},
	"bloom": {"name": "Bloom", "tag": "nature", "r": 2, "chance": 0.18, "kind": "bloom", "val": 1.6, "icon": "1f338",
		"desc": "x{v} Coins for every Nature charm that fired this roll"},
	"grove": {"name": "Old Grove", "tag": "nature", "r": 3, "chance": 1.0, "kind": "aura_chance", "val": 1.5, "icon": "1f333",
		"desc": "Passive. Touching charms fire x{v} as often"},
	"gaia": {"name": "Gaia", "tag": "nature", "r": 4, "chance": 0.04, "kind": "gaia", "val": 25.0, "icon": "1f30d",
		"desc": "Rarity +2 tiers and x{v} Coins"},
	# ---- gold
	"coin": {"name": "Gold Coin", "tag": "gold", "r": 0, "chance": 0.3, "kind": "add", "val": 1.0, "icon": "1fa99",
		"desc": "+{p} Coins"},
	"piggy": {"name": "Piggy Bank", "tag": "gold", "r": 1, "chance": 0.04, "kind": "piggy", "val": 4.0, "icon": "1f437",
		"desc": "Always saves 15% of each roll. Sometimes breaks and pays the savings x{v}"},
	"goose": {"name": "Golden Goose", "tag": "gold", "r": 1, "chance": 0.15, "kind": "gems", "val": 4.0, "icon": "1fabf",
		"desc": "x{v} Gems"},
	"midas": {"name": "Midas Sack", "tag": "gold", "r": 2, "chance": 0.035, "kind": "mult", "val": 25.0, "icon": "1f4b0",
		"desc": "x{v} Coins"},
	"jackpot": {"name": "Jackpot", "tag": "gold", "r": 3, "chance": 0.007, "kind": "mult", "val": 777.0, "icon": "1f3b0",
		"desc": "x{v} Coins"},
	"crown": {"name": "Crown", "tag": "gold", "r": 4, "chance": 1.0, "kind": "crown", "val": 1.0, "icon": "1f451",
		"desc": "Passive. Every Gold charm on the board is +{p} stronger"},
	# ---- fire
	"candle": {"name": "Candle", "tag": "fire", "r": 0, "chance": 0.3, "kind": "mult", "val": 1.5, "icon": "1f56f",
		"desc": "x{v} Coins"},
	"firedice": {"name": "Fire Dice", "tag": "fire", "r": 1, "chance": 0.1, "kind": "bump", "val": 1.0, "icon": "1f3b2",
		"desc": "Rarity +{i} tier"},
	"wildfire": {"name": "Wildfire", "tag": "fire", "r": 2, "chance": 0.14, "kind": "wildfire", "val": 3.0, "icon": "1f525",
		"desc": "x{v} Coins and sets off every touching Fire charm"},
	"phoenix": {"name": "Phoenix", "tag": "fire", "r": 2, "chance": 0.45, "kind": "phoenix", "val": 3.0, "icon": "1f426-200d-1f525",
		"desc": "Only on your lowest possible rarity: rises +{i} tiers"},
	"volcano": {"name": "Volcano", "tag": "fire", "r": 3, "chance": 0.045, "kind": "mult", "val": 60.0, "icon": "1f30b",
		"desc": "x{v} Coins"},
	"meteor": {"name": "Meteor", "tag": "fire", "r": 4, "chance": 0.012, "kind": "bump", "val": 5.0, "icon": "2604",
		"desc": "Rarity +{i} tiers"},
	# ---- arcane
	"spark": {"name": "Spark", "tag": "arcane", "r": 0, "chance": 0.3, "kind": "spark", "val": 1.0, "icon": "2728",
		"desc": "Sets off one random touching charm"},
	"bell": {"name": "Echo Bell", "tag": "arcane", "r": 1, "chance": 0.1, "kind": "mult", "val": 4.0, "icon": "1f514",
		"desc": "The roll echoes: x{v} Coins"},
	"amp": {"name": "Amplifier", "tag": "arcane", "r": 2, "chance": 1.0, "kind": "aura_power", "val": 0.75, "icon": "1f50a",
		"desc": "Passive. Touching charms are +{p} stronger"},
	"lightning": {"name": "Chain Lightning", "tag": "arcane", "r": 2, "chance": 0.16, "kind": "lightning", "val": 1.0, "icon": "26a1",
		"desc": "Sets off the charm to its right, which can keep the chain going"},
	"prism": {"name": "Prism", "tag": "arcane", "r": 3, "chance": 0.14, "kind": "prism", "val": 1.0, "icon": "1f308",
		"desc": "x(1 + {v} per different type of charm that fired) Coins"},
	"surge": {"name": "Arcane Surge", "tag": "arcane", "r": 4, "chance": 0.035, "kind": "surge", "val": 1.0, "icon": "1f300",
		"desc": "Every charm on the board gets a second chance to fire"},
	# ---- void
	"blackcat": {"name": "Black Cat", "tag": "void", "r": 1, "chance": 1.0, "kind": "blackcat", "val": 1.5, "icon": "1f408-200d-2b1b",
		"desc": "Passive. Touching charms fire 25% less often but are +{p} stronger"},
	"mirror": {"name": "Mirror", "tag": "void", "r": 1, "chance": 1.0, "kind": "mirror", "val": 1.0, "icon": "1fa9e",
		"desc": "Copies the charm to its left every time that one fires"},
	"rift": {"name": "Void Rift", "tag": "void", "r": 2, "chance": 0.09, "kind": "mult", "val": 8.0, "icon": "1f573",
		"desc": "x{v} Coins"},
	"mutagen": {"name": "Mutagen", "tag": "void", "r": 2, "chance": 0.07, "kind": "mutagen", "val": 1.0, "icon": "1f9ea",
		"desc": "Upgrades the roll's mutation one step"},
	"eye": {"name": "Abyssal Eye", "tag": "void", "r": 3, "chance": 0.08, "kind": "eye", "val": 1.6, "icon": "1f441",
		"desc": "x{v} Coins for every charm that did not fire"},
	"singularity": {"name": "Singularity", "tag": "void", "r": 4, "chance": 0.003, "kind": "singularity", "val": 100.0, "icon": "1f30c",
		"desc": "Sets off every charm on the board and x{v} Coins"},
	# ---- time
	"hourglass": {"name": "Hourglass", "tag": "time", "r": 0, "chance": 0.1, "kind": "freeroll", "val": 1.0, "icon": "23f3",
		"desc": "Grants a free extra roll"},
	"metronome": {"name": "Metronome", "tag": "time", "r": 1, "chance": 1.0, "kind": "metronome", "val": 12.0, "icon": "23f1",
		"desc": "Fires on every 10th roll: x{v} Coins"},
	"rocket": {"name": "Momentum", "tag": "time", "r": 2, "chance": 1.0, "kind": "momentum", "val": 0.05, "icon": "1f680",
		"desc": "Builds a stack on every roll where 3+ charms fire (max 60). x(1 + {p} per stack). Resets when nothing fires"},
	"snowflake": {"name": "Snowball", "tag": "time", "r": 3, "chance": 0.2, "kind": "snowball", "val": 0.03, "icon": "2744",
		"desc": "Each time it fires it grows for the rest of the run: x(1 + {p} per growth), always on"},
	"dejavu": {"name": "Deja Vu", "tag": "time", "r": 3, "chance": 0.08, "kind": "dejavu", "val": 1.0, "icon": "1f501",
		"desc": "Repeats your best natural rarity of the last 20 rolls if that is better"},
	"chronos": {"name": "Chronos", "tag": "time", "r": 4, "chance": 0.02, "kind": "chronos", "val": 5.0, "icon": "1f570",
		"desc": "The next 15 rolls get x{v} Luck"},
}
const CHARM_ORDER := [
	"shamrock", "acorn", "coin", "candle", "spark", "hourglass",
	"fourleaf", "piggy", "goose", "firedice", "bell", "blackcat", "mirror", "metronome",
	"bloom", "midas", "wildfire", "phoenix", "amp", "lightning", "rift", "mutagen", "rocket",
	"grove", "jackpot", "volcano", "prism", "eye", "snowflake", "dejavu",
	"gaia", "crown", "meteor", "surge", "singularity", "chronos",
]
const CHARM_MAX_LV := 10
## Duplicates needed to reach the next level (index = current level - 1).
const CHARM_XP := [1, 2, 3, 4, 6, 8, 10, 13, 16]
const MAX_CHANCE := 0.9

## Board is 5 x 4. Cells open in this order, from the middle outwards.
const BOARD_W := 5
const BOARD_H := 4
const CELL_ORDER := [6, 7, 8, 11, 12, 13, 5, 9, 10, 14, 2, 17, 1, 3, 16, 18, 0, 4, 15, 19]
const START_CELLS := 3
## Gem prices for the cells you can buy (log10). The rest come from trees and trials.
const CELL_COSTS := [2.0, 2.6, 3.2, 3.9, 4.6, 5.4, 6.3]

## Capsules: weights per charm rarity.
const CAPSULES := {
	"basic": {"name": "Charm Capsule", "cost": 1.9, "w": [70.0, 24.0, 5.5, 0.5, 0.0], "c": Color("8fb4ff")},
	"astral": {"name": "Astral Capsule", "cost": 3.0, "w": [25.0, 40.0, 25.0, 9.0, 1.0], "c": Color("c58cff"), "lock": "astral"},
	"mythic": {"name": "Mythic Capsule", "cost": 4.4, "w": [0.0, 25.0, 42.0, 26.0, 7.0], "c": Color("ff7a8f"), "lock": "mythic_caps"},
}
const CAPSULE_ORDER := ["basic", "astral", "mythic"]


static func charm_text(id: String, lv: int, power: float = 1.0) -> String:
	var c: Dictionary = CHARMS[id]
	var v := charm_val(id, lv, power)
	var s: String = c.desc
	s = s.replace("{v}", fnum(v))
	s = s.replace("{p}", "%s%%" % fnum(v * 100.0))
	s = s.replace("{i}", str(int(v)))
	return s


## Effect size after level and power scaling.
static func charm_val(id: String, lv: int, power: float = 1.0) -> float:
	var c: Dictionary = CHARMS[id]
	var lvl := 1.0 + 0.2 * (lv - 1)
	match c.kind:
		"mult", "metronome", "gaia", "singularity", "bloom", "wildfire", "piggy", "eye", "gems", "luckroll", "chronos":
			return 1.0 + (float(c.val) - 1.0) * lvl * power
		"add", "aura_power", "blackcat", "momentum", "snowball", "crown", "prism":
			return float(c.val) * lvl * power
		"aura_chance":
			return 1.0 + (float(c.val) - 1.0) * lvl
	return float(c.val)


static func charm_chance(id: String, lv: int) -> float:
	return minf(float(CHARMS[id].chance) * (1.0 + 0.06 * (lv - 1)), 1.0)


static func is_passive(id: String) -> bool:
	return CHARMS[id].kind in ["aura_chance", "aura_power", "blackcat", "mirror", "crown", "metronome", "momentum"]


# =============================================================== upgrades
## Run upgrades, bought with Coins and reset on Reforge.
## fx: luck/coin/gem/chance/mut/combo/meter/rps (multiplier per level, log10 summed),
## power (+ per level), cd (cooldown x per level), manual (manual luck x per level), auto (unlock).
## Every MILESTONES level the per-level effect is boosted (ms = multiplier).
const UPGRADES := {
	"press": {"name": "Coin Press", "icon": "1fa99", "cost": 1.0, "grow": 0.25, "max": 0, "lin": {"coin": 0.5}, "ms": {"coin": 2.0},
		"desc": "+50% Coins per level"},
	"dice": {"name": "Weighted Dice", "icon": "1f3b2", "cost": 1.3, "grow": 0.3, "max": 0, "lin": {"luck": 0.12}, "ms": {"luck": 1.5},
		"desc": "+12% Luck per level"},
	"auto": {"name": "Auto-Roller", "icon": "2699", "cost": 1.7, "grow": 0.0, "max": 1, "mul": {"auto": 1.0},
		"desc": "Rolls for you, once a second"},
	"gears": {"name": "Clockwork", "icon": "1f6e0", "cost": 2.3, "grow": 0.32, "max": 0, "lin": {"rps": 0.1}, "ms": {"rps": 1.25},
		"desc": "+10% auto-roll speed per level", "need": "auto"},
	"hands": {"name": "Quick Hands", "icon": "1f4aa", "cost": 2.0, "grow": 0.45, "max": 12, "mul": {"cd": 0.94},
		"desc": "-6% manual roll cooldown per level"},
	"fate": {"name": "Hand of Fate", "icon": "1f52e", "cost": 2.0, "grow": 0.3, "max": 0, "lin": {"manual": 0.25}, "ms": {"manual": 1.5},
		"desc": "+25% Luck on rolls you make yourself, per level"},
	"lens": {"name": "Gem Lens", "icon": "1f48e", "cost": 2.4, "grow": 0.28, "max": 0, "lin": {"gem": 0.2}, "ms": {"gem": 1.5},
		"desc": "+20% Gems per level"},
	"polish": {"name": "Charm Polish", "icon": "2728", "cost": 2.8, "grow": 0.4, "max": 25, "mul": {"chance": 1.04},
		"desc": "x1.04 charm fire chance per level", "need_board": true},
	"glimmer": {"name": "Glimmer", "icon": "1f4ab", "cost": 3.2, "grow": 0.3, "max": 0, "lin": {"mut": 0.15}, "ms": {"mut": 1.5},
		"desc": "+15% mutation chance per level"},
	"combo": {"name": "Combo Theory", "icon": "1f4a5", "cost": 3.6, "grow": 0.32, "max": 0, "lin": {"combo": 0.2}, "ms": {"combo": 1.5},
		"desc": "+20% combo bonus per level", "need_board": true},
	"flow": {"name": "Fortune Flow", "icon": "1f320", "cost": 3.0, "grow": 0.4, "max": 20, "mul": {"meter": 1.1},
		"desc": "x1.1 boon meter speed per level", "need_boons": true},
	"cascade": {"name": "Cascade", "icon": "1f30a", "cost": 4.5, "grow": 0.45, "max": 0, "mul": {"power": 0.04},
		"desc": "+4% charm strength per level", "need_board": true},
}
const UPGRADE_ORDER := ["press", "dice", "auto", "gears", "hands", "fate", "lens", "polish", "glimmer", "combo", "flow", "cascade"]
const MILESTONES := [10, 25, 50, 100, 150, 200, 300, 400, 500]


# ================================================================== boons
## Drafted during a run when the boon meter fills. Last until Reforge.
## r: 0 common, 1 rare, 2 epic, 3 legendary. fx keys like upgrades plus special rules.
const BOONS := {
	"b_luck": {"name": "Lucky Streak", "r": 0, "icon": "1f340", "fx": {"luck": 1.6}, "desc": "x1.6 Luck"},
	"b_coin": {"name": "Golden Hands", "r": 0, "icon": "1f4b0", "fx": {"coin": 2.5}, "desc": "x2.5 Coins"},
	"b_speed": {"name": "Swift Wrists", "r": 0, "icon": "1f680", "fx": {"rps": 1.3, "cd": 0.85}, "desc": "x1.3 roll speed"},
	"b_mut": {"name": "Sharp Eye", "r": 0, "icon": "1f441", "fx": {"mut": 2.0}, "desc": "x2 mutation chance"},
	"b_gem": {"name": "Gem Rain", "r": 0, "icon": "1f48e", "fx": {"gem": 2.0}, "desc": "x2 Gems"},
	"b_manual": {"name": "Steady Hand", "r": 0, "icon": "1f52e", "fx": {"manual": 3.0}, "desc": "x3 Luck on your own rolls"},
	"b_chance": {"name": "Overcharge", "r": 1, "icon": "26a1", "fx": {"chance": 1.2}, "desc": "x1.2 charm fire chance", "board": true},
	"b_combo": {"name": "Combo Freak", "r": 1, "icon": "1f4a5", "fx": {"combo": 2.5}, "desc": "x2.5 combo bonus", "board": true},
	"b_power": {"name": "Empower", "r": 1, "icon": "1f4aa", "fx": {"power": 0.3}, "desc": "+30% charm strength", "board": true},
	"b_floor": {"name": "Raised Floor", "r": 1, "icon": "1f9f1", "fx": {"floor": 1.0}, "desc": "Your lowest possible rarity is one tier higher"},
	"b_sevens": {"name": "Lucky Sevens", "r": 1, "icon": "1f3b0", "fx": {"sevens": 7.0}, "desc": "Every 7th roll pays x7"},
	"b_tag_nature": {"name": "Wild Growth", "r": 1, "icon": "1f33f", "fx": {"tag:nature": 1.0}, "desc": "Nature charms fire x1.3 as often and are +50% stronger", "board": true},
	"b_tag_gold": {"name": "Gilded", "r": 1, "icon": "1fa99", "fx": {"tag:gold": 1.0}, "desc": "Gold charms fire x1.3 as often and are +50% stronger", "board": true},
	"b_tag_fire": {"name": "Kindled", "r": 1, "icon": "1f525", "fx": {"tag:fire": 1.0}, "desc": "Fire charms fire x1.3 as often and are +50% stronger", "board": true},
	"b_tag_arcane": {"name": "Attuned", "r": 1, "icon": "1f52e", "fx": {"tag:arcane": 1.0}, "desc": "Arcane charms fire x1.3 as often and are +50% stronger", "board": true},
	"b_tag_void": {"name": "Hollowed", "r": 1, "icon": "1f573", "fx": {"tag:void": 1.0}, "desc": "Void charms fire x1.3 as often and are +50% stronger", "board": true},
	"b_tag_time": {"name": "Timeless", "r": 1, "icon": "23f3", "fx": {"tag:time": 1.0}, "desc": "Time charms fire x1.3 as often and are +50% stronger", "board": true},
	"b_glass": {"name": "Glass Cannon", "r": 2, "icon": "1f4a5", "fx": {"coin": 8.0, "luck": 0.75}, "desc": "x8 Coins, but x0.75 Luck"},
	"b_stakes": {"name": "High Stakes", "r": 2, "icon": "1f3b2", "fx": {"stakes": 1.0}, "desc": "Rolls below Epic pay nothing. Epic and better pay x12"},
	"b_cell": {"name": "Pocket Dimension", "r": 2, "icon": "1f4e6", "fx": {"cell": 1.0}, "desc": "+1 board cell for this run", "board": true},
	"b_echo": {"name": "Echo Chamber", "r": 2, "icon": "1f514", "fx": {"double": 0.12}, "desc": "Every charm that fires has a 12% chance to fire twice", "board": true},
	"b_favor": {"name": "Fortune's Favor", "r": 2, "icon": "1f31f", "fx": {"meter": 2.0, "choices": 1.0}, "desc": "x2 boon meter speed and +1 boon to choose from"},
	"b_blessed": {"name": "Blessed Rolls", "r": 2, "icon": "1f47c", "fx": {"blessed": 0.03}, "desc": "Each roll has a 3% chance for +3 tiers"},
	"b_compound": {"name": "Compound Interest", "r": 3, "icon": "1f4c8", "fx": {"compound": 1.0}, "desc": "Coins grow x1.15 for every minute of this run"},
	"b_seed": {"name": "Star Seed", "r": 3, "icon": "1f331", "fx": {"seed": 1.0}, "desc": "x1.25 Luck for every boon you hold"},
	"b_midas": {"name": "Midas Curse", "r": 3, "icon": "1f451", "fx": {"tag:gold": 2.0, "coin": 4.0}, "desc": "Gold charms much stronger and x4 Coins", "board": true},
	"b_loop": {"name": "Infinite Loop", "r": 3, "icon": "1f501", "fx": {"loop": 0.06}, "desc": "Every roll has a 6% chance to grant a free extra roll"},
	"b_jackpot": {"name": "Jackpot Fever", "r": 3, "icon": "1f3b0", "fx": {"chance": 1.5, "combo": 2.0}, "desc": "x1.5 charm fire chance and x2 combo bonus", "board": true},
}
const BOON_RARITY := [
	{"name": "Common", "c": Color("aab4cc"), "w": 60.0},
	{"name": "Rare", "c": Color("5aa9ff"), "w": 28.0},
	{"name": "Epic", "c": Color("b07cff"), "w": 10.0},
	{"name": "Legendary", "c": Color("ffc24a"), "w": 2.5},
]
const BOON_UNIQUE := ["b_floor", "b_cell", "b_compound", "b_seed", "b_loop", "b_stakes", "b_favor", "b_sevens"]


# ================================================================== omens
## Random world events that last a while. fx like boons.
const OMENS := {
	"meteor": {"name": "Meteor Shower", "icon": "1f320", "fx": {"luck": 3.0}, "desc": "x3 Luck", "c": Color("ffb36b")},
	"golden": {"name": "Golden Hour", "icon": "1f305", "fx": {"mut": 6.0}, "desc": "x6 mutation chance", "c": Color("ffd36b")},
	"eclipse": {"name": "Eclipse", "icon": "1f311", "fx": {"coin": 4.0, "tag:void": 1.0}, "desc": "x4 Coins, Void charms empowered", "c": Color("b07cff")},
	"aurora": {"name": "Aurora", "icon": "1f30c", "fx": {"chance": 1.35}, "desc": "x1.35 charm fire chance", "c": Color("6effc9")},
	"storm": {"name": "Starstorm", "icon": "26c8", "fx": {"rps": 2.0, "cd": 0.5}, "desc": "x2 roll speed", "c": Color("8fb4ff")},
	"bloodmoon": {"name": "Blood Moon", "icon": "1f315", "fx": {"stakes": 1.0, "luck": 2.0}, "desc": "x2 Luck. Below Epic pays nothing, Epic and up pays x12", "c": Color("ff4d6d")},
	"comet": {"name": "Gem Comet", "icon": "2604", "fx": {"gem": 6.0}, "desc": "x6 Gems", "c": Color("6fe3ff")},
}
const OMEN_ORDER := ["meteor", "golden", "eclipse", "aurora", "storm", "bloodmoon", "comet"]


# ============================================================= Forge tree
## Bought with Embers, kept through Reforge, lost on Ascend (unless kept by a Star).
## pos is a grid position; req lists parents (any one owned unlocks it).
## fx: luck/coin/gem/chance/mut/rps/ember/combo (x per level), power (+), cells (+),
## start (log10 coins at run start), floor, flags (autobuy, autocaps, autoboon,
## autoreforge, astral, reroll, choices, startboon, omen, star, xp).
const FORGE := {
	"kindle": {"name": "Kindling", "icon": "1f525", "pos": Vector2(0, 0), "req": [], "cost": 0.0, "grow": 0.0, "max": 1, "fx": {"coin": 3.0},
		"desc": "x3 Coins"},
	# coins (east)
	"bellows": {"name": "Bellows", "icon": "1fa99", "pos": Vector2(1, 0), "req": ["kindle"], "cost": 0.0, "grow": 0.8, "max": 25, "fx": {"coin": 2.0},
		"desc": "x2 Coins"},
	"headstart": {"name": "Head Start", "icon": "1f3c1", "pos": Vector2(2, -0.6), "req": ["bellows"], "cost": 0.5, "grow": 0.3, "max": 6, "fx": {"start": 1.0},
		"desc": "Start each run with more Coins"},
	"molten": {"name": "Molten Gold", "icon": "1f4b0", "pos": Vector2(2, 0.6), "req": ["bellows"], "cost": 1.0, "grow": 1.5, "max": 10, "fx": {"coin": 5.0},
		"desc": "x5 Coins"},
	"heart": {"name": "Ember Heart", "icon": "2764", "pos": Vector2(3, 0), "req": ["molten", "headstart"], "cost": 1.3, "grow": 1.5, "max": 5, "fx": {"ember": 1.5},
		"desc": "x1.5 Embers from Reforge"},
	"autoreforge": {"name": "Eternal Flame", "icon": "1f56f", "pos": Vector2(4, 0), "req": ["heart"], "cost": 2.2, "grow": 0.0, "max": 1, "fx": {"autoreforge": 1.0},
		"desc": "Unlocks Auto-Reforge"},
	# luck (north)
	"thread": {"name": "Fate Thread", "icon": "1f9f6", "pos": Vector2(0, -1), "req": ["kindle"], "cost": 0.0, "grow": 0.6, "max": 25, "fx": {"luck": 1.5},
		"desc": "x1.5 Luck"},
	"glint": {"name": "Glint", "icon": "1f4ab", "pos": Vector2(-0.7, -2), "req": ["thread"], "cost": 0.6, "grow": 0.5, "max": 8, "fx": {"mut": 1.6},
		"desc": "x1.6 mutation chance"},
	"loaded": {"name": "Loaded Dice", "icon": "1f3b2", "pos": Vector2(0.7, -2), "req": ["thread"], "cost": 1.0, "grow": 1.2, "max": 10, "fx": {"luck": 3.0},
		"desc": "x3 Luck"},
	"floor": {"name": "Solid Ground", "icon": "1f9f1", "pos": Vector2(0, -3), "req": ["loaded", "glint"], "cost": 2.0, "grow": 1.0, "max": 2, "fx": {"floor": 1.0},
		"desc": "Your lowest possible rarity is one tier higher"},
	# charms (west)
	"mastery": {"name": "Charm Mastery", "icon": "2728", "pos": Vector2(-1, 0), "req": ["kindle"], "cost": 0.0, "grow": 0.5, "max": 10, "fx": {"chance": 1.08},
		"desc": "x1.08 charm fire chance"},
	"astral": {"name": "Astral Capsules", "icon": "1f381", "pos": Vector2(-2, -0.6), "req": ["mastery"], "cost": 0.5, "grow": 0.0, "max": 1, "fx": {"astral": 1.0},
		"desc": "Unlocks Astral Capsules: better charms"},
	"resonance": {"name": "Resonance", "icon": "1f50a", "pos": Vector2(-2, 0.6), "req": ["mastery"], "cost": 0.6, "grow": 0.6, "max": 10, "fx": {"power": 0.15},
		"desc": "+15% charm strength"},
	"cellA": {"name": "Expansion", "icon": "1f4e6", "pos": Vector2(-3, 0), "req": ["astral", "resonance"], "cost": 1.4, "grow": 0.8, "max": 2, "fx": {"cells": 1.0},
		"desc": "+1 board cell"},
	"insight": {"name": "Insight", "icon": "1f4d6", "pos": Vector2(-4, 0), "req": ["cellA"], "cost": 2.0, "grow": 0.0, "max": 1, "fx": {"xp": 1.0},
		"desc": "Duplicate charms give double experience"},
	# automation (south)
	"clock": {"name": "Clockwork Heart", "icon": "2699", "pos": Vector2(0, 1), "req": ["kindle"], "cost": 0.0, "grow": 0.5, "max": 10, "fx": {"rps": 1.25},
		"desc": "x1.25 auto-roll speed"},
	"autobuy": {"name": "Auto-Buyer", "icon": "1f916", "pos": Vector2(-0.7, 2), "req": ["clock"], "cost": 0.5, "grow": 0.0, "max": 1, "fx": {"autobuy": 1.0},
		"desc": "Unlocks Auto-Buy for upgrades"},
	"autocaps": {"name": "Capsule Bot", "icon": "1f381", "pos": Vector2(0.7, 2), "req": ["clock"], "cost": 0.8, "grow": 0.0, "max": 1, "fx": {"autocaps": 1.0},
		"desc": "Unlocks Auto-Open for capsules"},
	"autoboon": {"name": "Boon Sense", "icon": "1f9ed", "pos": Vector2(0, 3), "req": ["autobuy", "autocaps"], "cost": 1.3, "grow": 0.0, "max": 1, "fx": {"autoboon": 1.0},
		"desc": "Unlocks Auto-Pick for boons"},
	# boons & omens (diagonals)
	"reroll": {"name": "Second Look", "icon": "1f504", "pos": Vector2(1.3, -1.3), "req": ["kindle"], "cost": 0.3, "grow": 0.5, "max": 2, "fx": {"reroll": 1.0},
		"desc": "+1 boon reroll per draft"},
	"choices": {"name": "Abundance", "icon": "1f381", "pos": Vector2(2.2, -2.0), "req": ["reroll"], "cost": 1.2, "grow": 0.0, "max": 1, "fx": {"choices": 1.0},
		"desc": "+1 boon to choose from"},
	"startboon": {"name": "Blessed Start", "icon": "1f31f", "pos": Vector2(3.0, -1.2), "req": ["choices"], "cost": 1.6, "grow": 0.5, "max": 3, "fx": {"startboon": 1.0},
		"desc": "Start each run with a free boon draft"},
	"omen": {"name": "Omen Seeker", "icon": "1f311", "pos": Vector2(-1.3, -1.3), "req": ["kindle"], "cost": 0.3, "grow": 0.35, "max": 4, "fx": {"omen": 1.0},
		"desc": "Omens come 20% more often and last 20% longer"},
	"stars": {"name": "Star Catcher", "icon": "1f320", "pos": Vector2(-2.2, -2.0), "req": ["omen"], "cost": 0.8, "grow": 0.4, "max": 4, "fx": {"star": 1.0},
		"desc": "Shooting stars come more often and give x2 rewards"},
	"gems": {"name": "Geode", "icon": "1f48e", "pos": Vector2(1.3, 1.3), "req": ["kindle"], "cost": 0.2, "grow": 0.4, "max": 10, "fx": {"gem": 1.5},
		"desc": "x1.5 Gems"},
	"combo": {"name": "Harmony", "icon": "1f4a5", "pos": Vector2(-1.3, 1.3), "req": ["kindle"], "cost": 0.4, "grow": 0.6, "max": 10, "fx": {"combo": 1.4},
		"desc": "x1.4 combo bonus"},
}


# ============================================================ Star chart
## Bought with Starlight. Kept forever.
const STARS := {
	"polaris": {"name": "Polaris", "icon": "2b50", "pos": Vector2(0, 0), "req": [], "cost": 0.0, "grow": 0.0, "max": 1, "fx": {"luck": 5.0, "coin": 100.0},
		"desc": "x5 Luck and x100 Coins"},
	"trials": {"name": "The Trials", "icon": "1f3c6", "pos": Vector2(1, -1), "req": ["polaris"], "cost": 0.0, "grow": 0.0, "max": 1, "fx": {"trials": 1.0},
		"desc": "Unlocks Trials: tough runs with permanent rewards"},
	"m_void": {"name": "Void Lens", "icon": "1f573", "pos": Vector2(-1, -1), "req": ["polaris"], "cost": 0.3, "grow": 0.0, "max": 1, "fx": {"m_void": 1.0},
		"desc": "Unlocks the Void mutation"},
	"m_celestial": {"name": "Heaven's Lens", "icon": "1f30c", "pos": Vector2(-2, -2), "req": ["m_void"], "cost": 1.0, "grow": 0.0, "max": 1, "fx": {"m_celestial": 1.0},
		"desc": "Unlocks the Celestial mutation"},
	"mythic_caps": {"name": "Mythic Capsules", "icon": "1f381", "pos": Vector2(2, -2), "req": ["trials"], "cost": 0.8, "grow": 0.0, "max": 1, "fx": {"mythic_caps": 1.0},
		"desc": "Unlocks Mythic Capsules"},
	"eternal": {"name": "Eternal Engines", "icon": "2699", "pos": Vector2(0, -2), "req": ["trials", "m_void"], "cost": 0.5, "grow": 0.0, "max": 1, "fx": {"keepauto": 1.0},
		"desc": "Forge automation nodes stay through Ascend"},
	"starlit": {"name": "Starlit Luck", "icon": "1f340", "pos": Vector2(-1, 1), "req": ["polaris"], "cost": 0.0, "grow": 0.5, "max": 25, "fx": {"luck": 4.0},
		"desc": "x4 Luck"},
	"nova": {"name": "Supernova", "icon": "1f4a5", "pos": Vector2(1, 1), "req": ["polaris"], "cost": 0.0, "grow": 0.5, "max": 25, "fx": {"coin": 10.0},
		"desc": "x10 Coins"},
	"storm": {"name": "Ember Storm", "icon": "1f525", "pos": Vector2(2, 0), "req": ["nova"], "cost": 0.3, "grow": 1.2, "max": 10, "fx": {"ember": 3.0},
		"desc": "x3 Embers"},
	"hyper": {"name": "Hyperspace", "icon": "1f680", "pos": Vector2(-2, 0), "req": ["starlit"], "cost": 0.3, "grow": 0.6, "max": 6, "fx": {"rps": 1.6},
		"desc": "x1.6 auto-roll speed"},
	"field": {"name": "Starfield", "icon": "1f4e6", "pos": Vector2(0, 2), "req": ["starlit", "nova"], "cost": 0.8, "grow": 0.7, "max": 3, "fx": {"cells": 1.0},
		"desc": "+1 board cell"},
	"over": {"name": "Overcharge", "icon": "26a1", "pos": Vector2(-1, 3), "req": ["field"], "cost": 1.0, "grow": 0.8, "max": 6, "fx": {"power": 0.5},
		"desc": "+50% charm strength"},
	"fated": {"name": "Fated Floor", "icon": "1f9f1", "pos": Vector2(1, 3), "req": ["field"], "cost": 1.5, "grow": 0.8, "max": 3, "fx": {"floor": 1.0},
		"desc": "Your lowest possible rarity is one tier higher"},
	"cosmic": {"name": "Cosmic Boons", "icon": "1f31f", "pos": Vector2(0, 4), "req": ["over", "fated"], "cost": 2.0, "grow": 0.6, "max": 3, "fx": {"boonluck": 1.0},
		"desc": "Rarer boons show up far more often"},
}


# ================================================================= trials
## Played from the Trials tab. A trial is a fresh run with a twist; reach the goal
## (log10 Coins in one run) to earn its reward forever.
const TRIALS := {
	"barren": {"name": "Barren Board", "icon": "1f335", "goal": 9.0, "rule": "Charms do nothing.",
		"reward": {"chance": 1.3}, "rdesc": "x1.3 charm fire chance"},
	"cursed": {"name": "Cursed Luck", "icon": "1f480", "goal": 10.0, "rule": "Luck is square-rooted.",
		"reward": {"luck": 5.0}, "rdesc": "x5 Luck"},
	"still": {"name": "Stillness", "icon": "1f5ff", "goal": 8.0, "rule": "No auto-rolling. Every roll is yours.",
		"reward": {"manual": 10.0, "cd": 0.7}, "rdesc": "x10 manual Luck and -30% manual cooldown"},
	"inflation": {"name": "Inflation", "icon": "1f4b8", "goal": 11.0, "rule": "Upgrade prices grow twice as fast.",
		"reward": {"discount": 1.0}, "rdesc": "Upgrades cost 10x less"},
	"lone": {"name": "Lone Charm", "icon": "1f9ff", "goal": 10.0, "rule": "Only one board cell works.",
		"reward": {"cells": 1.0}, "rdesc": "+1 board cell"},
	"dull": {"name": "Dull World", "icon": "1f32b", "goal": 12.0, "rule": "No mutations, no omens, no shooting stars.",
		"reward": {"mut": 4.0}, "rdesc": "x4 mutation chance"},
	"ascetic": {"name": "Ascetic", "icon": "1f9d8", "goal": 13.0, "rule": "No boons.",
		"reward": {"choices": 1.0, "meter": 1.5}, "rdesc": "+1 boon choice, x1.5 boon meter"},
	"chaos": {"name": "Chaos Board", "icon": "1f300", "goal": 15.0, "rule": "Your board shuffles every 20 seconds.",
		"reward": {"cells": 1.0, "coin": 1.0e6}, "rdesc": "+1 board cell and x1M Coins"},
}
const TRIAL_ORDER := ["barren", "cursed", "still", "inflation", "lone", "dull", "ascetic", "chaos"]


# ================================================================== rifts and transcend

const CURSES := {
	"dim": {"name": "Dimmed Fortune", "icon": "1f311", "fx": {"luck": 0.5}, "desc": "Luck halved"},
	"misfire": {"name": "Misfire", "icon": "1f4a8", "fx": {"chance": 0.7}, "desc": "Charms fire 30% less often"},
	"blight": {"name": "Blight", "icon": "1f940", "fx": {"mut": 0.2}, "desc": "Mutations 5x rarer"},
	"sloth": {"name": "Sloth", "icon": "1f9a5", "fx": {"rps": 0.6}, "desc": "Auto-rolls 40% slower"},
	"tarnish": {"name": "Tarnish", "icon": "1fa99", "fx": {"coin": 0.05}, "desc": "Coins x0.05"},
	"brittle": {"name": "Brittle Chains", "icon": "26d3", "fx": {"combo": 0.1}, "desc": "Combo bonus x0.1"},
	"drain": {"name": "Power Drain", "icon": "1faab", "fx": {"power": -0.3}, "desc": "Charm power -30%"},
	"shroud": {"name": "Shroud", "icon": "1f32b", "fx": {"luck": 0.7, "coin": 0.3}, "desc": "Luck x0.7 and Coins x0.3"},
}
const CURSE_ORDER := ["dim", "misfire", "tarnish", "sloth", "blight", "brittle", "drain", "shroud"]

const AETHER := {
	"spark": {"name": "Spark of Aether", "icon": "1f4a0", "pos": Vector2(0, 0), "req": [], "cost": 0.0, "grow": 0.0, "max": 1,
		"fx": {"luck": 10.0, "coin": 1000.0}, "desc": "x10 Luck and x1,000 Coins"},
	"endless": {"name": "Endless Luck", "icon": "1f340", "pos": Vector2(-1, -1), "req": ["spark"], "cost": 0.0, "grow": 0.4, "max": 20,
		"fx": {"luck": 4.0}, "desc": "x4 Luck per level"},
	"golden": {"name": "Golden Age", "icon": "1f4b0", "pos": Vector2(1, -1), "req": ["spark"], "cost": 0.0, "grow": 0.4, "max": 20,
		"fx": {"coin": 1000.0}, "desc": "x1,000 Coins per level"},
	"harvest": {"name": "Star Harvest", "icon": "1f31f", "pos": Vector2(0, -2), "req": ["endless", "golden"], "cost": 0.5, "grow": 0.6, "max": 10,
		"fx": {"sgain": 3.0}, "desc": "x3 Starlight per level"},
	"tide": {"name": "Ember Tide", "icon": "1f525", "pos": Vector2(-2, 0), "req": ["spark"], "cost": 0.3, "grow": 0.5, "max": 10,
		"fx": {"ember": 5.0}, "desc": "x5 Embers per level"},
	"breaker": {"name": "Rift Breaker", "icon": "1f300", "pos": Vector2(2, 0), "req": ["spark"], "cost": 0.3, "grow": 0.5, "max": 15,
		"fx": {"rift": 10.0}, "desc": "x10 damage in Rifts per level"},
	"ward": {"name": "Curse Ward", "icon": "1f6e1", "pos": Vector2(3, 1), "req": ["breaker"], "cost": 1.0, "grow": 0.8, "max": 3,
		"fx": {"curseward": 0.2}, "desc": "Rift curses are 20% weaker per level"},
	"chains": {"name": "Chain Mastery", "icon": "26d3", "pos": Vector2(-1, 1), "req": ["spark"], "cost": 0.5, "grow": 0.6, "max": 5,
		"fx": {"chainpow": 0.5, "burstlen": 1.0}, "desc": "+50% chain bonus and +1 Overload roll per level"},
	"treasure": {"name": "Treasure Sense", "icon": "1f48e", "pos": Vector2(1, 1), "req": ["spark"], "cost": 0.5, "grow": 0.6, "max": 5,
		"fx": {"ifind": 0.4, "iqty": 0.2}, "desc": "+40% item rarity and +20% item drops per level"},
	"keepstars": {"name": "Remembered Stars", "icon": "1f30c", "pos": Vector2(0, -3), "req": ["harvest"], "cost": 2.0, "grow": 0.0, "max": 1,
		"fx": {"keepstars": 1.0}, "desc": "Keep the Star Chart when you Transcend"},
	"keepauto": {"name": "Undying Engines", "icon": "2699", "pos": Vector2(-3, 1), "req": ["tide"], "cost": 1.0, "grow": 0.0, "max": 1,
		"fx": {}, "desc": "Keep Forge automation when you Transcend"},
	"lens": {"name": "Aether Lens", "icon": "1f52d", "pos": Vector2(0, 2), "req": ["chains", "treasure"], "cost": 1.5, "grow": 1.0, "max": 5,
		"fx": {"again": 2.0}, "desc": "x2 Aether from Transcending per level"},
}

# ================================================================== feats
## Achievements. Each one gives x1.04 Luck. type/target read from life stats.
static var _feats: Array = []


static func feats() -> Array:
	if _feats.is_empty():
		_build_feats()
	return _feats


static func _f(id: String, name: String, desc: String, type: String, target: float, icon: String) -> void:
	_feats.append({"id": id, "name": name, "desc": desc, "type": type, "target": target, "icon": icon})


static func _build_feats() -> void:
	_f("r100", "Warming Up", "Roll 100 times", "rolls", 100, "1f3b2")
	_f("r1k", "Dedicated", "Roll 1,000 times", "rolls", 1000, "1f3b2")
	_f("r10k", "Obsessed", "Roll 10,000 times", "rolls", 1e4, "1f3b2")
	_f("r100k", "Dice Machine", "Roll 100,000 times", "rolls", 1e5, "1f3b2")
	_f("r1m", "Probability Itself", "Roll 1,000,000 times", "rolls", 1e6, "1f3b2")
	var tiers := [[2, "1f535"], [3, "1f7e3"], [4, "1f7e1"], [5, "1f534"], [7, "1f31e"], [8, "1f30c"],
		[10, "1f4ae"], [12, "1f311"], [14, "1f4a5"], [16, "1f573"], [19, "1f300"], [22, "1f30b"],
		[25, "267e"], [28, "2b50"], [29, "1f308"]]
	for t in tiers:
		var nm: String = RARITIES[t[0]].name
		_f("t%d" % t[0], "%s Finder" % nm, "Roll a %s" % nm, "best_tier", t[0], t[1])
	_f("m1", "Shiny!", "Roll a Shiny mutation", "best_mut", 1, "2728")
	_f("m2", "Gold Standard", "Roll a Golden mutation", "best_mut", 2, "1f31f")
	_f("m3", "Refraction", "Roll a Prismatic mutation", "best_mut", 3, "1f308")
	_f("m4", "Into the Void", "Roll a Void mutation", "best_mut", 4, "1f573")
	_f("m5", "Heavenly", "Roll a Celestial mutation", "best_mut", 5, "1f30c")
	_f("c3", "Triple Threat", "Have 3 charms fire on one roll", "best_combo", 3, "1f4a5")
	_f("c6", "Chain Reaction", "Have 6 charms fire on one roll", "best_combo", 6, "26a1")
	_f("c10", "Overload", "Have 10 charms fire on one roll", "best_combo", 10, "1f300")
	_f("c15", "Total Cascade", "Have 15 charms fire on one roll", "best_combo", 15, "1f30a")
	_f("ch5", "Collector", "Own 5 different charms", "charms", 5, "1f9ff")
	_f("ch15", "Curator", "Own 15 different charms", "charms", 15, "1f9ff")
	_f("ch25", "Archivist", "Own 25 different charms", "charms", 25, "1f4da")
	_f("ch36", "Complete Set", "Own every charm", "charms", 36, "1f3c6")
	_f("lv10", "Perfected", "Raise a charm to level 10", "charm_lv", 10, "1f947")
	_f("g1", "Loot!", "Find your first item", "drops", 1, "1f392")
	_f("g100", "Hoarder", "Find 100 items", "drops", 100, "1f392")
	_f("g1k", "Dragon's Hoard", "Find 1,000 items", "drops", 1000, "1f409")
	_f("u1", "Legend in Hand", "Find a Unique item", "uniques", 1, "1f31f")
	_f("u8", "Unique Taste", "Find 8 different Uniques", "uniques", 8, "1f3c6")
	_f("u16", "Museum Curator", "Find every Unique", "uniques", 20, "1f3db")
	_f("cr10", "Tinkerer", "Use 10 runes", "crafts", 10, "1f528")
	_f("cr200", "Master Artificer", "Use 200 runes", "crafts", 200, "2692")
	_f("rf1", "Riftwalker", "Clear Rift tier 1", "rift", 1, "1f300")
	_f("rf10", "Rift Diver", "Clear Rift tier 10", "rift", 10, "1f300")
	_f("rf25", "Rift Lord", "Clear Rift tier 25", "rift", 25, "1f300")
	_f("rf50", "Beyond the Veil", "Clear Rift tier 50", "rift", 50, "1f30c")
	_f("ch50", "Chain Reaction", "Reach a chain of 50", "chain", 50, "26d3")
	_f("ch200", "Unbreakable", "Reach a chain of 200", "chain", 200, "26d3")
	_f("tr1", "Transcendence", "Transcend once", "transcends", 1, "1f4a0")
	_f("tr5", "Ever Onward", "Transcend 5 times", "transcends", 5, "1f4a0")
	_f("cap1", "Unboxing", "Open a capsule", "capsules", 1, "1f381")
	_f("cap50", "Capsule Fiend", "Open 50 capsules", "capsules", 50, "1f381")
	_f("cap250", "Capsule Tycoon", "Open 250 capsules", "capsules", 250, "1f381")
	_f("co6", "Millionaire", "Earn 1M Coins in one run", "run_coins", 6, "1f4b5")
	_f("co12", "Trillionaire", "Earn 1T Coins in one run", "run_coins", 12, "1f4b0")
	_f("co25", "Beyond Money", "Earn 1e25 Coins in one run", "run_coins", 25, "1f3e6")
	_f("co50", "Numbers Game", "Earn 1e50 Coins in one run", "run_coins", 50, "1f4c8")
	_f("co100", "Googol", "Earn 1e100 Coins in one run", "run_coins", 100, "267e")
	_f("rf1", "Into the Fire", "Reforge once", "reforges", 1, "1f525")
	_f("rf10", "Smith", "Reforge 10 times", "reforges", 10, "2692")
	_f("rf50", "Master Smith", "Reforge 50 times", "reforges", 50, "2692")
	_f("as1", "Starward", "Ascend once", "ascends", 1, "2b50")
	_f("as5", "Constellation", "Ascend 5 times", "ascends", 5, "1f31f")
	_f("tr1", "Tested", "Complete a Trial", "trials", 1, "1f3c6")
	_f("tr8", "Unbreakable", "Complete every Trial", "trials", 8, "1f3c6")
	_f("st1", "Wish Upon a Star", "Catch a shooting star", "stars", 1, "1f320")
	_f("st25", "Stargazer", "Catch 25 shooting stars", "stars", 25, "1f320")
	_f("bo1", "Blessed", "Pick a boon", "boons", 1, "1f31f")
	_f("bo100", "Divinely Favored", "Pick 100 boons", "boons", 100, "1f47c")
	_f("om1", "Bad Omen?", "Live through an omen", "omens", 1, "1f311")
	_f("om25", "Seer", "Live through 25 omens", "omens", 25, "1f52e")
	_f("ix25", "Cataloguer", "Fill 25 Index entries", "index", 25, "1f4d6")
	_f("ix75", "Encyclopedist", "Fill 75 Index entries", "index", 75, "1f4da")
	_f("cell12", "Big Board", "Open 12 board cells", "cells", 12, "1f4e6")
	_f("cell20", "Full House", "Open all 20 board cells", "cells", 20, "1f4e6")


# ================================================================ helpers

## Short number for plain floats (effect sizes, chances).
static func fnum(v: float) -> String:
	if absf(v) >= 1.0e6:
		return N.fmt(N.log10(absf(v)))
	if absf(v - roundf(v)) < 0.005:
		return str(int(roundf(v)))
	if absf(v) < 10.0:
		var s := "%.2f" % v
		return s.rstrip("0").rstrip(".")
	if absf(v) < 1000.0:
		var s2 := "%.1f" % v
		return s2.rstrip("0").rstrip(".")
	return N.fmt(N.log10(absf(v)))


static var _icons := {}


## Icons are cached here so textures drawn with draw_texture_rect stay alive
## (a texture only referenced by a draw call is freed and renders white).
static func icon(code: String) -> Texture2D:
	if _icons.has(code):
		return _icons[code]
	var path := "res://assets/icons/%s.svg" % code
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_icons[code] = t
	return t
