extends Node
## YOUR PROGRESS (an autoload: use it anywhere as "Progress").
## Remembers which bosses you have defeated, and saves it to a file, so
## they stay defeated next time you start the game.
##
## The bosses are a LADDER (see FIGHTS in ui/main_menu.gd, easiest first):
## only the first is open at the start, and beating one opens the next.

## Where progress is saved. "user://" is the game's own folder
## (on Windows: %APPDATA%\Godot\app_userdata\Ashen Ronin).
var save_path: String = "user://progress.cfg"

## false = never read or write the file (automatic while a test runs, so
## tests never unlock or lock anything in your real game).
var persist: bool = true

var defeated: Array[String] = []   # the arena scene of every boss you've beaten
## Best results. Key: the arena (normal), arena + "|hard" (hard mode), or
## "rush". Value: {"time": seconds, "rank": "S".."D"} (rush: {"bosses", "time"}).
var records: Dictionary = {}

const RANKS: Array = ["D", "C", "B", "A", "S"]

## ACHIEVEMENTS (effects/achievements.gd): the ids unlocked, and running totals
## for the ones that count across fights ("counters", "reckonings", "fatalities").
var unlocked: Array = []
var totals: Dictionary = {}
const AchievementList = preload("res://effects/achievements.gd")
const ToastScript = preload("res://ui/achievement_toast.gd")
signal achievement_unlocked(id: String)

signal changed

var tutorial_done: bool = false   # finished (or skipped through) the tutorial

## GAME FILES: three save slots, each with its own progress, achievements,
## settings (effects/settings.gd) and what every boss has LEARNED about you
## (`minds`, enemies/boss_mind.gd). A new file starts from nothing.
const SLOTS: int = 3
var slot: int = 0                 # the file in use (0 = none picked yet)
var minds: Dictionary = {}        # boss key -> what its mind remembers
## The weapon you carry (player/weapons.gd), and the charms you wear.
var weapon: String = "katana"
var charms: Array = []
## Weapon mastery: experience per weapon (player/weapons.gd MASTERY).
var mastery: Dictionary = {}
## What you learned with the points: weapon -> [skills] (player/skill_tree.gd).
var skills: Dictionary = {}
## Taunts already heard: pool -> [their hashes] (effects/taunts.gd fresh()).
var heard: Dictionary = {}


func _ready() -> void:
	# A test script runs the game with its own main loop. Tests start from a
	# blank slate and never touch your real save.
	if Engine.get_main_loop().get_script() != null:
		persist = false
	else:
		_move_old_save_into_slot()
	load_progress()


func is_defeated(arena: String) -> bool:
	return arena in defeated


## Returns true if this was the FIRST time (something new may have unlocked).
func mark_defeated(arena: String) -> bool:
	if arena == "" or arena in defeated:
		return false
	defeated.append(arena)
	save_progress()
	changed.emit()
	return true


## Forget everything: back to just the first boss.
func reset() -> void:
	defeated.clear()
	records.clear()
	unlocked.clear()
	totals.clear()
	minds.clear()
	weapon = "katana"
	charms = []
	mastery = {}
	skills = {}
	tutorial_done = false
	save_progress()
	changed.emit()


func save_progress() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("progress", "defeated", defeated)
	config.set_value("progress", "records", records)
	config.set_value("progress", "tutorial", tutorial_done)
	config.set_value("achievements", "unlocked", unlocked)
	config.set_value("achievements", "totals", totals)
	config.set_value("minds", "bosses", minds)
	config.set_value("loadout", "weapon", weapon)
	config.set_value("loadout", "charms", charms)
	config.set_value("loadout", "mastery", mastery)
	config.set_value("loadout", "skills", skills)
	config.set_value("minds", "heard", heard)
	config.set_value("meta", "played", Time.get_unix_time_from_system())
	config.save(save_path)


func load_progress() -> void:
	defeated.clear()
	records.clear()
	unlocked.clear()
	totals.clear()
	minds.clear()
	weapon = "katana"
	charms = []
	mastery = {}
	skills = {}
	heard = {}
	tutorial_done = false
	if not persist:
		return
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return   # first time playing: nothing defeated yet
	for arena in config.get_value("progress", "defeated", []):
		defeated.append(str(arena))
	tutorial_done = bool(config.get_value("progress", "tutorial", false))
	var saved = config.get_value("progress", "records", {})
	if saved is Dictionary:
		records = saved
	unlocked = Array(config.get_value("achievements", "unlocked", []))
	var t = config.get_value("achievements", "totals", {})
	if t is Dictionary:
		totals = t
	var m = config.get_value("minds", "bosses", {})
	if m is Dictionary:
		minds = m
	weapon = str(config.get_value("loadout", "weapon", "katana"))
	var mastery_saved = config.get_value("loadout", "mastery", {})
	if mastery_saved is Dictionary:
		mastery = mastery_saved
	var learned = config.get_value("loadout", "skills", {})
	if learned is Dictionary:
		skills = learned
	var said = config.get_value("minds", "heard", {})
	if said is Dictionary:
		heard = said
	var c = config.get_value("loadout", "charms", [])
	if c is Array:
		charms = c


# ============================ RECORDS ============================
static func record_key(arena: String, hard: bool) -> String:
	return arena + ("|hard" if hard else "")


## The best result for a fight ({} if never won).
func record(arena: String, hard: bool = false) -> Dictionary:
	return records.get(record_key(arena, hard), {})


## The hard version of a boss is beaten once it has a hard record.
func is_defeated_hard(arena: String) -> bool:
	return records.has(record_key(arena, true))


## A fight was won: keep the faster time and the better rank (separately).
## Returns {"time": true if it's a new best time, "rank": true if a new best rank}.
func submit_record(arena: String, hard: bool, time: float, rank: String) -> Dictionary:
	var key: String = record_key(arena, hard)
	var old: Dictionary = records.get(key, {})
	var new_time: bool = old.is_empty() or time < float(old.time)
	var new_rank: bool = old.is_empty() or RANKS.find(rank) > RANKS.find(String(old.rank))
	records[key] = {
		"time": time if new_time else float(old.time),
		"rank": rank if new_rank else String(old.rank),
	}
	save_progress()
	changed.emit()
	return {"time": new_time and not old.is_empty(), "rank": new_rank and not old.is_empty(), "first": old.is_empty()}


## A boss rush ended after `bosses` bosses. Better = more bosses, then faster.
## Returns true if it's the new best.
func submit_rush(bosses: int, time: float) -> bool:
	var old: Dictionary = records.get("rush", {})
	var better: bool = old.is_empty() or bosses > int(old.bosses) or (bosses == int(old.bosses) and time < float(old.time))
	if better:
		records["rush"] = {"bosses": bosses, "time": time}
		save_progress()
		changed.emit()
	return better


## 135.4 -> "2:15"
static func format_time(seconds: float) -> String:
	var s: int = int(seconds)
	return "%d:%02d" % [s / 60, s % 60]


# ============================ ACHIEVEMENTS ============================
func has_achievement(id: String) -> bool:
	return id in unlocked


## Unlock one (shows the toast). True if it's new. Every other one done:
## ASHEN LEGEND too.
func unlock(id: String) -> bool:
	if id in unlocked or AchievementList.find(id).is_empty() or _only_practice():
		return false
	unlocked.append(id)
	save_progress()
	achievement_unlocked.emit(id)
	_toast(id)
	if id != AchievementList.LEGEND and not has_achievement(AchievementList.LEGEND):
		var all := true
		for a in AchievementList.LIST:
			if a[0] != AchievementList.LEGEND and not a[0] in unlocked:
				all = false
				break
		if all:
			unlock(AchievementList.LEGEND)
	return true


## The tutorial and the training room: nothing you do there counts.
func _only_practice() -> bool:
	var run: Node = get_node_or_null("/root/Run")
	return run != null and run.is_training()


## Count something across fights; returns the new total.
func add_total(key: String, amount: int = 1) -> int:
	if _only_practice():
		return int(totals.get(key, 0))
	totals[key] = int(totals.get(key, 0)) + amount
	save_progress()
	return totals[key]


## Remember a name in a list (the bosses you've performed fatalities on).
func add_to_list(key: String, item: String) -> int:
	var list: Array = totals.get(key, [])
	if not item in list:
		list.append(item)
	totals[key] = list
	save_progress()
	return list.size()


func _toast(id: String) -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var toast = ToastScript.new()
	toast.achievement = AchievementList.find(id)
	tree.root.add_child(toast)


# ============================ GAME FILES ============================
static func slot_dir(n: int) -> String:
	return "user://save_%d" % n


func slot_exists(n: int) -> bool:
	return FileAccess.file_exists(slot_dir(n) + "/progress.cfg")


## What the file-select screen shows about a file (without loading it).
func slot_info(n: int) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(slot_dir(n) + "/progress.cfg") != OK:
		return {}
	var recs = config.get_value("progress", "records", {})
	var hard := 0
	if recs is Dictionary:
		for k in recs:
			if String(k).ends_with("|hard"):
				hard += 1
	return {
		"slain": (config.get_value("progress", "defeated", []) as Array).filter(func(a): return not ("duo_" in str(a) or "ronin" in str(a) or "black_sun" in str(a))).size(),
		"hard": hard,
		"achievements": (config.get_value("achievements", "unlocked", []) as Array).size(),
		"learned": (config.get_value("minds", "bosses", {}) as Dictionary).size(),
		"played": float(config.get_value("meta", "played", 0.0)),
	}


## Open a game file (a new one is created): its progress AND its settings.
func use_slot(n: int) -> void:
	slot = n
	var dir: String = slot_dir(n)
	var fresh: bool = not slot_exists(n)
	if persist:
		DirAccess.make_dir_recursive_absolute(dir)
		save_path = dir + "/progress.cfg"
	load_progress()
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("use_file") and persist:
		settings.use_file(dir + "/settings.cfg")
	if fresh:
		save_progress()
	changed.emit()


## Erase a game file for good.
func delete_slot(n: int) -> void:
	var dir: String = slot_dir(n)
	for f in ["progress.cfg", "settings.cfg"]:
		if FileAccess.file_exists(dir + "/" + f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/" + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	if slot == n:
		slot = 0


## The save from before game files existed becomes file 1 (once).
func _move_old_save_into_slot() -> void:
	if not FileAccess.file_exists("user://progress.cfg"):
		return
	for n in range(1, SLOTS + 1):
		if slot_exists(n):
			return
	DirAccess.make_dir_recursive_absolute(slot_dir(1))
	for f in ["progress.cfg", "settings.cfg"]:
		if FileAccess.file_exists("user://" + f):
			DirAccess.copy_absolute(ProjectSettings.globalize_path("user://" + f), ProjectSettings.globalize_path(slot_dir(1) + "/" + f))


# ============================ MASTERY TREES ============================
const SkillTree = preload("res://player/skill_tree.gd")

func known_skills(weapon_id: String) -> Array:
	return skills.get(weapon_id, [])


## Points of this weapon that are not spent yet.
func free_points(weapon_id: String) -> int:
	var W = load("res://player/weapons.gd")
	return W.mastery_level(int(mastery.get(weapon_id, 0))) - SkillTree.spent(weapon_id, known_skills(weapon_id))


func can_learn(weapon_id: String, b: int, k: int) -> bool:
	var known: Array = known_skills(weapon_id)
	return not SkillTree.key(weapon_id, b, k) in known and SkillTree.reachable(weapon_id, known, b, k) and free_points(weapon_id) >= SkillTree.cost(b, k)


func learn(weapon_id: String, b: int, k: int) -> bool:
	if not can_learn(weapon_id, b, k):
		return false
	skills[weapon_id] = known_skills(weapon_id) + [SkillTree.key(weapon_id, b, k)]
	save_progress()
	return true


## Take every point of this weapon back (free).
func forget_skills(weapon_id: String) -> void:
	skills.erase(weapon_id)
	save_progress()


# ============================ WHAT THE BOSSES LEARNED ============================
func mind_state(boss_key: String) -> Dictionary:
	return minds.get(boss_key, {})


func store_mind(boss_key: String, state: Dictionary) -> void:
	if boss_key == "" or state.is_empty():
		return
	minds[boss_key] = state
	save_progress()


## A fight with this weapon is over: add mastery experience. Returns
## [level before, level after] (player/weapons.gd mastery_level).
func add_mastery(weapon_id: String, xp: int) -> Array:
	var W = load("res://player/weapons.gd")
	var before: int = W.mastery_level(int(mastery.get(weapon_id, 0)))
	mastery[weapon_id] = int(mastery.get(weapon_id, 0)) + xp
	save_progress()
	return [before, W.mastery_level(int(mastery[weapon_id]))]
