extends Node
## MUSIC (an autoload: use it anywhere as "Music").
## Every boss has his own theme, written note by note in
## effects/music_composer.gd and synthesized from math (no audio files).
##
## HOW IT FITS THE FIGHT:
##   - The arena starts its boss's theme (fading in).
##   - The boss FALLS (end of phase 1): the music sinks, muffled, as if
##     holding its breath...
##   - ...he RISES: the music comes back with its second layer, more drums,
##     choir and brass, perfectly in time.
##   - Victory or death: the music fades away. Pause: it goes quiet and muffled.
##
## BUILDING: making a theme takes a few seconds, so it happens in the
## BACKGROUND (a second "thread" of work, on another CPU core, so the game
## never stutters) the first time you play, and is SAVED in the user folder.
## After that a theme loads instantly. Change a theme? Bump MUSIC_VERSION.

const ComposerScript = preload("res://effects/music_composer.gd")
const MUSIC_VERSION: int = 3   # 3: the dead world: slow choirs, bells, low strings
const CACHE_DIR: String = "user://music_cache"
const BUS: String = "Music"
const LEVEL_DB: float = -3.0      # how loud the music sits under the sound effects
const SILENT_DB: float = -60.0

var current: String = ""          # the theme playing (or about to), "" = none
var rise_on: bool = false         # the second-phase layer is in
var hushed: bool = false          # the boss has fallen: music holding its breath
var _main: AudioStreamPlayer
var _rise: AudioStreamPlayer
var _tracks: Dictionary = {}      # key -> [main stream, rise stream] in memory
var _volume_tween: Tween
var _fading_out: bool = false
var _filter_on: bool = false
var _main_target: float = SILENT_DB
var _rise_target: float = SILENT_DB
## The boss intro pauses the game but wants the music loud and clear.
var clear_while_paused: bool = false
## Tests run without background building (and never touch the real cache).
var background: bool = true

var _threads: Array[Thread] = []   # (a few at once: a slow song takes ~10 s to build)
var _busy: Array[String] = []      # being built right now
var _mutex := Mutex.new()
var _semaphore := Semaphore.new()
var _queue: Array[String] = []
var _stop: Dictionary = {"now": false}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps playing (quietly) while paused
	_setup_bus()
	_main = _make_player("Main")
	_rise = _make_player("Rise")
	if Engine.get_main_loop().get_script() != null:
		background = false    # a test is running
		return
	# Build every theme the player doesn't have yet, easiest boss first.
	for i in clampi(OS.get_processor_count() / 2 - 1, 1, 3):
		var thread := Thread.new()
		thread.start(_worker, Thread.PRIORITY_LOW)
		_threads.append(thread)
	for key in ComposerScript.THEMES:
		if not _cached(key):
			_enqueue(key, false)


func _exit_tree() -> void:
	_stop.now = true
	for thread in _threads:
		_semaphore.post()
	for thread in _threads:
		thread.wait_to_finish()


static func theme_keys() -> Array:
	return ComposerScript.THEMES.keys()


static func theme_title(key: String) -> String:
	return ComposerScript.THEMES[key][0] if ComposerScript.THEMES.has(key) else ""


## "res://levels/warden_arena.tscn" -> "warden"
static func key_for_scene(path: String) -> String:
	return path.get_file().get_basename().trim_suffix("_arena")


# ======================= PLAYING =======================
## Start a boss's theme (from the beginning, fading in).
func play_theme(key: String) -> void:
	if not ComposerScript.THEMES.has(key):
		return
	current = key
	rise_on = false
	hushed = false
	_fading_out = false
	_set_filter(false)
	var t: Array = _get_track(key)
	if t.is_empty():
		_main.stop()
		_rise.stop()
		if background:
			_enqueue(key, true)   # build it right now; it starts when it's ready
		return
	_start(t)


## The second phase: the extra layer swells in, in time with the rest.
func rise_up() -> void:
	if current == "":
		return
	rise_on = true
	hushed = false
	_set_filter(false)
	_fade(_main, LEVEL_DB, 1.2)
	_fade(_rise, LEVEL_DB, 2.0)


## The boss falls (but isn't finished): the music sinks and goes muffled.
func hush() -> void:
	if current == "":
		return
	hushed = true
	_set_filter(true)
	_fade(_main, LEVEL_DB - 14.0, 0.8)
	_fade(_rise, SILENT_DB, 0.8)


## The fight is over: fade out (and stop).
func fade_out(seconds: float = 2.0) -> void:
	if current == "" or _fading_out:
		return
	_fading_out = true
	_fade(_main, SILENT_DB, seconds)
	_fade(_rise, SILENT_DB, seconds)
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func():
		if _fading_out:
			stop())


func stop() -> void:
	current = ""
	rise_on = false
	hushed = false
	_fading_out = false
	if _volume_tween:
		_volume_tween.kill()
	_main.stop()
	_rise.stop()
	_set_filter(false)


## Still composing in the background?
func is_busy() -> bool:
	_mutex.lock()
	var yes: bool = not _busy.is_empty() or not _queue.is_empty()
	_mutex.unlock()
	return yes


func is_playing() -> bool:
	return _main.playing


func _start(t: Array) -> void:
	_main.stream = t[0]
	_rise.stream = t[1]
	_main.volume_db = SILENT_DB
	_rise.volume_db = SILENT_DB
	_main.play()     # both start in the same audio frame: they stay in sync forever
	_rise.play()
	_fade(_main, LEVEL_DB, 1.5)
	if rise_on:
		_fade(_rise, LEVEL_DB, 1.5)


func _fade(player: AudioStreamPlayer, db: float, seconds: float) -> void:
	# Separate tweens per player would fight over the same property, so one
	# tween does both; the newest command wins.
	if player == _main:
		_main_target = db
	else:
		_rise_target = db
	if _volume_tween:
		_volume_tween.kill()
	_volume_tween = create_tween().set_parallel(true)
	_volume_tween.tween_property(_main, "volume_db", _main_target, seconds)
	_volume_tween.tween_property(_rise, "volume_db", _rise_target, seconds)

func _process(_delta: float) -> void:
	# Paused: quieter and muffled, like hearing the fight through a wall.
	var want_filter: bool = hushed or (get_tree().paused and not clear_while_paused)
	if want_filter != _filter_on:
		_set_filter(want_filter)
	var duck: AudioEffectAmplify = AudioServer.get_bus_effect(_bus_index(), 2)
	duck.volume_db = -8.0 if get_tree().paused and not hushed and not clear_while_paused else 0.0


# ======================= THE MUSIC BUS =======================
## The Music bus: Settings sets its volume (the "Music" slider); here it
## gets its EFFECTS, like a mixing desk:
##   reverb       - a big stone hall around the orchestra
##   low-pass     - muffles the music (switched on while paused / boss fallen)
##   amplify      - turns it down a little while the game is paused
##   compressor   - "sidechained" to the sound effects: the music dips a
##                  little whenever a hit or deflect rings out, so the fight
##                  always cuts through
##   limiter      - nothing ever gets too loud
func _bus_index() -> int:
	return AudioServer.get_bus_index(BUS)


func _setup_bus() -> void:
	if _bus_index() == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var i := _bus_index()
	if AudioServer.get_bus_effect_count(i) > 0:
		return
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.75
	reverb.damping = 0.55
	reverb.spread = 0.9
	reverb.predelay_msec = 35.0
	reverb.wet = 0.22
	reverb.dry = 0.9
	AudioServer.add_bus_effect(i, reverb)
	var lowpass := AudioEffectLowPassFilter.new()
	lowpass.cutoff_hz = 700.0
	AudioServer.add_bus_effect(i, lowpass)
	AudioServer.set_bus_effect_enabled(i, 1, false)
	AudioServer.add_bus_effect(i, AudioEffectAmplify.new())
	var duck := AudioEffectCompressor.new()
	duck.sidechain = &"SFX"
	duck.threshold = -24.0
	duck.ratio = 2.5
	duck.attack_us = 2000.0
	duck.release_ms = 350.0
	AudioServer.add_bus_effect(i, duck)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(i, limiter)


func _set_filter(on: bool) -> void:
	_filter_on = on
	if _bus_index() != -1 and AudioServer.get_bus_effect_count(_bus_index()) > 1:
		AudioServer.set_bus_effect_enabled(_bus_index(), 1, on)


func _make_player(player_name: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = player_name
	p.bus = BUS
	p.volume_db = SILENT_DB
	add_child(p)
	return p


# ======================= BUILDING AND THE CACHE =======================
## Build a theme right now and keep it in memory (tests use this).
func build_now(key: String) -> Array:
	var stems: Dictionary = ComposerScript.new().compose(key)
	var t := [_wav(_to_bytes(stems.main, stems.get("main_side")), stems.length), _wav(_to_bytes(stems.rise, stems.get("rise_side")), stems.length)]
	_tracks = {key: t}
	return t


func _get_track(key: String) -> Array:
	if _tracks.has(key):
		return _tracks[key]
	if not background:
		return []
	var data = _load(key)
	if data == null:
		return []
	var t := [_wav(data.main, data.length), _wav(data.rise, data.length)]
	_tracks = {key: t}     # keep only the current theme in memory
	return t


func _enqueue(key: String, urgent: bool) -> void:
	_mutex.lock()
	_queue.erase(key)
	if urgent:
		_queue.push_front(key)
	else:
		_queue.push_back(key)
	_mutex.unlock()
	_semaphore.post()


## The background thread: build themes one by one, save each.
func _worker() -> void:
	while true:
		_semaphore.wait()
		if _stop.now:
			return
		_mutex.lock()
		var key: String = _queue.pop_front() if not _queue.is_empty() else ""
		if key in _busy:
			key = ""      # another thread is on it
		if key != "":
			_busy.append(key)
		_mutex.unlock()
		if key == "" or _cached(key):
			if key != "":
				_mutex.lock()
				_busy.erase(key)
				_mutex.unlock()
				call_deferred("_on_built", key)
			continue
		var composer = ComposerScript.new()
		composer.stop = _stop
		var stems: Dictionary = composer.compose(key)
		if _stop.now:
			return
		_save(key, {"version": MUSIC_VERSION, "rate": ComposerScript.RATE, "length": stems.length,
			"main": _to_bytes(stems.main, stems.get("main_side")), "rise": _to_bytes(stems.rise, stems.get("rise_side"))})
		_mutex.lock()
		_busy.erase(key)
		_mutex.unlock()
		call_deferred("_on_built", key)


## A theme finished building: if it's the one this fight is waiting for, start it.
func _on_built(key: String) -> void:
	if key == current and not _main.playing and not _fading_out:
		var t := _get_track(key)
		if not t.is_empty():
			_start(t)


func _path(key: String) -> String:
	return "%s/%s.dat" % [CACHE_DIR, key]


func _cached(key: String) -> bool:
	var file := FileAccess.open(_path(key), FileAccess.READ)
	if file == null:
		return false
	var header = file.get_var()
	return header is Dictionary and header.get("version") == MUSIC_VERSION and header.get("rate") == ComposerScript.RATE


func _save(key: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var tmp := _path(key) + ".tmp"   # write to a temporary file first: never a half-written theme
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return
	file.store_var({"version": data.version, "rate": data.rate})
	file.store_var(data)
	file.close()
	DirAccess.rename_absolute(tmp, _path(key))


func _load(key: String):
	var file := FileAccess.open(_path(key), FileAccess.READ)
	if file == null:
		return null
	var header = file.get_var()
	if not header is Dictionary or header.get("version") != MUSIC_VERSION:
		return null
	var data = file.get_var()
	return data if data is Dictionary else null


## Samples -> 16-bit STEREO bytes: left = mid + side, right = mid - side.
static func _to_bytes(samples: PackedFloat32Array, side = null) -> PackedByteArray:
	var has_side: bool = side is PackedFloat32Array and (side as PackedFloat32Array).size() == samples.size()
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 4)
	for i in samples.size():
		var s: float = side[i] if has_side else 0.0
		bytes.encode_s16(i * 4, int(clampf(samples[i] + s, -1.0, 1.0) * 32767.0))
		bytes.encode_s16(i * 4 + 2, int(clampf(samples[i] - s, -1.0, 1.0) * 32767.0))
	return bytes


static func _wav(bytes: PackedByteArray, length: int) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = ComposerScript.RATE
	wav.stereo = true
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = length
	return wav
