extends Node
## SOUND EFFECTS. An AUTOLOAD: any script plays a sound by name,
##   Sfx.play("deflect")
##
## The sounds are finished files in res://audio/sfx (<name>_<take>.res), built
## by tools/build_sounds.sh from the recipes in tools/sound_recipes.gd. Most
## come in several TAKES; one is picked at random, never the same twice in a
## row, so a flurry of blows never sounds like a machine.

const DIR := "res://audio/sfx"
## Blows that land in the very same instant pile up into noise: the later ones
## of the same kind are played softer.
const PILE_UP_MSEC: int = 35
## The steps a deflect chain climbs (D minor pentatonic, in semitones).
const DARK_SCALE := [0, 3, 5, 7, 10, 12, 15]

var sounds: Dictionary = {}           # name -> AudioStreamWAV (the first take)
var variants: Dictionary = {}         # name -> [AudioStreamWAV, ...]
var history: Array[String] = []       # recently played (tests read this)
var _last_take: Dictionary = {}       # name -> index of the take played last
var _last_time: Dictionary = {}       # name -> when it last started (msec)
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _voice_players: Array[AudioStreamPlayer] = []   # taunts talk on their own channels
var _next_voice: int = 0
var _amb_player: AudioStreamPlayer       # the arena's background sound (wind, fire, rain...)
var _amb_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Many players: one blow is several sounds at once, and their echoes are long.
	for i in 32:
		_players.append(_new_player())
	for i in 4:
		_voice_players.append(_new_player())
	_amb_player = _new_player()
	_amb_player.volume_db = -60.0
	_setup_bus()
	if not _load_sounds():
		push_warning("Sfx: no sounds in %s (run tools/build_sounds.sh)" % DIR)


func _new_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"  # the "Sound effects" volume slider controls this bus
	add_child(p)
	return p


## The effects bus: a compressor glues the layers of a blow into one, a
## limiter keeps the loudest moments from crackling.
func _setup_bus() -> void:
	var bus: int = AudioServer.get_bus_index("SFX")
	if bus == -1 or AudioServer.get_bus_effect_count(bus) > 0:
		return
	var glue := AudioEffectCompressor.new()
	glue.threshold = -3.0
	glue.ratio = 1.8
	glue.attack_us = 6000.0     # (slow enough to let the first crack through)
	glue.release_ms = 120.0
	AudioServer.add_bus_effect(bus, glue)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.8
	limiter.release = 0.08
	AudioServer.add_bus_effect(bus, limiter)


func _load_sounds() -> bool:
	var files: Array = Array(ResourceLoader.list_directory(DIR))
	files.sort()
	sounds.clear()
	variants.clear()
	for file: String in files:
		if not file.ends_with(".res"):
			continue
		var wav := load(DIR + "/" + file) as AudioStreamWAV
		if wav == null:
			continue
		var sound_name: String = file.get_basename().rsplit("_", true, 1)[0]
		if not variants.has(sound_name):
			variants[sound_name] = []
			sounds[sound_name] = wav
		variants[sound_name].append(wav)
	return not sounds.is_empty()


## Play a sound by name. A little random pitch keeps repeats from sounding
## robotic. `pitch` shifts the whole sound (1.5 = higher, 0.7 = deeper).
func play(sound_name: String, volume_db: float = 0.0, pitch_variation: float = 0.06, pitch: float = 1.0) -> void:
	if not sounds.has(sound_name):
		push_warning("Sfx: no sound called '%s'" % sound_name)
		return
	_remember(sound_name)
	var now: int = Time.get_ticks_msec()
	if now - int(_last_time.get(sound_name, -9999)) < PILE_UP_MSEC:
		volume_db -= 7.0
	_last_time[sound_name] = now
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = _take(sound_name)
	p.volume_db = volume_db
	p.pitch_scale = maxf(pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation), 0.05)
	p.play()


## The chain rings higher with every deflect, up a dark scale.
func play_step(sound_name: String, step: int, volume_db: float = 0.0) -> void:
	play(sound_name, volume_db, 0.0, pow(2.0, DARK_SCALE[clampi(step, 0, DARK_SCALE.size() - 1)] / 12.0))


## Any take but the one we heard last.
func _take(sound_name: String) -> AudioStreamWAV:
	var takes: Array = variants[sound_name]
	if takes.size() == 1:
		return takes[0]
	var last: int = _last_take.get(sound_name, -1)
	var pick: int = randi() % takes.size() if last == -1 else (last + 1 + randi() % (takes.size() - 1)) % takes.size()
	_last_take[sound_name] = pick
	return takes[pick]


func _remember(sound_name: String) -> void:
	history.append(sound_name)
	if history.size() > 50:
		history.pop_front()


## A boss voice syllable (its own channels: never cuts off a fight sound).
func play_voice(sound_name: String, volume_db: float, pitch_variation: float, pitch: float) -> void:
	if not variants.has(sound_name) or _voice_players.is_empty():
		return
	_remember(sound_name)
	var p: AudioStreamPlayer = _voice_players[_next_voice]
	_next_voice = (_next_voice + 1) % _voice_players.size()
	p.stream = _take(sound_name)
	p.volume_db = volume_db
	p.pitch_scale = maxf(pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation), 0.05)
	p.play()


# ======================= AMBIENCE =======================
## Start the arena's ambience (fades in). "" = silence.
func play_ambience(sound_name: String, volume_db: float = -14.0) -> void:
	if _amb_player == null:
		return
	if _amb_tween != null:
		_amb_tween.kill()
	if sound_name == "" or not sounds.has(sound_name):
		stop_ambience()
		return
	if _amb_player.stream != sounds[sound_name] or not _amb_player.playing:
		_amb_player.stream = sounds[sound_name]
		_amb_player.volume_db = -50.0
		_amb_player.play()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_player, "volume_db", volume_db, 1.5)


func stop_ambience(seconds: float = 0.6) -> void:
	if _amb_player == null or not _amb_player.playing:
		return
	if _amb_tween != null:
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.tween_property(_amb_player, "volume_db", -60.0, seconds)
	_amb_tween.tween_callback(_amb_player.stop)
