class_name Data
extends RefCounted
## All game content lives here as data, so new rarities, modifiers and
## upgrade nodes can be added without touching game logic.

# ---------------------------------------------------------------- rarities
const TIERS := [
	{"name": "Common", "color": Color("a7b3cf")},
	{"name": "Uncommon", "color": Color("7ef0b0")},
	{"name": "Rare", "color": Color("5fb4ff")},
	{"name": "Epic", "color": Color("a98bff")},
	{"name": "Legendary", "color": Color("ffc65c")},
	{"name": "Mythic", "color": Color("ff6f88")},
	{"name": "Divine", "color": Color("fff1a8")},
	{"name": "Celestial", "color": Color("8ff5ff")},
	{"name": "Ethereal", "color": Color("ff9be8")},
	{"name": "Cosmic", "color": Color("9d8cff")},
	{"name": "Primordial", "color": Color("ff8a4c")},
	{"name": "Infinite", "color": Color("ffffff")},
]
## Odds: log10 weight of tier i = i * log10(luck) - (TIER_A * i + TIER_B * i^2).
## Each tier is much harder than the last, so luck has to grow by orders of
## magnitude to push the odds toward the top tiers.
const TIER_A := 0.5
const TIER_B := 0.15
## log10 of the coin value multiplier per tier (x3 per tier).
const TIER_VALUE_STEP := 0.47712125471966244


static func tier_color(i: int, t: float = 0.0) -> Color:
	if i >= TIERS.size() - 1:
		return Color.from_hsv(fmod(t * 0.3, 1.0), 0.45, 1.0)
	return TIERS[clampi(i, 0, TIERS.size() - 1)].color


# --------------------------------------------------------------- modifiers
const TAGS := {
	"Nature": Color("7ef0b0"),
	"Gold": Color("ffc65c"),
	"Fire": Color("ff8a5c"),
	"Chaos": Color("f08cff"),
	"Arcane": Color("6fe3ff"),
	"Cosmic": Color("a98bff"),
}

## kind: mult (coin multiplier), bump (tier up), reroll, luckroll, echo, chain,
## shard, charge, streak, phoenix, wild, surge, singularity
const MODS := {
	"clover": {"name": "Lucky Clover", "tag": "Nature", "chance": 0.15, "kind": "mult", "val": 2.0, "desc": "x2 Coins"},
	"golden": {"name": "Golden Touch", "tag": "Gold", "chance": 0.10, "kind": "mult", "val": 3.0, "desc": "x3 Coins"},
	"second": {"name": "Second Chance", "tag": "Chaos", "chance": 0.12, "kind": "reroll", "val": 1.0, "desc": "Reroll the rarity, keep the better"},
	"firedice": {"name": "Fire Dice", "tag": "Fire", "chance": 0.08, "kind": "bump", "val": 1.0, "desc": "Rarity +1 tier"},
	"echo": {"name": "Echo", "tag": "Arcane", "chance": 0.07, "kind": "echo", "val": 4.0, "desc": "Payout echoes 4 times"},
	"chain": {"name": "Chain Spark", "tag": "Chaos", "chance": 0.07, "kind": "chain", "val": 1.0, "desc": "Triggers another random modifier"},
	"magnet": {"name": "Shard Magnet", "tag": "Gold", "chance": 0.10, "kind": "shard", "val": 4.0, "desc": "x4 Shards"},
	"inferno": {"name": "Inferno", "tag": "Fire", "chance": 0.04, "kind": "mult", "val": 10.0, "desc": "x10 Coins"},
	"fourleaf": {"name": "Four-Leaf", "tag": "Nature", "chance": 0.06, "kind": "luckroll", "val": 2.0, "desc": "Reroll with x2 Luck, keep the better"},
	"battery": {"name": "Battery", "tag": "Arcane", "chance": 1.0, "kind": "charge", "val": 50.0, "desc": "Charges every roll; at 25 charges releases x50"},
	"midas": {"name": "Midas", "tag": "Gold", "chance": 0.02, "kind": "mult", "val": 25.0, "desc": "x25 Coins"},
	"overgrowth": {"name": "Overgrowth", "tag": "Nature", "chance": 0.06, "kind": "streak", "val": 3.0, "desc": "Streak +3"},
	"phoenix": {"name": "Phoenix", "tag": "Fire", "chance": 0.05, "kind": "phoenix", "val": 3.0, "desc": "A Common or Uncommon roll rises to Epic"},
	"wild": {"name": "Wild Card", "tag": "Chaos", "chance": 0.06, "kind": "wild", "val": 2.0, "desc": "Counts as 3 modifiers for combos"},
	"surge": {"name": "Arcane Surge", "tag": "Arcane", "chance": 0.03, "kind": "surge", "val": 1.0, "desc": "Every other modifier gets a second trigger check"},
	"jackpot": {"name": "Jackpot", "tag": "Gold", "chance": 0.006, "kind": "mult", "val": 777.0, "desc": "x777 Coins"},
	"starfall": {"name": "Starfall", "tag": "Cosmic", "chance": 0.015, "kind": "bump", "val": 3.0, "desc": "Rarity +3 tiers"},
	"singularity": {"name": "Singularity", "tag": "Cosmic", "chance": 0.002, "kind": "singularity", "val": 10000.0, "desc": "x10000 Coins and +5 combo"},
}
const MOD_ORDER := ["clover", "golden", "second", "firedice", "echo", "chain", "magnet", "inferno",
	"fourleaf", "battery", "midas", "overgrowth", "phoenix", "wild", "surge", "jackpot", "starfall", "singularity"]
const BATTERY_NEED := 25
const MAX_CHANCE := 0.75

const COMBO_NAMES := {2: "DOUBLE", 3: "TRIPLE", 4: "QUAD", 5: "PENTA", 6: "HEXA", 7: "MEGA", 8: "ULTRA",
	10: "HYPER", 12: "GODLIKE", 15: "IMPOSSIBLE", 20: "BEYOND"}
const SYNERGY_NAMES := {"Nature": "BLOOM", "Gold": "GOLD RUSH", "Fire": "WILDFIRE",
	"Chaos": "PANDEMONIUM", "Arcane": "RESONANCE", "Cosmic": "SUPERNOVA"}


static func combo_name(n: int) -> String:
	var best := ""
	for k in COMBO_NAMES:
		if n >= k:
			best = COMBO_NAMES[k]
	return best


# ---------------------------------------------------------- constellations
## Named modifier combos: when every listed modifier fires on the same roll,
## the constellation lights up with its own effect on top of the normal payout.
## fx keys: coin (x Coins), shard (x Shards), tier (+tiers), combo (+combo count),
## streak (+streak), super (next N rolls trigger every modifier),
## buff_coin / buff_luck / buff_chance: [value, seconds].
const CONSTELLATIONS := {
	"binary": {"name": "Binary Star", "mods": ["second", "fourleaf"], "fx": {"tier": 1}, "desc": "Rarity +1 tier", "color": Color("8ff5ff")},
	"nursery": {"name": "Stellar Nursery", "mods": ["clover", "magnet"], "fx": {"shard": 20.0}, "desc": "x20 Shards", "color": Color("7ef0b0")},
	"comet": {"name": "Comet Tail", "mods": ["echo", "overgrowth"], "fx": {"streak": 10}, "desc": "Streak +10", "color": Color("6fe3ff")},
	"wormhole": {"name": "Wormhole", "mods": ["chain", "wild"], "fx": {"combo": 4}, "desc": "Counts as 4 extra modifiers", "color": Color("f08cff")},
	"meteor": {"name": "Meteor Shower", "mods": ["firedice", "inferno"], "fx": {"coin": 25.0}, "desc": "x25 Coins", "color": Color("ff8a5c")},
	"eldorado": {"name": "El Dorado", "mods": ["golden", "midas"], "fx": {"coin": 50.0}, "desc": "x50 Coins", "color": Color("ffc65c")},
	"pulsar": {"name": "Pulsar", "mods": ["battery", "surge"], "fx": {"buff_luck": [2.0, 30.0]}, "desc": "x2 Luck for 30s", "color": Color("8ff5ff")},
	"flare": {"name": "Solar Flare", "mods": ["phoenix", "inferno"], "fx": {"coin": 10.0, "buff_coin": [3.0, 30.0]}, "desc": "x10 Coins, then x3 Coins for 30s", "color": Color("ff9e5e")},
	"gaia": {"name": "Gaia", "mods": ["clover", "fourleaf", "overgrowth"], "fx": {"buff_luck": [3.0, 60.0]}, "desc": "x3 Luck for 60s", "color": Color("7ef0b0")},
	"aurora": {"name": "Aurora", "mods": ["echo", "surge", "chain"], "fx": {"buff_chance": [1.5, 45.0]}, "desc": "x1.5 trigger chances for 45s", "color": Color("a98bff")},
	"eclipse": {"name": "Total Eclipse", "mods": ["jackpot", "golden", "clover"], "fx": {"coin": 5000.0}, "desc": "x5000 Coins", "color": Color("fff1a8")},
	"blackhole": {"name": "Black Hole", "mods": ["singularity", "echo"], "fx": {"coin": 1000.0, "super": 5}, "desc": "x1000 Coins, next 5 rolls trigger every modifier", "color": Color("9d8cff")},
	"bigbang": {"name": "Big Bang", "mods": ["singularity", "starfall", "jackpot"], "fx": {"coin": 1.0e6, "tier": 2}, "desc": "x1,000,000 Coins and +2 tiers", "color": Color("ffffff")},
}
const CONSTELLATION_ORDER := ["binary", "nursery", "comet", "wormhole", "meteor", "eldorado", "pulsar",
	"flare", "gaia", "aurora", "eclipse", "blackhole", "bigbang"]


# ------------------------------------------------------------ star systems
## Each Ascend jumps to a new star system chosen from three. Its rules last until the next Ascend.
## fx: log10 or flat adjustments added to stats (coin, luck, shard, chance, combo, fortune, fate,
## speed_mult, cd_mult, streak_cap, tier_bonus_chance).
const SYSTEMS := {
	"home": {"name": "Sol", "desc": "Your home system. No special rules.", "fx": {}, "color": Color("ffc65c")},
	"gravity": {"name": "Gravity Well", "desc": "Streaks pull harder: +20 max streak.", "fx": {"streak_cap": 20.0}, "color": Color("a98bff")},
	"dying": {"name": "Dying Star", "desc": "High risk, high reward: x5 Coins, but Luck x0.7.", "fx": {"coin": 5.0, "luck": 0.7}, "color": Color("ff6f88")},
	"binary": {"name": "Binary Pair", "desc": "Two suns: all trigger chances x1.35, combo bonus x0.5.", "fx": {"chance": 1.35, "combo": 0.5}, "color": Color("8ff5ff")},
	"pulsar": {"name": "Pulsar", "desc": "Spinning fast: auto-roll speed x2, manual cooldown x1.5.", "fx": {"speed_mult": 2.0, "cd_mult": 1.5}, "color": Color("6fe3ff")},
	"nursery": {"name": "Stellar Nursery", "desc": "Newborn stars: x15 Shards, x0.5 Coins.", "fx": {"shard": 15.0, "coin": 0.5}, "color": Color("7ef0b0")},
	"nebula": {"name": "Veiled Nebula", "desc": "Hidden fortunes: Luck x1.3, Coins x0.5.", "fx": {"luck": 1.3, "coin": 0.5}, "color": Color("f08cff")},
	"quasar": {"name": "Quasar", "desc": "Blinding energy: Fortune gain x1.5, Coins x0.6.", "fx": {"fortune": 1.5, "coin": 0.6}, "color": Color("ffffff")},
	"ringworld": {"name": "Ringworld", "desc": "Orbiting fortune: the manual cooldown is halved.", "fx": {"cd_mult": 0.5}, "color": Color("ff9e5e")},
	"twin": {"name": "Twin Moons", "desc": "Echoing tides: 5% chance for any roll to gain +1 tier.", "fx": {"tier_bonus_chance": 0.05}, "color": Color("a7b3cf")},
}
const SYSTEM_ORDER := ["home", "gravity", "dying", "binary", "pulsar", "nursery", "nebula", "quasar", "ringworld", "twin"]


# ------------------------------------------------------------------ events
## Random space events offer a choice. Each option: label, odds of success, and outcomes.
## Outcome keys: coins_pct (gain/lose a % of held coins), income_s (seconds of income),
## shards_pct, buff_coin/buff_luck/buff_chance/buff_shard [val, s], super (rolls), text.
const EVENTS := {
	"comet": {"name": "Passing Comet", "text": "A comet streaks across the system, shedding stardust.",
		"a": {"label": "Ride the tail", "odds": 1.0, "win": {"buff_coin": [3.0, 45.0], "text": "x3 Coins for 45s"}},
		"b": {"label": "Mine it (risk 20% of coins)", "odds": 0.55, "win": {"coins_pct": 0.6, "text": "+60% Coins!"}, "lose": {"coins_pct": -0.2, "text": "The comet broke apart. -20% Coins"}}},
	"anomaly": {"name": "Spatial Anomaly", "text": "Something flickers at the edge of the scanner.",
		"a": {"label": "Probe it", "odds": 0.5, "win": {"buff_luck": [5.0, 25.0], "text": "x5 Luck for 25s"}, "lose": {"text": "It vanished. Nothing happens."}},
		"b": {"label": "Log it and move on", "odds": 1.0, "win": {"shards_pct": 0.1, "text": "+10% Shards from the readings"}}},
	"flare": {"name": "Solar Flare", "text": "A flare is about to hit. Shield up or try to harness it?",
		"a": {"label": "Raise shields", "odds": 1.0, "win": {"buff_shard": [3.0, 60.0], "text": "x3 Shards for 60s"}},
		"b": {"label": "Harness it (risk 10% of coins)", "odds": 0.5, "win": {"buff_coin": [10.0, 30.0], "text": "x10 Coins for 30s!"}, "lose": {"coins_pct": -0.1, "text": "Overloaded. -10% Coins"}}},
	"derelict": {"name": "Derelict Probe", "text": "An ancient probe drifts by, still humming.",
		"a": {"label": "Salvage it", "odds": 1.0, "win": {"income_s": 120.0, "text": "Salvaged 2 minutes of income"}},
		"b": {"label": "Decode its logs", "odds": 0.4, "win": {"super": 10, "text": "Next 10 rolls trigger every modifier!"}, "lose": {"text": "The logs were corrupted."}}},
	"wormhole": {"name": "Unstable Wormhole", "text": "A wormhole tears open. It could lead anywhere.",
		"a": {"label": "Dive in (risk 30% of coins)", "odds": 0.35, "win": {"coins_pct": 2.0, "text": "Jackpot dimension! x3 Coins"}, "lose": {"coins_pct": -0.3, "text": "Lost in the void. -30% Coins"}},
		"b": {"label": "Send a drone", "odds": 1.0, "win": {"buff_chance": [1.5, 40.0], "text": "x1.5 trigger chances for 40s"}}},
	"merchant": {"name": "Stellar Merchant", "text": "A trader offers a deal: your shards for luck.",
		"a": {"label": "Trade 25% of Shards", "odds": 1.0, "win": {"shards_pct": -0.25, "buff_luck": [3.0, 60.0], "text": "x3 Luck for 60s"}},
		"b": {"label": "Haggle (50/50)", "odds": 0.5, "win": {"buff_luck": [3.0, 60.0], "text": "Free deal! x3 Luck for 60s"}, "lose": {"shards_pct": -0.4, "text": "Scammed. -40% Shards"}}},
	"cargo": {"name": "Drifting Cargo Pod", "text": "A sealed cargo pod tumbles past. Something valuable rattles inside.",
		"a": {"label": "Crack it open", "odds": 1.0, "win": {"item": 2, "text": "Found gear (Rare or better)"}},
		"b": {"label": "Bypass the lock (40%)", "odds": 0.4, "win": {"item": 3, "text": "Found gear (Epic or better)!"}, "lose": {"text": "The pod self-destructed."}}},
}
const EVENT_ORDER := ["comet", "anomaly", "flare", "derelict", "wormhole", "merchant", "cargo"]


# -------------------------------------------------------------------- gear
## Equippable items drop from rolls. Each has a slot, a rarity and 1-5 random stats.
## Stats grow with rarity via GEAR_QUALITY. Item stats stay through every prestige.
const GEAR_SLOTS := ["hull", "engine", "scanner", "core", "relic"]
const GEAR_SLOT_NAMES := {"hull": "Hull", "engine": "Engine", "scanner": "Scanner", "core": "Core", "relic": "Relic"}
const GEAR_SLOT_GLYPH := {"hull": "⬢", "engine": "➤", "scanner": "◉", "core": "✹", "relic": "♦"}
const GEAR_RARITIES := [
	{"name": "Common", "color": Color("a7b3cf"), "affixes": 1, "weight": 60.0},
	{"name": "Uncommon", "color": Color("7ef0b0"), "affixes": 2, "weight": 26.0},
	{"name": "Rare", "color": Color("5fb4ff"), "affixes": 2, "weight": 10.0},
	{"name": "Epic", "color": Color("a98bff"), "affixes": 3, "weight": 3.2},
	{"name": "Legendary", "color": Color("ffc65c"), "affixes": 4, "weight": 0.7},
	{"name": "Mythic", "color": Color("ff6f88"), "affixes": 5, "weight": 0.1},
]
const GEAR_QUALITY := [1.0, 1.6, 2.4, 3.5, 5.0, 7.0]
## kind: mul = multiplier x(1 + per*q), add = flat +per*q
const GEAR_STATS := {
	"coin": {"kind": "mul", "per": 0.1, "text": "Coins"},
	"luck": {"kind": "mul", "per": 0.025, "text": "Luck"},
	"shard": {"kind": "mul", "per": 0.4, "text": "Shards"},
	"chance": {"kind": "mul", "per": 0.02, "text": "trigger chances"},
	"combo": {"kind": "mul", "per": 0.1, "text": "combo bonus"},
	"fortune": {"kind": "mul", "per": 0.04, "text": "Fortune gain"},
	"speed_mult": {"kind": "mul", "per": 0.05, "text": "auto-roll speed"},
	"quick": {"kind": "add", "per": 0.05, "text": "manual roll speed", "pct": true},
	"streak_cap": {"kind": "add", "per": 2.0, "text": "max streak", "round": true},
	"offline": {"kind": "add", "per": 0.03, "text": "offline earnings", "pct": true},
	"drop": {"kind": "add", "per": 0.06, "text": "item drop rate", "pct": true},
}
const GEAR_POOLS := {
	"hull": ["coin", "streak_cap", "offline", "shard"],
	"engine": ["speed_mult", "quick", "combo", "drop"],
	"scanner": ["luck", "chance", "drop", "combo"],
	"core": ["coin", "combo", "shard", "fortune"],
	"relic": ["luck", "coin", "fortune", "chance", "drop"],
}
const GEAR_BASES := {
	"hull": ["Plating", "Hull", "Bulwark"], "engine": ["Thruster", "Drive", "Ion Engine"],
	"scanner": ["Scanner", "Lens", "Sensor Array"], "core": ["Core", "Reactor", "Heart"],
	"relic": ["Relic", "Idol", "Star Shard"],
}
const GEAR_PREFIX := [["Rusty", "Salvaged", "Patched"], ["Tuned", "Polished", "Sturdy"],
	["Quantum", "Ionized", "Gleaming"], ["Nebular", "Void-forged", "Radiant"],
	["Stellar", "Celestial", "Astral"], ["Primordial", "Singularity", "Eternal"]]
const GEAR_SUFFIX := {"coin": "of Riches", "luck": "of Fortune", "shard": "of Crystals", "chance": "of Sparks",
	"combo": "of Chains", "fortune": "of Destiny", "speed_mult": "of Haste", "quick": "of Reflexes",
	"streak_cap": "of Momentum", "offline": "of Dreams", "drop": "of Plunder"}
const GEAR_INV_MAX := 40


static func gear_stat_text(key: String, v: float) -> String:
	var st: Dictionary = GEAR_STATS[key]
	if st.kind == "mul":
		return "x%s %s" % [_num(snappedf(v, 0.01)), st.text]
	if st.get("pct", false):
		return "+%s%% %s" % [_num(snappedf(v * 100.0, 0.1)), st.text]
	return "+%s %s" % [_num(v), st.text]


# ------------------------------------------------------------------- cards
const HAND_NAMES := ["High Card", "Pair", "Two Pair", "Three of a Kind", "Straight", "Flush",
	"Full House", "Four of a Kind", "Straight Flush", "Royal Flush"]
const HAND_MULTS := [1.5, 2.0, 3.0, 5.0, 10.0, 15.0, 25.0, 60.0, 250.0, 2000.0]
const SUITS := ["♠", "♥", "♦", "♣"]
const SUIT_COLORS := [Color("8ff5ff"), Color("ff6f88"), Color("ffc65c"), Color("7ef0b0")]
const RANKS := {11: "J", 12: "Q", 13: "K", 14: "A"}


static func rank_str(r: int) -> String:
	return RANKS.get(r, str(r))


# ------------------------------------------------------------------- slots
const SLOT_SYMBOLS := [
	{"id": "cherry", "glyph": "🍒", "text": "CHERRY", "w": 30.0, "color": Color("ff6f88")},
	{"id": "clover", "glyph": "☘", "text": "CLOVER", "w": 22.0, "color": Color("7ef0b0")},
	{"id": "bell", "glyph": "♪", "text": "BELL", "w": 18.0, "color": Color("ffc65c")},
	{"id": "bar", "glyph": "BAR", "text": "BAR", "w": 14.0, "color": Color("a7b3cf")},
	{"id": "star", "glyph": "★", "text": "STAR", "w": 8.0, "color": Color("8ff5ff")},
	{"id": "diamond", "glyph": "◆", "text": "DIAMOND", "w": 5.0, "color": Color("6fe3ff")},
	{"id": "seven", "glyph": "7", "text": "SEVEN", "w": 3.0, "color": Color("ff8a4c")},
]
## What three of a kind gives. type: coin / luck / chance / combo / super / shards
const SLOT_PAYOUTS := {
	"cherry": {"name": "Cherry Bomb", "type": "coin", "val": 5.0, "dur": 30.0},
	"clover": {"name": "Lucky Streak", "type": "luck", "val": 1.5, "dur": 30.0},
	"bell": {"name": "Ring Ring", "type": "chance", "val": 2.0, "dur": 30.0},
	"bar": {"name": "Combo Bar", "type": "combo", "val": 10.0, "dur": 30.0},
	"star": {"name": "Supernova", "type": "super", "val": 10.0, "dur": 0.0},
	"diamond": {"name": "Diamond Mine", "type": "shards", "val": 500.0, "dur": 0.0},
	"seven": {"name": "JACKPOT 777", "type": "coin", "val": 777.0, "dur": 60.0},
}


# ------------------------------------------------------------------- wheel
const WHEEL_TYPES := {
	"coins": {"name": "Coins", "color": Color("ffc65c"), "desc": "x2 Coins per stack"},
	"luck": {"name": "Luck", "color": Color("7ef0b0"), "desc": "x1.05 Luck per stack"},
	"chance": {"name": "Trigger", "color": Color("f08cff"), "desc": "x1.05 trigger chance per stack"},
	"combo": {"name": "Combo", "color": Color("ff8a5c"), "desc": "x1.5 combo bonus per stack"},
	"shards": {"name": "Shards", "color": Color("6fe3ff"), "desc": "x2 Shards per stack"},
	"fortune": {"name": "Fortune", "color": Color("a98bff"), "desc": "x1.25 Fortune gain per stack"},
	"respin": {"name": "Respin", "color": Color("ffffff"), "desc": "Spin again twice"},
}
const WHEEL_ORDER := ["coins", "luck", "chance", "combo", "shards", "fortune", "respin"]


# ------------------------------------------------------------------- stats
## Stats combined by multiplying (stored as log10 sums). Everything else adds.
const MUL_STATS := ["coin", "shard", "luck", "chance", "combo", "fortune", "fate", "destiny",
	"hand_mult", "slot_mult", "wheel_power"]

const BASE_STATS := {
	"coin": 0.0, "shard": 0.0, "luck": 0.0, "speed": 0.0, "auto": 0.0, "chance": 0.0,
	"power": 1.0, "combo": 0.0, "streak_cap": 10.0, "offline": 0.25, "autobuy": 0.0,
	"fortune": 0.0, "fate": 0.0, "destiny": 0.0, "cards": 0.0, "card_speed": 0.0,
	"hand_mult": 0.0, "hand_dur": 45.0, "cards_auto": 0.0, "slots": 0.0, "slot_speed": 0.0,
	"slot_luck": 0.0, "slot_mult": 0.0, "wheel": 0.0, "wheel_speed": 0.0, "wheel_power": 0.0,
	"wheel_slots": 0.0, "quick": 0.0, "start": 0.0, "highroller": 0.0, "autoprestige": 0.0,
}


## Human readable text for one effect at a given per-level value.
static func fx_text(key: String, v: float) -> String:
	if key.begins_with("unlock:"):
		var id := key.substr(7)
		var m: Dictionary = MODS[id]
		return "Unlock modifier %s (%s)" % [m.name, m.desc]
	if key.begins_with("chance:"):
		return "x%s %s trigger chance" % [_num(v), MODS[key.substr(7)].name]
	match key:
		"coin": return "x%s Coins" % _num(v)
		"shard": return "x%s Shards" % _num(v)
		"luck": return "x%s Luck" % _num(v)
		"speed": return "+%s auto-rolls/sec" % _num(v)
		"quick": return "+%s%% manual roll speed" % _num(v * 100.0)
		"auto": return "Unlock Auto-Roll"
		"chance": return "x%s all trigger chances" % _num(v)
		"power": return "+%s modifier power" % _num(v)
		"combo": return "x%s combo bonus" % _num(v)
		"streak_cap": return "+%s max streak" % _num(v)
		"offline": return "+%s%% offline earnings" % _num(v * 100.0)
		"autobuy": return "Unlock Auto-Buy: 1 small upgrade per second, never spending over 10% of what you hold"
		"fortune": return "x%s Fortune gain" % _num(v)
		"fate": return "x%s Fate gain" % _num(v)
		"destiny": return "x%s Destiny gain" % _num(v)
		"cards": return "Unlock the CARDS table"
		"card_speed": return "-%s rolls needed per hand" % _num(v)
		"hand_mult": return "x%s card hand bonus" % _num(v)
		"hand_dur": return "+%ss card buff duration" % _num(v)
		"cards_auto": return "Auto-play hands with smart holds"
		"slots": return "Unlock the SLOTS machine"
		"slot_speed": return "-%ss between free spins" % _num(v)
		"slot_luck": return "+%s slot luck (rarer symbols)" % _num(v)
		"slot_mult": return "x%s slot payouts" % _num(v)
		"wheel": return "Unlock the WHEEL of Destiny"
		"wheel_speed": return "-%ss between wheel spins" % _num(v)
		"wheel_power": return "x%s wheel stack power" % _num(v)
		"wheel_slots": return "+%s wheel segment" % _num(v)
		"start": return "Start each run with %s Coins" % N.fmt(v)
		"highroller": return "Common and Uncommon rolls pay nothing. Rare and better pay x8"
		"autoprestige": return "Unlock Auto Cash Out"
	return "%s %s" % [key, _num(v)]


static func _num(v: float) -> String:
	if absf(v - roundf(v)) < 0.001:
		return str(int(roundf(v)))
	if v < 10.0:
		return ("%.2f" % v).trim_suffix("0")
	return "%.1f" % v


# ------------------------------------------------------------------- trees
## cur: currency the tree spends. layer: which reset wipes it (0 = Cash Out).
const TREES := {
	"main": {"name": "Upgrade Tree", "cur": "coins", "color": Color("7fb8ff"), "spacing": 150.0},
	"fortune": {"name": "Fortune Tree", "cur": "fortune", "color": Color("a98bff"), "spacing": 150.0},
	"fate": {"name": "Fate Tree", "cur": "fate", "color": Color("7ef0d8"), "spacing": 150.0},
	"destiny": {"name": "Destiny Tree", "cur": "destiny", "color": Color("ff9e5e"), "spacing": 150.0},
}
const BRANCHES := {
	"main": {"wealth": 0.0, "odds": 60.0, "mods": 120.0, "combo": 180.0, "speed": 240.0, "shard": 300.0},
	"fortune": {"wealth": 0.0, "odds": 72.0, "unlock": 144.0, "cards": 216.0, "auto": 288.0},
	"fate": {"slots": 0.0, "odds": 90.0, "power": 180.0, "cards": 270.0},
	"destiny": {"wheel": 0.0, "odds": 90.0, "gain": 180.0, "power": 270.0},
}
const BRANCH_NAMES := {"wealth": "Wealth", "odds": "Odds", "mods": "Modifiers", "combo": "Combos",
	"speed": "Automation", "shard": "Crystals", "unlock": "Relics", "cards": "Cards", "auto": "Automation",
	"slots": "Slots", "power": "Power", "wheel": "Wheel", "gain": "Ascension"}

static var _nodes: Dictionary = {}


static func nodes() -> Dictionary:
	if _nodes.is_empty():
		_build_nodes()
	return _nodes


const MAIN_DISCOUNT := 0.4


static func _n(tree: String, id: String, name: String, branch: String, parent: String, depth: int,
		lane: float, cost: float, growth: float, max_lv: int, fx: Dictionary,
		kind: String = "small", cur: String = "", reveal: Dictionary = {}) -> void:
	var t: Dictionary = TREES[tree]
	var angle := 0.0
	if branch != "":
		angle = deg_to_rad(BRANCHES[tree][branch])
	var pos := Vector2.ZERO
	if growth <= 0.0:
		growth = _auto_growth(fx, tree)
	# deep main-tree nodes are a long-term goal, not something one run buys out
	if tree == "main" and depth > 3:
		cost += pow(depth - 3, 2.0) * 2.5
	# manual rolls have a cooldown, so main-tree prices sit lower to match
	if tree == "main" and cur == "":
		cost = maxf(minf(cost, 1.0), cost - MAIN_DISCOUNT)
	if depth > 0:
		var r := depth * float(t.spacing)
		pos = Vector2.from_angle(angle + lane * 82.0 / r) * r
	_nodes[id] = {
		"id": id, "tree": tree, "name": name, "branch": branch, "parent": parent,
		"cost": cost, "growth": growth, "max": max_lv, "fx": fx, "kind": kind,
		"cur": cur if cur != "" else str(t.cur), "reveal": reveal, "pos": pos,
	}


## Picks a cost growth so every level gives roughly the same income gain per
## cost. Keeps the economy polynomial instead of exploding.
static func _auto_growth(fx: Dictionary, tree: String) -> float:
	var e := 0.0
	for k in fx:
		var v: float = fx[k]
		match k:
			"coin", "start": e += N.log10(v)
			"luck": e += 2.6 * N.log10(v)
			"chance": e += 1.0 * N.log10(v)
			"combo": e += 0.75 * N.log10(v)
			"shard": e += 0.7 * N.log10(v)
			"power": e += 0.5 * v
			"fortune", "fate", "destiny": e += N.log10(v)
			"hand_mult", "slot_mult", "wheel_power": e += 0.5 * N.log10(v)
			_:
				if k.begins_with("chance:"):
					e += 0.6 * N.log10(v)
	var K: float = {"main": 0.09, "fortune": 0.06, "fate": 0.06, "destiny": 0.08}[tree]
	return maxf(1.6, pow(10.0, absf(e) / K))


static func _build_nodes() -> void:
	var M := "main"
	# root
	_n(M, "origin", "Beginner's Luck", "", "", 0, 0, 1.0, 0.0, 5, {"coin": 1.5}, "notable")
	# wealth
	_n(M, "w1", "Pocket Change", "wealth", "origin", 1, 0, 1.3, 0.0, 10, {"coin": 1.25})
	_n(M, "w2", "Compound Interest", "wealth", "w1", 2, 0, 3.0, 0.0, 15, {"coin": 1.3})
	_n(M, "w3", "Lucky Penny", "wealth", "w1", 2, 1, 3.5, 0.0, 10, {"luck": 1.02})
	_n(M, "w4", "Gold Reserve", "wealth", "w2", 3, 0, 5.0, 0.0, 20, {"coin": 1.5})
	_n(M, "w5", "Investor", "wealth", "w2", 3, -1, 5.5, 4.0, 6, {"streak_cap": 5.0})
	_n(M, "w6", "Tax Haven", "wealth", "w3", 3, 1, 7.0, 0.0, 5, {"coin": 2.0})
	_n(M, "w7", "Bull Market", "wealth", "w4", 4, 0, 9.0, 0.0, 25, {"coin": 1.6})
	_n(M, "w8", "HIGH ROLLER", "wealth", "w5", 4, -1, 10.0, 10.0, 1, {"highroller": 1.0}, "keystone")
	_n(M, "w9", "Golden Age", "wealth", "w7", 5, 0, 14.0, 0.0, 20, {"coin": 2.5})
	_n(M, "w10", "Interest on Interest", "wealth", "w7", 5, 1, 15.0, 0.0, 10, {"combo": 1.25})
	_n(M, "w11", "Dragon Hoard", "wealth", "w9", 6, 0, 22.0, 0.0, 10, {"coin": 5.0}, "small", "", {"best_tier": 6})
	_n(M, "w12", "Midas Throne", "wealth", "w11", 7, 0, 35.0, 0.0, 10, {"coin": 10.0}, "notable")
	# odds
	_n(M, "o1", "Four Leaves", "odds", "origin", 1, 0, 1.7, 0.0, 10, {"luck": 1.02})
	_n(M, "o2", "Rabbit's Foot", "odds", "o1", 2, 0, 3.2, 0.0, 10, {"luck": 1.025})
	_n(M, "o3", "Horseshoe", "odds", "o1", 2, 1, 4.0, 0.0, 10, {"chance": 1.025})
	_n(M, "o4", "Loaded Dice", "odds", "o2", 3, 0, 6.0, 0.0, 10, {"luck": 1.03})
	_n(M, "o5", "Wishbone", "odds", "o2", 3, -1, 6.5, 0.0, 10, {"chance": 1.04})
	_n(M, "o6", "Fate's Favor", "odds", "o4", 4, 0, 10.0, 0.0, 10, {"luck": 1.04})
	_n(M, "o7", "Rainbow's End", "odds", "o4", 4, 1, 12.0, 1.0, 1, {"unlock:fourleaf": 1.0}, "notable")
	_n(M, "o8", "Probability Engine", "odds", "o6", 5, 0, 15.0, 0.0, 10, {"luck": 1.05})
	_n(M, "o9", "GLASS CANNON", "odds", "o6", 5, -1, 13.0, 1.0, 1, {"chance": 0.5, "power": 3.0}, "keystone")
	_n(M, "o10", "Quantum Luck", "odds", "o8", 6, 0, 24.0, 0.0, 10, {"luck": 1.06})
	_n(M, "o11", "Laplace's Demon", "odds", "o10", 7, 0, 40.0, 0.0, 5, {"luck": 1.1}, "notable")
	# modifiers
	_n(M, "m1", "Lucky Clover", "mods", "origin", 1, 0, 1.5, 1.0, 1, {"unlock:clover": 1.0}, "notable")
	_n(M, "m2", "Clover Patch", "mods", "m1", 2, 0, 2.5, 0.0, 8, {"chance:clover": 1.15})
	_n(M, "m3", "Golden Touch", "mods", "m1", 2, 1, 3.0, 1.0, 1, {"unlock:golden": 1.0}, "notable")
	_n(M, "m4", "Second Chance", "mods", "m1", 2, -1, 3.5, 1.0, 1, {"unlock:second": 1.0}, "notable")
	_n(M, "m5", "Fire Dice", "mods", "m2", 3, 0, 4.5, 1.0, 1, {"unlock:firedice": 1.0}, "notable")
	_n(M, "m6", "Midas Lessons", "mods", "m3", 3, 1.2, 4.0, 0.0, 8, {"chance:golden": 1.15})
	_n(M, "m7", "Echo Chamber", "mods", "m4", 3, -1.2, 8.0, 1.0, 1, {"unlock:echo": 1.0}, "notable")
	_n(M, "m8", "Chain Spark", "mods", "m5", 4, 0, 10.0, 1.0, 1, {"unlock:chain": 1.0}, "notable")
	_n(M, "m9", "Midas", "mods", "m6", 4, 1.6, 13.0, 1.0, 1, {"unlock:midas": 1.0}, "notable")
	_n(M, "m10", "Inferno", "mods", "m5", 4, -0.8, 11.0, 1.0, 1, {"unlock:inferno": 1.0}, "notable")
	_n(M, "m11", "Reverb", "mods", "m7", 4, -1.9, 7.5, 0.0, 8, {"chance:echo": 1.2})
	_n(M, "m12", "Modifier Mastery", "mods", "m8", 5, 0, 11.0, 0.0, 20, {"power": 0.05})
	_n(M, "m13", "Jackpot", "mods", "m9", 5, 1.6, 20.0, 1.0, 1, {"unlock:jackpot": 1.0}, "notable")
	_n(M, "m14", "Overclock", "mods", "m12", 6, 0, 18.0, 0.0, 15, {"chance": 1.05})
	_n(M, "m15", "Phoenix", "mods", "m12", 6, -1.2, 22.0, 1.0, 1, {"unlock:phoenix": 1.0}, "notable")
	_n(M, "m16", "Arcane Surge", "mods", "m14", 7, 0, 32.0, 1.0, 1, {"unlock:surge": 1.0}, "notable", "", {"best_combo": 5})
	_n(M, "m17", "Inferno Core", "mods", "m10", 5, -1.0, 12.0, 0.0, 8, {"chance:inferno": 1.2})
	# combos
	_n(M, "c1", "Combo Theory", "combo", "origin", 1, 0, 2.0, 0.0, 10, {"combo": 1.2})
	_n(M, "c2", "Wild Card", "combo", "c1", 2, 0, 7.0, 1.0, 1, {"unlock:wild": 1.0}, "notable")
	_n(M, "c3", "Battery", "combo", "c1", 2, 1, 6.0, 1.0, 1, {"unlock:battery": 1.0}, "notable")
	_n(M, "c4", "Synergy", "combo", "c2", 3, 0, 6.0, 0.0, 15, {"combo": 1.3})
	_n(M, "c5", "Capacitor", "combo", "c3", 3, 1.2, 5.5, 0.0, 10, {"power": 0.025})
	_n(M, "c6", "Overgrowth", "combo", "c2", 3, -1.2, 9.0, 1.0, 1, {"unlock:overgrowth": 1.0}, "notable")
	_n(M, "c7", "Combo Breaker", "combo", "c4", 4, 0, 9.0, 0.0, 15, {"combo": 1.5})
	_n(M, "c8", "MOMENTUM", "combo", "c6", 4, -1.4, 10.0, 1.0, 1, {"streak_cap": 50.0, "combo": 0.5}, "keystone")
	_n(M, "c9", "Chain Reaction", "combo", "c7", 5, 0, 12.0, 0.0, 8, {"chance:chain": 1.25})
	_n(M, "c10", "Harmonics", "combo", "c7", 5, 1.2, 16.0, 0.0, 10, {"combo": 2.0})
	_n(M, "c11", "Pandemonium", "combo", "c9", 6, 0, 24.0, 0.0, 10, {"combo": 3.0}, "small", "", {"best_combo": 6})
	# speed / automation
	_n(M, "a1", "Auto-Roller", "speed", "origin", 1, 0, 2.0, 1.0, 1, {"auto": 1.0, "speed": 0.5}, "notable")
	_n(M, "a2", "Greased Gears", "speed", "a1", 2, 0, 3.0, 5.0, 12, {"speed": 0.25})
	_n(M, "q1", "Quick Hands", "speed", "a1", 2, -1, 2.5, 3.0, 5, {"quick": 0.1})
	_n(M, "q2", "Nimble Fingers", "speed", "a4", 4, -1.5, 8.0, 6.0, 5, {"quick": 0.15})
	_n(M, "a3", "Patience", "speed", "a1", 2, 1, 4.0, 4.0, 5, {"offline": 0.05})
	_n(M, "a4", "Turbo", "speed", "a2", 3, 0, 5.5, 8.0, 12, {"speed": 0.5})
	_n(M, "a5", "Auto-Buyer", "speed", "a2", 3, -1, 11.0, 1.0, 1, {"autobuy": 1.0}, "notable")
	_n(M, "a6", "Overdrive", "speed", "a4", 4, 0, 9.0, 15.0, 10, {"speed": 1.0})
	_n(M, "a7", "Night Shift", "speed", "a3", 4, 1.4, 10.0, 10.0, 5, {"offline": 0.1})
	_n(M, "a8", "Hyperthreading", "speed", "a6", 5, 0, 14.0, 40.0, 10, {"speed": 2.0})
	_n(M, "a9", "Time Dilation", "speed", "a8", 6, 0, 22.0, 300.0, 8, {"speed": 4.0})
	# shards
	_n(M, "h1", "Shard Sense", "shard", "origin", 1, 0, 2.4, 0.0, 10, {"shard": 1.5})
	_n(M, "h2", "Crystal Lens", "shard", "h1", 2, 0, 1.0, 0.0, 10, {"luck": 1.02}, "small", "shards")
	_n(M, "h3", "Shard Magnet", "shard", "h1", 2, 1, 2.5, 1.0, 1, {"unlock:magnet": 1.0}, "notable", "shards")
	_n(M, "h4", "Prism", "shard", "h1", 2, -1, 1.5, 0.0, 10, {"coin": 2.0}, "small", "shards")
	_n(M, "h5", "Resonant Crystal", "shard", "h2", 3, 0, 2.5, 0.0, 10, {"power": 0.05}, "small", "shards")
	_n(M, "h6", "Geode", "shard", "h3", 3, 1.2, 2.5, 0.0, 10, {"shard": 2.0}, "small", "shards")
	_n(M, "h7", "Facets", "shard", "h4", 3, -1.2, 3.0, 0.0, 10, {"chance": 1.03}, "small", "shards")
	_n(M, "h8", "Crystal Heart", "shard", "h5", 4, 0, 4.0, 0.0, 10, {"coin": 3.0}, "small", "shards")
	_n(M, "h9", "Amplifier", "shard", "h6", 4, 1.4, 4.5, 0.0, 10, {"combo": 1.5}, "small", "shards")
	_n(M, "h10", "Shard Storm", "shard", "h8", 5, 0, 6.0, 0.0, 10, {"shard": 3.0}, "small", "shards")
	_n(M, "h11", "Philosopher's Stone", "shard", "h10", 6, 0, 9.0, 0.0, 5, {"coin": 10.0}, "notable", "shards")

	var F := "fortune"
	_n(F, "f0", "Golden Ticket", "", "", 0, 0, 0.0, 0.0, 10, {"coin": 2.0}, "notable")
	_n(F, "fw1", "Inheritance", "wealth", "f0", 1, 0, 0.3, 3.0, 6, {"start": 1.5})
	_n(F, "fw2", "Old Money", "wealth", "fw1", 2, 0, 0.7, 0.0, 10, {"coin": 3.0})
	_n(F, "fw3", "Dynasty", "wealth", "fw2", 3, 0, 1.5, 0.0, 10, {"coin": 5.0})
	_n(F, "fw4", "Fortune's Favor", "wealth", "fw3", 4, 0, 2.5, 0.0, 10, {"fortune": 1.5}, "notable")
	_n(F, "fo1", "Blessed", "odds", "f0", 1, 0, 0.3, 0.0, 8, {"luck": 1.05})
	_n(F, "fo2", "Charmed Life", "odds", "fo1", 2, 0, 1.0, 0.0, 8, {"luck": 1.08})
	_n(F, "fo3", "Chosen One", "odds", "fo2", 3, 0, 2.0, 0.0, 5, {"luck": 1.12}, "notable")
	_n(F, "fo4", "Fever Dream", "odds", "fo1", 2, 1, 1.0, 0.0, 10, {"chance": 1.05})
	_n(F, "fu1", "Starfall", "unlock", "f0", 1, 0, 0.5, 1.0, 1, {"unlock:starfall": 1.0}, "notable")
	_n(F, "fu2", "Singularity", "unlock", "fu1", 2, 0, 1.5, 1.0, 1, {"unlock:singularity": 1.0}, "notable")
	_n(F, "fu3", "Deep Pockets", "unlock", "fu1", 2, 1, 0.8, 0.0, 10, {"power": 0.125})
	_n(F, "fu4", "Cosmic Insight", "unlock", "fu2", 3, 0, 2.0, 0.0, 5, {"chance:starfall": 1.3})
	_n(F, "fc1", "The Deck", "cards", "f0", 1, 0, 0.2, 1.0, 1, {"cards": 1.0}, "notable")
	_n(F, "fc2", "Quick Shuffle", "cards", "fc1", 2, 0, 0.6, 2.5, 8, {"card_speed": 4.0})
	_n(F, "fc3", "Marked Cards", "cards", "fc1", 2, 1, 0.8, 0.0, 10, {"hand_mult": 1.5})
	_n(F, "fc4", "Card Shark", "cards", "fc2", 3, 0, 1.5, 3.0, 6, {"hand_dur": 15.0})
	_n(F, "fc5", "Dealer's Choice", "cards", "fc2", 3, -1, 1.2, 1.0, 1, {"cards_auto": 1.0}, "notable")
	_n(F, "fc6", "Royal Treatment", "cards", "fc4", 4, 0, 3.0, 0.0, 10, {"hand_mult": 3.0})
	_n(F, "fa1", "Muscle Memory", "auto", "f0", 1, 0, 0.3, 6.0, 5, {"auto": 1.0, "speed": 1.0})
	_n(F, "fa2", "Autobuy Protocol", "auto", "fa1", 2, 0, 2.0, 1.0, 1, {"autobuy": 1.0}, "notable")
	_n(F, "fa3", "Sleepwalker", "auto", "fa1", 2, -1, 1.0, 4.0, 3, {"offline": 0.25})
	_n(F, "fa4", "Hyperdrive", "auto", "fa2", 3, 0, 2.0, 12.0, 10, {"speed": 3.0})
	_n(F, "fa5", "Auto Cash Out", "auto", "fa4", 4, 0, 3.0, 1.0, 1, {"autoprestige": 1.0}, "notable")

	var T := "fate"
	_n(T, "t0", "Thread of Fate", "", "", 0, 0, 0.0, 0.0, 10, {"coin": 10.0}, "notable")
	_n(T, "ts1", "One-Armed Bandit", "slots", "t0", 1, 0, 0.2, 1.0, 1, {"slots": 1.0}, "notable")
	_n(T, "ts2", "Greased Lever", "slots", "ts1", 2, 0, 0.5, 3.0, 7, {"slot_speed": 2.0})
	_n(T, "ts3", "Loaded Reels", "slots", "ts1", 2, 1, 0.7, 3.0, 10, {"slot_luck": 0.15})
	_n(T, "ts4", "High Stakes", "slots", "ts2", 3, 0, 1.5, 0.0, 10, {"slot_mult": 2.0})
	_n(T, "tl1", "Destined", "odds", "t0", 1, 0, 0.4, 0.0, 6, {"luck": 1.3})
	_n(T, "tl2", "Prophecy", "odds", "tl1", 2, 0, 0.8, 0.0, 10, {"fortune": 2.0})
	_n(T, "tl3", "Omen", "odds", "tl2", 3, 0, 2.0, 0.0, 4, {"luck": 1.45}, "notable")
	_n(T, "tm1", "Fateweaver", "power", "t0", 1, 0, 0.4, 0.0, 10, {"power": 0.25})
	_n(T, "tm2", "Woven Combos", "power", "tm1", 2, 0, 0.9, 0.0, 10, {"combo": 3.0})
	_n(T, "tm3", "Destiny's Chain", "power", "tm2", 3, 0, 1.8, 0.0, 10, {"chance": 1.1})
	_n(T, "tm4", "Fate's Engine", "power", "tm1", 2, -1, 0.5, 10.0, 10, {"speed": 5.0})
	_n(T, "tk1", "Card Fate", "cards", "t0", 1, 0, 0.4, 0.0, 10, {"hand_mult": 2.0})
	_n(T, "tk2", "Eternal Hands", "cards", "tk1", 2, 0, 1.0, 4.0, 4, {"hand_dur": 30.0})
	_n(T, "tk3", "Old Habits", "cards", "tk1", 2, 1, 0.6, 1.0, 1, {"cards": 1.0, "cards_auto": 1.0, "autobuy": 1.0, "auto": 1.0}, "notable")

	var D := "destiny"
	_n(D, "d0", "Destiny", "", "", 0, 0, 0.0, 0.0, 10, {"coin": 100.0}, "notable")
	_n(D, "dw1", "Wheel of Destiny", "wheel", "d0", 1, 0, 0.2, 1.0, 1, {"wheel": 1.0}, "notable")
	_n(D, "dw2", "Spinning Fast", "wheel", "dw1", 2, 0, 0.5, 3.0, 6, {"wheel_speed": 5.0})
	_n(D, "dw3", "Golden Segments", "wheel", "dw1", 2, 1, 0.7, 0.0, 10, {"wheel_power": 1.5})
	_n(D, "dw4", "Extra Spoke", "wheel", "dw2", 3, 0, 1.2, 5.0, 4, {"wheel_slots": 1.0})
	_n(D, "dl1", "Fated Luck", "odds", "d0", 1, 0, 0.4, 0.0, 5, {"luck": 1.6})
	_n(D, "dl2", "Infinite Odds", "odds", "dl1", 2, 0, 1.2, 0.0, 4, {"luck": 1.9}, "notable")
	_n(D, "dg1", "Fate Multiplier", "gain", "d0", 1, 0, 0.4, 0.0, 10, {"fate": 2.0})
	_n(D, "dg2", "Fortune Engine", "gain", "dg1", 2, 0, 0.9, 0.0, 10, {"fortune": 5.0})
	_n(D, "dg3", "Eternal Machines", "gain", "dg1", 2, 1, 0.6, 1.0, 1, {"slots": 1.0, "cards": 1.0, "cards_auto": 1.0, "autobuy": 1.0, "auto": 1.0, "autoprestige": 1.0}, "notable")
	_n(D, "dp1", "Absolute Power", "power", "d0", 1, 0, 0.5, 0.0, 10, {"power": 0.5})
	_n(D, "dp2", "Combo God", "power", "dp1", 2, 0, 1.2, 0.0, 10, {"combo": 10.0})
