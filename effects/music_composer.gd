extends RefCounted
## THE COMPOSER: writes one boss theme as notes and "records" it into sound.
## No audio files: every instrument is built from math, like the sound
## effects in sfx.gd. Music (effects/music.gd) asks for a theme by name,
## e.g. compose("warden"), and gets back two recordings ("stems"):
##   main - what plays during the whole fight
##   rise - an extra layer (more drums, choir, brass) that fades in when the
##          boss rises for his SECOND PHASE. Both have the same length and
##          play in sync, so the music grows without skipping a beat.
##
## HOW A THEME IS WRITTEN (see the themes at the bottom):
##   setup(bpm, bar_len, bars, seed)  tempo, beats in a bar, length of the loop
##   line("main", "brass", 0, "d3:6 f3:2 e3:4 d3:4 | a3:12 -:4")
##       a melody from bar 0: each note is name+octave : length in 16th notes
##       ("-" is a rest, "d3+f3+a3:16" is a chord, "|" just marks a bar line)
##   beat("main", "taiko", 0, 16, "X.......x.x.....")
##       a drum pattern repeated every bar (X loud, x medium, o soft, . rest)
##   ostinato("main", "bass", 0, ["d2", "bb1"], "x-x-x-x-x-x-xxxx")
##       a repeating rhythm on each bar's root note (o = octave up, f = fifth)
##   arp("main", "harp", 0, ["a3+c4+e4"], [0, 1, 2, 3, 2, 1])
##       a broken chord: the numbers pick chord notes (3 = the first, an octave up)
##
## The loop WRAPS: notes ringing past the end continue at the start, so the
## music loops forever without a click or a gap.

const RATE: int = 24000        # samples per second (music needs less than effects)
const TABLE: int = 2048        # samples in one cycle of a wavetable
const NOISE: int = 65536

var bpm: float = 120.0
var bar_len: int = 16          # 16th notes in one bar: 16 = 4/4, 12 = 3/4 or 6/8
var bars: int = 16
var length: int = 0            # samples in the whole loop
var main := PackedFloat32Array()
var rise := PackedFloat32Array()
## STEREO: each stem also has a "side" signal (left minus right). Left =
## main + side, right = main - side (effects/music.gd). Mono still works: the
## side cancels out.
var main_side := PackedFloat32Array()
var rise_side := PackedFloat32Array()
## Where each instrument stands on the stage (-1 left .. 1 right), and how
## WIDE it sounds (a pad, a choir: spread across the whole hall).
const PAN := {"harp": -0.45, "koto": -0.4, "harpsi": 0.35, "shamisen": 0.4, "celesta": 0.45, "bell": -0.2,
	"brass": -0.25, "horn": 0.3, "solo": 0.15, "flute": 0.3, "shaku": -0.15, "spic": 0.25, "tremolo": -0.3,
	"hat": 0.4, "shaker": -0.4, "tom": -0.25, "frame": 0.3, "anvil": 0.2, "chain": -0.3}
const WIDE := {"strings": 0.55, "choir": 0.6, "ooh": 0.55, "organ": 0.45, "drone": 0.5, "tremolo": 0.4, "thunder": 0.5, "riser": 0.4, "roll": 0.3}
const HAAS: int = 300   # samples (12 ms): the delayed copy that makes a sound wide
var rng := RandomNumberGenerator.new()
## Shared with Music: set stop["now"] = true to abandon a recording (game closing).
var stop: Dictionary = {"now": false}

var _sine := PackedFloat32Array()
var _noise := PackedFloat32Array()
var _tables: Dictionary = {}   # wavetables, one per sound shape and pitch range
var _raw: Dictionary = {}      # "instrument:note" -> a long sustained tone, before its envelope
var _notes: Dictionary = {}    # "instrument:note:length" -> the finished note

## Every theme: key (the arena's name) -> [title, the function that writes it].
const THEMES: Dictionary = {
	"menu": ["Ash on the Wind", "_menu"],
	"warden": ["Forge of the Iron Warden", "_warden"],
	"jailer": ["Chains of the Oubliette", "_jailer"],
	"rhino": ["Stampede in the Quarry", "_rhino"],
	"archer": ["Wind over the Ruins", "_archer"],
	"duelist": ["Toccata for a Mirror", "_duelist"],
	"monk": ["Rain of Fists", "_monk"],
	"widow": ["Waltz on Black Ice", "_widow"],
	"shaman": ["The Storm Gathers", "_shaman"],
	"reaper": ["Every Swing Echoes", "_reaper"],
	"fox": ["Behind You", "_fox"],
	"toller": ["The Last Toll", "_toller"],
	"ronin": ["Duel with a Shadow", "_ronin"],   # the secret fight
}


func _init() -> void:
	_sine.resize(TABLE)
	for i in TABLE:
		_sine[i] = sin(TAU * i / TABLE)
	var r := RandomNumberGenerator.new()
	r.seed = 7
	_noise.resize(NOISE)
	for i in NOISE:
		_noise[i] = r.randf_range(-1.0, 1.0)


## Write and record one theme. Returns {"main", "rise"} as float samples.
func compose(key: String) -> Dictionary:
	call(THEMES[key][1])
	_finish()
	return {"main": main, "rise": rise, "main_side": main_side, "rise_side": rise_side, "rate": RATE, "length": length, "bpm": bpm}


# =====================================================================
#                         WRITING MUSIC (the "score")
# =====================================================================
func setup(p_bpm: float, p_bar_len: int, p_bars: int, seed_value: int) -> void:
	bpm = p_bpm
	bar_len = p_bar_len
	bars = p_bars
	rng.seed = seed_value
	length = _at(bars, 0)
	main.resize(length)
	main.fill(0.0)
	rise.resize(length)
	rise.fill(0.0)
	main_side.resize(length)
	main_side.fill(0.0)
	rise_side.resize(length)
	rise_side.fill(0.0)


## Seconds in one 16th note.
func step_seconds() -> float:
	return 15.0 / bpm


## The sample where bar `bar`, 16th-note `step` begins.
func _at(bar: float, step: float) -> int:
	return int(round((bar * bar_len + step) * step_seconds() * RATE))


## "c#4" -> 61 (MIDI note numbers: middle C = 60, each semitone +1).
static func midi(note_name: String) -> int:
	const PITCH := {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
	var pc: int = PITCH[note_name[0].to_lower()]
	var i := 1
	while i < note_name.length() and (note_name[i] == "#" or note_name[i] == "b"):
		pc += 1 if note_name[i] == "#" else -1
		i += 1
	return 12 * (int(note_name.substr(i)) + 1) + pc


## A melody (or chords) written as text. See the top of the file.
func line(layer: String, instr: String, bar: float, text: String, vol: float = 1.0, transpose: int = 0) -> void:
	var step := 0.0
	for token in text.split(" ", false):
		if token == "|":
			continue
		var parts := token.split(":")
		var steps: float = float(parts[1]) if parts.size() > 1 else 4.0
		if parts[0] != "-":
			for note_name in parts[0].split("+"):
				play(layer, instr, midi(note_name) + transpose, bar, step, steps, vol)
		step += steps


## A drum pattern, repeated in every bar from `from_bar` up to (not incl.) `to_bar`.
## The pattern's length sets its grid: 16 characters = 16th notes, 8 = 8th notes...
func beat(layer: String, instr: String, from_bar: int, to_bar: int, pattern: String, note: String = "c2", vol: float = 1.0) -> void:
	var p := pattern.replace(" ", "")
	var grid := float(bar_len) / p.length()
	var m := midi(note)
	for bar in range(from_bar, to_bar):
		for s in p.length():
			var v: float = {"X": 1.0, "x": 0.7, "o": 0.45}.get(p[s], 0.0)
			if v > 0.0:
				play(layer, instr, m, bar, s * grid, grid, vol * v)


## A rhythm on each bar's root note: one root per bar, starting at from_bar.
## x root  o octave up  f fifth up  F fifth down  t minor third  T major third
## s minor seventh   - hold the note longer   . rest
func ostinato(layer: String, instr: String, from_bar: int, roots: Array, rhythm: String, vol: float = 1.0) -> void:
	const OFFSET := {"x": 0, "o": 12, "f": 7, "F": -5, "t": 3, "T": 4, "s": 10}
	var p := rhythm.replace(" ", "")
	var grid := float(bar_len) / p.length()
	for b in roots.size():
		var root: int = roots[b] if roots[b] is int else midi(roots[b])
		var s := 0
		while s < p.length():
			if OFFSET.has(p[s]):
				var l := 1
				while s + l < p.length() and p[s + l] == "-":
					l += 1
				play(layer, instr, root + OFFSET[p[s]], from_bar + b, s * grid, l * grid, vol * (1.15 if s == 0 else 1.0))
				s += l
			else:
				s += 1


## A broken chord in every bar: one chord per bar ("a3+c4+e4"); the pattern
## picks chord notes by number (0 = lowest; past the top = an octave up; -1 rest).
func arp(layer: String, instr: String, from_bar: int, chords: Array, pattern: Array, vol: float = 1.0, hold: float = 0.0) -> void:
	var grid := float(bar_len) / pattern.size()
	for b in chords.size():
		var tones: Array = []
		for note_name in String(chords[b]).split("+"):
			tones.append(midi(note_name))
		for s in pattern.size():
			var k: int = pattern[s]
			if k < 0:
				continue
			var m: int = tones[k % tones.size()] + 12 * (k / tones.size())
			play(layer, instr, m, from_bar + b, s * grid, hold if hold > 0.0 else grid, vol)


## Chords held for whole bars: one chord per `bars_each` bars.
func chords(layer: String, instr: String, from_bar: int, list: Array, vol: float = 1.0, bars_each: int = 1) -> void:
	for i in list.size():
		for note_name in String(list[i]).split("+"):
			play(layer, instr, midi(note_name), from_bar + i * bars_each, 0.0, bar_len * bars_each, vol)


## A snare roll swelling from `from_step` to the end of the bar.
func roll(layer: String, bar: int, from_step: int, vol: float = 0.5) -> void:
	play(layer, "roll", 60, bar, from_step, bar_len - from_step, vol)


## The bass note of each chord ("d3+f3+a3" -> d), placed low (E1 to D#2).
func roots_of(harmony: Array) -> Array:
	var out := []
	for c in harmony:
		var m := midi(String(c).split("+")[0])
		while m >= 40:
			m -= 12
		while m < 28:
			m += 12
		out.append(m)
	return out


## One note into a layer. A touch of human imprecision (a few ms, a few %)
## keeps it from sounding like a machine.
func play(layer: String, instr: String, m: int, bar: float, step: float, steps: float, vol: float) -> void:
	if stop.now:
		return
	var note := _note(instr, m, steps)
	var start := _at(bar, step)
	if not instr in ["taiko", "boom", "tom", "snare", "roll", "hat", "shaker", "frame", "anvil", "chain", "thunder", "riser"]:
		start += rng.randi_range(-40, 60)
	vol *= rng.randf_range(0.92, 1.05)
	var mid: PackedFloat32Array = main if layer == "main" else rise
	var side: PackedFloat32Array = main_side if layer == "main" else rise_side
	_mix(mid, note, start, vol)
	var pan: float = PAN.get(instr, 0.0)
	if pan != 0.0:
		_mix(side, note, start, vol * pan)
	var wide: float = WIDE.get(instr, 0.0)
	if wide > 0.0:
		_mix(side, note, start + HAAS, vol * wide * (1.0 if (m % 2) == 0 else -1.0))


func _mix(dst: PackedFloat32Array, src: PackedFloat32Array, start: int, vol: float) -> void:
	var n := mini(src.size(), length)
	start = posmod(start, length)
	var first := mini(n, length - start)
	for i in first:
		dst[start + i] += src[i] * vol
	for i in range(first, n):   # the part that rings past the end: continue at the start
		dst[i - first] += src[i] * vol


## Even loudness for every theme, and no sample louder than the speakers allow.
func _finish() -> void:
	# THE HALL: a stereo reverb over everything (different echoes left and right).
	_hall(main, main_side)
	_hall(rise, rise_side)
	var sum := 0.0
	for i in range(0, length, 4):
		sum += main[i] * main[i]
	var rms := sqrt(sum / (length / 4.0))
	var gain := 0.13 / maxf(rms, 0.0001)
	for i in length:
		main[i] = _soft_clip(main[i] * gain)
		rise[i] = _soft_clip(rise[i] * gain)
		main_side[i] = clampf(main_side[i] * gain, -0.5, 0.5)
		rise_side[i] = clampf(rise_side[i] * gain, -0.5, 0.5)


static func _soft_clip(x: float) -> float:
	var a := absf(x)
	if a < 0.7:
		return x
	return signf(x) * (0.7 + 0.29 * tanh((a - 0.7) / 0.29))


# =====================================================================
#                      THE INSTRUMENTS (made from math)
# =====================================================================
func _note(instr: String, m: int, steps: float) -> PackedFloat32Array:
	var key := "%s:%d:%.2f" % [instr, m, steps]
	if _notes.has(key):
		return _notes[key]
	var f: float = 440.0 * pow(2.0, (m - 69) / 12.0)
	var dur: float = steps * step_seconds()
	var out: PackedFloat32Array
	match instr:
		# --- DRUMS: a pitch that drops fast (the skin) + a burst of noise.
		"taiko":   out = _drum(f, 0.75, 6.0, 1.4, 0.55, 0.2)
		"tom":     out = _drum(f, 0.45, 9.0, 1.0, 0.4, 0.3)
		"frame":   out = _drum(f, 0.3, 14.0, 0.6, 0.6, 0.45)
		"boom":    out = _boom(f)
		"snare":   out = _snare(0.22, 1.0)
		"roll":    out = _roll(dur)
		"hat":     out = _hiss(0.06, 70.0, 0.5)
		"shaker":  out = _hiss(0.09, 35.0, 0.3)
		"thunder": out = _thunder()
		"riser":   out = _riser(dur)
		# --- METAL: inharmonic partials = clangs and bells.
		"anvil":   out = _partials(f, 1.1, [1.0, 2.76, 5.4, 8.93], [1.0, 0.55, 0.35, 0.2], [4.0, 6.0, 9.0, 13.0], 0.5)
		"chain":   out = _chain(f)
		"bell":    out = _partials(f, 4.5, [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166],
				[0.7, 1.0, 0.55, 0.45, 0.45, 0.28, 0.22, 0.18, 0.1], [0.45, 0.8, 1.0, 1.2, 1.5, 2.0, 2.2, 2.6, 3.4], 0.3)
		"celesta": out = _partials(f, 2.2, [1.0, 2.0, 4.0, 6.27], [1.0, 0.25, 0.22, 0.06], [2.2, 3.5, 6.0, 9.0], 0.05)
		# --- PLUCKED STRINGS: a burst of noise ringing in a tiny delay line.
		"harp":    out = _pluck(f, maxf(dur, 1.4) + 0.4, 0.55, 0.996)
		"koto":    out = _pluck(f, maxf(dur, 1.2) + 0.3, 0.75, 0.994)
		"harpsi":  out = _pluck(f, 0.9, 0.95, 0.993)
		"shamisen": out = _pluck(f, 0.5, 1.0, 0.985)
		# --- SHORT BOWED STRINGS (spiccato): the driving "chug" of epic music.
		"spic":    out = _spiccato(f)
		# --- SUSTAINED: a long tone shaped by an envelope (fade in, hold, fade out).
		"bass":    out = _sustain(instr, f, m, dur, 0.008, 0.15, 0.7)
		"strings": out = _sustain(instr, f, m, dur, 0.3, 0.45, 1.0)
		"tremolo": out = _sustain(instr, f, m, dur, 0.15, 0.35, 1.0)
		"solo":    out = _sustain(instr, f, m, dur, 0.07, 0.3, 1.0)
		"brass":   out = _sustain(instr, f, m, dur, 0.05, 0.2, 0.85)
		"horn":    out = _sustain(instr, f, m, dur, 0.14, 0.3, 0.9)
		"choir":   out = _sustain(instr, f, m, dur, 0.35, 0.6, 1.0)
		"ooh":     out = _sustain(instr, f, m, dur, 0.4, 0.6, 1.0)
		"organ":   out = _sustain(instr, f, m, dur, 0.03, 0.25, 1.0)
		"flute":   out = _sustain(instr, f, m, dur, 0.07, 0.15, 1.0)
		"shaku":   out = _sustain(instr, f, m, dur, 0.1, 0.2, 1.0)
		"drone":   out = _sustain(instr, f, m, dur, 0.5, 0.8, 1.0)
		_:
			push_error("Composer: no instrument '%s'" % instr)
			out = PackedFloat32Array([0.0])
	_notes[key] = out
	return out


# ---------------- drums ----------------
func _drum(f: float, seconds: float, decay: float, sweep: float, noise_amt: float, noise_lp: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	var off := rng.randi() % NOISE
	for i in n:
		var t := float(i) / RATE
		var e := exp(-t * decay)
		phase += f * (1.0 + sweep * exp(-t * 40.0)) / RATE
		lp += noise_lp * (_noise[(off + i) % NOISE] - lp)
		out[i] = sin(TAU * phase) * e + lp * noise_amt * e * e * e
	return out


## The huge cinematic hit: a sub-bass drop and a rumble.
func _boom(f: float) -> PackedFloat32Array:
	var n := int(2.4 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += f * (1.0 + 2.0 * exp(-t * 12.0)) / RATE
		lp += 0.04 * (_noise[i % NOISE] - lp)
		lp2 += 0.04 * (lp - lp2)
		out[i] = sin(TAU * phase) * exp(-t * 1.8) * 1.2 + lp2 * 6.0 * exp(-t * 2.5)
	return out


func _snare(seconds: float, amp: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var off := rng.randi() % NOISE
	for i in n:
		var t := float(i) / RATE
		var x := _noise[(off + i) % NOISE]
		lp += 0.3 * (x - lp)
		out[i] = amp * ((x - lp) * 0.8 * exp(-t * 16.0) + sin(TAU * 185.0 * t) * 0.6 * exp(-t * 30.0))
	return out


## A snare roll that swells: the classic "here it comes" before a new section.
func _roll(seconds: float) -> PackedFloat32Array:
	var n := int((seconds + 0.25) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var hit := _snare(0.12, 1.0)
	var every := int(RATE / 24.0)
	var start := 0
	while start < int(seconds * RATE):
		var g := 0.25 + 0.75 * pow(float(start) / (seconds * RATE), 2.0)
		for i in mini(hit.size(), n - start):
			out[start + i] += hit[i] * g * 0.6
		start += every
	return out


func _hiss(seconds: float, decay: float, attack: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var off := rng.randi() % NOISE
	for i in n:
		var t := float(i) / RATE
		var x := _noise[(off + i) % NOISE]
		lp += 0.5 * (x - lp)
		out[i] = (x - lp) * minf(t / (attack * 0.02 + 0.0005), 1.0) * exp(-t * decay)
	return out


func _thunder() -> PackedFloat32Array:
	var n := int(3.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	var off := rng.randi() % NOISE
	for i in n:
		var t := float(i) / RATE
		lp += 0.06 * (_noise[(off + i) % NOISE] - lp)
		lp2 += 0.05 * (lp - lp2)
		var crack := 1.0 + 0.8 * sin(t * 9.0) * sin(t * 3.1)
		out[i] = (lp * 2.0 * exp(-t * 8.0) + lp2 * 7.0 * minf(t * 8.0, 1.0) * exp(-t * 1.1)) * crack
	return out


## Wind rising into the next section.
func _riser(seconds: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var p := float(i) / n
		lp += (0.02 + 0.4 * p * p) * (_noise[i % NOISE] - lp)
		out[i] = lp * p * p * 1.5
	return out


# ---------------- metal ----------------
func _partials(f: float, seconds: float, ratios: Array, amps: Array, decays: Array, strike: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in ratios.size():
		var fr: float = f * ratios[k]
		if fr > RATE * 0.45:
			continue
		var amp: float = amps[k]
		var d: float = decays[k]
		var inc := fr / RATE
		var phase := rng.randf()
		var e := 1.0
		var de := exp(-d / RATE)
		for i in n:
			out[i] += _sine[int(phase * TABLE)] * amp * e
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
			e *= de
	var lp := 0.0
	for i in mini(int(0.03 * RATE), n):   # the strike: a short metallic tick
		lp += 0.6 * (_noise[i] - lp)
		out[i] += (_noise[i] - lp) * strike * (1.0 - i / (0.03 * RATE))
	return out


func _chain(f: float) -> PackedFloat32Array:
	var n := int(0.4 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for link in 4:   # four links clinking a few ms apart
		var start := int(rng.randf_range(0.0, 0.06) * RATE)
		var fr := f * rng.randf_range(0.8, 2.2)
		var tone := _partials(fr, 0.25, [1.0, 2.31, 3.87], [1.0, 0.7, 0.4], [18.0, 25.0, 32.0], 0.6)
		for i in mini(tone.size(), n - start):
			out[start + i] += tone[i] * 0.4
	return out


# ---------------- plucked strings (Karplus-Strong) ----------------
func _pluck(f: float, seconds: float, brightness: float, feedback: float) -> PackedFloat32Array:
	var n := int(seconds * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var period := maxi(int(RATE / f), 2)
	var ring := PackedFloat32Array()
	ring.resize(period)
	var lp := 0.0
	var off := rng.randi() % NOISE
	for i in period:
		lp += brightness * (_noise[(off + i) % NOISE] - lp)
		ring[i] = lp
	var idx := 0
	for i in n:
		var a := ring[idx]
		var nxt := idx + 1
		if nxt >= period:
			nxt = 0
		ring[idx] = feedback * (a + (ring[nxt] - a) * (1.0 - brightness * 0.5))
		out[i] = a
		idx = nxt
	return out


# ---------------- spiccato strings ----------------
func _spiccato(f: float) -> PackedFloat32Array:
	var n := int(0.22 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var table := _saw_table(f, 1.2)
	for v in 2:
		var inc := f * (1.0 + (v - 0.5) * 0.006) / RATE
		var phase := rng.randf()
		for i in n:
			var t := float(i) / RATE
			out[i] += table[int(phase * TABLE)] * minf(t / 0.004, 1.0) * exp(-t * 16.0) * 0.6
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
	return out


# ---------------- sustained instruments ----------------
## A note = a long raw tone (cached per pitch) shaped by an envelope:
## fade in over `attack`, hold at `level`, fade out over `release`.
func _sustain(instr: String, f: float, m: int, dur: float, attack: float, release: float, level: float) -> PackedFloat32Array:
	var n := int((dur + release) * RATE)
	var raw := _raw_tone(instr, f, m, n)
	var out := PackedFloat32Array()
	out.resize(n)
	var hold_end := int(dur * RATE)
	var a := maxf(attack * RATE, 1.0)
	var r := maxf(release * RATE, 1.0)
	var bright: bool = instr == "brass" or instr == "horn"
	var fall := exp(-1.0 / (0.25 * RATE))   # after the attack, settle down to `level`
	var extra := 1.0 - level
	var e := 0.0
	for i in n:
		if i < a:
			e = float(i) / a
		elif i < hold_end:
			extra *= fall
			e = level + extra
		else:
			e = maxf(e - level / r, 0.0)
		out[i] = raw[i] * e
	if instr == "tremolo":   # the bows shiver back and forth
		for i in n:
			out[i] *= 0.55 + 0.45 * absf(_sine[int(i * 12.5 / RATE * TABLE) % TABLE])
	if bright:
		# Brass "blares" as it gets louder: a brighter tone in the attack.
		var hi := _raw_tone(instr + "_hi", f, m, n)
		for i in mini(n, int(0.5 * RATE)):
			out[i] += hi[i] * 0.6 * exp(-float(i) / (0.12 * RATE)) * minf(float(i) / a, 1.0)
	return out


func _raw_tone(instr: String, f: float, m: int, n: int) -> PackedFloat32Array:
	var key := "%s:%d" % [instr, m]
	if _raw.has(key) and _raw[key].size() >= n:
		return _raw[key]
	n = maxi(n, int(2.0 * RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	match instr:
		"bass":
			_voices(out, _saw_table(f, 1.5), f, [0.0], 0.0, 0.0)
			_lowpass(out, clampf(f * 9.0 / RATE, 0.05, 0.5))
		"strings":
			_voices(out, _saw_table(f, 1.35), f, [-7.0, 0.0, 6.0], 5.5, 0.003)
			_lowpass(out, 0.35)
		"tremolo":
			_voices(out, _saw_table(f, 1.3), f, [-5.0, 4.0], 6.0, 0.002)
			_lowpass(out, 0.4)
		"solo":
			_voices(out, _saw_table(f, 1.1), f, [0.0], 6.0, 0.007)
			_lowpass(out, 0.45)
		"brass":
			_voices(out, _saw_table(f, 1.9), f, [-5.0, 5.0], 5.0, 0.0015)
		"brass_hi", "horn_hi":
			_voices(out, _saw_table(f, 1.0), f, [-5.0, 5.0], 0.0, 0.0)
		"horn":
			_voices(out, _saw_table(f, 2.2), f, [-4.0, 0.0, 4.0], 4.0, 0.002)
		"choir":
			_voices(out, _vowel_table(f, m, [700.0, 1150.0, 2700.0]), f, [-11.0, -3.0, 4.0, 12.0], 4.8, 0.005)
		"ooh":
			_voices(out, _vowel_table(f, m, [330.0, 800.0, 2400.0]), f, [-9.0, 0.0, 9.0], 4.5, 0.004)
		"organ":
			_voices(out, _organ_table(f), f * 0.5, [-2.0, 2.0], 0.0, 0.0)
		"flute", "shaku":
			_voices(out, _harm_table("flute", [1.0, 0.22, 0.07]), f, [0.0], 5.0, 0.006 if instr == "shaku" else 0.004)
			var breath := 0.05 if instr == "flute" else 0.14
			var lp := 0.0
			for i in n:
				lp += 0.25 * (_noise[i % NOISE] - lp)
				out[i] += lp * breath * (1.5 if i < 0.08 * RATE else 1.0)
		"drone":
			_drone(out, f)
	_raw[key] = out
	return out


## Add several slightly detuned copies of a wavetable (a "section" of
## players, never perfectly in tune with each other: that's what sounds big).
## Vibrato wobbles the pitch, fading in after a moment like a real player.
func _voices(out: PackedFloat32Array, table: PackedFloat32Array, f: float, detune_cents: Array, vib_rate: float, vib_depth: float) -> void:
	var n := out.size()
	var amp := 1.0 / sqrt(detune_cents.size())
	for c in detune_cents:
		var inc: float = f * pow(2.0, c / 1200.0) / RATE
		var phase := rng.randf()
		var vphase := rng.randf()
		var vinc := vib_rate * rng.randf_range(0.9, 1.1) / RATE
		var i := 0
		while i < n:
			var end := mini(i + 512, n)
			var depth := vib_depth * minf(float(i) / (0.35 * RATE), 1.0)
			for j in range(i, end):
				out[j] += table[int(phase * TABLE)] * amp
				phase += inc * (1.0 + depth * _sine[int(vphase * TABLE)])
				if phase >= 1.0:
					phase -= 1.0
				vphase += vinc
				if vphase >= 1.0:
					vphase -= 1.0
			i = end


func _lowpass(out: PackedFloat32Array, a: float) -> void:
	var lp := 0.0
	for i in out.size():
		lp += a * (out[i] - lp)
		out[i] = lp


## The didgeridoo / throat drone: a buzzing tone through a filter that
## slowly opens and closes ("wow... wow...").
func _drone(out: PackedFloat32Array, f: float) -> void:
	var table := _saw_table(f, 0.9)
	var phase := 0.0
	var low := 0.0
	var band := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var cut := 380.0 + 300.0 * sin(TAU * 0.55 * t) + 120.0 * sin(TAU * 1.7 * t)
		var k := 2.0 * sin(PI * cut / RATE)
		var x := table[int(phase * TABLE)]
		phase += f / RATE
		if phase >= 1.0:
			phase -= 1.0
		low += k * band
		var high := x - low - 0.25 * band
		band += k * high
		out[i] = band * 0.5 + low * 0.25


# ---------------- wavetables ----------------
## A sawtooth-like tone: harmonic h has strength 1/h^tilt (bigger tilt = darker).
## Only harmonics the sample rate can hold are used (no harsh "aliasing").
func _saw_table(f: float, tilt: float) -> PackedFloat32Array:
	var count := clampi(int(RATE * 0.45 / f), 1, 40)
	var key := "saw:%d:%.2f" % [count, tilt]
	if not _tables.has(key):
		var amps := []
		for h in count:
			amps.append(1.0 / pow(h + 1.0, tilt))
		_tables[key] = _build_table(amps)
	return _tables[key]


## A singing voice: harmonics near the vowel's "formants" (the resonances of
## the mouth: "ah" and "ooh" have different ones) are loud, the rest quiet.
func _vowel_table(f: float, m: int, formants: Array) -> PackedFloat32Array:
	var key := "vowel:%d:%d" % [m, int(formants[0])]
	if not _tables.has(key):
		var amps := []
		var count := clampi(int(RATE * 0.45 / f), 1, 48)
		for h in count:
			var fh := f * (h + 1)
			var a := 0.04
			a += exp(-pow((fh - formants[0]) / 160.0, 2.0))
			a += 0.6 * exp(-pow((fh - formants[1]) / 190.0, 2.0))
			a += 0.25 * exp(-pow((fh - formants[2]) / 300.0, 2.0))
			amps.append(a / pow(h + 1.0, 0.35))
		_tables[key] = _build_table(amps)
	return _tables[key]


## Organ: pipes at the note, an octave below, and bright stops above.
## (Played at half the frequency, so harmonic 1 is the deep 16-foot pipe.)
func _organ_table(f: float) -> PackedFloat32Array:
	var count := clampi(int(RATE * 0.45 / (f * 0.5)), 2, 16)
	var key := "organ:%d" % count
	if not _tables.has(key):
		var stops := {1: 0.45, 2: 1.0, 4: 0.7, 6: 0.45, 8: 0.45, 12: 0.25, 16: 0.2}
		var amps := []
		for h in count:
			amps.append(stops.get(h + 1, 0.0))
		_tables[key] = _build_table(amps)
	return _tables[key]


func _harm_table(table_name: String, amps: Array) -> PackedFloat32Array:
	if not _tables.has(table_name):
		_tables[table_name] = _build_table(amps)
	return _tables[table_name]


func _build_table(amps: Array) -> PackedFloat32Array:
	var t := PackedFloat32Array()
	t.resize(TABLE)
	for h in amps.size():
		var a: float = amps[h]
		if a < 0.001:
			continue
		for i in TABLE:
			t[i] += a * _sine[(i * (h + 1)) % TABLE]
	var peak := 0.0
	for i in TABLE:
		peak = maxf(peak, absf(t[i]))
	for i in TABLE:
		t[i] /= maxf(peak, 0.0001)
	return t


# =====================================================================
#                              THE THEMES
# =====================================================================

## I. THE IRON WARDEN - "Forge of the Iron Warden"
## Slow, heavy, relentless: D minor at a marching 84 bpm. Taiko drums and
## ANVIL strikes on the off-beats (his forge), a low brass theme that
## plods like his steps, a dark choir. Phase 2: snares, racing strings,
## the choir sings his theme an octave higher.
func _warden() -> void:
	setup(84, 16, 16, 1)
	var roots := ["d2", "d2", "bb1", "a1", "d2", "d2", "g1", "a1", "bb1", "g1", "d2", "a1", "bb1", "c2", "a1", "a1"]
	var harmony := ["d3+f3+a3", "d3+f3+a3", "bb2+d3+f3", "a2+c#3+e3", "d3+f3+a3", "d3+f3+a3", "g2+bb2+d3", "a2+c#3+e3",
		"bb2+d3+f3", "g2+bb2+d3", "d3+f3+a3", "a2+c#3+e3", "bb2+d3+f3", "c3+e3+g3", "a2+c#3+e3", "a2+c#3+e3"]
	beat("main", "taiko", 0, 16, "X.......x.x.....", "d2", 1.0)
	beat("main", "anvil", 0, 16, "....X.......X...", "a5", 0.22)
	beat("main", "boom", 0, 1, "X", "d1", 0.9)
	beat("main", "boom", 8, 9, "X", "d1", 0.9)
	ostinato("main", "bass", 0, roots, "x-x-x-x-x-x-xxxx", 0.55)
	chords("main", "choir", 0, harmony, 0.16)
	line("main", "horn", 0, "d3:6 f3:2 e3:4 d3:4 | a3:12 -:4 | bb3:6 a3:2 g3:4 f3:4 | e3:12 -:4 | d3:6 f3:2 a3:4 d4:4 | c4:6 bb3:2 a3:8 | g3:6 bb3:2 d4:4 c#4:4 | a3:16", 0.5)
	line("main", "brass", 8, "f4:8 d4:4 bb3:4 | g4:8 d4:4 bb3:4 | a4:8 f4:4 d4:4 | e4:12 c#4:4 | f4:6 g4:2 a4:4 bb4:4 | c5:6 bb4:2 a4:4 g4:4 | a4:16 | a4:8 -:8", 0.42)
	ostinato("main", "spic", 8, roots.slice(8), "xxoxxfxxoxxfxxox", 0.3)
	roll("main", 7, 8, 0.5)
	# --- the second phase
	beat("rise", "snare", 0, 16, "....X.......X.xx", "c3", 0.55)
	beat("rise", "tom", 0, 16, "..x...x...x.x.x.", "a2", 0.6)
	roll("rise", 15, 8, 0.6)
	ostinato("rise", "spic", 0, roots.slice(0, 8), "xxoxxfxxoxxfxxox", 0.3)
	line("rise", "choir", 0, "d3:6 f3:2 e3:4 d3:4 | a3:12 -:4 | bb3:6 a3:2 g3:4 f3:4 | e3:12 -:4 | d3:6 f3:2 a3:4 d4:4 | c4:6 bb3:2 a3:8 | g3:6 bb3:2 d4:4 c#4:4 | a3:16", 0.28, 12)
	line("rise", "choir", 8, "f4:8 d4:4 bb3:4 | g4:8 d4:4 bb3:4 | a4:8 f4:4 d4:4 | e4:12 c#4:4 | f4:6 g4:2 a4:4 bb4:4 | c5:6 bb4:2 a4:4 g4:4 | a4:16 | a4:8 -:8", 0.25, 12)


## II. THE HOOK JAILER - "Chains of the Oubliette"
## Dragging and mechanical: E minor at 100 bpm with a lurching 3+3+2
## rhythm, clinking chains, a creeping chromatic cello line (the hook being
## reeled in) and a dark brass theme. Phase 2: snares, choir, racing strings.
func _jailer() -> void:
	setup(100, 16, 16, 2)
	var roots := ["e2", "e2", "f2", "e2", "e2", "e2", "c2", "b1", "a1", "a1", "e2", "e2", "f2", "f2", "b1", "b1"]
	var harmony := ["e3+g3+b3", "e3+g3+b3", "f3+a3+c4", "e3+g3+b3", "e3+g3+b3", "e3+g3+b3", "c3+e3+g3", "b2+d#3+f#3",
		"a2+c3+e3", "a2+c3+e3", "e3+g3+b3", "e3+g3+b3", "f3+a3+c4", "f3+a3+c4", "b2+d#3+f#3", "b2+d#3+f#3"]
	beat("main", "taiko", 0, 16, "X..x..x.X..x..x.", "e2", 0.9)
	beat("main", "chain", 0, 16, "..x...x...x...xx", "c6", 0.45)
	beat("main", "anvil", 0, 16, "X...............", "e4", 0.18)
	beat("main", "boom", 0, 1, "X", "e1", 0.8)
	beat("main", "boom", 8, 9, "X", "e1", 0.8)
	ostinato("main", "bass", 0, roots, "x..x..x.x..x..x.", 0.6)
	chords("main", "tremolo", 0, harmony, 0.12)
	line("main", "solo", 0, "e3:4 f3:4 e3:4 d#3:4 | e3:16 | f3:4 g3:4 f3:4 e3:4 | b2:16 | e3:4 f3:4 g3:4 a3:4 | b3:8 a3:4 g3:4 | c4:4 b3:4 a3:4 g3:4 | f#3:16", 0.38)
	line("main", "brass", 8, "a3:6 c4:2 b3:4 a3:4 | e4:12 -:4 | g4:6 f#4:2 e4:4 b3:4 | e4:16 | f4:6 e4:2 d4:4 c4:4 | a3:16 | b3:6 c4:2 d#4:4 f#4:4 | b4:16", 0.42)
	roll("main", 15, 8, 0.45)
	# --- the second phase
	beat("rise", "snare", 0, 16, "...X..X....X..XX", "c3", 0.5)
	beat("rise", "boom", 4, 5, "X", "e1", 0.7)
	beat("rise", "boom", 12, 13, "X", "e1", 0.7)
	ostinato("rise", "spic", 0, roots, "xxxoxxfxxxoxxfxo", 0.28)
	chords("rise", "choir", 0, harmony, 0.18)
	line("rise", "horn", 0, "e3:4 f3:4 e3:4 d#3:4 | e3:16 | f3:4 g3:4 f3:4 e3:4 | b2:16 | e3:4 f3:4 g3:4 a3:4 | b3:8 a3:4 g3:4 | c4:4 b3:4 a3:4 g3:4 | f#3:16", 0.35)


## III. THE STONE RHINO - "Stampede in the Quarry"
## A galloping charge: G minor in 6/8 at full speed. Taiko gallops, war
## horns call across the quarry, then the brass takes a heroic theme.
## Phase 2: snares and choir, the horns double.
func _rhino() -> void:
	setup(138, 12, 32, 3)
	var roots := ["g1", "g1", "eb2", "eb2", "f1", "f1", "d2", "d2", "g1", "g1", "eb2", "eb2", "c2", "c2", "d2", "d2",
		"eb2", "eb2", "f1", "f1", "g1", "g1", "d2", "d2", "eb2", "eb2", "f1", "f1", "d2", "d2", "d2", "d2"]
	var harmony := []
	var chord_of := {"g1": "g3+bb3+d4", "eb2": "eb3+g3+bb3", "f1": "f3+a3+c4", "d2": "d3+f#3+a3", "c2": "c3+eb3+g3"}
	for r in roots:
		harmony.append(chord_of[r])
	beat("main", "taiko", 0, 32, "X.x.x.X.x.x.", "g2", 0.9)
	beat("main", "tom", 0, 32, "...x.x...x.x", "d3", 0.45)
	for b in [0, 8, 16, 24]:
		beat("main", "boom", b, b + 1, "X", "g1", 0.85)
	ostinato("main", "bass", 0, roots, "x.x.o.x.x.o.", 0.55)
	ostinato("main", "spic", 0, roots, "xx.xx.xx.oo.", 0.25)
	line("main", "horn", 0, "g3:6 d4:6 | bb3:4 g3:2 d3:6 | eb4:6 d4:6 | c4:4 bb3:2 g3:6 | f3:6 c4:6 | a3:4 f3:2 c4:6 | d4:12 | f#3:6 a3:6", 0.5)
	line("main", "horn", 8, "g3:6 d4:6 | bb3:4 g3:2 d3:6 | eb4:6 d4:6 | c4:4 bb3:2 g3:6 | c4:6 eb4:6 | g4:12 | f#4:6 d4:6 | a3:12", 0.5)
	line("main", "brass", 16, "bb4:6 g4:6 | eb5:12 | c5:6 a4:6 | f4:12 | d5:6 bb4:6 | g4:6 bb4:6 | a4:12 | f#4:12 | g4:6 bb4:6 | eb5:6 d5:6 | c5:6 f5:6 | a4:12 | f#4:6 a4:6 | d5:12 | c5:6 a4:6 | f#4:12", 0.42)
	chords("main", "strings", 16, harmony.slice(16), 0.16)
	roll("main", 15, 6, 0.5)
	roll("main", 31, 6, 0.5)
	# --- the second phase
	beat("rise", "snare", 0, 32, "...x.....x.X", "c3", 0.5)
	chords("rise", "choir", 0, harmony, 0.17)
	line("rise", "brass", 0, "g3:6 d4:6 | bb3:4 g3:2 d3:6 | eb4:6 d4:6 | c4:4 bb3:2 g3:6 | f3:6 c4:6 | a3:4 f3:2 c4:6 | d4:12 | f#3:6 a3:6", 0.32, 12)
	line("rise", "brass", 8, "g3:6 d4:6 | bb3:4 g3:2 d3:6 | eb4:6 d4:6 | c4:4 bb3:2 g3:6 | c4:6 eb4:6 | g4:12 | f#4:6 d4:6 | a3:12", 0.32, 12)
	beat("rise", "taiko", 0, 32, "......X.x.x.", "d2", 0.5)


## IV. THE WIND ARCHER - "Wind over the Ruins"
## Light, fast and airy: A dorian at 152 bpm. Running harp arpeggios, a
## soaring flute, frame drum and shaker, gusts of wind between sections.
## Phase 2: taiko, strings and brass join: the wind becomes a storm.
func _archer() -> void:
	setup(152, 16, 24, 4)
	var harmony := ["a3+c4+e4", "g3+b3+d4", "d3+f#3+a3", "a3+c4+e4", "a3+c4+e4", "g3+b3+d4", "d3+f#3+a3", "e3+g3+b3",
		"c3+e3+g3", "d3+f#3+a3", "a3+c4+e4", "e3+g3+b3", "c3+e3+g3", "d3+f#3+a3", "e3+g3+b3", "e3+g3+b3",
		"a3+c4+e4", "g3+b3+d4", "d3+f#3+a3", "a3+c4+e4", "a3+c4+e4", "g3+b3+d4", "c3+e3+g3", "d3+f#3+a3"]
	var roots := roots_of(harmony)
	arp("main", "harp", 0, harmony, [0, 1, 2, 3, 4, 3, 2, 1, 0, 1, 2, 3, 5, 3, 2, 1], 0.3)
	beat("main", "frame", 0, 24, "X..x..x...x.x..x", "g3", 0.6)
	beat("main", "shaker", 0, 24, "x.xxx.xxx.xxx.xx", "c4", 0.25)
	for b in [0, 8, 16]:
		beat("main", "boom", b, b + 1, "X", "a1", 0.6)
	for b in [7, 15, 23]:
		line("main", "riser", b, "-:8 c4:8", 0.25)
	ostinato("main", "bass", 0, roots, "x..x..x.x..x..x.", 0.45)
	var theme := "e5:2 d5:2 e5:4 a4:4 b4:2 c5:2 | d5:6 b4:2 g4:8 | f#5:4 e5:2 d5:2 a4:8 | e5:6 d5:2 c5:4 b4:4 | a4:2 b4:2 c5:2 e5:2 a5:8 | g5:4 f#5:2 e5:2 d5:4 b4:4 | a5:4 f#5:4 d5:4 f#5:4 | e5:16"
	line("main", "flute", 0, theme, 0.45)
	line("main", "solo", 8, "c5:8 e5:4 g5:4 | f#5:8 a5:4 d5:4 | e5:4 c5:4 a4:8 | b4:8 g4:4 e4:4 | g5:8 e5:4 c5:4 | a5:8 f#5:4 d5:4 | g5:4 f#5:4 e5:4 b4:4 | e5:16", 0.32)
	chords("main", "strings", 8, harmony.slice(8, 16), 0.12)
	line("main", "flute", 16, theme.left(theme.rfind("| a5:4")) + "| e5:4 g5:4 c6:4 g5:4 | f#5:4 a5:4 d6:8", 0.45)
	# --- the second phase
	beat("rise", "taiko", 0, 24, "X...x.x.X...x.xx", "a2", 0.7)
	beat("rise", "snare", 0, 24, "....X.......X...", "c3", 0.35)
	ostinato("rise", "spic", 0, roots, "xxoxxoxxfxxoxxfx", 0.25)
	chords("rise", "strings", 0, harmony, 0.14)
	line("rise", "brass", 8, "c5:8 e5:4 g5:4 | f#5:8 a5:4 d5:4 | e5:4 c5:4 a4:8 | b4:8 g4:4 e4:4 | g5:8 e5:4 c5:4 | a5:8 f#5:4 d5:4 | g5:4 f#5:4 e5:4 b4:4 | e5:16", 0.25, -12)


## V. THE MIRROR DUELIST - "Toccata for a Mirror"
## A baroque duel in a cathedral: D harmonic minor, 120 bpm. Organ and
## harpsichord, a solo violin. His theme rises... then is answered by its
## own MIRROR IMAGE, falling. Then a fast toccata with the choir.
## Phase 2: timpani, brass, the choir joins from the start.
func _duelist() -> void:
	setup(120, 16, 24, 5)
	var harmony := ["d3+f3+a3", "g3+bb3+d4", "c3+e3+g3", "f3+a3+c4", "bb2+d3+f3", "e3+g3+bb3", "a2+c#3+e3", "d3+f3+a3"]
	harmony = harmony + harmony + ["d3+f3+a3", "c#3+e3+a3", "d3+f3+a3", "a2+c#3+e3", "bb2+d3+f3", "g3+bb3+d4", "a2+c#3+e3", "a2+c#3+e3"]
	var pedal := roots_of(harmony)
	arp("main", "harpsi", 0, harmony, [0, 1, 2, 3, 2, 1, 2, 1, 0, 1, 2, 3, 2, 1, 2, 1], 0.26)
	chords("main", "organ", 0, harmony, 0.11)
	ostinato("main", "organ", 0, pedal, "x---------------", 0.16)
	line("main", "solo", 0, "d5:4 f5:4 a5:4 d6:4 | bb5:4 g5:4 d5:4 bb4:4 | c5:4 e5:4 g5:4 c6:4 | a5:4 f5:4 c5:4 a4:4 | bb4:4 d5:4 f5:4 bb5:4 | g5:4 e5:4 bb4:4 g4:4 | a4:4 c#5:4 e5:4 g5:4 | f5:8 e5:4 d5:4", 0.4)
	# The mirror: the same theme, upside down.
	line("main", "solo", 8, "d6:4 a5:4 f5:4 d5:4 | g5:4 d5:4 bb4:4 g4:4 | c6:4 g5:4 e5:4 c5:4 | f5:4 c5:4 a4:4 f4:4 | bb5:4 f5:4 d5:4 bb4:4 | e5:4 bb4:4 g4:4 e4:4 | e5:4 c#5:4 a4:4 g4:4 | d5:16", 0.4)
	line("main", "solo", 16, "a5:2 g5:2 f5:2 e5:2 d5:2 e5:2 f5:2 a5:2 | g5:2 f5:2 e5:2 c#5:2 a4:2 c#5:2 e5:2 g5:2 | f5:2 e5:2 d5:2 a4:2 f4:2 a4:2 d5:2 f5:2 | e5:4 c#5:4 a4:8 | d6:8 bb5:4 f5:4 | g5:8 bb5:4 d6:4 | c#6:8 e6:4 a5:4 | a5:16", 0.4)
	chords("main", "choir", 16, harmony.slice(16), 0.17)
	beat("main", "boom", 16, 17, "X", "d1", 0.8)
	beat("main", "taiko", 16, 24, "X.......x.......", "d2", 0.6)
	# --- the second phase
	beat("rise", "taiko", 0, 24, "X.......x...x...", "d2", 0.7)
	beat("rise", "snare", 0, 24, "....X.......X..x", "c3", 0.35)
	chords("rise", "choir", 0, harmony.slice(0, 16), 0.15)
	line("rise", "brass", 0, "d4:4 f4:4 a4:4 d5:4 | bb4:4 g4:4 d4:4 bb3:4 | c4:4 e4:4 g4:4 c5:4 | a4:4 f4:4 c4:4 a3:4 | bb3:4 d4:4 f4:4 bb4:4 | g4:4 e4:4 bb3:4 g3:4 | a3:4 c#4:4 e4:4 g4:4 | f4:8 e4:4 d4:4", 0.28)
	beat("rise", "boom", 0, 1, "X", "d1", 0.6)
	beat("rise", "boom", 8, 9, "X", "d1", 0.6)


## VI. THE BLOOD MONK - "Rain of Fists"
## Fists like rain: a Japanese-style scale on E at a furious 168 bpm.
## A taiko ensemble pounds without rest, a shamisen snaps out its pattern,
## monks chant low, and a shakuhachi flute wails over it all.
## Phase 2: the small high drums rattle in 16ths, the chant climbs.
func _monk() -> void:
	setup(168, 16, 32, 6)
	var cycle := ["e2", "e2", "f2", "e2", "e2", "e2", "c2", "b1"]
	var roots := cycle + cycle + cycle + cycle
	var shapes := {"e2": "e3+b3+e4", "f2": "f3+c4+e4", "c2": "c3+a3+e4", "b1": "b2+f3+b3"}
	var harmony := []
	for r in roots:
		harmony.append(shapes[r])
	beat("main", "taiko", 0, 32, "X.x.X.xxX.x.Xxxx", "e2", 0.85)
	beat("main", "tom", 0, 32, "..x...x...x.x.x.", "b2", 0.45)
	for b in [0, 8, 16, 24]:
		beat("main", "boom", b, b + 1, "X", "e1", 0.8)
	arp("main", "shamisen", 0, harmony, [0, 2, 1, 2, 0, 2, 3, 2], 0.42)
	ostinato("main", "bass", 0, roots, "x.....x.x.....x.", 0.5)
	chords("main", "ooh", 0, ["e2+b2", "e2+b2", "f2+c3", "e2+b2", "e2+b2", "e2+b2", "c2+g2", "b1+f#2"], 0.28, 4)
	line("main", "shaku", 8, "e5:8 f5:4 e5:4 | b4:16 | c5:6 b4:2 a4:4 f4:4 | e4:16 | a4:4 b4:4 c5:8 | b4:4 a4:4 f4:8 | e5:12 f5:4 | e5:16", 0.42)
	line("main", "shaku", 16, "b5:8 c6:4 b5:4 | a5:16 | f5:6 e5:2 c5:4 b4:4 | e5:16 | c6:8 b5:4 a5:4 | f5:8 e5:8 | c5:4 b4:4 a4:4 f4:4 | e4:16", 0.42)
	arp("main", "koto", 24, harmony.slice(24), [0, 1, 2, 3, 4, 5, 4, 3, 2, 3, 4, 5, 6, 5, 4, 3], 0.25)
	roll("main", 23, 8, 0.5)
	# --- the second phase
	beat("rise", "frame", 0, 32, "xoxoxoxoxoxoxoxo", "e4", 0.35)
	beat("rise", "taiko", 0, 32, "....X.......X...", "b1", 0.6)
	chords("rise", "ooh", 0, ["e3+b3", "e3+b3", "f3+c4", "e3+b3", "e3+b3", "e3+b3", "c3+g3", "b2+f#3"], 0.22, 4)
	line("rise", "brass", 16, "b4:8 c5:4 b4:4 | a4:16 | f4:6 e4:2 c4:4 b3:4 | e4:16 | c5:8 b4:4 a4:4 | f4:8 e4:8 | c4:4 b3:4 a3:4 f3:4 | e3:16", 0.25)


## VII. THE FROST WIDOW - "Waltz on Black Ice"
## A dark waltz on a frozen lake: F# minor in 3/4. A music-box celesta
## melody over pizzicato "oom-pah-pah", shivering tremolo strings, a solo
## violin, a ghostly choir. Phase 2: timpani and a full choir: the dance
## turns violent.
func _widow() -> void:
	setup(108, 12, 24, 7)
	var harmony := ["f#3+a3+c#4", "f#3+a3+c#4", "d3+f#3+a3", "c#3+e#3+g#3", "b2+d3+f#3", "f#3+a3+c#4", "g#2+b2+d3", "f#3+a3+c#4",
		"d3+f#3+a3", "e3+g#3+b3", "a2+c#3+e3", "f#3+a3+c#4", "b2+d3+f#3", "c#3+e#3+g#3", "f#3+a3+c#4", "c#3+e#3+g#3"]
	harmony = harmony + harmony.slice(0, 8)
	var roots := roots_of(harmony)
	ostinato("main", "bass", 0, roots, "x-----------", 0.5)
	arp("main", "harp", 0, harmony, [-1, 0, 1, 2, -1, -1, 1, 2, 3, -1, -1, -1], 0.22, 3.0)
	chords("main", "tremolo", 0, harmony, 0.07)
	for b in [0, 8, 16]:
		beat("main", "boom", b, b + 1, "X", "f#1", 0.75)
	var theme := "c#6:6 b5:2 a5:4 | f#5:12 | a5:6 g#5:2 f#5:4 | e#5:8 c#5:4 | d5:6 e5:2 f#5:4 | c#5:12 | b4:4 d5:4 g#5:4 | f#5:12"
	line("main", "celesta", 0, theme, 0.45)
	line("main", "solo", 8, "f#5:8 a5:4 | g#5:8 b5:4 | a5:6 e5:2 c#5:4 | f#5:12 | d5:6 f#5:2 b5:4 | e#5:8 g#5:4 | a5:6 g#5:2 f#5:4 | c#5:8 e#5:4", 0.36)
	line("main", "celesta", 16, theme, 0.45)
	line("main", "ooh", 16, theme, 0.2, -12)
	beat("main", "shaker", 0, 24, "..x...x...x.", "c4", 0.12)
	# --- the second phase
	beat("rise", "taiko", 0, 24, "X...x...x...", "f#2", 0.65)
	beat("rise", "snare", 0, 24, "....x...x..x", "c3", 0.3)
	chords("rise", "choir", 0, harmony, 0.16)
	arp("rise", "celesta", 0, harmony, [3, 4, 5, 6, 5, 4, 3, 4, 5, 6, 7, 6], 0.13)
	line("rise", "brass", 8, "f#4:8 a4:4 | g#4:8 b4:4 | a4:6 e4:2 c#4:4 | f#4:12 | d4:6 f#4:2 b4:4 | e#4:8 g#4:4 | a4:6 g#4:2 f#4:4 | c#4:8 e#4:4", 0.25)


## VIII. THE STORM SHAMAN - "The Storm Gathers"
## A ritual under a storm: C minor pentatonic at 116 bpm. Tribal drums, a
## buzzing didgeridoo drone, a low chant answered by a high choir, then
## the brass breaks through. Thunder rolls between the phrases.
## Phase 2: thunder every few bars, pounding taiko, the choir never stops.
func _shaman() -> void:
	setup(116, 16, 20, 8)
	line("main", "drone", 0, "c2:64 c2:64 c2:64 c2:64 c2:64", 0.35)
	beat("main", "tom", 0, 20, "X..x..x.x.x.x..x", "c3", 0.6)
	beat("main", "tom", 0, 20, "......x.......x.", "g2", 0.5)
	beat("main", "taiko", 0, 20, "X.......X.......", "c2", 0.8)
	beat("main", "shaker", 0, 20, "x.x.x.x.x.x.x.x.", "c4", 0.18)
	beat("main", "thunder", 0, 1, "X", "c2", 0.55)
	beat("main", "thunder", 12, 13, "X", "c2", 0.55)
	line("main", "ooh", 4, "c3:4 c3:2 eb3:2 f3:8 | g3:4 f3:4 eb3:4 c3:4 | bb2:8 c3:8 | c3:16", 0.42)
	line("main", "choir", 8, "g4:4 g4:2 bb4:2 c5:8 | eb5:4 c5:4 bb4:4 g4:4 | f4:8 g4:8 | c5:16", 0.36)
	var harmony := ["c3+eb3+g3", "ab2+c3+eb3", "bb2+d3+f3", "c3+eb3+g3", "ab2+c3+eb3", "bb2+d3+f3", "g2+c3+d3", "c3+eb3+g3"]
	chords("main", "strings", 12, harmony, 0.16)
	ostinato("main", "bass", 12, ["c2", "ab1", "bb1", "c2", "ab1", "bb1", "g1", "c2"], "x-..x-..x-..x-x-", 0.5)
	line("main", "brass", 12, "c5:8 g4:8 | eb5:8 c5:8 | f5:8 d5:8 | g5:16 | ab5:8 eb5:8 | f5:6 g5:2 f5:4 d5:4 | g5:16 | c5:16", 0.42)
	beat("main", "boom", 12, 13, "X", "c1", 0.85)
	line("main", "riser", 11, "-:8 c4:8", 0.3)
	# --- the second phase
	for b in [4, 8, 16]:
		beat("rise", "thunder", b, b + 1, "X", "c2", 0.5)
	beat("rise", "taiko", 0, 20, "X.x...x.X.x.x.xx", "c2", 0.6)
	chords("rise", "choir", 0, ["c3+g3", "c3+g3", "c3+g3", "c3+g3"], 0.18, 3)
	line("rise", "brass", 0, "c4:4 c4:2 eb4:2 f4:8 | g4:4 f4:4 eb4:4 c4:4 | bb3:8 c4:8 | c4:16 | g4:4 g4:2 bb4:2 c5:8 | eb5:4 c5:4 bb4:4 g4:4 | f4:8 g4:8 | c5:16", 0.26, -12)
	chords("rise", "choir", 12, harmony, 0.16)


## IX. THE GRAVE REAPER - "Every Swing Echoes"
## A funeral march in a crypt: B minor, slow, 76 bpm. Bells toll every bar,
## a heartbeat drum, an organ and a choir of the dead. EVERY phrase has a
## ghost: each melody note comes back a beat and a half later, an octave
## higher, quieter: an echo, like his ghostly second swing.
## Phase 2: the march becomes a charge: driving taiko, strings, brass.
func _reaper() -> void:
	setup(76, 16, 16, 9)
	var harmony := ["b2+d3+f#3", "b2+d3+f#3", "g2+b2+d3", "f#2+a#2+c#3", "b2+d3+f#3", "e2+g2+b2", "f#2+a#2+c#3", "f#2+a#2+c#3",
		"g2+b2+d3", "a2+c#3+e3", "d3+f#3+a3", "b2+d3+f#3", "e3+g3+b3", "g2+b2+d3", "f#2+a#2+c#3", "f#2+a#2+c#3"]
	var roots := roots_of(harmony)
	beat("main", "bell", 0, 16, "X...............", "b3", 0.35)
	beat("main", "taiko", 0, 16, "X..x............", "b1", 0.75)
	beat("main", "boom", 0, 1, "X", "b0", 0.8)
	beat("main", "boom", 8, 9, "X", "b0", 0.8)
	chords("main", "organ", 0, harmony, 0.09)
	chords("main", "ooh", 0, harmony, 0.13)
	ostinato("main", "bass", 0, roots, "x-------x-------", 0.45)
	var a := "b3:12 c#4:2 d4:2 | f#4:8 e4:4 d4:4 | g4:8 f#4:4 e4:4 | f#4:12 -:4 | b4:6 a4:2 f#4:4 d4:4 | g4:8 e4:4 b3:4 | c#4:4 e4:4 a#3:8 | f#3:16"
	var b := "d5:8 b4:4 g4:4 | e5:8 c#5:4 a4:4 | f#5:8 d5:4 a4:4 | b4:16 | g5:8 e5:4 b4:4 | d5:8 b4:4 g4:4 | c#5:6 d5:2 e5:4 a#4:4 | f#4:16"
	line("main", "solo", 0, a, 0.42)
	line("main", "solo", 0.375, a, 0.17, 12)      # the echo: 6 sixteenths later
	line("main", "choir", 8, b, 0.34)
	line("main", "celesta", 8.375, b, 0.2, 12)    # ...and its echo
	roll("main", 15, 8, 0.4)
	# --- the second phase
	beat("rise", "taiko", 0, 16, "X...x...X...x.x.", "b1", 0.65)
	beat("rise", "snare", 0, 16, "....X.......X..x", "c3", 0.35)
	ostinato("rise", "spic", 0, roots, "xxoxxxoxxxoxxfxo", 0.3)
	line("rise", "brass", 8, b, 0.26, -12)
	beat("rise", "bell", 0, 16, "........X.......", "f#4", 0.2)


## X. THE VEILED FOX - "Behind You"
## A hunt in a dead forest: a Japanese hirajoshi scale on A at 138 bpm.
## The taiko hits OFF the beat, where you don't expect it. Koto and a
## bending shakuhachi. Every eighth bar the music VANISHES for a moment...
## then one hit from nowhere (that's when he strikes from behind).
## Phase 2: rattling drums, a choir, booms on the hits from nowhere.
func _fox() -> void:
	setup(138, 16, 24, 10)
	var cycle := ["a3+e4+b4", "f3+c4+e4", "a3+e4+b4", "e3+b3+f4", "a3+e4+b4", "f3+c4+e4", "e3+b3+f4", "e3+b3+f4"]
	var harmony := cycle + cycle + cycle
	var roots := roots_of(harmony)
	for section in [0, 8, 16]:
		# Seven and a half bars of hunting...
		beat("main", "taiko", section, section + 7, "..X...x.X..x..x.", "a1", 0.85)
		beat("main", "frame", section, section + 7, "x.x..x.x.x..x.x.", "e3", 0.35)
		arp("main", "koto", section, harmony.slice(section, section + 7), [0, 2, 1, -1, 0, 2, 1, 3, 0, 2, 1, -1, 4, 3, 2, 1], 0.3)
		ostinato("main", "bass", section, roots.slice(section, section + 7), "x..x....x..x..x.", 0.45)
		beat("main", "taiko", section + 7, section + 8, "X...X...........", "a1", 0.85)
		# ...then silence, and a hit from behind.
		beat("main", "taiko", section + 7, section + 8, "...............X", "e2", 1.0)
		beat("main", "anvil", section + 7, section + 8, "...............X", "e5", 0.25)
	chords("main", "strings", 0, harmony, 0.07)
	line("main", "shaku", 0, "a4:6 b4:2 c5:8 | e5:4 c5:4 b4:8 | a4:4 b4:4 e5:4 f5:4 | e5:16 | c5:6 b4:2 a4:4 e4:4 | f4:8 e4:8 | b4:6 c5:2 b4:4 f4:4 | e4:8 -:8", 0.42)
	line("main", "koto", 8, "e5:4 f5:4 e5:4 c5:4 | a5:8 f5:8 | e5:4 c5:4 b4:4 a4:4 | b4:16 | c6:4 b5:4 a5:4 e5:4 | f5:8 c5:8 | b4:4 c5:4 e5:4 f5:4 | e5:8 -:8", 0.4)
	line("main", "shaku", 16, "a5:16 | f5:16 | e5:16 | b4:8 -:8 | a5:16 | c6:16 | b5:16 | e5:8 -:8", 0.38)
	chords("main", "ooh", 16, harmony.slice(16, 23), 0.14)
	# --- the second phase
	for section in [0, 8, 16]:
		beat("rise", "frame", section, section + 7, "xoxoxoxoxoxoxoxo", "a4", 0.3)
		beat("rise", "snare", section, section + 7, "....X.......X...", "c3", 0.3)
		beat("rise", "boom", section + 7, section + 8, "...............X", "a1", 0.7)
	chords("rise", "choir", 0, harmony.slice(0, 7), 0.15)
	chords("rise", "choir", 8, harmony.slice(8, 15), 0.15)
	line("rise", "brass", 8, "e4:4 f4:4 e4:4 c4:4 | a4:8 f4:8 | e4:4 c4:4 b3:4 a3:4 | b3:16 | c5:4 b4:4 a4:4 e4:4 | f4:8 c4:8 | b3:4 c4:4 e4:4 f4:4 | e4:8 -:8", 0.25)


## XI. THE BELL TOLLER - "The Last Toll"
## The final boss: majestic and terrible. C minor at a slow, enormous
## 72 bpm. A GIANT BELL tolls every bar, a full organ, a full choir, brass
## and timpani. Phase 2: the bell tolls twice as often, drums race, the
## choir climbs to the top of its range. Everything at once.
func _toller() -> void:
	setup(72, 16, 16, 11)
	var harmony := ["c3+eb3+g3", "ab2+c3+eb3", "f2+ab2+c3", "g2+b2+d3", "c3+eb3+g3", "ab2+c3+eb3", "db3+f3+ab3", "g2+b2+d3",
		"ab2+c3+eb3", "bb2+d3+f3", "eb3+g3+bb3", "c3+eb3+g3", "f3+ab3+c4", "db3+f3+ab3", "g2+b2+d3", "g2+b2+d3"]
	var roots := roots_of(harmony)
	beat("main", "bell", 0, 16, "X...............", "c3", 0.5)
	beat("main", "taiko", 0, 16, "X.......X.......", "c2", 0.8)
	beat("main", "boom", 0, 1, "X", "c1", 0.9)
	beat("main", "boom", 8, 9, "X", "c1", 0.9)
	chords("main", "organ", 0, harmony, 0.1)
	chords("main", "choir", 0, harmony, 0.15)
	ostinato("main", "bass", 0, roots, "x-----x-x-----x-", 0.5)
	line("main", "brass", 0, "c4:8 eb4:4 g4:4 | ab4:12 g4:4 | f4:8 ab4:4 c5:4 | b3:8 d4:4 g4:4 | c5:6 bb4:2 g4:4 eb4:4 | ab4:8 c5:4 eb5:4 | db5:8 ab4:4 f4:4 | d5:8 b4:8", 0.4)
	line("main", "choir", 8, "c5:8 eb5:8 | d5:8 f5:8 | g5:12 eb5:4 | c5:16 | ab5:8 f5:4 c5:4 | ab5:8 f5:8 | g5:16 | g5:8 b4:8", 0.38)
	line("main", "horn", 8, "c4:8 eb4:8 | d4:8 f4:8 | g4:12 eb4:4 | c4:16 | ab4:8 f4:4 c4:4 | ab4:8 f4:8 | g4:16 | g4:8 b3:8", 0.3)
	roll("main", 7, 8, 0.45)
	roll("main", 15, 4, 0.55)
	# --- the second phase
	beat("rise", "bell", 0, 16, "........X.......", "g3", 0.35)
	beat("rise", "taiko", 0, 16, "X..xX..xX.xxX.xx", "c2", 0.6)
	beat("rise", "snare", 0, 16, "....X.......X.X.", "c3", 0.4)
	ostinato("rise", "spic", 0, roots, "xxoxxoxxoxxoxxfo", 0.3)
	line("rise", "choir", 0, "c4:8 eb4:4 g4:4 | ab4:12 g4:4 | f4:8 ab4:4 c5:4 | b3:8 d4:4 g4:4 | c5:6 bb4:2 g4:4 eb4:4 | ab4:8 c5:4 eb5:4 | db5:8 ab4:4 f4:4 | d5:8 b4:8", 0.3, 12)
	line("rise", "brass", 8, "c5:8 eb5:8 | d5:8 f5:8 | g5:12 eb5:4 | c5:16 | ab5:8 f5:4 c5:4 | ab5:8 f5:8 | g5:16 | g5:8 b4:8", 0.25, -12)


## THE MAIN MENU - "Ash on the Wind"
## Quiet before the climb: D minor at a slow 70 bpm. A low drone, a koto
## picking a slow broken chord, a lone shakuhachi, a soft choir far away,
## a temple bell now and then. (The second layer is never used in the menu.)
func _menu() -> void:
	setup(70, 16, 16, 12)
	var harmony := ["d3+a3+f4", "d3+a3+f4", "bb2+f3+d4", "c3+g3+e4", "d3+a3+f4", "g2+d3+bb3", "a2+e3+c#4", "a2+e3+c#4",
		"bb2+f3+d4", "f2+c3+a3", "g2+d3+bb3", "d3+a3+f4", "bb2+f3+d4", "c3+g3+e4", "a2+e3+c#4", "d3+a3+f4"]
	line("main", "drone", 0, "d2:64 d2:64 d2:64 d2:64", 0.3)
	chords("main", "ooh", 0, harmony, 0.12)
	arp("main", "koto", 0, harmony, [0, -1, 1, -1, 2, -1, 1, -1, 0, -1, 2, -1, 3, -1, 2, -1], 0.3)
	beat("main", "boom", 0, 1, "X", "d1", 0.45)
	beat("main", "boom", 8, 9, "X", "d1", 0.45)
	for b in [3, 7, 11, 15]:
		beat("main", "bell", b, b + 1, "........X.......", "d4", 0.16)
	line("main", "shaku", 2, "a4:8 f4:4 e4:4 | d4:16 | -:16 | e4:6 f4:2 g4:4 a4:4 | c#5:12 a4:4 | -:16", 0.4)
	line("main", "shaku", 10, "d5:8 c5:4 a4:4 | f4:12 g4:4 | a4:6 g4:2 f4:4 e4:4 | c#4:8 e4:4 a4:4 | d4:16 | -:16", 0.4)
	beat("main", "frame", 8, 16, "x.......x...x...", "d3", 0.18)
	# The unused second layer: soft strings, so it is never empty.
	chords("rise", "strings", 0, harmony, 0.1)


## XII. THE HOLLOW RONIN (the secret fight) - "Duel with a Shadow"
## The menu's own song ("Ash on the Wind"), turned dark: D minor at 100 bpm.
## A lone shakuhachi and a koto answer each other like two blades testing;
## then the taiko and the choir come in. Phase 2: everything at once, faster
## drums, brass doubling the flute: the shadow stops holding back.
func _ronin() -> void:
	setup(100, 16, 24, 12)
	var harmony := ["d3+a3+f4", "d3+a3+f4", "bb2+f3+d4", "c3+g3+e4", "d3+a3+f4", "g2+d3+bb3", "a2+e3+c#4", "a2+e3+c#4"]
	harmony = harmony + harmony + ["g2+d3+bb3", "a2+e3+c4", "f2+c3+a3", "e2+b2+g3", "d3+a3+f4", "bb2+f3+d4", "a2+e3+c#4", "d3+a3+d4"]
	var roots := roots_of(harmony)
	ostinato("main", "bass", 0, roots, "x.......x...x...", 0.4)
	chords("main", "ooh", 0, harmony, 0.18)
	arp("main", "koto", 0, harmony, [0, 2, 1, 2, 0, 2, 1, 2, 0, 2, 1, 2, 3, 2, 1, 2], 0.3)
	line("main", "shaku", 0, "d5:8 f5:4 e5:4 | d5:16 | f5:6 g5:2 a5:4 c6:4 | bb5:8 a5:8 | d5:8 f5:4 a5:4 | g5:12 f5:4 | e5:4 f5:4 g5:4 e5:4 | d5:16", 0.42)
	line("main", "shaku", 8, "a5:8 c6:4 bb5:4 | a5:16 | f5:6 g5:2 a5:4 d6:4 | c6:8 bb5:8 | a5:4 g5:4 f5:4 d5:4 | bb4:12 d5:4 | c#5:4 e5:4 a5:4 c#6:4 | d6:16", 0.42)
	beat("main", "taiko", 8, 24, "X.......x.....x.", "d2", 0.7)
	beat("main", "tom", 8, 24, "....x.......x.x.", "a2", 0.35)
	line("main", "solo", 16, "bb5:4 a5:4 g5:4 d5:4 | c6:4 bb5:4 a5:4 e5:4 | a5:4 g5:4 f5:4 c5:4 | g5:8 e5:8 | f5:4 e5:4 d5:4 a4:4 | bb4:4 d5:4 f5:4 bb5:4 | a5:8 c#6:8 | d6:16", 0.36)
	chords("main", "choir", 16, harmony.slice(16), 0.2)
	for b in [0, 8, 16]:
		beat("main", "boom", b, b + 1, "X", "d1", 0.8)
	roll("main", 15, 8, 0.5)
	# --- the second phase
	beat("rise", "taiko", 0, 24, "X...x...X...x.x.", "d2", 0.7)
	beat("rise", "snare", 0, 24, "....X.......X..x", "c3", 0.3)
	beat("rise", "frame", 0, 24, "xoxoxoxoxoxoxoxo", "d4", 0.25)
	chords("rise", "choir", 0, harmony.slice(0, 16), 0.16)
	line("rise", "brass", 0, "d4:8 f4:4 e4:4 | d4:16 | f4:6 g4:2 a4:4 c5:4 | bb4:8 a4:8 | d4:8 f4:4 a4:4 | g4:12 f4:4 | e4:4 f4:4 g4:4 e4:4 | d4:16", 0.26)


## A HALL REVERB for a whole stem: three echoing delay lines feed the middle,
## two others (different lengths) feed the side, so the echo surrounds you.
## The loop wraps: the delay lines are first filled with the END of the loop,
## so the echo carries over the loop point.
func _hall(mid: PackedFloat32Array, side: PackedFloat32Array) -> void:
	if stop.now or length < RATE:
		return
	var wet_mid := PackedFloat32Array()
	wet_mid.resize(length)
	wet_mid.fill(0.0)
	var wet_side := PackedFloat32Array()
	wet_side.resize(length)
	wet_side.fill(0.0)
	_comb(mid, wet_mid, int(0.0437 * RATE), 0.80, 1.0)
	_comb(mid, wet_mid, int(0.0531 * RATE), 0.78, 1.0)
	_comb(mid, wet_mid, int(0.0617 * RATE), 0.76, 1.0)
	_comb(mid, wet_side, int(0.0473 * RATE), 0.79, 1.0)
	_comb(mid, wet_side, int(0.0571 * RATE), 0.77, -1.0)
	for i in length:
		mid[i] += wet_mid[i] * 0.055
		side[i] += wet_side[i] * 0.07


func _comb(src: PackedFloat32Array, dst: PackedFloat32Array, delay: int, feedback: float, sign_k: float) -> void:
	var line := PackedFloat32Array()
	line.resize(delay)
	line.fill(0.0)
	var pos: int = 0
	var damp: float = 0.0
	var warm: int = mini(int(1.5 * RATE), length)   # prime with the loop's end
	for i in range(length - warm, length):
		var echoed: float = line[pos]
		damp += 0.4 * (echoed - damp)
		line[pos] = src[i] + damp * feedback
		pos += 1
		if pos == delay:
			pos = 0
	for i in length:
		var echoed: float = line[pos]
		damp += 0.4 * (echoed - damp)
		line[pos] = src[i] + damp * feedback
		dst[i] += echoed * sign_k
		pos += 1
		if pos == delay:
			pos = 0
