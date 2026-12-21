extends Node
## GAME SETTINGS (an autoload: use it anywhere as "Settings").
## Remembers the audio settings and saves them to a file, so they're
## still there next time you start the game.
##
## AUDIO BUSES work like a mixing desk: every sound goes into a "bus"
## (a channel), each bus has a volume fader, and buses flow into "Master".
##   sound effects -> [SFX bus] -> [Master bus] -> your speakers
##   boss themes   -> [Music bus] -> [Master bus]   (effects/music.gd)
## (See them in Godot: the "Audio" tab at the bottom of the editor.)

const SFX_BUS: String = "SFX"
const MUSIC_BUS: String = "Music"

## Where the settings are saved. "user://" is a folder Godot gives every game
## (on Windows: %APPDATA%\Godot\app_userdata\Ashen Ronin).
var save_path: String = "user://settings.cfg"

var master_volume: float = 0.8   # 0.0 = silent, 1.0 = full
var sfx_volume: float = 1.0
var music_volume: float = 0.7
var muted: bool = false
## Gameplay: the ring around the hero that shows when to deflect (effects/deflect_cue.gd).
var deflect_ring: bool = true
## Comfort: how strong the screen shake and the screen flashes are (0 = off, 1 = full).
var shake_amount: float = 1.0
var flash_amount: float = 1.0
## Colour-blind friendly attack colours: magenta instead of red, cyan instead of white.
var colorblind: bool = false
var taunts: bool = true   # bosses taunt you (crude language)

## Every setting above, as first set (a NEW game file starts from these).
const KEYS: Array = ["master_volume", "sfx_volume", "music_volume", "muted", "deflect_ring", "shake_amount", "flash_amount", "colorblind", "taunts"]
var _defaults: Dictionary = {}

const PERIL_RED := Color(1.0, 0.18, 0.1)
const PERIL_CB := Color(1.0, 0.3, 1.0)
const CUE_WHITE := Color(1.0, 1.0, 1.0)
const CUE_CB := Color(0.45, 0.95, 1.0)


## The colour of attacks you can't deflect (dodge!).
func peril_color() -> Color:
	return PERIL_CB if colorblind else PERIL_RED


## The colour of the "deflect NOW" flash.
func cue_color() -> Color:
	return CUE_CB if colorblind else CUE_WHITE


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # F11 works even while paused
	# Create the SFX and Music buses (if the project doesn't have them yet), flowing into Master.
	for bus_name in [SFX_BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var index: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
	for k in KEYS:
		_defaults[k] = get(k)
	if Engine.get_main_loop().get_script() == null:
		_bring_old_saves()
	load_settings()
	apply()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply()


func set_muted(value: bool) -> void:
	muted = value
	apply()


## Push the numbers to the audio buses.
func apply() -> void:
	GameFeel.shake_scale = shake_amount
	GameFeel.flash_scale = flash_amount
	_set_bus("Master", master_volume, muted)
	_set_bus(SFX_BUS, sfx_volume, false)
	_set_bus(MUSIC_BUS, music_volume, false)


func _set_bus(bus_name: String, volume: float, force_mute: bool) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	# Our ears hear loudness in DECIBELS (a log scale), so a slider at 50%
	# is converted with linear_to_db: 0.5 -> about -6 dB.
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, force_mute or volume <= 0.0)


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "muted", muted)
	config.set_value("gameplay", "deflect_ring", deflect_ring)
	config.set_value("comfort", "shake", shake_amount)
	config.set_value("comfort", "flash", flash_amount)
	config.set_value("comfort", "colorblind", colorblind)
	config.set_value("gameplay", "taunts", taunts)
	config.save(save_path)


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return  # first time playing: keep the defaults
	master_volume = config.get_value("audio", "master_volume", master_volume)
	sfx_volume = config.get_value("audio", "sfx_volume", sfx_volume)
	music_volume = config.get_value("audio", "music_volume", music_volume)
	muted = config.get_value("audio", "muted", muted)
	deflect_ring = config.get_value("gameplay", "deflect_ring", deflect_ring)
	shake_amount = config.get_value("comfort", "shake", shake_amount)
	flash_amount = config.get_value("comfort", "flash", flash_amount)
	colorblind = config.get_value("comfort", "colorblind", colorblind)
	taunts = config.get_value("gameplay", "taunts", taunts)


## F11: switch between fullscreen (1920x1080) and a window.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F11:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## The game used to be called "Parry the Platypus", and Godot keeps each
## game's files in a folder named after it. Renamed, the game would forget
## your settings and the bosses you beat, so the old files are copied over
## (once, only if the new folder doesn't have them yet).
func _bring_old_saves() -> void:
	var old_dir: String = OS.get_data_dir().path_join("Godot/app_userdata/parry the platypus")
	if not DirAccess.dir_exists_absolute(old_dir):
		return
	for file in ["settings.cfg", "progress.cfg"]:
		var old_file: String = old_dir.path_join(file)
		if FileAccess.file_exists(old_file) and not FileAccess.file_exists("user://" + file):
			DirAccess.copy_absolute(old_file, ProjectSettings.globalize_path("user://" + file))


## A game file's own settings (effects/progress.gd use_slot): back to the
## defaults, then whatever that file saved.
func use_file(path: String) -> void:
	save_path = path
	for k in _defaults:
		set(k, _defaults[k])
	if has_method("reset_controls"):
		call("reset_controls")
	load_settings()
	apply()
