extends RefCounted
## CHARMS: small relics worn with any weapon (two at a time). Each one bends
## the rules a little, often at a price: the second layer of a build, like
## Dark Souls' rings. Slaying a boss (in any mode) earns his charm.
##   mods   - changes to the hero's numbers: [property, "mul" or "add", value]
##   flags  - special rules the player reads (has_charm):
##     leech     every deflect heals you
##     kindling  every 4th hit sets the boss burning
##     reaper    a critical hit heals you
## The Character menu (ui/character_panel.gd) shows them; Progress.charms keeps them.

const SLOTS: int = 2

const ORDER: Array = ["blood_pact", "iron_root", "feather_step", "quickdraw", "leech_seal",
	"second_wind", "ghost_lantern", "kindling", "hunters_mark", "reapers_due", "stone_stance"]

const CHARMS := {
	"blood_pact": {"name": "Blood Pact", "boss": "res://levels/warden_arena.tscn",
		"text": "Your blows hit 25% harder, but potions heal 40% less.",
		"mods": [["attack_damage", "mul", 1.25], ["critical_damage", "mul", 1.25], ["potion_heal", "mul", 0.6]]},
	"iron_root": {"name": "Iron Root", "boss": "res://levels/jailer_arena.tscn",
		"text": "+30 health. You walk 10% slower.",
		"mods": [["max_health", "add", 30.0], ["speed", "mul", 0.9]]},
	"feather_step": {"name": "Feather Step", "boss": "res://levels/rhino_arena.tscn",
		"text": "Dodges carry you 25% farther and protect you a little longer. -15 health.",
		"mods": [["dodge_speed", "mul", 1.25], ["dodge_invincible_time", "add", 0.05], ["max_health", "add", -15.0]]},
	"quickdraw": {"name": "Quickdraw", "boss": "res://levels/archer_arena.tscn",
		"text": "Every swing is 18% faster, but deals 10% less damage.",
		"mods": [["attack_windup", "mul", 0.82], ["attack_active", "mul", 0.9], ["attack_recovery", "mul", 0.82], ["combo_cooldown", "mul", 0.82], ["attack_damage", "mul", 0.9]]},
	"leech_seal": {"name": "Leech Seal", "boss": "res://levels/duelist_arena.tscn",
		"text": "Every deflect heals you for 3. Your deflect window is a hair smaller.",
		"mods": [["deflect_window", "add", -0.02]], "flags": ["leech"]},
	"second_wind": {"name": "Second Wind", "boss": "res://levels/monk_arena.tscn",
		"text": "One more potion in every fight. Hits hurt you 10% more.",
		"mods": [], "flags": ["extra_potion", "fragile"]},
	"ghost_lantern": {"name": "Ghost Lantern", "boss": "res://levels/widow_arena.tscn",
		"text": "Perfect dodges are easier to land, and the counter strike hits 30% harder.",
		"mods": [["counter_perfect_time", "add", 0.05], ["counter_damage_mult", "mul", 1.3]]},
	"kindling": {"name": "Kindling", "boss": "res://levels/shaman_arena.tscn",
		"text": "Every 4th blow that lands sets the boss burning.",
		"mods": [], "flags": ["kindling"]},
	"hunters_mark": {"name": "Hunter's Mark", "boss": "res://levels/reaper_arena.tscn",
		"text": "+3 throwing knives, and they hit twice as hard.",
		"mods": [["max_knives", "add", 3], ["knife_damage", "mul", 2.0], ["knife_posture", "mul", 1.5]]},
	"reapers_due": {"name": "Reaper's Due", "boss": "res://levels/fox_arena.tscn",
		"text": "A critical hit heals you for 15. Your potions refill slower (one more parry).",
		"mods": [["parries_to_refill", "add", 1]], "flags": ["reaper"]},
	"stone_stance": {"name": "Stone Stance", "boss": "res://levels/toller_arena.tscn",
		"text": "Your blows hit his stance 35% harder. You move 8% slower.",
		"mods": [["attack_posture_damage", "mul", 1.35], ["speed", "mul", 0.92]]},
}


static func get_charm(id: String) -> Dictionary:
	return CHARMS.get(id, {})


## Is this charm earned (its boss slain)? `progress` = the Progress autoload.
static func is_unlocked(id: String, progress: Node) -> bool:
	var c: Dictionary = get_charm(id)
	return not c.is_empty() and progress.is_defeated(c.boss)
