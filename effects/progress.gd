extends Node
## YOUR PROGRESS (an autoload: use it anywhere as "Progress").
## Remembers which bosses you have defeated, and saves it to a file, so
## they stay defeated next time you start the game.
##
## The bosses are a LADDER (see FIGHTS in ui/main_menu.gd, easiest first):
## only the first is open at the start, and beating one opens the next.

## Where progress is saved. "user://" is the game's own folder
## (on Windows: %APPDATA%\Godot\app_userdata\parry the platypus).
var save_path: String = "user://progress.cfg"

## false = never read or write the file (automatic while a test runs, so
## tests never unlock or lock anything in your real game).
var persist: bool = true

var defeated: Array[String] = []   # the arena scene of every boss you've beaten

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
	save_progress()
	changed.emit()


func save_progress() -> void:
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("progress", "defeated", defeated)
	config.save(save_path)


func load_progress() -> void:
	defeated.clear()
	if not persist:
		return
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return   # first time playing: nothing defeated yet
	for arena in config.get_value("progress", "defeated", []):
		defeated.append(str(arena))
