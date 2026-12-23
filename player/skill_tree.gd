extends RefCounted
## THE MASTERY TREES: every level of mastery with a weapon gives one POINT, and
## the points grow a tree. Three branches per weapon:
##
##        keystone (2 points)      needs ONE of the two below it
##        /        \
##    left deep   right deep       each needs the fork under it
##       |           |
##    left fork   right fork       need the root (or a bridge beside them)
##        \        /
##          root
##
## BRIDGES grow between two branches (BRIDGES, from either side's inner fork)
## and are a way around into the next branch: a fork beside a learned bridge
## opens without its root. The HEART (HEARTS, 3 points) needs TWO keystones.
## 26 points of skills, 16 to spend: every tree is a choice. Forgetting is free.
##
## Places are (branch, k): k = 0 root, 1-2 forks, 3 keystone, 4-5 deep ones;
## branch 3 (MIDDLE) holds the bridges (k 0-1) and the heart (k 2).
## A skill: [id, name, text, player stats, weapon numbers, flags]
##   player stats   [property of player.gd, "mul" / "add", value]
##   weapon numbers [key of the weapon (weapons.gd), "mul" / "add", value]
##   flags          read with player.has_flag() (hooks in player.gd)
## Kept in Progress.skills. The Armory draws it (ui/skill_tree_view.gd).

const KEYSTONE_COST: int = 2
const HEART_COST: int = 3
const MIDDLE: int = 3
## Weapon numbers that only exist once a skill touches them.
const BASE := {
	"art_power": 1.0, "art_haste": 1.0, "qte_wide": 1.0, "armor_cut": 0.7, "cry_time": 5.0, "bind_time": 4.0,
	"momentum_step": 0.08, "momentum_max": 8, "momentum_time": 1.6, "barrage": 8, "rain": 6, "storm": 5,
	"fireball_cost": 3.0, "bleed_per_hit": 14.0, "bleed_burst": 0.07, "dodges": 1,
}

const TREES := {
	"katana": [
		["The Edge", [
			["whetted", "Whetted", "+8% damage.", [["attack_damage", "mul", 1.08]], [], []],
			["fourth_cut", "Fourth Cut", "Your combo has one more cut.", [["combo_length", "add", 1]], [], []],
			["long_draw", "Long Draw", "Iaijutsu cuts 35% deeper.", [], [["art_power", "mul", 1.35]], []],
			["echo", "Echoing Steel", "The last cut of a combo echoes: a ghost blade strikes him again for 70% of its damage.", [], [], ["echo"]],
		]],
		["The Guard", [
			["steady", "Steady Hands", "The deflect window is 0.02 s longer.", [["deflect_window", "add", 0.02]], [], []],
			["riposte", "Riposte", "Your first cut after a deflect hits 40% harder.", [], [], ["riposte"]],
			["breaker", "Breaker", "Every deflect shoves his stance.", [], [], ["guard_push"]],
			["undying", "Death Refused", "Once per fight, a killing blow leaves you standing with 1 health, untouchable for a moment.", [], [], ["undying"]],
		]],
		["The Reckoning", [
			["clear_eye", "Clear Eye", "The zones of the skill check are 25% wider.", [], [["qte_wide", "mul", 1.25]], []],
			["ruthless", "Ruthless", "+15% critical damage.", [["critical_damage", "mul", 1.15]], [], []],
			["flow", "Flow", "Every deflect brings Iaijutsu back 1 s sooner.", [], [], ["art_deflect"]],
			["early", "Early Judgement", "A Reckoning needs one parry fewer.", [], [], ["reckon_early"]],
		]],
	],
	"odachi": [
		["The Weight", [
			["heavier", "Heavier", "+8% damage.", [["attack_damage", "mul", 1.08]], [], []],
			["sunder", "Sunder", "+18% stance damage.", [["attack_posture_damage", "mul", 1.18]], [], []],
			["quick_lift", "Quick Lift", "The overhead charges 30% faster.", [], [["charge_max", "mul", 0.7]], []],
			["aftershock", "Aftershock", "A fully charged blow splits the ground: he takes 60% of your damage again, and his stance shakes.", [], [], ["aftershock"]],
		]],
		["The Mountain", [
			["thick_blood", "Thick Blood", "+15 health.", [["max_health", "add", 15.0]], [], []],
			["stone_skin", "Stone Skin", "Unstoppable swings halve the pain (instead of 30% less).", [], [["armor_cut", "mul", 0.7143]], []],
			["long_cry", "Long Cry", "War Cry lasts 3 s longer.", [], [["cry_time", "add", 3.0]], []],
			["undying", "Unyielding", "Once per fight, a killing blow leaves you standing with 1 health, untouchable for a moment.", [], [], ["undying"]],
		]],
		["The Headsman", [
			["heavy_neck", "Heavy Hand", "+10% critical damage.", [["critical_damage", "mul", 1.1]], [], []],
			["execute", "Smell of the End", "+20% damage to a foe below 30% health.", [], [], ["execute"]],
			["last_stand", "Last Stand", "+25% damage while you are below 35% health.", [], [], ["last_stand"]],
			["headsman", "Headsman", "A critical blow heals you for 20 and makes War Cry ready.", [], [], ["headsman"]],
		]],
	],
	"daggers": [
		["Open Wounds", [
			["deeper", "Deeper", "Cuts build 20% more bleed.", [], [["bleed_per_hit", "mul", 1.2]], []],
			["big_burst", "Artery", "A bleed burst takes 9% of his health (instead of 7%).", [], [["bleed_burst", "add", 0.02]], []],
			["sixth_cut", "Sixth Cut", "Your combo has one more cut.", [["combo_length", "add", 1]], [], []],
			["rupture", "Rupture", "A bleed burst also breaks 15% of his stance.", [], [], ["rupture"]],
		]],
		["The Dance", [
			["light_feet", "Light Feet", "You walk 6% faster.", [["speed", "mul", 1.06]], [], []],
			["third_step", "Third Step", "THREE dodges in a row.", [], [["dodges", "add", 1]], []],
			["mist", "Mist", "You are untouchable 0.04 s longer in a dodge.", [["dodge_invincible_time", "add", 0.04]], [], []],
			["ghost_cuts", "Ghost Cuts", "A perfect dodge cuts him: +40 bleed, and Shadow Fang comes back 2 s sooner.", [], [], ["ghost_cuts"]],
		]],
		["The Throat", [
			["cruel", "Cruel Counter", "Counter strikes hit 15% harder.", [["counter_damage_mult", "mul", 1.15]], [], []],
			["patient", "Patient", "The counter window stays open 0.4 s longer.", [["counter_window", "add", 0.4]], [], []],
			["hidden", "Hidden Blades", "You carry 2 more throwing knives.", [["max_knives", "add", 2]], [], []],
			["execute", "Finish It", "+20% damage to a foe below 30% health.", [], [], ["execute"]],
		]],
	],
	"yari": [
		["The Point", [
			["tempered", "Tempered", "+8% damage.", [["attack_damage", "mul", 1.08]], [], []],
			["long_shaft", "Long Shaft", "+10% reach.", [], [["reach", "mul", 1.1]], []],
			["coiled", "Coiled", "The lunge charges 25% faster.", [], [["charge_max", "mul", 0.75]], []],
			["run_through", "Run Through", "A charged lunge opens a deep wound (+60 bleed; a full wound bursts for 7% of his health).", [], [], ["lunge_bleed"]],
		]],
		["The Wall", [
			["planted", "Planted", "The deflect window is 0.02 s longer.", [["deflect_window", "add", 0.02]], [], []],
			["riposte", "Riposte", "Your first thrust after a deflect hits 40% harder.", [], [], ["riposte"]],
			["leech", "Blood Price", "Every deflect heals you for 2.", [], [], ["sip"]],
			["thorns", "Wall of Thorns", "Every deflect runs him onto the point: 9 damage.", [], [], ["thorns"]],
		]],
		["The Moon", [
			["waxing", "Waxing", "Moon Sweep comes back 15% sooner.", [], [["art_haste", "mul", 0.85]], []],
			["full_moon", "Full Moon", "Moon Sweep hits 35% harder.", [], [["art_power", "mul", 1.35]], []],
			["tide", "Tide", "Every hit brings Moon Sweep back 0.5 s sooner.", [], [], ["art_hit"]],
			["art_guard", "Eclipse", "Moon Sweep makes you untouchable for 0.6 s and breaks 15% of his stance.", [], [], ["art_guard"]],
		]],
	],
	"talisman": [
		["The Fire", [
			["hotter", "Hotter Ash", "Bolts and fireballs hit 8% harder.", [], [["bolt_damage", "mul", 1.08]], []],
			["cheap_blaze", "Cheap Blaze", "A fireball costs 2 embers.", [], [["fireball_cost", "add", -1.0]], []],
			["cinders", "Cinders", "Every third bolt that lands sets him burning.", [], [], ["hot_bolts"]],
			["wildfire", "Wildfire", "Everything you burn, burns twice as hot.", [], [], ["wildfire"]],
		]],
		["The Ash", [
			["deep_urn", "Deep Urn", "You carry 1 more ember.", [], [["embers", "add", 1]], []],
			["breath", "Slow Breath", "Embers return 25% faster.", [], [["ember_regen", "mul", 0.75]], []],
			["warm_blood", "Warm Blood", "+12 health.", [["max_health", "add", 12.0]], [], []],
			["undying", "Out of the Ashes", "Once per fight, a killing blow leaves you standing with 1 health, untouchable for a moment.", [], [], ["undying"]],
		]],
		["The Rite", [
			["quick_rite", "Quick Rite", "Ember Storm comes back 15% sooner.", [], [["art_haste", "mul", 0.85]], []],
			["wide_storm", "Wide Storm", "Ember Storm throws 2 more bolts.", [], [["storm", "add", 2]], []],
			["answer", "Answered Prayer", "Every deflect brings Ember Storm back 1 s sooner.", [], [], ["art_deflect"]],
			["art_guard", "Eye of the Storm", "Ember Storm makes you untouchable for 0.6 s and breaks 15% of his stance.", [], [], ["art_guard"]],
		]],
	],
	"kusarigama": [
		["The Chain", [
			["long_chain", "Longer Chain", "+8% reach.", [], [["reach", "mul", 1.08]], []],
			["snap", "Snap", "The lash charges 25% faster.", [], [["charge_max", "mul", 0.75]], []],
			["cracking", "Cracking Whip", "A full lash hits 20% harder.", [], [["charge_mult", "mul", 1.2]], []],
			["barbs", "Barbed Links", "Every hit makes him bleed (a full wound bursts for 7% of his health).", [], [["bleed_per_hit", "add", -4.0]], ["bleed"]],
		]],
		["The Snare", [
			["hungry", "Hungry Chain", "Binding Chain comes back 15% sooner.", [], [["art_haste", "mul", 0.85]], []],
			["tight", "Tight Knot", "He stays bound 2 s longer.", [], [["bind_time", "add", 2.0]], []],
			["helpless", "Helpless", "+20% damage while he is bound.", [], [], ["bound_hurt"]],
			["hangman", "Hangman", "Binding him breaks 20% of his stance.", [], [], ["hangman"]],
		]],
		["The Sickle", [
			["honed", "Honed", "+8% damage.", [["attack_damage", "mul", 1.08]], [], []],
			["fourth_reap", "Fourth Reaping", "Your combo has one more swing.", [["combo_length", "add", 1]], [], []],
			["last_stand", "Cornered", "+25% damage while you are below 35% health.", [], [], ["last_stand"]],
			["echo", "Second Harvest", "The last swing of a combo echoes: a ghost sickle strikes again for 70% of its damage.", [], [], ["echo"]],
		]],
	],
	"fists": [
		["The Rhythm", [
			["beat", "Beat", "Momentum adds 9.5% damage per hit (instead of 8%).", [], [["momentum_step", "add", 0.015]], []],
			["held_breath", "Held Breath", "Momentum lasts 0.8 s longer.", [], [["momentum_time", "add", 0.8]], []],
			["higher", "Higher", "Momentum climbs to 10.", [], [["momentum_max", "add", 2]], []],
			["stubborn", "Stubborn", "Getting hit only takes HALF of your momentum.", [], [], ["stubborn"]],
		]],
		["The Iron", [
			["thick_skin", "Thick Skin", "+12 health.", [["max_health", "add", 12.0]], [], []],
			["iron_guard", "Iron Guard", "The deflect window is 0.02 s longer.", [["deflect_window", "add", 0.02]], [], []],
			["thorns", "Studded Bands", "Every deflect hurts him: 9 damage.", [], [], ["thorns"]],
			["armor", "Iron Body", "UNSTOPPABLE: while you punch, hits can't stagger you and hurt 30% less.", [], [], ["armor"]],
		]],
		["The Storm", [
			["quick", "Quick", "You walk 6% faster.", [["speed", "mul", 1.06]], [], []],
			["more_fists", "Eleven Hundred", "Thousand Fists lands 3 more blows.", [], [["barrage", "add", 3]], []],
			["second_wind", "Second Wind", "Every hit brings Thousand Fists back 0.3 s sooner.", [], [], ["art_hit"]],
			["palm", "Shattering Palm", "The last blow of a flurry breaks 7% of his stance.", [], [], ["palm"]],
		]],
	],
	"bow": [
		["The String", [
			["waxed", "Waxed String", "+8% damage.", [["attack_damage", "mul", 1.08]], [], []],
			["quick_draw", "Quick Draw", "You draw 25% faster.", [], [["charge_max", "mul", 0.75]], []],
			["full_draw", "Heavy Draw", "A full draw hits 18% harder.", [], [["charge_mult", "mul", 1.18]], []],
			["twin", "Twin Arrow", "Every shot looses a second arrow for half the damage.", [], [], ["twin_arrow"]],
		]],
		["The Hunter", [
			["soft_steps", "Soft Steps", "You walk 6% faster.", [["speed", "mul", 1.06]], [], []],
			["roll", "Rolling Shot", "You are untouchable 0.04 s longer in a dodge.", [["dodge_invincible_time", "add", 0.04]], [], []],
			["long_rain", "Long Rain", "Arrow Rain drops 3 more arrows.", [], [["rain", "add", 3]], []],
			["execute", "Wounded Prey", "+20% damage to a foe below 30% health.", [], [], ["execute"]],
		]],
		["The Barb", [
			["quiver", "Side Quiver", "You carry 2 more throwing knives.", [["max_knives", "add", 2]], [], []],
			["cruel", "Point Blank", "Counter shots hit 20% harder.", [["counter_damage_mult", "mul", 1.2]], [], []],
			["steady", "Bow Guard", "The deflect window is 0.03 s longer.", [["deflect_window", "add", 0.03]], [], []],
			["barbs", "Barbed Heads", "Arrows make him bleed (a full wound bursts for 7% of his health).", [], [["bleed_per_hit", "add", -2.0]], ["bleed"]],
		]],
	],
}


## The second row of each branch: [above the left fork, above the right fork].
const DEEP := {
	"katana": [
		[["opener", "First Blood", "If you have not touched him for 3 s, your next hit is 35% harder.", [], [], ["opener"]],
			["short_breath", "Short Breath", "You recover from a full combo 0.2 s sooner.", [["combo_cooldown", "add", -0.2]], [], []]],
		[["perfect_sip", "Clean Steel", "A perfect parry heals you for 3.", [], [], ["perfect_sip"]],
			["quick_guard", "Quick Guard", "A parry that catches nothing leaves you open for 30% less time.", [["deflect_recovery", "mul", 0.7]], [], []]],
		[["shaken", "Crack in the Wall", "+15% damage while his stance is more than half broken.", [], [], ["shaken"]],
			["art_rage", "Afterglow", "Iaijutsu leaves you with +15% damage for 4 s.", [], [], ["art_rage"]]],
	],
	"odachi": [
		[["shaken", "Falling Wall", "+15% damage while his stance is more than half broken.", [], [], ["shaken"]],
			["full_swing", "Full Swing", "A charged overhead hits 15% harder.", [], [["charge_mult", "mul", 1.15]], []]],
		[["stubborn_heart", "Stubborn Heart", "Potions heal 12 more.", [["potion_heal", "add", 12.0]], [], []],
			["battle_drunk", "Battle Drunk", "+20% damage for 6 s after a potion.", [], [], ["battle_drunk"]]],
		[["opener", "First Swing", "If you have not touched him for 3 s, your next hit is 35% harder.", [], [], ["opener"]],
			["grim_will", "Grim Will", "Your late parries let 15% less of the pain through.", [["late_deflect_damage", "add", -0.15]], [], []]],
	],
	"daggers": [
		[["shaken", "Smell of Blood", "+15% damage while his stance is more than half broken.", [], [], ["shaken"]],
			["short_breath", "No Rest", "You recover from a full combo 0.2 s sooner.", [["combo_cooldown", "add", -0.2]], [], []]],
		[["fleet", "Out of the Mist", "Your first cut after a dodge hits 25% harder.", [], [], ["fleet"]],
			["quick_step", "Quick Step", "You can dodge again 35% sooner.", [["dodge_cooldown", "mul", 0.65]], [], []]],
		[["split", "Split Guard", "Counter strikes break 30% more stance.", [["counter_posture_mult", "mul", 1.3]], [], []],
			["heavy_knives", "Weighted Knives", "Thrown knives hit 50% harder.", [["knife_damage", "mul", 1.5], ["knife_posture", "mul", 1.25]], [], []]],
	],
	"yari": [
		[["opener", "First Thrust", "If you have not touched him for 3 s, your next hit is 35% harder.", [], [], ["opener"]],
			["deep_lunge", "Deep Lunge", "A charged lunge hits 15% harder.", [], [["charge_mult", "mul", 1.15]], []]],
		[["perfect_sip", "Still Hands", "A perfect parry heals you for 3.", [], [], ["perfect_sip"]],
			["pin", "Pin Him Down", "Stepping into a red attack breaks 12% more of his stance.", [["mikiri_posture", "add", 0.12]], [], []]],
		[["art_rage", "Moonlit", "Moon Sweep leaves you with +15% damage for 4 s.", [], [], ["art_rage"]],
			["moon_sip", "Cold Light", "+15% stance damage.", [["attack_posture_damage", "mul", 1.15]], [], []]],
	],
	"talisman": [
		[["shaken", "Dry Tinder", "+15% damage while his stance is more than half broken.", [], [], ["shaken"]],
			["great_blaze", "Great Blaze", "Fireballs hit 15% harder.", [], [["charge_mult", "mul", 1.15]], []]],
		[["perfect_ember", "Spark of Steel", "A perfect parry gives one more ember.", [], [], ["perfect_ember"]],
			["battle_drunk", "Bitter Ash", "+20% damage for 6 s after a potion.", [], [], ["battle_drunk"]]],
		[["art_rage", "Trance", "Ember Storm leaves you with +15% damage for 4 s.", [], [], ["art_rage"]],
			["light_robes", "Light Robes", "You walk 6% faster.", [["speed", "mul", 1.06]], [], []]],
	],
	"kusarigama": [
		[["opener", "Out of Nowhere", "If you have not touched him for 3 s, your next hit is 35% harder.", [], [], ["opener"]],
			["heavy_weight", "Heavy Weight", "+15% stance damage.", [["attack_posture_damage", "mul", 1.15]], [], []]],
		[["art_rage", "The Hunt", "Binding Chain leaves you with +15% damage for 4 s.", [], [], ["art_rage"]],
			["drag", "Drag Him Down", "Stepping into a red attack breaks 12% more of his stance.", [["mikiri_posture", "add", 0.12]], [], []]],
		[["fleet", "Slip and Reap", "Your first swing after a dodge hits 25% harder.", [], [], ["fleet"]],
			["grim_will", "Grim Will", "Your late parries let 15% less of the pain through.", [["late_deflect_damage", "add", -0.15]], [], []]],
	],
	"fists": [
		[["perfect_beat", "On the Beat", "A perfect parry gives 2 momentum.", [], [], ["perfect_beat"]],
			["shaken", "Smell Weakness", "+15% damage while his stance is more than half broken.", [], [], ["shaken"]]],
		[["perfect_sip", "Second Skin", "A perfect parry heals you for 3.", [], [], ["perfect_sip"]],
			["stomp", "Stomp", "Stepping into a red attack breaks 12% more of his stance.", [["mikiri_posture", "add", 0.12]], [], []]],
		[["art_rage", "Warmed Up", "Thousand Fists leaves you with +15% damage for 4 s.", [], [], ["art_rage"]],
			["fleet", "Bob and Weave", "Your first punch after a dodge hits 25% harder.", [], [], ["fleet"]]],
	],
	"bow": [
		[["opener", "Patient Shot", "If you have not touched him for 3 s, your next hit is 35% harder.", [], [], ["opener"]],
			["shaken", "Weak Point", "+15% damage while his stance is more than half broken.", [], [], ["shaken"]]],
		[["fleet", "Shot on the Run", "Your first arrow after a dodge hits 25% harder.", [], [], ["fleet"]],
			["art_rage", "Eye of the Rain", "Arrow Rain leaves you with +15% damage for 4 s.", [], [], ["art_rage"]]],
		[["heavy_knives", "Weighted Knives", "Thrown knives hit 50% harder.", [["knife_damage", "mul", 1.5], ["knife_posture", "mul", 1.25]], [], []],
			["quick_step", "Quick Step", "You can dodge again 35% sooner.", [["dodge_cooldown", "mul", 0.65]], [], []]],
	],
}

## Between the branches: [first and second branch, second and third].
const BRIDGES := {
	"katana": [["edge_guard", "Edge and Guard", "+4% damage and +6 health.", [["attack_damage", "mul", 1.04], ["max_health", "add", 6.0]], [], []],
		["mikiri_art", "Read the Red", "Stepping into a red attack makes Iaijutsu ready.", [], [], ["mikiri_art"]]],
	"odachi": [["mass", "Mass", "+8% stance damage and +6 health.", [["attack_posture_damage", "mul", 1.08], ["max_health", "add", 6.0]], [], []],
		["mikiri_art", "Crush the Red", "Stepping into a red attack makes War Cry ready.", [], [], ["mikiri_art"]]],
	"daggers": [["wet_steps", "Wet Steps", "+4% damage and 3% faster feet.", [["attack_damage", "mul", 1.04], ["speed", "mul", 1.03]], [], []],
		["mikiri_art", "Under the Red", "Stepping into a red attack makes Shadow Fang ready.", [], [], ["mikiri_art"]]],
	"yari": [["phalanx", "Phalanx", "+4% damage and +6 health.", [["attack_damage", "mul", 1.04], ["max_health", "add", 6.0]], [], []],
		["mikiri_art", "Pierce the Red", "Stepping into a red attack makes Moon Sweep ready.", [], [], ["mikiri_art"]]],
	"talisman": [["warm_ash", "Warm Ash", "Bolts hit 4% harder, and +6 health.", [["max_health", "add", 6.0]], [["bolt_damage", "mul", 1.04]], []],
		["mikiri_art", "Burn the Red", "Stepping into a red attack makes Ember Storm ready.", [], [], ["mikiri_art"]]],
	"kusarigama": [["taut", "Taut", "+4% damage and +8% stance damage.", [["attack_damage", "mul", 1.04], ["attack_posture_damage", "mul", 1.08]], [], []],
		["mikiri_art", "Hook the Red", "Stepping into a red attack makes Binding Chain ready.", [], [], ["mikiri_art"]]],
	"fists": [["bone", "Bone on Bone", "+4% damage and +6 health.", [["attack_damage", "mul", 1.04], ["max_health", "add", 6.0]], [], []],
		["mikiri_art", "Answer the Red", "Stepping into a red attack makes Thousand Fists ready.", [], [], ["mikiri_art"]]],
	"bow": [["tracker", "Tracker", "+4% damage and 3% faster feet.", [["attack_damage", "mul", 1.04], ["speed", "mul", 1.03]], [], []],
		["mikiri_art", "Through the Red", "Stepping into a red attack makes Arrow Rain ready.", [], [], ["mikiri_art"]]],
}

## THE HEART of each tree: what a master of this weapon becomes.
const HEARTS := {
	"katana": ["still_water", "Still Water", "Three perfect parries without being hit: your next cut lands for twice the damage.", [], [], ["still_water"]],
	"odachi": ["crit_shock", "World Splitter", "After a critical blow the ground breaks under him: half of it again, half a second later.", [], [], ["crit_shock"]],
	"daggers": ["tenth_cut", "Thousand Cuts", "Every tenth cut opens him completely: his bleed bursts at once.", [], [], ["tenth_cut"]],
	"yari": ["dragon", "Dragon's Tooth", "A full lunge that lands leaves you untouchable for 0.5 s and brings Moon Sweep back 4 s sooner.", [], [], ["dragon"]],
	"talisman": ["phoenix", "Phoenix", "Once per fight, below 30% health: you burst into flame, heal 25, refill every ember and set him burning.", [], [], ["phoenix"]],
	"kusarigama": ["spider", "Spider", "While he is bound, every hit echoes for 40% of its damage.", [], [], ["spider"]],
	"fists": ["asura", "Asura", "At full momentum you have more arms than he can count: every punch echoes for 35%.", [], [], ["asura"]],
	"bow": ["black_rain", "Black Rain", "Every fifth arrow that lands calls another down from the sky for 150% damage.", [], [], ["black_rain"]],
}


static func branches(weapon: String) -> Array:
	return TREES.get(weapon, [])


## Every place of a tree: [[branch, k], ...].
static func places() -> Array:
	var out: Array = []
	for b in 3:
		for k in 6:
			out.append([b, k])
	return out + [[MIDDLE, 0], [MIDDLE, 1], [MIDDLE, 2]]


static func at(weapon: String, b: int, k: int) -> Array:
	if b == MIDDLE:
		return HEARTS[weapon] if k == 2 else BRIDGES[weapon][k]
	return TREES[weapon][b][1][k] if k < 4 else DEEP[weapon][b][k - 4]


## [branch, k] of a skill, or [].
static func find(weapon: String, id: String) -> Array:
	if TREES.has(weapon):
		for p in places():
			if key(weapon, p[0], p[1]) == id:
				return p
	return []


## Every skill of every weapon (the player keeps their plain numbers).
static func every() -> Array:
	var out: Array = []
	for weapon in TREES:
		for p in places():
			out.append(at(weapon, p[0], p[1]))
	return out


## A skill's own name in the save: its id and its branch.
static func key(weapon: String, b: int, k: int) -> String:
	return str(at(weapon, b, k)[0]) + str(b)


static func skill(weapon: String, id: String) -> Array:
	var p: Array = find(weapon, id)
	return [] if p.is_empty() else at(weapon, p[0], p[1])


static func cost(b: int, k: int) -> int:
	if b == MIDDLE:
		return HEART_COST if k == 2 else 1
	return KEYSTONE_COST if k == 3 else 1


static func spent(weapon: String, known: Array) -> int:
	var sum: int = 0
	for id in known:
		var p: Array = find(weapon, str(id))
		if not p.is_empty():
			sum += cost(p[0], p[1])
	return sum


## Is what it grows from already learned?
static func reachable(weapon: String, known: Array, b: int, k: int) -> bool:
	if b == MIDDLE:
		if k == 2:
			return [0, 1, 2].filter(func(i): return key(weapon, i, 3) in known).size() >= 2
		return key(weapon, k, 2) in known or key(weapon, k + 1, 1) in known
	match k:
		0: return true
		3: return key(weapon, b, 4) in known or key(weapon, b, 5) in known
		4: return key(weapon, b, 1) in known
		5: return key(weapon, b, 2) in known
	if key(weapon, b, 0) in known:
		return true
	var beside: int = b if k == 2 else b - 1      # the bridge next to this fork
	return beside in [0, 1] and key(weapon, MIDDLE, beside) in known


## What a closed skill is waiting for, in words.
static func needs(weapon: String, b: int, k: int) -> String:
	if b == MIDDLE:
		return "learn TWO of the great skills at the top" if k == 2 else "learn %s or %s" % [at(weapon, k, 2)[1], at(weapon, k + 1, 1)[1]]
	match k:
		3: return "learn %s or %s" % [at(weapon, b, 4)[1], at(weapon, b, 5)[1]]
		4: return "learn %s" % at(weapon, b, 1)[1]
		5: return "learn %s" % at(weapon, b, 2)[1]
	return "learn %s" % at(weapon, b, 0)[1]
