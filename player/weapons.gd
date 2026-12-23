extends RefCounted
## THE ARMOURY: every weapon the Ashen Ronin can carry.
## Each weapon changes HOW you fight, not just the numbers:
##   stats  - the hero's own tuning, replaced while this weapon is held
##            (any @export of player/player.gd: damage, swing timing, the
##            deflect window, the dodge...). Missing = the katana's value.
##   reach / arc   - the swing's hitbox (how far, how wide, in degrees)
##   style  - "swing" (a sweep) or "thrust" (a straight stab)
##   rules  - what makes it special (flags read by the player):
##     reckoning   parry enough blows in a row -> the Reckoning skill check
##     armor       swings can't be interrupted: hits hurt less, never stagger
##     charge      hold attack: a charged blow (what it does: charge_kind)
##     bleed       hits build up BLEED on the boss: it bursts for a chunk of health
##     dodges      dodges in a row before the cooldown
##     blink       a perfect dodge blinks you behind the attacker
##     embers      attacks are ash bolts that cost an ember; parries and time refill
##     ward        a deflect sets the attacker on fire
##     guard_push  deflects batter the attacker's stance harder
##     reel        a charged lash that lands pulls you up to him (kusarigama)
##     momentum    every landed hit adds damage until you stop or get hit (fists)
##     arrows      attacks shoot arrows, no melee (bow)
## The Character menu (ui/character_panel.gd) shows all of this to the player.

const DEFAULT: String = "katana"
const ORDER: Array = ["katana", "odachi", "daggers", "yari", "talisman", "kusarigama", "fists", "bow"]

const WEAPONS := {
	"katana": {
		"name": "Katana",
		"kind": "Balanced blade",
		"blurb": "The Ashen Ronin's own sword. Quick cuts, a generous deflect, a clean dodge. It rewards the perfect parry: a duelist's weapon.",
		"rules": [
			"RECKONING: parry the boss's blows enough times in a row and time stops for a skill check. Hit it for a critical blow.",
			"Three-cut combo.",
			"Perfect dodge opens a counter strike.",
		],
		"bars": {"damage": 3, "speed": 3, "reach": 3, "posture": 3, "defence": 4, "mobility": 3},
		"stats": {},
		"reach": 108.0, "arc": 55.0, "style": "swing",
		"flags": ["reckoning"],
		"look": {"kind": "katana"},
		"art": {"name": "Iaijutsu", "cooldown": 9.0, "text": "A lightning draw: you dash through him, untouchable, and cut for 1.8x."},
		"trail": Color(0.72, 0.8, 0.84),
	},
	"odachi": {
		"name": "Ōdachi",
		"kind": "Great blade",
		"blurb": "A blade taller than a man. Every swing is slow, wide and crushing, and nothing interrupts it. Trade blows, smash his stance, finish him.",
		"rules": [
			"UNSTOPPABLE: while you swing, hits can't stagger you and hurt 30% less.",
			"CHARGE: hold attack to raise it high, release for an overhead that breaks guards (up to 2.4x).",
			"Huge posture damage. A smaller, slower deflect.",
		],
		"bars": {"damage": 5, "speed": 1, "reach": 5, "posture": 5, "defence": 2, "mobility": 2},
		"stats": {
			"attack_damage": 21.0, "attack_posture_damage": 19.0,
			"attack_windup": 0.2, "attack_active": 0.14, "attack_recovery": 0.36,
			"combo_length": 2, "combo_cooldown": 0.75, "swing_angle": 1.5,
			"deflect_window": 0.17, "deflect_recovery": 0.32,
			"speed": 232.0, "critical_damage": 62.0,
		},
		"reach": 150.0, "arc": 68.0, "style": "swing",
		"flags": ["armor", "charge"], "charge_kind": "overhead", "charge_max": 0.8, "charge_mult": 2.4,
		"look": {"kind": "odachi"},
		"art": {"name": "War Cry", "cooldown": 14.0, "text": "A roar that hardens you for 5 s: nothing staggers you, even between swings, and you break his stance 40% faster."},
		"trail": Color(0.86, 0.74, 0.58),
	},
	"daggers": {
		"name": "Twin Fangs",
		"kind": "Paired daggers",
		"blurb": "Two short blades and no armour. Dance around him: five fast cuts, two dodges in a row, and every cut opens a wound that bursts.",
		"rules": [
			"BLEED: every cut builds bleed on the boss. When it fills, it BURSTS for 7% of his health.",
			"TWO DODGES in a row, longer invincibility, a faster dash.",
			"SHADOW STEP: a perfect dodge blinks you behind him, ready to counter (3x).",
			"Weak deflect: a small window. Dodge instead.",
		],
		"bars": {"damage": 1, "speed": 5, "reach": 1, "posture": 1, "defence": 1, "mobility": 5},
		"stats": {
			"attack_damage": 4.5, "attack_posture_damage": 3.0,
			"attack_windup": 0.035, "attack_active": 0.07, "attack_recovery": 0.11,
			"combo_length": 5, "combo_cooldown": 0.42, "swing_angle": 1.1,
			"deflect_window": 0.15,
			"dodge_speed": 860.0, "dodge_invincible_time": 0.26, "dodge_duration": 0.24, "dodge_cooldown": 0.55,
			"counter_perfect_time": 0.16, "counter_damage_mult": 3.0,
			"speed": 292.0, "critical_damage": 42.0,
		},
		"reach": 84.0, "arc": 62.0, "style": "swing",
		"flags": ["bleed", "dodges", "blink"], "dodges": 2, "bleed_per_hit": 15.0, "bleed_burst": 0.07,
		"look": {"kind": "daggers"},
		"art": {"name": "Shadow Fang", "cooldown": 10.0, "text": "Vanish and step behind him, wherever he faces. Your next cut is a counter strike."},
		"trail": Color(0.74, 0.5, 0.48),
	},
	"yari": {
		"name": "Yari",
		"kind": "Spear",
		"blurb": "Reach is life. Stab from where he can't touch you, and when he opens up, cross the whole arena in one lunge.",
		"rules": [
			"THRUSTS: a long, narrow line straight at the cursor. Aim matters.",
			"LUNGE: hold attack, release to dash forward with the point (up to 1.9x).",
			"GUARD PUSH: your deflects hit his stance 60% harder.",
		],
		"bars": {"damage": 3, "speed": 3, "reach": 5, "posture": 3, "defence": 3, "mobility": 3},
		"stats": {
			"attack_damage": 12.0, "attack_posture_damage": 9.0,
			"attack_windup": 0.09, "attack_active": 0.1, "attack_recovery": 0.24,
			"combo_length": 3, "combo_cooldown": 0.6,
			"deflect_window": 0.21,
			"speed": 258.0, "critical_damage": 50.0,
		},
		"reach": 185.0, "arc": 11.0, "style": "thrust",
		"flags": ["charge", "guard_push"], "charge_kind": "lunge", "charge_max": 0.6, "charge_mult": 1.9,
		"look": {"kind": "yari"},
		"art": {"name": "Moon Sweep", "cooldown": 10.0, "text": "Spin the spear in a full circle: hits all around you, 1.3x damage, heavy stance damage."},
		"trail": Color(0.7, 0.76, 0.68),
	},
	"talisman": {
		"name": "Ember Talisman",
		"kind": "Ash sorcery",
		"blurb": "Paper charms soaked in the ashes of the dead. Burn him from afar. Up close you only have a short knife, so keep your distance and keep your embers.",
		"rules": [
			"ASH BOLTS: attack throws a fire bolt at the cursor for 1 ember. No embers: a weak knife jab.",
			"EMBERS (6): +1 for every deflect, and they slowly return on their own.",
			"FIREBALL: hold attack, release for a big blast (3 embers) that sets him BURNING.",
			"FIRE WARD: deflecting a blow sets the attacker on fire.",
		],
		"bars": {"damage": 3, "speed": 3, "reach": 5, "posture": 2, "defence": 3, "mobility": 4},
		"stats": {
			"attack_damage": 5.0, "attack_posture_damage": 3.0,
			"attack_windup": 0.06, "attack_active": 0.08, "attack_recovery": 0.2,
			"combo_length": 2, "combo_cooldown": 0.5, "swing_angle": 1.0,
			"speed": 270.0, "critical_damage": 44.0,
		},
		"reach": 82.0, "arc": 50.0, "style": "swing",
		"flags": ["embers", "charge", "ward"], "charge_kind": "fireball", "charge_max": 0.55, "charge_mult": 1.0,
		"embers": 6, "ember_regen": 2.6, "bolt_damage": 9.0, "bolt_posture": 6.0,
		"look": {"kind": "talisman"},
		"art": {"name": "Ember Storm", "cooldown": 12.0, "text": "Your embers refill at once, and five bolts fly out in a fan."},
		"trail": Color(0.9, 0.55, 0.28),
	},
	"kusarigama": {
		"name": "Kusarigama",
		"kind": "Sickle and chain",
		"blurb": "A farmer's sickle on a long iron chain. Whip him from the middle distance, then catch him with the chain and haul yourself into his face.",
		"rules": [
			"CHAIN SWEEPS: long, mid-width swings that reach where swords can't.",
			"LASH: hold attack, release to crack the chain much farther (up to 2.0x).",
			"REEL IN: a lash that lands pulls you right up to him.",
		],
		"bars": {"damage": 3, "speed": 3, "reach": 4, "posture": 3, "defence": 3, "mobility": 3},
		"stats": {
			"attack_damage": 9.0, "attack_posture_damage": 7.0,
			"attack_windup": 0.1, "attack_active": 0.1, "attack_recovery": 0.22,
			"combo_length": 3, "combo_cooldown": 0.55, "swing_angle": 1.25,
			"deflect_window": 0.18,
			"speed": 262.0, "critical_damage": 50.0,
		},
		"reach": 165.0, "arc": 38.0, "style": "swing",
		"flags": ["charge", "reel"], "charge_kind": "whip", "charge_max": 0.5, "charge_mult": 2.0,
		"look": {"kind": "kusarigama"},
		"art": {"name": "Binding Chain", "cooldown": 13.0, "text": "Wrap the chain around him for 4 s: he winds up 35% slower and walks 30% slower."},
		"trail": Color(0.68, 0.71, 0.78),
	},
	"fists": {
		"name": "Iron Fists",
		"kind": "Tekko knuckles",
		"blurb": "Iron bands over bare knuckles. No reach at all: get inside his guard and never stop, because every blow that lands makes the next one hit harder.",
		"rules": [
			"SIX-HIT FLURRIES: the fastest attacks of any weapon, and almost no reach.",
			"MOMENTUM: every hit that lands adds +8% damage (up to +64%). Stop for 1.6 s or get hit, and it's gone.",
			"IRON GUARD: a wide deflect window, and deflects shove his stance (+60%).",
		],
		"bars": {"damage": 2, "speed": 5, "reach": 1, "posture": 3, "defence": 5, "mobility": 4},
		"stats": {
			"attack_damage": 3.5, "attack_posture_damage": 4.0,
			"attack_windup": 0.03, "attack_active": 0.06, "attack_recovery": 0.1,
			"combo_length": 6, "combo_cooldown": 0.4, "swing_angle": 0.7,
			"deflect_window": 0.21,
			"speed": 284.0, "critical_damage": 40.0,
		},
		"reach": 72.0, "arc": 70.0, "style": "thrust",
		"flags": ["momentum", "guard_push"],
		"look": {"kind": "fists"},
		"art": {"name": "Thousand Fists", "cooldown": 11.0, "text": "A barrage of eight blows in under a second, each one building your momentum."},
		"trail": Color(0.85, 0.77, 0.63),
	},
	"bow": {
		"name": "Yumi",
		"kind": "Longbow",
		"blurb": "A hunter's longbow. Every attack is an arrow at the cursor. Keep him far away, because up close a bow is just a stick.",
		"rules": [
			"ARROWS: attack shoots an arrow at the cursor. No melee at all.",
			"DRAW: hold attack to draw the string. A full draw flies faster and hits 2.6x.",
			"WEAK GUARD: a small deflect window. Keep your distance and dodge.",
		],
		"bars": {"damage": 3, "speed": 2, "reach": 5, "posture": 2, "defence": 1, "mobility": 4},
		"stats": {
			"attack_damage": 7.0, "attack_posture_damage": 4.0,
			"attack_windup": 0.12, "attack_active": 0.06, "attack_recovery": 0.22,
			"combo_length": 2, "combo_cooldown": 0.6, "swing_angle": 0.2,
			"deflect_window": 0.13, "dodge_speed": 800.0,
			"speed": 270.0, "critical_damage": 46.0,
		},
		"reach": 60.0, "arc": 30.0, "style": "thrust",
		"flags": ["arrows", "charge"], "charge_kind": "shot", "charge_max": 0.7, "charge_mult": 2.6,
		"look": {"kind": "bow"},
		"art": {"name": "Arrow Rain", "cooldown": 12.0, "text": "Loose a volley into the sky: six arrows rain down on him over a second."},
		"trail": Color(0.78, 0.8, 0.73),
	},
}


static func get_weapon(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS[DEFAULT])


static func has_flag(id: String, flag: String) -> bool:
	return flag in get_weapon(id).get("flags", [])


# ============================ MASTERY ============================
## Every fight with a weapon teaches you more of it. Experience needed for
## each level (total). Every level is one point for the weapon's tree
## (player/skill_tree.gd).
const MASTERY_XP: Array = [0, 100, 260, 480, 760, 1100, 1480, 1900, 2360, 2860, 3400, 3980, 4600, 5260, 5960, 6700, 7480]
const MASTERY_NAMES: Array = ["Novice", "Familiar", "Practised", "Honed", "Skilled", "Expert", "Feared", "Dreaded", "Ruthless", "Bloodied", "Hollow", "Unbroken", "Pitiless", "Nameless", "Undying", "Legend", "Mastered"]
const MASTERY_MAX: int = 16


static func mastery_level(xp: int) -> int:
	var level: int = 0
	for i in MASTERY_XP.size():
		if xp >= MASTERY_XP[i]:
			level = i
	return level


## Experience for one fight: a win is worth much more than a death.
static func mastery_for(won: bool, rank: String, hard: bool) -> int:
	if not won:
		return 20
	var xp: int = 100 + {"S": 60, "A": 40, "B": 20}.get(rank, 0)
	return xp + (50 if hard else 0)


# ============================ WEAPON TRIALS ============================
## Every foe has a trial: beat him with THIS weapon (any mode) for its title.
## arena -> [weapon, title]
const TRIALS: Dictionary = {
	"res://levels/warden_arena.tscn": ["daggers", "Needle in the Forge"],
	"res://levels/jailer_arena.tscn": ["kusarigama", "Chain Against Chain"],
	"res://levels/rhino_arena.tscn": ["odachi", "Horn and Iron"],
	"res://levels/archer_arena.tscn": ["bow", "Arrow for Arrow"],
	"res://levels/duelist_arena.tscn": ["katana", "The Mirror's Blade"],
	"res://levels/monk_arena.tscn": ["fists", "Iron Against Flesh"],
	"res://levels/widow_arena.tscn": ["talisman", "The Thaw"],
	"res://levels/shaman_arena.tscn": ["yari", "Lightning Rod"],
	"res://levels/reaper_arena.tscn": ["odachi", "Gravedigger"],
	"res://levels/fox_arena.tscn": ["daggers", "Faster Than the Fox"],
	"res://levels/toller_arena.tscn": ["odachi", "Bell Breaker"],
	"res://levels/ronin_arena.tscn": ["katana", "The First Blade"],
}


static func trial_for(arena: String) -> Array:
	return TRIALS.get(arena, [])
