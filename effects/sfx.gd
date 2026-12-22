extends Node
## SOUND EFFECTS, made from math (no audio files needed!).
##
## This is an AUTOLOAD: Godot creates it once when the game starts and every
## script can use it by name:  Sfx.play("deflect")
## (Project > Project Settings > Globals > Autoload shows it.)
##
## Each sound is SYNTHESIZED when the game starts, like on old game consoles,
## from a few building blocks, LAYERED like a real sound designer would:
##   - TONES: sine waves (pure pitches). Several inharmonic tones that fade
##     at different speeds = a metallic CLANG. A tone sliding down = a THUD.
##     Two tones a few Hz apart "beat" against each other: a shimmering ring.
##   - NOISE: random values = "shhh". Filtered (only some frequencies kept)
##     it becomes a WHOOSH, a CRUNCH or a BOOM.
##   - CLICKS: a tiny sharp spike at the very start: the "attack" that makes
##     an impact feel instant and hard.
##   - SATURATION: squashing the loud parts (like an overdriven amp) makes a
##     sound fatter and punchier.
##   - REVERB: the sound bouncing off stone walls, fading out. It's what makes
##     a clang sound like it happened in a big dark hall.
##   - VARIANTS: the sounds you hear most (hits, deflects, swings) are built
##     several times with small random differences, and one is picked at
##     random each time, so repeats never sound robotic.
##
## Later you can replace any of these with real recorded sounds: put a .wav
## or .ogg file in the project and set sounds["deflect"] = load("res://...").

const RATE: int = 32000  # samples per second
## Building every sound takes a second or two, so the first time they're
## SAVED (in the user folder) and loaded from there next time. Change any
## sound? Bump this number and they're rebuilt once.
const SOUND_VERSION: int = 9
const CACHE_DIR: String = "user://sfx_cache"

var sounds: Dictionary = {}           # name -> AudioStreamWAV (the first variant)
var variants: Dictionary = {}         # name -> [AudioStreamWAV, ...]
var history: Array[String] = []       # recently played (tests read this)
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _voice_players: Array[AudioStreamPlayer] = []   # taunts talk on their own channels
var _next_voice: int = 0
var _amb_player: AudioStreamPlayer       # the arena's background sound (wind, fire, rain...)
var _amb_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Several players, so sounds can overlap (a swing AND a clang AND a boom).
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"  # the "Sound effects" volume slider controls this bus
		add_child(p)
		_players.append(p)
	for i in 4:
		var vp := AudioStreamPlayer.new()
		vp.bus = "SFX"
		add_child(vp)
		_voice_players.append(vp)
	_amb_player = AudioStreamPlayer.new()
	_amb_player.bus = "SFX"
	_amb_player.volume_db = -60.0
	add_child(_amb_player)
	if not _load_cache():
		_build_sounds()
		_save_cache()


## Play a sound by name. A little random pitch keeps repeats from sounding
## robotic. `pitch` shifts the whole sound (1.5 = higher, 0.7 = deeper).
func play(sound_name: String, volume_db: float = 0.0, pitch_variation: float = 0.06, pitch: float = 1.0) -> void:
	if not sounds.has(sound_name):
		push_warning("Sfx: no sound called '%s'" % sound_name)
		return
	history.append(sound_name)
	if history.size() > 50:
		history.pop_front()
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	var choices: Array = variants.get(sound_name, [])
	p.stream = choices.pick_random() if choices.size() > 1 else sounds[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = maxf(pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation), 0.05)
	p.play()


## A boss voice syllable (its own channels: never cuts off a fight sound).
func play_voice(sound_name: String, volume_db: float, pitch_variation: float, pitch: float) -> void:
	if not variants.has(sound_name) or _voice_players.is_empty():
		return
	history.append(sound_name)
	if history.size() > 50:
		history.pop_front()
	var p: AudioStreamPlayer = _voice_players[_next_voice]
	_next_voice = (_next_voice + 1) % _voice_players.size()
	p.stream = variants[sound_name].pick_random()
	p.volume_db = volume_db
	p.pitch_scale = maxf(pitch * randf_range(1.0 - pitch_variation, 1.0 + pitch_variation), 0.05)
	p.play()


func _add(sound_name: String, wav: AudioStreamWAV) -> void:
	if not variants.has(sound_name):
		variants[sound_name] = []
		sounds[sound_name] = wav
	variants[sound_name].append(wav)


# ======================= THE CACHE =======================
func _save_cache() -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var manifest := {"version": SOUND_VERSION, "rate": RATE, "counts": {}}
	for sound_name in variants:
		var list: Array = variants[sound_name]
		manifest.counts[sound_name] = list.size()
		for i in list.size():
			ResourceSaver.save(list[i], "%s/%s_%d.res" % [CACHE_DIR, sound_name, i])
	var file := FileAccess.open(CACHE_DIR + "/manifest.dat", FileAccess.WRITE)
	if file != null:
		file.store_var(manifest)


## True if every sound came back from the cache (same version).
func _load_cache() -> bool:
	var file := FileAccess.open(CACHE_DIR + "/manifest.dat", FileAccess.READ)
	if file == null:
		return false
	var manifest = file.get_var()
	if not manifest is Dictionary or manifest.get("version") != SOUND_VERSION or manifest.get("rate") != RATE:
		return false
	var loaded_sounds := {}
	var loaded_variants := {}
	for sound_name in manifest.counts:
		var list: Array = []
		for i in manifest.counts[sound_name]:
			var wav = ResourceLoader.load("%s/%s_%d.res" % [CACHE_DIR, sound_name, i], "", ResourceLoader.CACHE_MODE_IGNORE)
			if not wav is AudioStreamWAV:
				return false
			list.append(wav)
		loaded_variants[sound_name] = list
		loaded_sounds[sound_name] = list[0]
	sounds = loaded_sounds
	variants = loaded_variants
	return true


# ======================= THE SOUNDS =======================
func _build_sounds() -> void:
	var b: PackedFloat32Array

	for v in 3:
		var r: float = randf_range(0.9, 1.1)   # each variant a little different
		# Player sword swing: a sharp airy whoosh that rises, then a thin "shing".
		b = _buffer(0.22)
		_noise(b, 0.0, 0.2, 1.0, 0.05, 1200.0 * r, 5200.0 * r, 500.0, 1800.0)
		_noise(b, 0.04, 0.12, 0.35, 0.02, 9000.0, 7000.0, 4500.0 * r, 4000.0)
		_tone(b, 0.0, 0.16, 240.0 * r, 160.0 * r, 0.18, 14.0)
		_add("swing", _to_wav(_reverb(b, 0.12, 0.5), 0.5))

		# Sword HITS flesh/armor: a hard click, a fat body thump, a wet crunch,
		# and a short ringing slice on top. Saturated: it should feel HEAVY.
		b = _buffer(0.3)
		_click(b, 0.0, 1.0)
		_tone(b, 0.0, 0.25, 190.0 * r, 48.0, 1.3, 16.0)
		_tone(b, 0.0, 0.12, 95.0, 40.0, 0.9, 18.0)                         # sub punch
		_noise(b, 0.0, 0.09, 1.0, 0.001, 3200.0 * r, 900.0, 250.0, 150.0)  # crunch
		_noise(b, 0.0, 0.05, 0.5, 0.001, 9000.0, 6000.0, 3500.0, 3000.0)  # slice
		_saturate(b, 2.2)
		_add("hit", _to_wav(_reverb(b, 0.14, 0.6), 0.85))

		# DEFLECT: a bright metallic CLANG in a stone hall. Inharmonic partials
		# (ratios that aren't whole numbers) make metal sound like metal; each
		# partial is doubled a few Hz apart, so the ring SHIMMERS as it fades.
		# Under it: a hard click and a low thump (the force of the blow).
		b = _buffer(0.6)
		var f: float = 1250.0 * r
		for partial in [[1.0, 1.0, 5.0], [1.51, 0.55, 7.0], [2.76, 0.45, 9.0], [5.4, 0.25, 14.0], [0.5, 0.35, 8.0], [3.93, 0.2, 12.0]]:
			_tone(b, 0.0, 0.6, f * partial[0], f * partial[0], partial[1], partial[2])
			_tone(b, 0.0, 0.6, f * partial[0] + 3.5, f * partial[0] + 3.5, partial[1] * 0.6, partial[2])
		_click(b, 0.0, 1.6)
		_noise(b, 0.0, 0.03, 1.3, 0.0005, 12000.0, 7000.0, 3000.0, 3000.0)   # the spark "tsss"
		_tone(b, 0.0, 0.14, 210.0, 70.0, 0.9, 20.0)                            # the weight behind it
		_saturate(b, 1.4)
		_add("deflect", _to_wav(_reverb(b, 0.32, 0.9, 0.9), 0.85))

		# Enemy swing: a deeper swish.
		b = _buffer(0.26)
		_noise(b, 0.0, 0.25, 1.0, 0.08, 600.0 * r, 2600.0 * r, 150.0, 700.0)
		_tone(b, 0.03, 0.2, 120.0 * r, 170.0 * r, 0.2, 8.0)
		_add("enemy_swing", _to_wav(_reverb(b, 0.12, 0.6), 0.6))

		# Player gets hurt: a heavy body blow, a crack, a low groan of pain.
		b = _buffer(0.35)
		_click(b, 0.0, 0.9)
		_tone(b, 0.0, 0.32, 150.0 * r, 40.0, 1.2, 11.0)
		_tone(b, 0.0, 0.2, 70.0, 35.0, 1.0, 12.0)
		_noise(b, 0.0, 0.12, 1.0, 0.002, 3500.0, 700.0, 150.0, 120.0)
		_tone(b, 0.03, 0.25, 260.0 * r, 190.0 * r, 0.25, 9.0)   # the "uhh"
		_saturate(b, 2.5)
		_add("hurt", _to_wav(_reverb(b, 0.12, 0.5), 0.85))

	# LATE deflect: a dull, short clink. Not as satisfying, on purpose.
	b = _buffer(0.3)
	_tone(b, 0.0, 0.25, 700.0, 680.0, 1.0, 22.0)
	_tone(b, 0.0, 0.25, 1890.0, 1850.0, 0.4, 30.0)
	_click(b, 0.0, 0.6)
	_noise(b, 0.0, 0.04, 0.8, 0.001, 3000.0, 2000.0, 400.0, 400.0)
	_add("late_deflect", _to_wav(_reverb(b, 0.15, 0.5), 0.6))

	# Boss swing: big, slow, heavy whoosh with a rumble under it.
	b = _buffer(0.4)
	_noise(b, 0.0, 0.38, 1.0, 0.12, 350.0, 1700.0, 70.0, 300.0)
	_tone(b, 0.05, 0.3, 80.0, 140.0, 0.35, 5.0)
	_noise(b, 0.08, 0.25, 0.3, 0.05, 4000.0, 2500.0, 1500.0, 1200.0)
	_add("heavy_swing", _to_wav(_reverb(b, 0.18, 0.7), 0.75))

	# DODGE: a quick cloth-and-air "fwip".
	b = _buffer(0.2)
	_noise(b, 0.0, 0.18, 1.0, 0.01, 4000.0, 1200.0, 900.0, 300.0)
	_noise(b, 0.0, 0.08, 0.4, 0.005, 8000.0, 6000.0, 3000.0, 2500.0)
	_add("dodge", _to_wav(b, 0.45))

	# SLAM: a deep BOOM you can feel, a crack on top, and debris raining down.
	b = _buffer(0.8)
	_click(b, 0.0, 1.0)
	_tone(b, 0.0, 0.8, 90.0, 28.0, 1.3, 5.0)
	_tone(b, 0.0, 0.3, 55.0, 30.0, 1.0, 8.0)
	_noise(b, 0.0, 0.4, 1.0, 0.002, 800.0, 180.0, 30.0, 30.0)
	_noise(b, 0.0, 0.05, 0.8, 0.001, 6000.0, 3000.0, 800.0, 800.0)
	_crackle(b, 0.05, 0.55, 14, 0.35)
	_saturate(b, 2.0)
	_add("slam", _to_wav(_reverb(b, 0.25, 0.9), 0.95))

	# THRUST: a piercing whoosh that rises in pitch, ending in a hiss.
	b = _buffer(0.34)
	_noise(b, 0.0, 0.32, 1.0, 0.04, 700.0, 7000.0, 400.0, 3000.0)
	_tone(b, 0.0, 0.3, 300.0, 600.0, 0.15, 6.0)
	_add("thrust", _to_wav(_reverb(b, 0.12, 0.6), 0.72))

	# PERIL warning (the red "!!"): two sharp, slightly sour pings. Means: DODGE.
	b = _buffer(0.26)
	_tone(b, 0.0, 0.09, 1600.0, 1600.0, 1.0, 25.0)
	_tone(b, 0.0, 0.09, 1695.0, 1695.0, 0.5, 25.0)
	_tone(b, 0.12, 0.12, 2100.0, 2100.0, 1.0, 25.0)
	_tone(b, 0.12, 0.12, 2225.0, 2225.0, 0.5, 25.0)
	_add("peril", _to_wav(_reverb(b, 0.2, 0.6), 0.55))

	# STANCE BROKEN: something SHATTERS (glassy high shards), a falling groan, a boom.
	b = _buffer(0.7)
	_click(b, 0.0, 1.0)
	for k in 14:
		var at: float = randf_range(0.0, 0.18)
		var shard: float = randf_range(2500.0, 7500.0)
		_tone(b, at, 0.15, shard, shard * 0.97, randf_range(0.2, 0.45), 30.0)
	_tone(b, 0.0, 0.6, 520.0, 90.0, 0.9, 4.0)
	_tone(b, 0.0, 0.5, 100.0, 35.0, 1.0, 6.0)
	_noise(b, 0.0, 0.3, 0.6, 0.002, 4000.0, 600.0, 200.0, 100.0)
	_saturate(b, 1.6)
	_add("stance_break", _to_wav(_reverb(b, 0.3, 0.9), 0.8))

	# CRITICAL HIT: a huge low clang + boom, ringing through the hall.
	b = _buffer(1.0)
	for partial in [[700.0, 1.0, 4.0], [700.0 * 1.51, 0.5, 6.0], [700.0 * 2.76, 0.4, 8.0], [703.0, 0.6, 4.0]]:
		_tone(b, 0.0, 1.0, partial[0], partial[0], partial[1], partial[2])
	_click(b, 0.0, 1.5)
	_tone(b, 0.0, 0.7, 120.0, 32.0, 1.5, 6.0)
	_tone(b, 0.0, 0.4, 60.0, 28.0, 1.2, 7.0)
	_noise(b, 0.0, 0.1, 1.2, 0.001, 7000.0, 1500.0, 300.0, 300.0)
	_saturate(b, 2.0)
	_add("critical", _to_wav(_reverb(b, 0.35, 1.0, 1.0), 0.95))

	# Bow being drawn: a creaky rising squeak.
	b = _buffer(0.35)
	_noise(b, 0.0, 0.35, 0.6, 0.15, 900.0, 1800.0, 600.0, 1300.0)
	_tone(b, 0.0, 0.35, 180.0, 260.0, 0.25, 2.0)
	_add("bow_draw", _to_wav(b, 0.35))

	# Bow release: a plucked string TWANG + the arrow's hiss.
	b = _buffer(0.35)
	_tone(b, 0.0, 0.35, 196.0, 190.0, 1.0, 14.0)
	_tone(b, 0.0, 0.35, 392.0, 380.0, 0.5, 18.0)
	_click(b, 0.0, 0.5)
	_noise(b, 0.0, 0.2, 0.6, 0.01, 6000.0, 3000.0, 1500.0, 1500.0)
	_add("bow_release", _to_wav(_reverb(b, 0.12, 0.6), 0.6))

	# Arrow thunks into a wall or pillar.
	b = _buffer(0.16)
	_click(b, 0.0, 0.8)
	_tone(b, 0.0, 0.15, 300.0, 120.0, 1.0, 30.0)
	_noise(b, 0.0, 0.03, 0.8, 0.001, 3000.0, 2000.0, 300.0, 300.0)
	_add("arrow_thunk", _to_wav(_reverb(b, 0.12, 0.5), 0.55))

	# A leap: a quick airy swoosh.
	b = _buffer(0.3)
	_noise(b, 0.0, 0.3, 1.0, 0.03, 2500.0, 900.0, 500.0, 200.0)
	_add("leap", _to_wav(b, 0.5))

	# Potion: three little gulps...
	b = _buffer(0.4)
	for i in 3:
		_tone(b, i * 0.13, 0.1, 320.0, 190.0, 1.0, 30.0)
	_add("potion", _to_wav(b, 0.5))

	# ...and the healing chime (a rising major chord, sparkling).
	b = _buffer(0.6)
	_tone(b, 0.0, 0.6, 660.0, 660.0, 0.7, 6.0)
	_tone(b, 0.07, 0.53, 830.0, 830.0, 0.6, 6.0)
	_tone(b, 0.14, 0.46, 990.0, 990.0, 0.6, 6.0)
	_tone(b, 0.2, 0.4, 1980.0, 1980.0, 0.2, 8.0)
	_add("heal", _to_wav(_reverb(b, 0.3, 0.8), 0.5))

	# Potion refilled: a brighter two-note chime.
	b = _buffer(0.5)
	_tone(b, 0.0, 0.5, 1320.0, 1320.0, 0.8, 8.0)
	_tone(b, 0.1, 0.4, 1760.0, 1760.0, 0.8, 8.0)
	_add("refill", _to_wav(_reverb(b, 0.3, 0.8), 0.5))

	# GLINT: the "shing!" of light on a blade: deflect NOW. Very high, very
	# short, a bright metallic ping with a breath of shimmer.
	b = _buffer(0.35)
	_click(b, 0.0, 0.5)
	_tone(b, 0.0, 0.3, 3150.0, 3300.0, 0.7, 14.0)
	_tone(b, 0.0, 0.3, 4720.0, 4900.0, 0.35, 18.0)
	_tone(b, 0.005, 0.25, 6300.0, 6500.0, 0.2, 22.0)
	_noise(b, 0.0, 0.08, 0.35, 0.002, 9000.0, 12000.0, 4000.0, 6000.0)
	_add("glint", _to_wav(_reverb(b, 0.2, 0.6), 0.6))

	# Magic ORB cast: a wobbly rising hum (two close tones "beat" together).
	b = _buffer(0.5)
	_tone(b, 0.0, 0.5, 300.0, 520.0, 0.8, 4.0)
	_tone(b, 0.0, 0.5, 306.0, 530.0, 0.8, 4.0)
	_noise(b, 0.0, 0.4, 0.3, 0.1, 3000.0, 5000.0, 1500.0, 2500.0)
	_add("orb", _to_wav(_reverb(b, 0.25, 0.8), 0.5))

	# THUNDER: a sharp crack, then a low rumble rolling away.
	b = _buffer(1.1)
	_click(b, 0.0, 1.2)
	_noise(b, 0.0, 0.08, 1.5, 0.001, 12000.0, 6000.0, 1500.0, 800.0)
	_noise(b, 0.03, 1.0, 1.1, 0.02, 400.0, 120.0, 30.0, 25.0)
	_tone(b, 0.0, 0.7, 90.0, 35.0, 0.8, 4.0)
	_saturate(b, 1.5)
	_add("thunder", _to_wav(_reverb(b, 0.3, 1.0), 0.9))

	# VANISH: a soft "poof" of smoke, falling in pitch.
	b = _buffer(0.35)
	_noise(b, 0.0, 0.35, 1.0, 0.01, 5000.0, 800.0, 600.0, 100.0)
	_tone(b, 0.0, 0.3, 900.0, 300.0, 0.3, 10.0)
	_add("vanish", _to_wav(_reverb(b, 0.25, 0.8), 0.5))

	# CHAIN: rattling metal links (many tiny clinks in a row).
	b = _buffer(0.4)
	for k in 9:
		var at: float = k * 0.04 + randf_range(0.0, 0.01)
		_tone(b, at, 0.08, 2400.0 + k * 90.0, 2300.0, 0.4, 45.0)
		_noise(b, at, 0.02, 0.5, 0.001, 9000.0, 7000.0, 3000.0, 3000.0)
	_add("chain", _to_wav(_reverb(b, 0.15, 0.6), 0.55))

	# ---------- SIGNATURE TELLS: every boss's own sound before its signature move ----------
	# Warden: an anvil struck, ringing (his SLAM is coming).
	b = _buffer(0.6)
	_click(b, 0.0, 0.8)
	for f in [523.0, 1307.0, 2093.0, 2980.0]:
		_tone(b, 0.0, 0.6, f, f * 0.995, 0.5 * 523.0 / f + 0.1, 7.0 + f / 600.0)
	_add("tell_warden", _to_wav(_reverb(b, 0.3, 0.8), 0.5))
	# Jailer: chains dragged taut, faster and faster (CHAIN SLAM).
	b = _buffer(0.5)
	for k in 12:
		var at: float = 0.4 * pow(k / 12.0, 0.7)
		_tone(b, at, 0.06, 1800.0 + k * 120.0, 1700.0, 0.35, 50.0)
		_noise(b, at, 0.02, 0.4, 0.001, 8000.0, 7000.0, 2500.0, 2500.0)
	_add("tell_jailer", _to_wav(_reverb(b, 0.15, 0.6), 0.5))
	# Rhino: a huge snort (STOMP).
	b = _buffer(0.45)
	_noise(b, 0.0, 0.18, 1.0, 0.01, 1800.0, 900.0, 120.0, 90.0)
	_noise(b, 0.2, 0.22, 1.2, 0.005, 2200.0, 700.0, 150.0, 80.0)
	_tone(b, 0.2, 0.2, 90.0, 60.0, 0.5, 8.0)
	_add("tell_rhino", _to_wav(_reverb(b, 0.15, 0.6), 0.6))
	# Archer: a bowstring creaking tight (POWER shot).
	b = _buffer(0.55)
	for k in 9:
		_tone(b, k * 0.055, 0.05, 300.0 + k * 45.0, 340.0 + k * 45.0, 0.45, 30.0)
		_noise(b, k * 0.055, 0.03, 0.25, 0.002, 2500.0, 2500.0, 600.0, 600.0)
	_add("tell_archer", _to_wav(_reverb(b, 0.12, 0.5), 0.45))
	# Duelist: the faintest "tsk" of a blade turning in his hand (the FEINT). Listen!
	b = _buffer(0.25)
	_tone(b, 0.0, 0.18, 3400.0, 3100.0, 0.5, 22.0)
	_tone(b, 0.05, 0.15, 4600.0, 4400.0, 0.3, 26.0)
	_noise(b, 0.0, 0.08, 0.3, 0.003, 10000.0, 9000.0, 5000.0, 5000.0)
	_add("tell_duelist", _to_wav(_reverb(b, 0.2, 0.5), 0.35))
	# Monk: a sharp breath in through the teeth (DASH).
	b = _buffer(0.4)
	_noise(b, 0.0, 0.35, 1.0, 0.25, 2500.0, 6500.0, 900.0, 2500.0)
	_add("tell_monk", _to_wav(_reverb(b, 0.1, 0.4), 0.5))
	# Widow: ice cracking and singing (SHARDS).
	b = _buffer(0.6)
	_crackle(b, 0.0, 0.25, 14, 0.8)
	for f in [1760.0, 2637.0, 3520.0]:
		_tone(b, 0.1, 0.5, f, f * 1.01, 0.3, 6.0)
	_add("tell_widow", _to_wav(_reverb(b, 0.3, 0.8), 0.5))
	# Shaman: electricity building, a rising buzz (LIGHTNING).
	b = _buffer(0.55)
	_tone(b, 0.0, 0.55, 110.0, 220.0, 0.6, 1.0)
	_tone(b, 0.0, 0.55, 113.0, 226.0, 0.5, 1.0)
	_crackle(b, 0.1, 0.4, 16, 0.6)
	_saturate(b, 2.5)
	_add("tell_shaman", _to_wav(_reverb(b, 0.15, 0.6), 0.45))
	# Reaper: a ghostly whisper (ECHO).
	b = _buffer(0.6)
	_noise(b, 0.0, 0.55, 1.0, 0.2, 4200.0, 2500.0, 1800.0, 900.0)
	_noise(b, 0.05, 0.5, 0.7, 0.2, 3500.0, 3000.0, 1400.0, 1200.0)
	_tone(b, 0.0, 0.55, 440.0, 330.0, 0.12, 2.0)
	_add("tell_reaper", _to_wav(_reverb(b, 0.4, 1.0), 0.45))
	# Fox: an eerie two-note fox cry (SPLIT).
	b = _buffer(0.45)
	_tone(b, 0.0, 0.16, 1200.0, 1700.0, 0.6, 6.0)
	_tone(b, 0.18, 0.24, 1700.0, 1100.0, 0.6, 7.0)
	_add("tell_fox", _to_wav(_reverb(b, 0.35, 0.8), 0.45))
	# Toller: a small high hand-bell (the TOLL).
	b = _buffer(0.7)
	for f in [1318.0, 3160.0, 4730.0]:
		_tone(b, 0.0, 0.7, f, f, 0.5 * 1318.0 / f, 5.0 + f / 1500.0)
	_add("tell_toller", _to_wav(_reverb(b, 0.35, 0.9), 0.45))
	# Hollow Ronin (the secret boss): a blade drawn an inch from its scabbard.
	b = _buffer(0.4)
	_noise(b, 0.0, 0.25, 0.8, 0.05, 9000.0, 6000.0, 3000.0, 2000.0)
	_tone(b, 0.22, 0.18, 2600.0, 2500.0, 0.6, 18.0)
	_click(b, 0.22, 0.6)
	_add("tell_ronin", _to_wav(_reverb(b, 0.2, 0.6), 0.45))

	# ---------- PERIL: a deep war-drum hit under the pings ----------
	b = _buffer(0.5)
	_click(b, 0.0, 1.0)
	_tone(b, 0.0, 0.45, 120.0, 55.0, 1.4, 7.0)
	_noise(b, 0.0, 0.15, 0.6, 0.002, 2000.0, 600.0, 80.0, 60.0)
	_saturate(b, 1.8)
	_add("peril_drum", _to_wav(_reverb(b, 0.25, 0.8), 0.7))

	# ---------- FINISHERS ----------
	# A great temple GONG: deep, shimmering, long.
	b = _buffer(2.6)
	_click(b, 0.0, 0.6)
	for f in [82.0, 164.5, 247.0, 333.0, 419.0, 523.0]:
		_tone(b, 0.0, 2.6, f, f * 0.985, 0.55 * 82.0 / f + 0.08, 1.2 + f / 500.0)
		_tone(b, 0.0, 2.6, f * 1.004, f * 0.99, 0.25 * 82.0 / f, 1.4 + f / 500.0)
	_noise(b, 0.0, 0.3, 0.3, 0.002, 3000.0, 800.0, 100.0, 60.0)
	_add("gong", _to_wav(_reverb(b, 0.4, 1.0, 1.0), 0.85))
	# SHEATHE: steel sliding home, then the guard clicks shut.
	b = _buffer(0.7)
	_noise(b, 0.0, 0.5, 0.8, 0.08, 9000.0, 4000.0, 2500.0, 1500.0)
	_tone(b, 0.0, 0.5, 1900.0, 1500.0, 0.15, 3.0)
	_click(b, 0.52, 1.0)
	_tone(b, 0.52, 0.15, 2800.0, 2800.0, 0.5, 30.0)
	_tone(b, 0.52, 0.12, 900.0, 900.0, 0.4, 40.0)
	_add("sheathe", _to_wav(_reverb(b, 0.25, 0.7), 0.6))
	# BLOOD: a wet spray.
	b = _buffer(0.6)
	_noise(b, 0.0, 0.55, 1.0, 0.005, 3500.0, 1200.0, 300.0, 150.0)
	_crackle(b, 0.05, 0.4, 20, 0.5)
	_add("blood_spray", _to_wav(_reverb(b, 0.15, 0.5), 0.6))
	# HEARTBEAT: two low thumps.
	b = _buffer(0.6)
	_tone(b, 0.0, 0.18, 70.0, 45.0, 1.4, 14.0)
	_tone(b, 0.22, 0.2, 65.0, 40.0, 1.1, 12.0)
	_saturate(b, 1.4)
	_add("heartbeat", _to_wav(b, 0.8))
	# A huge WHOOSH: a blade cutting the air in slow motion.
	b = _buffer(0.8)
	_noise(b, 0.0, 0.75, 1.0, 0.35, 600.0, 4500.0, 150.0, 900.0)
	_tone(b, 0.0, 0.7, 120.0, 260.0, 0.25, 2.0)
	_add("big_whoosh", _to_wav(_reverb(b, 0.3, 0.9), 0.6))
	# Something heavy CRUMBLING / falling apart.
	b = _buffer(1.2)
	_tone(b, 0.0, 0.6, 70.0, 35.0, 1.0, 4.0)
	_crackle(b, 0.0, 1.1, 60, 0.9)
	_noise(b, 0.0, 1.1, 0.7, 0.02, 1200.0, 300.0, 60.0, 40.0)
	_add("crumble", _to_wav(_reverb(b, 0.3, 0.9), 0.75))

	# ---------- UI ----------
	# ACHIEVEMENT: a bright rising three-note chime.
	b = _buffer(0.9)
	for k in 3:
		var f: float = [784.0, 988.0, 1318.0][k]
		_tone(b, k * 0.09, 0.8, f, f, 0.5, 4.5)
		_tone(b, k * 0.09, 0.8, f * 2.0, f * 2.0, 0.15, 7.0)
	_add("achievement", _to_wav(_reverb(b, 0.35, 0.9), 0.5))
	# STREAK: a short bright tick that rises with the streak (pitch it up).
	b = _buffer(0.2)
	_tone(b, 0.0, 0.18, 1400.0, 1400.0, 0.6, 18.0)
	_tone(b, 0.0, 0.18, 2800.0, 2800.0, 0.2, 25.0)
	_add("streak", _to_wav(_reverb(b, 0.2, 0.5), 0.4))
	# COUNTER window: a sharp shimmering "shing".
	b = _buffer(0.45)
	_noise(b, 0.0, 0.3, 0.6, 0.002, 12000.0, 8000.0, 5000.0, 4000.0)
	_tone(b, 0.0, 0.4, 2200.0, 3300.0, 0.4, 6.0)
	_tone(b, 0.0, 0.4, 2215.0, 3320.0, 0.3, 6.0)
	_add("counter_ready", _to_wav(_reverb(b, 0.3, 0.7), 0.5))

	_build_voices()
	_build_ambience()
	_build_steps()
	_build_weapon_sounds()
	_build_menu_sounds()



# ======================= AMBIENCE AND FOOTSTEPS =======================
## Each arena breathes: a quiet loop under the fight (ArenaDecor.AMBIENCE).
##   amb_wind   - gusts through ruins and over peaks
##   amb_fire   - a forge: low roar and crackling embers
##   amb_rain   - rain hiss and drops
##   amb_cave   - a deep rumble and slow water drips (crypts, dungeons)
##   amb_forest - soft wind and crickets
const AMB_SECONDS: float = 7.0

func _build_ambience() -> void:
	for kind in ["wind", "fire", "rain", "cave", "forest"]:
		var b := _ambience(kind)
		var wav := _to_wav(b, 0.5)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = b.size()
		_add("amb_" + kind, wav)


func _ambience(kind: String) -> PackedFloat32Array:
	var n: int = int(AMB_SECONDS * RATE)
	var fade: int = int(0.8 * RATE)
	var b := _buffer(AMB_SECONDS + 0.8)
	var lp: float = 0.0
	var lp2: float = 0.0
	var total: int = b.size()
	for i in total:
		var t: float = float(i) / RATE
		var x: float = randf_range(-1.0, 1.0)
		match kind:
			"wind", "forest":
				var gust: float = 0.55 + 0.45 * sin(t * 0.9) * sin(t * 0.37 + 1.0)
				var cutoff: float = 250.0 + 650.0 * gust
				lp += (1.0 - exp(-TAU * cutoff / RATE)) * (x - lp)
				lp2 += (1.0 - exp(-TAU * 120.0 / RATE)) * (x - lp2)
				b[i] = (lp - lp2 * 0.5) * gust * (0.6 if kind == "forest" else 1.0)
			"fire":
				lp += (1.0 - exp(-TAU * 260.0 / RATE)) * (x - lp)
				b[i] = lp * (0.8 + 0.2 * sin(t * 3.1))
			"rain":
				lp += (1.0 - exp(-TAU * 1800.0 / RATE)) * (x - lp)
				b[i] = (x - lp) * 0.35 + lp * 0.12
			"cave":
				lp += (1.0 - exp(-TAU * 140.0 / RATE)) * (x - lp)
				b[i] = lp * 1.4
	var dur: float = AMB_SECONDS + 0.8
	match kind:
		"fire":
			_crackle(b, 0.0, dur, int(dur * 22), 0.25)
		"rain":
			for k in int(dur * 7):
				var at: float = randf() * (dur - 0.1)
				var f: float = randf_range(1800.0, 3600.0)
				_tone(b, at, 0.05, f, f * 0.8, 0.06, 60.0)
		"cave":
			for k in int(dur * 0.8):
				var at: float = randf() * (dur - 0.3)
				_tone(b, at, 0.2, 1500.0, 850.0, 0.25, 18.0)
		"forest":
			var at: float = 0.2
			while at < dur - 0.6:
				for c in 3:   # a cricket: three quick chirps
					_tone(b, at + c * 0.07, 0.04, 4600.0, 4500.0, 0.05, 40.0)
				at += randf_range(0.35, 0.9)
	if kind in ["cave", "fire"]:
		b = _reverb(b, 0.3, 0.9, 0.0)
	# Make it loop: the end fades into the beginning.
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = b[i]
	for i in fade:
		var k: float = float(i) / fade
		out[i] = b[i] * k + b[n + i] * (1.0 - k)
	return out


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


## WEAPON SOUNDS (player/weapons.gd "sound"): each weapon swings and hits in
## its own voice. swing_<id> / hit_<id>, plus "charge" (the hum while you hold).
func _build_weapon_sounds() -> void:
	for v in 3:
		var r: float = randf_range(0.92, 1.08)
		# ŌDACHI: a long, deep, heavy whoosh: a door of steel cutting air.
		var b := _buffer(0.42)
		_noise(b, 0.0, 0.4, 1.0, 0.12, 500.0 * r, 1900.0 * r, 80.0, 300.0)
		_tone(b, 0.02, 0.36, 110.0 * r, 70.0, 0.35, 6.0)
		_add("swing_odachi", _to_wav(_reverb(b, 0.18, 0.7), 0.6))
		b = _buffer(0.4)
		_click(b, 0.0, 1.2)
		_tone(b, 0.0, 0.35, 120.0 * r, 36.0, 1.5, 10.0)
		_noise(b, 0.0, 0.14, 1.0, 0.001, 2200.0, 500.0, 120.0, 80.0)
		_crackle(b, 0.02, 0.15, 5, 0.4)
		_saturate(b, 2.6)
		_add("hit_odachi", _to_wav(_reverb(b, 0.2, 0.7), 0.9))
		# TWIN FANGS: two tiny, thin, very fast "shk-shk".
		b = _buffer(0.14)
		_noise(b, 0.0, 0.06, 0.9, 0.01, 9000.0 * r, 6000.0, 2500.0 * r, 2000.0)
		_noise(b, 0.05, 0.06, 0.7, 0.01, 10000.0, 7000.0, 3000.0 * r, 2500.0)
		_tone(b, 0.0, 0.1, 520.0 * r, 400.0, 0.08, 20.0)
		_add("swing_daggers", _to_wav(_reverb(b, 0.08, 0.4), 0.45))
		b = _buffer(0.2)
		_click(b, 0.0, 0.7)
		_noise(b, 0.0, 0.12, 1.0, 0.002, 5000.0 * r, 2000.0, 700.0, 400.0)   # a wet slice
		_tone(b, 0.0, 0.1, 260.0 * r, 120.0, 0.5, 22.0)
		_saturate(b, 1.8)
		_add("hit_daggers", _to_wav(_reverb(b, 0.1, 0.4), 0.7))
		# YARI: a sharp thrust, "fwip", and the creak of the wooden shaft.
		b = _buffer(0.22)
		_noise(b, 0.0, 0.14, 1.0, 0.005, 3000.0 * r, 7000.0 * r, 900.0, 2500.0)
		_tone(b, 0.0, 0.08, 180.0 * r, 260.0 * r, 0.2, 18.0)
		_crackle(b, 0.0, 0.05, 2, 0.25)
		_add("swing_yari", _to_wav(_reverb(b, 0.1, 0.5), 0.5))
		b = _buffer(0.25)
		_click(b, 0.0, 1.0)
		_tone(b, 0.0, 0.2, 340.0 * r, 160.0, 0.8, 16.0)     # a piercing "tock"
		_noise(b, 0.0, 0.07, 0.9, 0.001, 6000.0, 2500.0, 900.0, 600.0)
		_saturate(b, 1.9)
		_add("hit_yari", _to_wav(_reverb(b, 0.12, 0.5), 0.8))
		# EMBER TALISMAN: a roar of fire and a crackle.
		b = _buffer(0.3)
		_noise(b, 0.0, 0.28, 1.0, 0.04, 1500.0 * r, 800.0, 90.0, 60.0)
		_crackle(b, 0.02, 0.25, 9, 0.5)
		_add("swing_talisman", _to_wav(_reverb(b, 0.15, 0.6), 0.55))
		b = _buffer(0.32)
		_noise(b, 0.0, 0.3, 1.0, 0.002, 2500.0, 600.0, 120.0, 60.0)
		_tone(b, 0.0, 0.2, 140.0 * r, 60.0, 0.8, 12.0)
		_crackle(b, 0.0, 0.3, 12, 0.6)
		_saturate(b, 2.0)
		_add("hit_talisman", _to_wav(_reverb(b, 0.16, 0.6), 0.8))
		# KUSARIGAMA: a whirring chain, then a rattle and a bite.
		b = _buffer(0.3)
		_noise(b, 0.0, 0.26, 0.8, 0.06, 2600.0 * r, 4200.0, 700.0, 1200.0)
		_crackle(b, 0.0, 0.28, 14, 0.45)
		_add("swing_kusarigama", _to_wav(_reverb(b, 0.12, 0.5), 0.5))
		b = _buffer(0.25)
		_click(b, 0.0, 0.9)
		_crackle(b, 0.0, 0.12, 8, 0.7)
		_tone(b, 0.0, 0.15, 300.0 * r, 140.0, 0.5, 18.0)
		_saturate(b, 1.8)
		_add("hit_kusarigama", _to_wav(_reverb(b, 0.12, 0.5), 0.75))
		# IRON FISTS: a short "fff" and a meaty, metallic thud.
		b = _buffer(0.1)
		_noise(b, 0.0, 0.08, 0.9, 0.01, 2400.0 * r, 1600.0, 500.0, 400.0)
		_add("swing_fists", _to_wav(b, 0.4))
		b = _buffer(0.2)
		_click(b, 0.0, 1.1)
		_tone(b, 0.0, 0.16, 150.0 * r, 60.0, 1.2, 20.0)
		_tone(b, 0.0, 0.1, 900.0 * r, 880.0 * r, 0.12, 30.0)
		_noise(b, 0.0, 0.06, 0.8, 0.001, 2500.0, 900.0, 200.0, 150.0)
		_saturate(b, 2.4)
		_add("hit_fists", _to_wav(_reverb(b, 0.08, 0.4), 0.85))
		# YUMI: the bowstring twangs, the arrow hisses away.
		b = _buffer(0.3)
		_tone(b, 0.0, 0.25, 210.0 * r, 190.0 * r, 0.7, 14.0)
		_tone(b, 0.0, 0.2, 420.0 * r, 380.0 * r, 0.25, 18.0)
		_noise(b, 0.02, 0.2, 0.5, 0.01, 7000.0, 9000.0, 2500.0, 4000.0)
		_add("swing_bow", _to_wav(_reverb(b, 0.1, 0.5), 0.55))
		b = _buffer(0.18)
		_click(b, 0.0, 0.8)
		_tone(b, 0.0, 0.1, 420.0 * r, 200.0, 0.6, 26.0)
		_noise(b, 0.0, 0.05, 0.6, 0.001, 5000.0, 2500.0, 800.0, 600.0)
		_add("hit_bow", _to_wav(_reverb(b, 0.08, 0.4), 0.7))
	# CHARGE: a rising hum while you hold the blow, and a bright "ting" when full.
	var c := _buffer(0.9)
	_tone(c, 0.0, 0.9, 90.0, 220.0, 0.5, 0.6)
	_tone(c, 0.0, 0.9, 180.0, 440.0, 0.2, 0.8)
	_noise(c, 0.0, 0.9, 0.35, 0.6, 1200.0, 4000.0, 300.0, 900.0)
	_add("charge", _to_wav(_reverb(c, 0.15, 0.6), 0.45))


## THE MENU: a soft wooden tick when the cursor moves, a short blade "shing"
## when you choose, and a low cloth swish when you go back.
func _build_menu_sounds() -> void:
	var b := _buffer(0.12)
	_click(b, 0.0, 0.5)
	_tone(b, 0.0, 0.08, 1150.0, 900.0, 0.45, 45.0)
	_tone(b, 0.0, 0.06, 2300.0, 1900.0, 0.15, 60.0)
	_add("ui_move", _to_wav(_reverb(b, 0.1, 0.4), 0.35))
	b = _buffer(0.6)
	_noise(b, 0.0, 0.18, 0.5, 0.02, 8000.0, 5000.0, 2500.0, 2000.0)
	_click(b, 0.16, 0.8)
	_tone(b, 0.16, 0.4, 2600.0, 2650.0, 0.45, 9.0)
	_tone(b, 0.16, 0.35, 3900.0, 3950.0, 0.2, 12.0)
	_tone(b, 0.16, 0.2, 220.0, 160.0, 0.5, 20.0)
	_add("ui_select", _to_wav(_reverb(b, 0.25, 0.7), 0.5))
	b = _buffer(0.25)
	_noise(b, 0.0, 0.22, 0.6, 0.05, 1800.0, 600.0, 300.0, 150.0)
	_tone(b, 0.0, 0.15, 300.0, 180.0, 0.3, 25.0)
	_add("ui_back", _to_wav(_reverb(b, 0.15, 0.5), 0.4))


## FOOTSTEPS: a soft scuff (the hero, light bosses) and a heavy thud (big ones).
func _build_steps() -> void:
	for v in 4:
		var b := _buffer(0.12)
		_noise(b, 0.0, 0.08, 0.6, 0.002, randf_range(2200.0, 3200.0), 900.0, 300.0, 250.0)
		_tone(b, 0.0, 0.06, 140.0, 90.0, 0.25, 40.0)
		_add("step", _to_wav(b, 0.4))
	for v in 3:
		var b := _buffer(0.45)
		_tone(b, 0.0, 0.35, 75.0, 42.0, 1.0, 9.0)
		_noise(b, 0.0, 0.25, 0.6, 0.004, 900.0, 300.0, 60.0, 40.0)
		_crackle(b, 0.02, 0.2, 6, 0.3)
		_add("step_heavy", _to_wav(_reverb(b, 0.18, 0.6), 0.6))


# ======================= BOSS VOICES =======================
## Every boss talks (his taunts) in his own voice: not words, a babble of
## syllables like old RPGs, but each one built from a real VOICE model:
##   - the SOURCE: the vocal cords buzzing (a pulse train at the voice's
##     pitch), plus breath (noise)
##   - the VOCAL TRACT: three resonances ("formants") that turn the buzz into
##     a vowel (a, e, i, o, u). A bigger body = lower formants.
##   - and what makes him HIM: a growl (a second buzz an octave below),
##     rasp, vibrato, a metal ring, a chorus, the room he speaks in.
## 5 syllables (one per vowel) per boss: "voice_<boss>".
const VOWELS := [[800.0, 1200.0, 2500.0], [450.0, 1900.0, 2550.0], [300.0, 2250.0, 3000.0], [500.0, 850.0, 2500.0], [340.0, 780.0, 2300.0]]

## pitch Hz, pitch drift (end/start), formant size, syllable s, breath, growl,
## rasp, vibrato Hz, vibrato depth, ring (bell partials), chorus, reverb wet, room size
const VOICES := {
	"warden":  [68.0, 0.88, 0.78, 0.22, 0.10, 0.55, 0.35, 4.0, 0.010, 0.00, 0.0, 0.30, 0.95],  # a furnace of a man
	"jailer":  [150.0, 1.08, 1.00, 0.14, 0.45, 0.05, 0.25, 6.5, 0.035, 0.00, 0.0, 0.18, 0.55],  # a wet, creepy hiss
	"rhino":   [52.0, 0.70, 0.62, 0.24, 0.75, 0.80, 0.70, 0.0, 0.000, 0.00, 0.0, 0.15, 0.6],   # snorts and grunts
	"archer":  [118.0, 0.96, 0.98, 0.12, 0.12, 0.00, 0.05, 5.0, 0.008, 0.00, 0.0, 0.10, 0.5],  # cold and dry
	"duelist": [165.0, 1.18, 1.10, 0.13, 0.08, 0.00, 0.00, 6.0, 0.020, 0.00, 0.0, 0.25, 0.9],  # haughty, nasal, rising
	"monk":    [98.0, 1.00, 0.88, 0.20, 0.05, 0.25, 0.10, 0.0, 0.000, 0.00, 0.0, 0.28, 0.8],   # a chant from the chest
	"widow":   [255.0, 0.94, 1.25, 0.18, 0.40, 0.00, 0.00, 5.5, 0.028, 0.00, 0.7, 0.32, 1.0],  # breathy, icy, echoing
	"shaman":  [128.0, 1.12, 0.95, 0.15, 0.30, 0.15, 0.60, 9.0, 0.060, 0.00, 0.0, 0.20, 0.7],  # cackling, crackling
	"reaper":  [80.0, 0.80, 0.85, 0.24, 0.85, 0.20, 0.30, 3.0, 0.015, 0.00, 0.5, 0.40, 1.0],   # a grave's whisper
	"fox":     [330.0, 1.25, 1.35, 0.09, 0.12, 0.00, 0.00, 8.0, 0.040, 0.00, 0.0, 0.12, 0.5],  # quick, high, giggly
	"toller":  [74.0, 0.92, 0.80, 0.22, 0.08, 0.35, 0.10, 2.5, 0.008, 0.55, 0.0, 0.35, 1.0],   # rings like his bell
	"ronin":   [108.0, 0.94, 0.95, 0.15, 0.20, 0.40, 0.15, 4.5, 0.012, 0.00, 0.6, 0.28, 0.8],  # you, hollowed out
}


func _build_voices() -> void:
	for key in VOICES:
		var v: Array = VOICES[key]
		for vowel in VOWELS:
			var b := _syllable(v, vowel)
			_add("voice_" + key, _to_wav(_reverb(b, v[11], v[12], 0.5), 0.55))


func _syllable(v: Array, vowel: Array) -> PackedFloat32Array:
	var f0: float = v[0] * randf_range(0.95, 1.05)
	var drift: float = v[1]
	var size_k: float = v[2]
	var length: float = v[3] * randf_range(0.85, 1.15)
	var breath: float = v[4]
	var growl: float = v[5]
	var rasp: float = v[6]
	var vib_rate: float = v[7]
	var vib_depth: float = v[8]
	var ring: float = v[9]
	var chorus: float = v[10]
	var n: int = int(length * RATE)
	var src := PackedFloat32Array()
	src.resize(n)
	var phase := [0.0, 0.0, 0.0]   # main voice, growl (octave below), chorus copy
	var breath_lp: float = 0.0
	for i in n:
		var t: float = float(i) / RATE
		var p: float = t / length
		var f: float = f0 * lerpf(1.0, drift, p) * (1.0 + vib_depth * sin(TAU * vib_rate * t))
		f *= 1.0 + rasp * 0.03 * randf_range(-1.0, 1.0)     # jitter: a rough throat
		phase[0] = fmod(phase[0] + f / RATE, 1.0)
		phase[1] = fmod(phase[1] + f * 0.5 / RATE, 1.0)
		phase[2] = fmod(phase[2] + f * 1.012 / RATE, 1.0)
		# A glottal pulse: a quick open, slower close (bright, voice-like).
		var s: float = _glottal(phase[0])
		s += growl * _glottal(phase[1]) * (0.6 + 0.4 * randf())
		s += chorus * _glottal(phase[2]) * 0.7
		breath_lp += 0.5 * (randf_range(-1.0, 1.0) - breath_lp)
		s = s * (1.0 - breath * 0.7) + breath_lp * breath * 1.6
		if rasp > 0.0:   # rasp: the voice catching and crackling
			s *= 1.0 - rasp * 0.5 * (1.0 if randf() < rasp * 0.08 else 0.0)
		var env: float = minf(t / 0.012, 1.0) * minf((length - t) / 0.04, 1.0)
		src[i] = s * maxf(env, 0.0)
	# The vocal tract: three formant resonators.
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(0.0)
	var gains := [1.0, 0.55, 0.25]
	for k in 3:
		var fc: float = vowel[k] * size_k
		var bw: float = 70.0 + 50.0 * k
		var r: float = exp(-PI * bw / RATE)
		var b1: float = -2.0 * r * cos(TAU * fc / RATE)
		var b2: float = r * r
		var y1: float = 0.0
		var y2: float = 0.0
		var g: float = gains[k] * (1.0 - r)
		for i in n:
			var y: float = src[i] * g - b1 * y1 - b2 * y2
			y2 = y1
			y1 = y
			out[i] += y
	# A bell's ring under the voice (the Toller).
	if ring > 0.0:
		var b := _buffer(length + 0.3)
		for ratio in [1.0, 2.76, 5.4, 8.9]:
			_tone(b, 0.0, length + 0.3, f0 * ratio * 2.0, f0 * ratio * 2.0, ring / ratio, 3.0 + ratio)
		var loud: float = 0.0001
		for x in out:
			loud = maxf(loud, absf(x))
		for i in b.size():
			b[i] = b[i] * loud + (out[i] if i < n else 0.0)
		out = b
	return out


func _glottal(ph: float) -> float:
	return sin(PI * ph / 0.4) if ph < 0.4 else -0.35 * sin(PI * (ph - 0.4) / 0.6)


# ======================= SYNTH TOOLS =======================
func _buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	b.fill(0.0)
	return b


## Add a TONE: a sine wave sliding from freq_from to freq_to,
## fading out exponentially (bigger decay = shorter sound).
func _tone(b: PackedFloat32Array, start: float, duration: float, freq_from: float, freq_to: float, volume: float, decay: float) -> void:
	var first: int = int(start * RATE)
	var count: int = mini(int(duration * RATE), b.size() - first)
	var phase: float = 0.0
	for i in count:
		var t: float = float(i) / RATE
		var freq: float = lerpf(freq_from, freq_to, t / duration)
		phase += TAU * freq / RATE
		var envelope: float = exp(-decay * t) * minf(t / 0.003, 1.0)  # 3 ms fade-in avoids a click
		b[first + i] += sin(phase) * volume * envelope


## Add filtered NOISE. Only frequencies between low and high cutoff are
## kept (a "band-pass"), and both cutoffs can slide over time.
func _noise(b: PackedFloat32Array, start: float, duration: float, volume: float, attack: float,
		high_from: float, high_to: float, low_from: float, low_to: float) -> void:
	var first: int = int(start * RATE)
	var count: int = mini(int(duration * RATE), b.size() - first)
	var lp_high: float = 0.0
	var lp_low: float = 0.0
	for i in count:
		var t: float = float(i) / RATE
		var p: float = t / duration
		var x: float = randf_range(-1.0, 1.0)
		# One-pole low-pass filters: smooth the noise, removing high frequencies.
		lp_high += (1.0 - exp(-TAU * lerpf(high_from, high_to, p) / RATE)) * (x - lp_high)
		lp_low += (1.0 - exp(-TAU * lerpf(low_from, low_to, p) / RATE)) * (x - lp_low)
		var band: float = lp_high - lp_low  # what's left between the two cutoffs
		var envelope: float = minf(t / maxf(attack, 0.0001), 1.0) * (1.0 - p) * (1.0 - p)
		b[first + i] += band * volume * envelope * 2.0


## A CLICK: a tiny, very sharp spike (a few milliseconds). It's the hard
## "attack" at the start of an impact: our ears read it as "it hit NOW".
func _click(b: PackedFloat32Array, start: float, volume: float) -> void:
	var first: int = int(start * RATE)
	var count: int = mini(int(0.004 * RATE), b.size() - first)
	for i in count:
		var p: float = float(i) / count
		b[first + i] += randf_range(-1.0, 1.0) * volume * (1.0 - p) * (1.0 - p) * 1.5


## CRACKLE: many tiny random pops spread over time (debris, gravel).
func _crackle(b: PackedFloat32Array, start: float, duration: float, pops: int, volume: float) -> void:
	for k in pops:
		var at: float = start + randf() * duration
		_noise(b, at, 0.015, volume * randf_range(0.4, 1.0), 0.0005, 6000.0, 3000.0, 800.0, 800.0)


## SATURATION: a soft clip (tanh), like an overdriven amplifier. Loud parts
## get squashed, quiet parts come up: the sound gets fatter and punchier.
func _saturate(b: PackedFloat32Array, drive: float) -> void:
	var loudest: float = 0.0001
	for v in b:
		loudest = maxf(loudest, absf(v))
	for i in b.size():
		b[i] = tanh(b[i] / loudest * drive)


## REVERB: the sound echoing in a stone hall. A few "comb" echoes (the sound
## bouncing back and forth between walls), each a bit duller than the last,
## smeared by two "all-pass" filters, then mixed under the original.
## Adds `tail` seconds at the end so the echo can fade out.
##   wet  - how much echo (0 = none, 0.3 = a big hall)
##   size - how long the echo rings (0.5 = small room, 1.0 = cathedral)
func _reverb(b: PackedFloat32Array, wet: float, size: float, tail: float = 0.6) -> PackedFloat32Array:
	var dry_count: int = b.size()
	var out := PackedFloat32Array()
	out.resize(dry_count + int(tail * size * RATE))
	out.fill(0.0)
	for i in dry_count:
		out[i] = b[i]
	var scale: float = float(RATE) / 44100.0
	var feedback: float = 0.7 + 0.14 * size
	var wet_mix := PackedFloat32Array()
	wet_mix.resize(out.size())
	wet_mix.fill(0.0)
	for delay_44k in [1116, 1277, 1422, 1557]:
		var delay: int = int(delay_44k * scale * (0.6 + 0.6 * size))
		var line := PackedFloat32Array()
		line.resize(delay)
		line.fill(0.0)
		var pos: int = 0
		var damp: float = 0.0
		for i in out.size():
			var echoed: float = line[pos]
			damp += 0.45 * (echoed - damp)   # each bounce loses some highs
			line[pos] = out[i] + damp * feedback
			wet_mix[i] += echoed
			pos += 1
			if pos == delay:
				pos = 0
	for delay_44k in [556, 341]:
		var delay: int = int(delay_44k * scale)
		var line := PackedFloat32Array()
		line.resize(delay)
		line.fill(0.0)
		var pos: int = 0
		for i in wet_mix.size():
			var buffered: float = line[pos]
			var x: float = wet_mix[i]
			line[pos] = x + buffered * 0.5
			wet_mix[i] = buffered - x * 0.5
			pos += 1
			if pos == delay:
				pos = 0
	for i in out.size():
		out[i] += wet_mix[i] * wet * 0.25
	return out


## Turn the numbers into a playable sound, scaled so its loudest point = peak.
func _to_wav(b: PackedFloat32Array, peak: float) -> AudioStreamWAV:
	var loudest: float = 0.0001
	for v in b:
		loudest = maxf(loudest, absf(v))
	var data := PackedByteArray()
	data.resize(b.size() * 2)
	for i in b.size():
		data.encode_s16(i * 2, int(clampf(b[i] / loudest * peak, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
