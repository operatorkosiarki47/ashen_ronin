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

## Every setting above, as first set (a NEW game file starts from these).
const KEYS: Array = ["master_volume", "sfx_volume", "music_volume", "muted", "deflect_ring", "shake_amount", "flash_amount", "colorblind"]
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
	for a in ACTIONS:
		if InputMap.has_action(a[0]):
			_default_events[a[0]] = InputMap.action_get_events(a[0]).duplicate()
	if Engine.get_main_loop().get_script() == null:
		_bring_old_saves()
	load_settings()
	apply()
	limit_frames(true)
	_start_graphics()


## NO MORE PICTURES THAN THE SCREEN CAN SHOW. VSync should see to that, but many
## graphics drivers ignore it, and then the card runs flat out (hot and loud)
## drawing frames nobody sees. The limit sits just above the screen's own
## speed, so it never gets in the way where VSync does work. While you are in
## another window the game rests.
const RESTING_FPS: int = 30

func limit_frames(playing: bool) -> void:
	if DisplayServer.get_name() == "headless" or Engine.get_main_loop().get_script() != null:
		return   # (tests and measurements run as fast as they can)
	var hz: float = DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen())
	Engine.max_fps = frame_limit(hz) if playing else RESTING_FPS


static func frame_limit(hz: float) -> int:
	return maxi(floori(hz) + 1, 60) if hz > 0.0 else 120   # (0 or less: the screen won't say)


# ============================ GRAPHICS ============================
## Three levels. HIGH: everything. MEDIUM: no fog in the air, simpler shadows.
## LOW: also drawn at 1152x648 and stretched (a third of the pixels of a 1080p
## screen), no glow, no torch shadows: for very old computers. AUTO starts with a guess from the graphics card and steps
## down by itself when the game cannot keep up. Kept for the whole computer
## (user://graphics.cfg), not per game file.
signal graphics_changed(level: int)

const AUTO: int = -1
const LOW: int = 0
const MEDIUM: int = 1
const HIGH: int = 2
const LEVEL_NAMES: Array = ["Low", "Medium", "High"]
const DRAWN_AT := Vector2i(1152, 648)
const GRAPHICS_FILE: String = "user://graphics.cfg"

var quality: int = AUTO         # what you chose
var level: int = HIGH           # what is on now
var _guess: int = HIGH          # what AUTO thinks
var _slow: float = 0.0          # how long the game has been too slow
var _calm: float = 8.0          # no judging before this runs out (loading is always slow)
var _real: bool = false         # a real game (not a test)


func _start_graphics() -> void:
	_real = DisplayServer.get_name() != "headless" and Engine.get_main_loop().get_script() == null
	if not _real:
		return
	var kind: int = RenderingServer.get_video_adapter_type()
	_guess = LOW if kind == RenderingDevice.DEVICE_TYPE_CPU else (MEDIUM if kind == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU else HIGH)
	var file := ConfigFile.new()
	if file.load(GRAPHICS_FILE) == OK:
		quality = clampi(int(file.get_value("graphics", "quality", AUTO)), AUTO, HIGH)
		_guess = clampi(int(file.get_value("graphics", "auto", _guess)), LOW, HIGH)
	get_window().size_changed.connect(_fit_picture)
	set_level(quality if quality != AUTO else _guess)


func set_quality(to: int) -> void:
	quality = clampi(to, AUTO, HIGH)
	_calm = 4.0
	set_level(quality if quality != AUTO else _guess)
	_save_graphics()


func quality_name() -> String:
	return LEVEL_NAMES[quality] if quality != AUTO else "Auto (%s)" % LEVEL_NAMES[level]


func set_level(to: int) -> void:
	level = to
	_slow = 0.0
	_fit_picture()
	graphics_changed.emit(level)


func _save_graphics() -> void:
	if _real:
		var file := ConfigFile.new()
		file.set_value("graphics", "quality", quality)
		file.set_value("graphics", "auto", _guess)
		file.save(GRAPHICS_FILE)


## LOW: fewer pixels, stretched over the window. (On a window that small anyway
## nothing changes. The layout stays 648 high everywhere.)
func _fit_picture() -> void:
	var w: Window = get_window()
	var fewer: bool = level == LOW and w.size.y > DRAWN_AT.y * 1.04
	var mode: int = Window.CONTENT_SCALE_MODE_VIEWPORT if fewer else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if w.content_scale_mode != mode:
		w.content_scale_mode = mode


## AUTO: too slow for four seconds on end -> one level down, for good.
func _process(delta: float) -> void:
	if not _real or quality != AUTO or level == LOW:
		return
	var music: Node = get_node_or_null("/root/Music")
	if not get_window().has_focus() or (music != null and music.is_busy()):
		_calm = maxf(_calm, 3.0)   # (composing the music is slow too, but it passes)
	_calm -= delta
	if _calm > 0.0:
		_slow = 0.0
		return
	var aim: float = minf(Engine.max_fps, 60.0) if Engine.max_fps > 0 else 60.0
	_slow = _slow + delta if Engine.get_frames_per_second() < aim * 0.83 else 0.0
	if _slow > 4.0:
		_guess = level - 1
		_calm = 6.0
		set_level(_guess)
		_save_graphics()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		limit_frames(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		limit_frames(false)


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
	for action in _bound:
		config.set_value("controls", action, _bound[action])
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
	if config.has_section("controls"):
		for action in config.get_section_keys("controls"):
			var e = config.get_value("controls", action, {})
			if e is Dictionary and InputMap.has_action(action):
				_set_primary(action, _to_event(e))
				_bound[action] = e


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


# ============================ CONTROLS ============================
## The actions you can rebind (Settings > Controls), with their names.
## Rebinding changes an action's MAIN key; its spare keys (arrows) stay.
const ACTIONS: Array = [
	["move_up", "Move up"], ["move_down", "Move down"], ["move_left", "Move left"], ["move_right", "Move right"],
	["attack", "Attack"], ["deflect", "Deflect"], ["dodge", "Dodge"], ["throw", "Throw knife"],
	["heal", "Drink potion"], ["skill", "Weapon art"], ["pause", "Pause"],
]
var _default_events: Dictionary = {}   # action -> its events from the project
var _bound: Dictionary = {}            # action -> the main key you picked (saved)


## Back to the keys the game ships with.
func reset_controls() -> void:
	for action in _default_events:
		InputMap.action_erase_events(action)
		for e in _default_events[action]:
			InputMap.action_add_event(action, e)
	_bound.clear()


## Bind `event` (a key or a mouse button) as `action`'s main key. If another
## action already used it, the two swap.
func rebind(action: String, event: InputEvent) -> void:
	var wanted: Dictionary = _from_event(event)
	if wanted.is_empty() or not InputMap.has_action(action):
		return
	var old: Dictionary = _from_event(_primary(action))
	for a in ACTIONS:
		var other: String = a[0]
		if other != action and _same(_from_event(_primary(other)), wanted) and not old.is_empty():
			_set_primary(other, _to_event(old))
			_bound[other] = old
	_set_primary(action, _to_event(wanted))
	_bound[action] = wanted


## The name of an action's main key: "Space", "R", "Left click"...
func key_name(action: String) -> String:
	var e: InputEvent = _primary(action)
	if e is InputEventMouseButton:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return "Left click"
			MOUSE_BUTTON_RIGHT: return "Right click"
			MOUSE_BUTTON_MIDDLE: return "Middle click"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
		return "Mouse %d" % (e as InputEventMouseButton).button_index
	if e is InputEventKey:
		var k: InputEventKey = e
		var code: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code) if k.physical_keycode != KEY_NONE else code)
	return "-"


## Short form for on-screen prompts: "Click", "R", "Space".
func key_short(action: String) -> String:
	var n: String = key_name(action)
	return "Click" if n == "Left click" else ("R-Click" if n == "Right click" else n)


## The line of keys under the main menu.
func controls_hint() -> String:
	return "%s%s%s%s move  ·  %s dodge  ·  %s attack  ·  %s deflect  ·  %s potion  ·  %s throw knife  ·  %s weapon art  ·  %s pause  ·  F11 fullscreen" % [
		key_name("move_up"), key_name("move_left"), key_name("move_down"), key_name("move_right"),
		key_name("dodge"), key_name("attack"), key_name("deflect"), key_name("heal"), key_name("throw"), key_name("skill"), key_name("pause")]


func _primary(action: String) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	var events: Array = InputMap.action_get_events(action)
	return events[0] if not events.is_empty() else null


func _set_primary(action: String, event: InputEvent) -> void:
	if event == null:
		return
	var events: Array = InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	for i in range(1, events.size()):
		if not _same(_from_event(events[i]), _from_event(event)):
			InputMap.action_add_event(action, events[i])


static func _from_event(e: InputEvent) -> Dictionary:
	if e is InputEventMouseButton:
		return {"t": "mouse", "b": int((e as InputEventMouseButton).button_index)}
	if e is InputEventKey:
		var k: InputEventKey = e
		return {"t": "key", "k": int(k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode)}
	return {}


static func _to_event(d: Dictionary) -> InputEvent:
	if d.get("t") == "mouse":
		var m := InputEventMouseButton.new()
		m.button_index = int(d.b) as MouseButton
		return m
	if d.get("t") == "key":
		var k := InputEventKey.new()
		k.physical_keycode = int(d.k) as Key
		return k
	return null


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and a.get("t") == b.get("t") and a.get("k", a.get("b")) == b.get("k", b.get("b"))
