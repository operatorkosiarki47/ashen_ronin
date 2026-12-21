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

signal changed


func _ready() -> void:
	# A test script runs the game with its own main loop. Tests start from a
	# blank slate and never touch your real save.
	if Engine.get_main_loop().get_script() != null:
		persist = false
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
	save_progress()
	changed.emit()


func save_progress() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("progress", "defeated", defeated)
	config.set_value("progress", "records", records)
	config.save(save_path)


func load_progress() -> void:
	defeated.clear()
	records.clear()
	if not persist:
		return
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return   # first time playing: nothing defeated yet
	for arena in config.get_value("progress", "defeated", []):
		defeated.append(str(arena))
	var saved = config.get_value("progress", "records", {})
	if saved is Dictionary:
		records = saved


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
