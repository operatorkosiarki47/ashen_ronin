extends RefCounted
## THE MASTERY TREES: every level of mastery with a weapon gives one POINT, and
## the points grow a tree. Three branches per weapon:
##
##        keystone (2 points)      needs ONE of the two below it
##        /        \
##    left fork   right fork       need the root
##        \        /
##          root
##
## Ten points in all, so two whole branches (never three). Forgetting is free.
## A skill: [id, name, text, player stats, weapon numbers, flags]
##   player stats   [property of player.gd, "mul" / "add", value]
##   weapon numbers [key of the weapon (weapons.gd), "mul" / "add", value]
##   flags          read with player.has_flag() (hooks in player.gd)
## Kept in Progress.skills. The Armory draws it (ui/skill_tree_view.gd).

const KEYSTONE_COST: int = 2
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


static func branches(weapon: String) -> Array:
	return TREES.get(weapon, [])


## [branch, place in it] of a skill, or [] (place: 0 root, 1-2 forks, 3 keystone).
static func find(weapon: String, id: String) -> Array:
	var tree: Array = branches(weapon)
	for b in tree.size():
		for k in 4:
			if tree[b][1][k][0] + str(b) == id:
				return [b, k]
	return []


## A skill's own name in the save: its id and its branch.
static func key(weapon: String, b: int, k: int) -> String:
	return str(TREES[weapon][b][1][k][0]) + str(b)


static func skill(weapon: String, id: String) -> Array:
	var at: Array = find(weapon, id)
	return [] if at.is_empty() else TREES[weapon][at[0]][1][at[1]]


static func cost(k: int) -> int:
	return KEYSTONE_COST if k == 3 else 1


static func spent(weapon: String, known: Array) -> int:
	var sum: int = 0
	for id in known:
		var at: Array = find(weapon, str(id))
		if not at.is_empty():
			sum += cost(at[1])
	return sum


## Is what it grows from already learned?
static func reachable(weapon: String, known: Array, b: int, k: int) -> bool:
	match k:
		0: return true
		3: return key(weapon, b, 1) in known or key(weapon, b, 2) in known
	return key(weapon, b, 0) in known
