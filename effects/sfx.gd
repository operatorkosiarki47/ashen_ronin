extends Node
## SOUND EFFECTS, made from math (no audio files needed!).
##
## This is an AUTOLOAD: Godot creates it once when the game starts and every
## script can use it by name:  Sfx.play("deflect")
## (Project > Project Settings > Globals > Autoload shows it.)
##
## Each sound is SYNTHESIZED when the game starts, like on old game consoles:
##   - TONES: sine waves (pure pitches). Several inharmonic tones that fade
##     at different speeds = a metallic CLANG. A tone sliding down = a THUD.
##   - NOISE: random values = "shhh". Filtered (only some frequencies kept)
##     it becomes a WHOOSH, a CRUNCH or a BOOM.
##   - ENVELOPES: how loud the sound is over time (quick attack, fade out).
##
## Later you can replace any of these with real recorded sounds: put a .wav
## or .ogg file in the project and set sounds["deflect"] = load("res://...").

const RATE: int = 22050  # samples per second

var sounds: Dictionary = {}           # name -> AudioStreamWAV
var history: Array[String] = []       # recently played (tests read this)
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Several players, so sounds can overlap (a swing AND a clang at once).
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"  # the "Sound effects" volume slider controls this bus
		add_child(p)
		_players.append(p)
	_build_sounds()


## Play a sound by name. A little random pitch keeps repeats from sounding robotic.
func play(sound_name: String, volume_db: float = 0.0, pitch_variation: float = 0.06) -> void:
	if not sounds.has(sound_name):
		push_warning("Sfx: no sound called '%s'" % sound_name)
		return
	history.append(sound_name)
	if history.size() > 50:
		history.pop_front()
	var p: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = sounds[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	p.play()


# ======================= THE SOUNDS =======================
func _build_sounds() -> void:
	var b: PackedFloat32Array

	# Player sword swing: a quick airy whoosh.
	b = _buffer(0.18)
	_noise(b, 0.0, 0.18, 1.0, 0.06, 900.0, 3500.0, 300.0, 1200.0)
	sounds["swing"] = _to_wav(b, 0.5)

	# Sword hits flesh/armor: short thud + crunch.
	b = _buffer(0.2)
	_tone(b, 0.0, 0.2, 220.0, 70.0, 1.0, 22.0)
	_noise(b, 0.0, 0.06, 0.8, 0.002, 2500.0, 1200.0, 200.0, 200.0)
	sounds["hit"] = _to_wav(b, 0.7)

	# Player gets hurt: lower, heavier thud.
	b = _buffer(0.28)
	_tone(b, 0.0, 0.28, 160.0, 45.0, 1.0, 14.0)
	_noise(b, 0.0, 0.1, 0.9, 0.002, 3000.0, 800.0, 150.0, 150.0)
	sounds["hurt"] = _to_wav(b, 0.8)

	# DEFLECT: a bright metallic CLANG. Inharmonic partials (ratios that
	# aren't whole numbers) are what makes metal sound like metal.
	b = _buffer(0.75)
	for partial in [[1250.0, 1.0, 6.0], [1250.0 * 1.51, 0.5, 8.0], [1250.0 * 2.76, 0.45, 10.0], [1250.0 * 5.4, 0.25, 16.0], [620.0, 0.3, 9.0]]:
		_tone(b, 0.0, 0.75, partial[0], partial[0], partial[1], partial[2])
	_noise(b, 0.0, 0.025, 1.2, 0.001, 9000.0, 6000.0, 2500.0, 2500.0)
	sounds["deflect"] = _to_wav(b, 0.8)

	# LATE deflect: a dull, short clink. Not as satisfying, on purpose.
	b = _buffer(0.25)
	_tone(b, 0.0, 0.25, 700.0, 680.0, 1.0, 22.0)
	_tone(b, 0.0, 0.25, 1890.0, 1850.0, 0.4, 30.0)
	_noise(b, 0.0, 0.04, 0.8, 0.001, 3000.0, 2000.0, 400.0, 400.0)
	sounds["late_deflect"] = _to_wav(b, 0.6)

	# Enemy swing: a deeper swish.
	b = _buffer(0.22)
	_noise(b, 0.0, 0.22, 1.0, 0.08, 500.0, 2200.0, 150.0, 600.0)
	sounds["enemy_swing"] = _to_wav(b, 0.55)

	# Boss swing: big, slow, heavy whoosh.
	b = _buffer(0.34)
	_noise(b, 0.0, 0.34, 1.0, 0.12, 300.0, 1400.0, 80.0, 300.0)
	_tone(b, 0.05, 0.25, 90.0, 140.0, 0.25, 6.0)
	sounds["heavy_swing"] = _to_wav(b, 0.7)

	# SLAM: a deep BOOM with a crack on top.
	b = _buffer(0.7)
	_tone(b, 0.0, 0.7, 95.0, 32.0, 1.0, 6.0)
	_noise(b, 0.0, 0.35, 0.9, 0.002, 700.0, 200.0, 30.0, 30.0)
	_noise(b, 0.0, 0.04, 0.7, 0.001, 5000.0, 3000.0, 800.0, 800.0)
	sounds["slam"] = _to_wav(b, 0.95)

	# THRUST: a piercing whoosh that rises in pitch.
	b = _buffer(0.32)
	_noise(b, 0.0, 0.32, 1.0, 0.04, 700.0, 6000.0, 400.0, 2500.0)
	sounds["thrust"] = _to_wav(b, 0.7)

	# PERIL warning (the red "!!"): two sharp high pings. Means: DODGE.
	b = _buffer(0.24)
	_tone(b, 0.0, 0.09, 1600.0, 1600.0, 1.0, 25.0)
	_tone(b, 0.12, 0.12, 2100.0, 2100.0, 1.0, 25.0)
	sounds["peril"] = _to_wav(b, 0.55)

	# STANCE BROKEN: a falling, crumbling tone.
	b = _buffer(0.5)
	_tone(b, 0.0, 0.5, 520.0, 110.0, 1.0, 5.0)
	_tone(b, 0.0, 0.5, 780.0, 165.0, 0.4, 7.0)
	_noise(b, 0.0, 0.3, 0.5, 0.01, 1800.0, 400.0, 100.0, 100.0)
	sounds["stance_break"] = _to_wav(b, 0.75)

	# CRITICAL HIT: a huge low clang + boom.
	b = _buffer(1.0)
	for partial in [[700.0, 1.0, 4.0], [700.0 * 1.51, 0.5, 6.0], [700.0 * 2.76, 0.4, 8.0]]:
		_tone(b, 0.0, 1.0, partial[0], partial[0], partial[1], partial[2])
	_tone(b, 0.0, 0.6, 120.0, 40.0, 1.3, 7.0)
	_noise(b, 0.0, 0.08, 1.2, 0.001, 6000.0, 1500.0, 300.0, 300.0)
	sounds["critical"] = _to_wav(b, 0.95)

	# Bow being drawn: a creaky rising squeak.
	b = _buffer(0.35)
	_noise(b, 0.0, 0.35, 0.6, 0.15, 900.0, 1800.0, 600.0, 1300.0)
	_tone(b, 0.0, 0.35, 180.0, 260.0, 0.25, 2.0)
	sounds["bow_draw"] = _to_wav(b, 0.35)

	# Bow release: a plucked string TWANG + the arrow's hiss.
	b = _buffer(0.35)
	_tone(b, 0.0, 0.35, 196.0, 190.0, 1.0, 14.0)
	_tone(b, 0.0, 0.35, 392.0, 380.0, 0.5, 18.0)
	_noise(b, 0.0, 0.2, 0.6, 0.01, 6000.0, 3000.0, 1500.0, 1500.0)
	sounds["bow_release"] = _to_wav(b, 0.6)

	# Arrow thunks into a wall or pillar.
	b = _buffer(0.15)
	_tone(b, 0.0, 0.15, 300.0, 120.0, 1.0, 30.0)
	_noise(b, 0.0, 0.03, 0.8, 0.001, 3000.0, 2000.0, 300.0, 300.0)
	sounds["arrow_thunk"] = _to_wav(b, 0.5)

	# The archer's leap: a quick airy swoosh.
	b = _buffer(0.3)
	_noise(b, 0.0, 0.3, 1.0, 0.03, 2500.0, 900.0, 500.0, 200.0)
	sounds["leap"] = _to_wav(b, 0.5)

	# Potion: three little gulps...
	b = _buffer(0.4)
	for i in 3:
		_tone(b, i * 0.13, 0.1, 320.0, 190.0, 1.0, 30.0)
	sounds["potion"] = _to_wav(b, 0.5)

	# ...and the healing chime (a rising major chord).
	b = _buffer(0.6)
	_tone(b, 0.0, 0.6, 660.0, 660.0, 0.7, 6.0)
	_tone(b, 0.07, 0.53, 830.0, 830.0, 0.6, 6.0)
	_tone(b, 0.14, 0.46, 990.0, 990.0, 0.6, 6.0)
	sounds["heal"] = _to_wav(b, 0.5)

	# Potion refilled: a brighter two-note chime.
	b = _buffer(0.5)
	_tone(b, 0.0, 0.5, 1320.0, 1320.0, 0.8, 8.0)
	_tone(b, 0.1, 0.4, 1760.0, 1760.0, 0.8, 8.0)
	sounds["refill"] = _to_wav(b, 0.5)

	# Magic ORB cast: a wobbly rising hum (two close tones "beat" together).
	b = _buffer(0.5)
	_tone(b, 0.0, 0.5, 300.0, 520.0, 0.8, 4.0)
	_tone(b, 0.0, 0.5, 306.0, 530.0, 0.8, 4.0)
	_noise(b, 0.0, 0.4, 0.3, 0.1, 3000.0, 5000.0, 1500.0, 2500.0)
	sounds["orb"] = _to_wav(b, 0.5)

	# THUNDER: a sharp crack, then a low rumble.
	b = _buffer(0.9)
	_noise(b, 0.0, 0.08, 1.5, 0.001, 12000.0, 6000.0, 1500.0, 800.0)
	_noise(b, 0.03, 0.85, 1.0, 0.02, 400.0, 150.0, 30.0, 30.0)
	_tone(b, 0.0, 0.6, 90.0, 40.0, 0.7, 5.0)
	sounds["thunder"] = _to_wav(b, 0.9)

	# VANISH: a soft "poof" of smoke, falling in pitch.
	b = _buffer(0.35)
	_noise(b, 0.0, 0.35, 1.0, 0.01, 5000.0, 800.0, 600.0, 100.0)
	_tone(b, 0.0, 0.3, 900.0, 300.0, 0.3, 10.0)
	sounds["vanish"] = _to_wav(b, 0.5)

	# CHAIN: rattling metal links (many tiny clinks in a row).
	b = _buffer(0.4)
	for k in 9:
		var at: float = k * 0.04 + randf_range(0.0, 0.01)
		_tone(b, at, 0.08, 2400.0 + k * 90.0, 2300.0, 0.4, 45.0)
		_noise(b, at, 0.02, 0.5, 0.001, 9000.0, 7000.0, 3000.0, 3000.0)
	sounds["chain"] = _to_wav(b, 0.55)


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
