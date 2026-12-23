extends Node
## THE CURRENT RUN (an autoload: "Run"). Remembers, from one scene to the
## next, HOW you are fighting:
##   mode "normal" - a fight picked from the ladder
##   mode "hard"   - the hard version of a boss you've beaten (see HARD_*)
##   mode "rush"   - BOSS RUSH: all eleven in a row, one potion supply
## ...and whether the next arena opens with the boss's intro.
##
## Game scripts that tests load reach it by path: get_node("/root/Run").

const MainMenuScript = preload("res://ui/main_menu.gd")

## HARD MODE: faster windups, a tougher boss that hits harder, one potion less.
const HARD_WINDUP: float = 0.82        # windups take 82% of the time
const HARD_PAUSES: float = 0.85        # shorter pauses between combos
const HARD_BOSS_HEALTH: float = 1.25
const HARD_DAMAGE_TAKEN: float = 1.3
## BOSS RUSH: you start with this many potions; each boss beaten adds one.
const RUSH_START_POTIONS: int = 3
const RUSH_POTION_PER_WIN: int = 1

## HOW HARD every fight is, from the easiest foe (1) to the hardest (5):
## [his health, his stance, the damage you take, his windups, his pauses].
## Hard mode multiplies on top. Windups never get shorter than WINDUP_FLOOR:
## you can always see a blow coming.
const DIFFICULTY: Dictionary = {
	1: [1.15, 1.1, 1.25, 0.95, 0.85],
	2: [1.2, 1.12, 1.3, 0.94, 0.82],
	3: [1.22, 1.15, 1.35, 0.92, 0.79],
	4: [1.25, 1.18, 1.4, 0.91, 0.76],
	5: [1.28, 1.2, 1.45, 0.9, 0.74],
}
const WINDUP_FLOOR: float = 0.77
var difficulty_enabled: bool = true   # (off in tests: they measure the plain numbers)

var mode: String = "normal"
## The next arena plays its boss intro (set when you PICK a boss, not on a retry).
var intro_pending: bool = false

# Boss rush
var rush_index: int = 0        # which boss of the ladder you're on (0 = first)
var rush_potions: int = 0      # potions carried into the next fight
var rush_time: float = 0.0     # fight time so far (all bosses beaten)
var rush_hits: int = 0

## Tests: no intros, hazards or barrels unless a test turns them on.
var intros_enabled: bool = true
var taunts_enabled: bool = true   # (off in tests)
var hazards_enabled: bool = true
var reckonings_enabled: bool = true
var finishers_enabled: bool = true   # phase-break cinematic + FATALITY

## MODIFIERS: optional twists picked in the menu before a fight; each adds
## to the rank score. All of them at once is ASHEN DEATH (an extra bonus).
const MODIFIERS: Dictionary = {
	"no_potions": ["No potions", "You start with no potions, and deflects never refill one.", 10],
	"one_hit": ["One-hit death", "Any blow that lands kills you.", 20],
	"frenzy": ["Frenzy", "He strikes, recovers and moves half again as fast.", 12],
	"no_knives": ["Empty sheath", "No throwing knives.", 5],
	"iron_stance": ["Iron stance", "His posture is twice as hard to break.", 8],
	"no_tells": ["No tells", "No deflect ring and no white flash: read his body.", 10],
}
const ULTIMATE_NAME: String = "ASHEN DEATH"
const ULTIMATE_BONUS: int = 15
var modifiers: Array = []


func _ready() -> void:
	if Engine.get_main_loop().get_script() != null:
		intros_enabled = false
		taunts_enabled = false
		hazards_enabled = false
		reckonings_enabled = false
		finishers_enabled = false
		difficulty_enabled = false


func is_hard() -> bool:
	return mode == "hard"


func is_rush() -> bool:
	return mode == "rush"


## A fight picked from the menu (or "Next fight" on the end screen).
func pick_fight(hard: bool) -> void:
	mode = "hard" if hard else "normal"
	intro_pending = true


## The training room (levels/training.gd): no intro, nothing counts.
func pick_training() -> void:
	mode = "training"
	intro_pending = false

## The tutorial (levels/tutorial.gd): the same arena, one lesson at a time.
func pick_tutorial() -> void:
	mode = "tutorial"
	intro_pending = false

func is_tutorial() -> bool:
	return mode == "tutorial"


## (Also true in the tutorial: in both, nothing counts.)
func is_training() -> bool:
	return mode == "training" or mode == "tutorial"


## Start a BOSS RUSH. Returns the first arena.
func start_rush() -> String:
	mode = "rush"
	rush_index = 0
	rush_potions = RUSH_START_POTIONS
	rush_time = 0.0
	rush_hits = 0
	intro_pending = true
	return rush_arena()


func rush_arena() -> String:
	return MainMenuScript.FIGHTS[rush_index][2]


func rush_is_last() -> bool:
	return rush_index >= MainMenuScript.boss_count() - 1


## A rush boss fell: carry the potions on, and move to the next one.
## Returns the next arena ("" = that was the last one: the rush is won).
func rush_won_fight(potions_left: int, fight_time: float, hits: int) -> String:
	rush_time += fight_time
	rush_hits += hits
	if rush_is_last():
		return ""
	rush_index += 1
	rush_potions = potions_left + RUSH_POTION_PER_WIN
	intro_pending = true
	return rush_arena()


# ================= MODIFIERS =================
func has_mod(key: String) -> bool:
	return key in modifiers


func toggle_mod(key: String, on: bool) -> void:
	if on and not key in modifiers:
		modifiers.append(key)
	elif not on:
		modifiers.erase(key)


## Every modifier at once: ASHEN DEATH.
func is_ultimate() -> bool:
	for key in MODIFIERS:
		if not key in modifiers:
			return false
	return true


func set_ultimate(on: bool) -> void:
	modifiers = MODIFIERS.keys() if on else []


## The rank points the chosen modifiers are worth.
func mod_bonus() -> int:
	var total: int = 0
	for key in modifiers:
		total += MODIFIERS[key][2]
	if is_ultimate():
		total += ULTIMATE_BONUS
	return total


func mod_names() -> String:
	if is_ultimate():
		return ULTIMATE_NAME
	var names: Array = []
	for key in modifiers:
		names.append(MODIFIERS[key][0])
	return ", ".join(names)
