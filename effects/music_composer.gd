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
	"hat": 0.4, "shaker": -0.4, "tom": -0.25, "frame": 0.3, "anvil": 0.2, "chain": -0.3,
	"cello": -0.12, "low": 0.15, "tuba": 0.2, "knell": 0.35, "scrape": -0.4}
const WIDE := {"strings": 0.55, "choir": 0.6, "ooh": 0.55, "organ": 0.45, "drone": 0.5, "tremolo": 0.4, "thunder": 0.5, "riser": 0.4, "roll": 0.3,
	"monks": 0.6, "requiem": 0.65, "cello": 0.35, "toll": 0.35, "scrape": 0.5}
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
	"rhino": ["The Quarry of the Dead", "_rhino"],
	"archer": ["Wind over the Ruins", "_archer"],
	"duelist": ["Requiem for a Mirror", "_duelist"],
	"monk": ["Vespers of Blood", "_monk"],
	"widow": ["Waltz on Black Ice", "_widow"],
	"shaman": ["The Storm Gathers", "_shaman"],
	"reaper": ["Every Swing Echoes", "_reaper"],
	"fox": ["Behind You", "_fox"],
	"toller": ["The Last Toll", "_toller"],
	"ronin": ["Duel with a Shadow", "_ronin"],   # the secret fight
	"black_sun": ["The Sun Went Out", "_black_sun"],   # the end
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
	if not instr in ["taiko", "boom", "tom", "snare", "roll", "hat", "shaker", "frame", "anvil", "chain", "thunder", "riser", "gran", "toll", "knell"]:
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
		"gran":    out = _drum(f, 1.7, 2.7, 0.7, 0.5, 0.05)     # the great drum: soft, deep, slow to die
		# --- METAL: inharmonic partials = clangs and bells.
		"anvil":   out = _partials(f, 1.1, [1.0, 2.76, 5.4, 8.93], [1.0, 0.55, 0.35, 0.2], [4.0, 6.0, 9.0, 13.0], 0.5)
		"chain":   out = _chain(f)
		"bell":    out = _partials(f, 4.5, [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166],
				[0.7, 1.0, 0.55, 0.45, 0.45, 0.28, 0.22, 0.18, 0.1], [0.45, 0.8, 1.0, 1.2, 1.5, 2.0, 2.2, 2.6, 3.4], 0.3)
		"toll":    out = _partials(f, 9.0, [0.5, 1.0, 1.19, 1.5, 2.0, 2.51, 2.66, 3.01, 4.1, 5.4],
				[0.8, 1.0, 0.6, 0.4, 0.55, 0.3, 0.26, 0.2, 0.14, 0.1], [0.28, 0.4, 0.5, 0.62, 0.8, 1.1, 1.3, 1.6, 2.3, 3.2], 0.35)
		"knell":   out = _partials(f, 5.0, [0.5, 1.0, 1.2, 1.51, 2.0, 2.74], [0.5, 1.0, 0.5, 0.35, 0.3, 0.15], [0.6, 0.7, 0.9, 1.2, 1.7, 2.6], 0.12)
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
		# (low strings, and voices)
		"cello":   out = _sustain(instr, f, m, dur, 0.16, 0.5, 0.95)
		"contra":  out = _sustain(instr, f, m, dur, 0.09, 0.4, 0.85)
		"low":     out = _low_bow(f)
		"tuba":    out = _sustain(instr, f, m, dur, 0.09, 0.35, 0.85)
		"monks":   out = _sustain(instr, f, m, dur, 0.5, 0.9, 1.0)
		"requiem": out = _sustain(instr, f, m, dur, 0.45, 1.1, 1.0)
		"scrape":  out = _scrape(f, dur)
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


## Low strings, short and rough: the march under a second phase.
func _low_bow(f: float) -> PackedFloat32Array:
	var n := int(0.34 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var table := _saw_table(f, 1.25)
	var lp := 0.0
	for v in 3:
		var inc := f * (1.0 + (v - 1) * 0.005) / RATE
		var phase := rng.randf()
		for i in n:
			var t := float(i) / RATE
			out[i] += table[int(phase * TABLE)] * minf(t / 0.009, 1.0) * exp(-t * 9.0) * 0.5
			phase += inc
			if phase >= 1.0:
				phase -= 1.0
	for i in n:   # rosin
		lp += 0.3 * (_noise[(i * 3) % NOISE] - lp)
		out[i] += lp * 0.16 * exp(-float(i) / RATE * 30.0)
	return out


## A bow drawn over the edge of a dead bell: tones that do not belong together.
func _scrape(f: float, dur: float) -> PackedFloat32Array:
	var n := int((dur + 1.0) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for r in [[1.0, 1.0], [1.007, 0.8], [1.47, 0.55], [2.09, 0.4], [2.105, 0.35], [2.76, 0.2]]:
		var phase := rng.randf()
		var beat_at := rng.randf()
		var inc: float = f * r[0] / RATE
		var slow: float = rng.randf_range(0.11, 0.3) / RATE
		for i in n:
			var p := float(i) / n
			out[i] += _sine[int(phase * TABLE)] * r[1] * sin(p * PI) * (0.6 + 0.4 * _sine[int(beat_at * TABLE)]) * 0.5
			phase += inc
			if phase >= 1.0: phase -= 1.0
			beat_at += slow
			if beat_at >= 1.0: beat_at -= 1.0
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
		"cello":
			_voices(out, _saw_table(f, 1.4), f, [-8.0, -2.0, 5.0], 4.6, 0.0045)
			_lowpass(out, 0.24)
		"contra":
			_voices(out, _saw_table(f, 1.3), f, [-4.0, 4.0], 3.5, 0.002)
			_lowpass(out, clampf(f * 11.0 / RATE, 0.05, 0.3))
		"tuba":
			_voices(out, _saw_table(f, 1.75), f, [-6.0, 0.0, 6.0], 3.6, 0.0015)
			_lowpass(out, 0.3)
		"monks":   # old men, low in the chest
			_voices(out, _vowel_table(f, m, [410.0, 760.0, 2300.0]), f, [-14.0, -5.0, 3.0, 11.0], 3.6, 0.004)
			_voices(out, _vowel_table(f, m, [300.0, 640.0, 2100.0]), f * 0.5, [4.0], 3.0, 0.003)
			_lowpass(out, 0.3)
		"requiem":
			_voices(out, _vowel_table(f, m, [620.0, 1020.0, 2600.0]), f, [-15.0, -7.0, 0.0, 6.0, 14.0], 4.4, 0.006)
			_lowpass(out, 0.42)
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
# Music for a dead world: low strings, slow choirs, great bells, and a drum
# far down like a heart that won't stop. The first layer mourns; the second
# (he rose again) marches. Hardly anything is bright, nothing is happy.

## The slow drum under most themes: thud-thud ... thud-thud ...
func _heart(layer: String, from: int, to: int, note: String, vol: float = 0.8) -> void:
	beat(layer, "gran", from, to, "X.o.....x.......", note, vol)


## I. THE IRON WARDEN - "Forge of the Iron Warden"
## D minor, 66 bpm. The forge is cold: one anvil still rings, far away. Low
## strings drag his theme like a sword over stone, monks hold the chord.
## Risen: the hammers start again.
func _warden() -> void:
	setup(66, 16, 16, 1)
	var harmony := ["d2+a2+f3", "d2+a2+f3", "bb1+f2+d3", "a1+e2+c#3", "d2+a2+f3", "g1+d2+bb2", "eb2+bb2+g3", "a1+e2+c#3",
		"bb1+f2+d3", "g1+d2+bb2", "d2+a2+f3", "a1+e2+c#3", "bb1+f2+d3", "eb2+bb2+g3", "a1+e2+c#3", "a1+e2+c#3"]
	var roots := roots_of(harmony)
	chords("main", "monks", 0, harmony, 0.2)
	ostinato("main", "contra", 0, roots, "x-------x---x---", 0.42)
	_heart("main", 0, 16, "d1")
	beat("main", "anvil", 0, 16, "............X...", "d4", 0.16)
	beat("main", "toll", 0, 1, "X", "d2", 0.42)
	beat("main", "toll", 8, 9, "X", "d2", 0.42)
	var theme := "d3:6 f3:2 e3:4 d3:4 | a3:12 g3:4 | bb3:6 a3:2 g3:4 f3:4 | e3:16 | d3:6 f3:2 a3:4 d4:4 | bb3:12 a3:4 | g3:8 eb3:8 | c#3:16"
	line("main", "cello", 0, theme, 0.42)
	line("main", "requiem", 8, "f4:12 d4:4 | g4:12 d4:4 | a4:8 f4:8 | e4:16 | f4:8 bb4:8 | g4:12 bb4:4 | a4:16 | a4:8 c#4:8", 0.26)
	line("main", "cello", 8, "bb2:8 d3:8 | g2:8 bb2:8 | d3:12 f3:4 | c#3:16 | d3:8 f3:8 | eb3:8 g3:8 | e3:16 | c#3:16", 0.36)
	# --- he rose: the hammers
	beat("rise", "taiko", 0, 16, "X.....x.X...x.x.", "d2", 0.8)
	beat("rise", "anvil", 0, 16, "....X.......X...", "a4", 0.18)
	ostinato("rise", "low", 0, roots, "x.xxx.xxx.xxx.fx", 0.4)
	line("rise", "requiem", 0, theme, 0.24, 12)
	line("rise", "tuba", 0, theme, 0.32, -12)
	line("rise", "tuba", 8, "f3:12 d3:4 | g3:12 d3:4 | a3:8 f3:8 | e3:16 | f3:8 bb3:8 | g3:12 bb3:4 | a3:16 | a3:8 c#3:8", 0.32)
	chords("rise", "requiem", 8, ["d4+f4", "d4+g4", "f4+a4", "c#4+e4", "d4+f4", "eb4+g4", "e4+a4", "c#4+e4"], 0.12)
	roll("rise", 15, 8, 0.25)


## II. THE HOOK JAILER - "Chains of the Oubliette"
## E phrygian, 58 bpm. Water, chains, and a half-step that never lets go.
## Risen: the chains keep time.
func _jailer() -> void:
	setup(58, 16, 14, 2)
	var harmony := ["e2+b2+g3", "e2+b2+g3", "f2+c3+a3", "e2+b2+g3", "c2+g2+e3", "f2+c3+a3", "b1+f2+d#3",
		"e2+b2+g3", "a1+e2+c3", "f2+c3+a3", "e2+b2+g3", "c2+g2+e3", "f2+c3+a3", "b1+f#2+d#3"]
	var roots := roots_of(harmony)
	line("main", "drone", 0, "e1:112 e1:112", 0.22)
	chords("main", "monks", 0, harmony, 0.19)
	ostinato("main", "contra", 0, roots, "x-----------x-t-", 0.4)
	beat("main", "chain", 0, 14, "......x.......xo", "e5", 0.28)
	beat("main", "gran", 0, 14, "X.........x.....", "e1", 0.85)
	line("main", "cello", 0, "e3:8 f3:4 e3:4 | d#3:16 | f3:8 a3:4 f3:4 | e3:16 | g3:8 e3:8 | f3:8 c3:8 | d#3:12 f3:4", 0.44)
	line("main", "scrape", 3, "e4:16 | -:32 | b4:16", 0.1)
	line("main", "requiem", 7, "b4:12 c5:4 | a4:16 | c5:8 a4:8 | b4:12 g4:4 | g4:8 e4:8 | a4:8 f4:8 | f#4:16", 0.24)
	line("main", "cello", 7, "e3:16 | c3:8 e3:8 | f3:16 | e3:12 d#3:4 | e3:16 | c3:8 f3:8 | d#3:16", 0.34)
	beat("main", "knell", 0, 14, "X...............", "b3", 0.14)
	# --- he rose
	beat("rise", "taiko", 0, 14, "X..x..x.X..x..xx", "e2", 0.75)
	beat("rise", "chain", 0, 14, "x..x..x.x..x..x.", "c5", 0.3)
	ostinato("rise", "low", 0, roots, "xxx.xxt.xxx.xxf.", 0.4)
	line("rise", "tuba", 0, "e2:8 f2:4 e2:4 | d#2:16 | f2:8 a2:4 f2:4 | e2:16 | g2:8 e2:8 | f2:8 c2:8 | d#2:12 f2:4", 0.4)
	line("rise", "requiem", 0, "e4+g4:16 | e4+b4:16 | f4+a4:16 | e4+g4:16 | e4+c5:16 | f4+a4:16 | d#4+b4:16", 0.17)
	line("rise", "tuba", 7, "b2:12 c3:4 | a2:16 | c3:8 a2:8 | b2:12 g2:4 | g2:8 e2:8 | a2:8 f2:8 | f#2:16", 0.36)


## III. THE STONE RHINO - "The Quarry of the Dead"
## G minor in a slow, limping 6/8, 88 bpm (it feels like half). Something
## enormous walks between the graves. Risen: it runs.
func _rhino() -> void:
	setup(88, 12, 24, 3)
	var harmony := ["g1+d2+bb2", "g1+d2+bb2", "eb2+bb2+g3", "d2+a2+f#3", "g1+d2+bb2", "c2+g2+eb3", "ab1+eb2+c3", "d2+a2+f#3"]
	harmony = harmony + harmony + ["eb2+bb2+g3", "bb1+f2+d3", "c2+g2+eb3", "g1+d2+bb2", "ab1+eb2+c3", "c2+g2+eb3", "d2+a2+f#3", "d2+a2+f#3"]
	var roots := roots_of(harmony)
	beat("main", "gran", 0, 24, "X.....x..o..", "g1", 1.0)
	beat("main", "boom", 0, 24, "X...........", "g0", 0.28)
	ostinato("main", "contra", 0, roots, "x-----f--x--", 0.44)
	chords("main", "monks", 0, harmony, 0.17)
	line("main", "tuba", 0, "g2:6 d3:6 | bb2:12 | eb3:6 d3:6 | a2:12 | bb2:6 g2:6 | c3:8 eb3:4 | c3:6 ab2:6 | f#2:12", 0.42)
	line("main", "cello", 8, "d3:6 g3:6 | bb3:8 a3:4 | g3:6 eb3:6 | f#3:12 | g3:6 bb3:6 | c4:8 g3:4 | ab3:6 eb3:6 | d3:12", 0.44)
	line("main", "requiem", 16, "g4:12 | f4:12 | eb4:6 g4:6 | d4:12 | eb4:6 ab4:6 | g4:12 | f#4:12 | a4:12", 0.26)
	line("main", "cello", 16, "bb2:12 | d3:12 | c3:12 | bb2:12 | c3:12 | eb3:12 | d3:12 | f#3:12", 0.34)
	for b in [0, 8, 16]:
		beat("main", "toll", b, b + 1, "X", "g2", 0.34)
	# --- it runs
	beat("rise", "taiko", 0, 24, "X.xx.xX.xx.x", "g1", 0.8)
	ostinato("rise", "low", 0, roots, "x.xx.xf.xx.x", 0.42)
	line("rise", "tuba", 8, "d3:6 g3:6 | bb3:8 a3:4 | g3:6 eb3:6 | f#3:12 | g3:6 bb3:6 | c4:8 g3:4 | ab3:6 eb3:6 | d3:12", 0.34)
	chords("rise", "requiem", 0, ["g4+bb4", "g4+d5", "g4+bb4", "f#4+a4", "g4+bb4", "g4+c5", "ab4+c5", "f#4+a4"], 0.14)
	line("rise", "tuba", 16, "g3:12 | f3:12 | eb3:6 g3:6 | d3:12 | eb3:6 ab3:6 | g3:12 | f#3:12 | a3:12", 0.34)
	roll("rise", 23, 6, 0.25)


## IV. THE WIND ARCHER - "Wind over the Ruins"
## A minor, 72 bpm. A cracked flute, wind, and a harp with half its strings.
## Risen: the storm arrives, low and even.
func _archer() -> void:
	setup(72, 16, 16, 4)
	var harmony := ["a2+e3+c4", "g2+d3+bb3", "f2+c3+a3", "e2+b2+g#3", "a2+e3+c4", "d2+a2+f3", "bb1+f2+d3", "e2+b2+g#3",
		"f2+c3+a3", "c2+g2+e3", "d2+a2+f3", "a1+e2+c3", "f2+c3+a3", "d2+a2+f3", "bb1+f2+d3", "e2+b2+g#3"]
	var roots := roots_of(harmony)
	arp("main", "harp", 0, harmony, [0, -1, 1, -1, 2, -1, -1, 1, 3, -1, 2, -1, 1, -1, -1, -1], 0.24, 6.0)
	chords("main", "ooh", 0, harmony, 0.1)
	ostinato("main", "contra", 0, roots, "x---------------", 0.36)
	line("main", "shaku", 0, "e5:10 d5:2 c5:4 | d5:12 bb4:4 | c5:6 b4:2 a4:8 | g#4:16 | a4:4 c5:4 e5:8 | f5:10 e5:2 d5:4 | d5:8 f5:8 | e5:16", 0.36)
	line("main", "cello", 8, "a3:12 c4:4 | g3:16 | f3:8 a3:8 | e3:16 | c4:12 a3:4 | f3:8 d3:8 | bb2:8 d3:8 | e3:16", 0.42)
	line("main", "requiem", 8, "c4:16 | e4:16 | d4:16 | c4:8 e4:8 | a4:16 | f4:16 | f4:16 | e4:8 g#4:8", 0.18)
	beat("main", "gran", 0, 16, "X.........x.....", "a1", 0.7)
	for b in [3, 7, 11, 15]:
		line("main", "riser", b, "-:4 c4:12", 0.3)
	beat("main", "knell", 0, 1, "X", "e4", 0.2)
	beat("main", "knell", 8, 9, "X", "e4", 0.2)
	# --- the storm
	beat("rise", "taiko", 0, 16, "X..x..x.x..x..x.", "a1", 0.75)
	ostinato("rise", "low", 0, roots, "x.x.x.xxx.x.xxf.", 0.38)
	chords("rise", "tremolo", 0, harmony, 0.1)
	line("rise", "tuba", 0, "e3:10 d3:2 c3:4 | d3:12 bb2:4 | c3:6 b2:2 a2:8 | g#2:16 | a2:4 c3:4 e3:8 | f3:10 e3:2 d3:4 | d3:8 f3:8 | e3:16", 0.32)
	line("rise", "requiem", 0, "e4+a4:16 | d4+g4:16 | c4+f4:16 | b3+e4:16 | c4+a4:16 | d4+a4:16 | d4+bb4:16 | e4+b4:16", 0.15)
	line("rise", "tuba", 8, "a2:12 c3:4 | g2:16 | f2:8 a2:8 | e2:16 | c3:12 a2:4 | f2:8 d2:8 | bb2:8 d3:8 | e3:16", 0.34)


## V. THE MIRROR DUELIST - "Requiem for a Mirror"
## D minor, 63 bpm. An organ in an empty nave. A viola sings; eight bars
## later its reflection sings the same thing upside down. Risen: the glass
## breaks, and the whole choir is behind it.
func _duelist() -> void:
	setup(63, 16, 16, 5)
	var harmony := ["d2+a2+f3", "g2+d3+bb3", "e2+bb2+g3", "a2+e3+c#4", "bb1+f2+d3", "g2+d3+bb3", "a1+e2+c#3", "d2+a2+f3"]
	harmony = harmony + harmony
	var roots := roots_of(harmony)
	chords("main", "organ", 0, harmony, 0.085)
	ostinato("main", "contra", 0, roots, "x-------f-------", 0.36)
	line("main", "solo", 0, "a4:8 d5:4 f5:4 | d5:10 bb4:2 g4:4 | g4:4 bb4:4 d5:4 e5:4 | c#5:16 | d5:4 f5:4 bb5:8 | bb5:6 a5:2 g5:4 d5:4 | e5:8 c#5:8 | d5:16", 0.33)
	line("main", "solo", 8, "a4:8 f4:4 d4:4 | g4:10 bb4:2 d5:4 | e5:4 d5:4 bb4:4 g4:4 | a4:16 | f5:4 d5:4 bb4:8 | g4:6 a4:2 bb4:4 d5:4 | c#5:8 e5:8 | d5:16", 0.33)
	line("main", "requiem", 8, "d4+f4:16 | d4+g4:16 | e4+g4:16 | e4+a4:16 | d4+f4:16 | d4+bb4:16 | c#4+a4:16 | d4+a4:16", 0.17)
	beat("main", "gran", 0, 16, "X...............", "d1", 0.7)
	beat("main", "knell", 0, 16, "........X.......", "d4", 0.13)
	beat("main", "toll", 0, 1, "X", "d2", 0.34)
	beat("main", "toll", 8, 9, "X", "a1", 0.34)
	# --- shattered
	beat("rise", "taiko", 0, 16, "X...x...X..xx.x.", "d2", 0.7)
	arp("rise", "harpsi", 0, harmony, [3, 2, 1, 2, 3, 2, 1, 0, 3, 2, 1, 2, 4, 3, 2, 1], 0.2)
	ostinato("rise", "low", 0, roots, "x.xxf.xxx.xxf.xx", 0.36)
	line("rise", "requiem", 0, "a4:8 d5:4 f5:4 | d5:10 bb4:2 g4:4 | g4:4 bb4:4 d5:4 e5:4 | c#5:16 | d5:4 f5:4 bb4:8 | bb4:6 a4:2 g4:4 d4:4 | e4:8 c#5:8 | d5:16", 0.22)
	line("rise", "tuba", 0, "d3:16 | bb2:16 | g2:16 | a2:16 | f3:16 | d3:16 | e3:8 c#3:8 | d3:16", 0.32)
	line("rise", "tuba", 8, "a2:8 f3:4 d3:4 | g2:10 bb2:2 d3:4 | e3:4 d3:4 bb2:4 g2:4 | a2:16 | f3:4 d3:4 bb2:8 | g2:6 a2:2 bb2:4 d3:4 | c#3:8 e3:8 | d3:16", 0.34)


## VI. THE BLOOD MONK - "Vespers of Blood"
## E in the old temple scale, 76 bpm. Monks chant over a lake of blood; a
## temple bell answers. Risen: every drum in the temple.
func _monk() -> void:
	setup(76, 16, 18, 6)
	var cycle := ["e2+b2+e3", "e2+b2+f3", "c2+g2+e3", "b1+f2+b2", "e2+b2+e3", "a1+e2+c3"]
	var harmony := cycle + cycle + cycle
	var roots := roots_of(harmony)
	line("main", "monks", 0, "e2+b2:4 e2+b2:2 f2+c3:2 e2+b2:8 | e2+b2:12 f2+c3:4 | e2+b2:4 c2+g2:4 c2+g2:8 | b1+f2:16 | e2+b2:4 e2+b2:2 g2+d3:2 e2+b2:8 | a1+e2:16", 0.34)
	line("main", "monks", 6, "e2+b2:4 e2+b2:2 f2+c3:2 e2+b2:8 | e2+b2:12 f2+c3:4 | e2+b2:4 c2+g2:4 c2+g2:8 | b1+f2:16 | e2+b2:4 e2+b2:2 g2+d3:2 e2+b2:8 | a1+e2:16", 0.34)
	line("main", "monks", 12, "e2+b2:4 e2+b2:2 f2+c3:2 e2+b2:8 | e2+b2:12 f2+c3:4 | e2+b2:4 c2+g2:4 c2+g2:8 | b1+f2:16 | e2+b2:4 e2+b2:2 g2+d3:2 e2+b2:8 | b1+f#2:16", 0.34)
	ostinato("main", "contra", 0, roots, "x-----------x---", 0.34)
	beat("main", "gran", 0, 18, "X.......o.x.....", "e1", 0.85)
	beat("main", "toll", 0, 1, "X", "e2", 0.4)
	for b in [3, 6, 9, 12, 15]:
		beat("main", "knell", b, b + 1, "X", "b3", 0.26)
	line("main", "shaku", 6, "e5:12 f5:4 | b4:16 | c5:8 a4:8 | f4:16 | e4:8 b4:8 | c5:12 b4:4", 0.32)
	line("main", "cello", 12, "b3:12 c4:4 | b3:8 f3:8 | e3:8 g3:8 | f3:16 | e3:8 b3:8 | a3:8 f#3:8", 0.44)
	line("main", "requiem", 12, "e4:16 | f4:16 | e4:16 | d4:16 | e4:8 g4:8 | f#4:16", 0.18)
	# --- every drum
	beat("rise", "taiko", 0, 18, "X.x.X.xxX.x.Xxxx", "e2", 0.7)
	beat("rise", "tom", 0, 18, "..x...x...x.x.x.", "b1", 0.4)
	ostinato("rise", "low", 0, roots, "x..x..x.x..x..xx", 0.4)
	chords("rise", "requiem", 0, ["e4+b4", "f4+c5", "e4+g4", "d4+f4", "e4+b4", "e4+a4", "e4+b4", "f4+c5", "e4+g4", "d4+f4", "e4+b4", "e4+a4", "e4+b4", "f4+c5", "e4+g4", "d4+f4", "e4+b4", "d#4+f#4"], 0.15)
	line("rise", "tuba", 6, "e3:12 f3:4 | b2:16 | c3:8 a2:8 | f2:16 | e2:8 b2:8 | c3:12 b2:4", 0.36)
	line("rise", "tuba", 12, "b2:12 c3:4 | b2:8 f2:8 | e2:8 g2:8 | f2:16 | e2:8 b2:8 | a2:8 f#2:8", 0.36)


## VII. THE FROST WIDOW - "Waltz on Black Ice"
## F# minor, a funeral waltz at 84 bpm. A music box that is winding down,
## and the choir of everyone who danced with her. Risen: the ice sings.
func _widow() -> void:
	setup(84, 12, 24, 7)
	var harmony := ["f#2+c#3+a3", "f#2+c#3+a3", "d2+a2+f#3", "c#2+g#2+e#3", "b1+f#2+d3", "f#2+c#3+a3", "g2+d3+b3", "c#2+g#2+e#3",
		"d2+a2+f#3", "a1+e2+c#3", "b1+f#2+d3", "f#2+c#3+a3", "g2+d3+b3", "b1+f#2+d3", "c#2+g#2+e#3", "c#2+g#2+e#3"]
	harmony = harmony + harmony.slice(0, 8)
	var roots := roots_of(harmony)
	ostinato("main", "contra", 0, roots, "x-----------", 0.38)
	arp("main", "harp", 0, harmony, [-1, -1, -1, -1, 1, -1, -1, -1, 2, -1, -1, -1], 0.2, 5.0)
	chords("main", "ooh", 0, harmony, 0.1)
	var theme := "c#5:6 b4:2 a4:4 | f#4:12 | a4:6 g#4:2 f#4:4 | e#4:12 | d5:6 c#5:2 b4:4 | c#5:12 | b4:4 d5:4 g5:4 | g#4:12"
	line("main", "celesta", 0, theme, 0.32)
	line("main", "cello", 8, "f#3:8 a3:4 | e3:12 | d3:6 f#3:6 | c#3:12 | d3:8 g3:4 | f#3:12 | e#3:6 g#3:6 | c#3:12", 0.44)
	line("main", "requiem", 8, "d4+f#4:12 | c#4+e4:12 | b3+f#4:12 | c#4+a4:12 | d4+b4:12 | d4+f#4:12 | c#4+e#4:12 | c#4+g#4:12", 0.18)
	line("main", "celesta", 16, theme, 0.26)
	line("main", "requiem", 16, theme, 0.22)
	beat("main", "gran", 0, 24, "X...........", "f#1", 0.7)
	for b in [0, 8, 16]:
		beat("main", "knell", b, b + 1, "X", "c#4", 0.24)
	line("main", "scrape", 6, "g4:20", 0.1)
	line("main", "scrape", 22, "g4:20", 0.1)
	# --- the ice sings
	beat("rise", "taiko", 0, 24, "X...x.x.x...", "f#1", 0.72)
	ostinato("rise", "low", 0, roots, "x.x.f.f.x.x.", 0.38)
	line("rise", "tuba", 0, theme, 0.3, -24)
	line("rise", "requiem", 0, "c#5:12 | f#4:12 | a4:12 | e#4:12 | d5:12 | c#5:12 | b4:12 | g#4:12", 0.18)
	chords("rise", "tremolo", 0, harmony, 0.09)
	line("rise", "tuba", 8, "f#2:8 a2:4 | e2:12 | d2:6 f#2:6 | c#2:12 | d2:8 g2:4 | f#2:12 | e#2:6 g#2:6 | c#2:12", 0.36)
	line("rise", "tuba", 16, theme, 0.3, -24)


## VIII. THE STORM SHAMAN - "The Storm Gathers"
## C minor, 60 bpm. A throat that has sung for a thousand years, thunder
## that never quite arrives. Risen: it arrives.
func _shaman() -> void:
	setup(60, 16, 15, 8)
	var harmony := ["c2+g2+eb3", "c2+g2+eb3", "ab1+eb2+c3", "bb1+f2+d3", "c2+g2+eb3", "f2+c3+ab3", "db2+ab2+f3", "g1+d2+b2",
		"ab1+eb2+c3", "eb2+bb2+g3", "f2+c3+ab3", "c2+g2+eb3", "db2+ab2+f3", "g1+d2+b2", "c2+g2+eb3"]
	var roots := roots_of(harmony)
	line("main", "drone", 0, "c2:80 c2:80 c2:80", 0.28)
	chords("main", "monks", 0, harmony, 0.17)
	ostinato("main", "contra", 0, roots, "x---------x-----", 0.36)
	beat("main", "tom", 0, 15, "X.....x...o.x...", "c2", 0.5)
	beat("main", "gran", 0, 15, "X...............", "c1", 0.8)
	for b in [2, 7, 12]:
		beat("main", "thunder", b, b + 1, "........X.......", "c2", 0.4)
	line("main", "ooh", 1, "g3:6 bb3:2 c4:8 | eb4:8 c4:8 | d4:12 bb3:4 | c4:16", 0.24)
	line("main", "cello", 4, "eb3:8 g3:8 | ab3:12 g3:4 | f3:8 db3:8 | d3:16", 0.46)
	line("main", "requiem", 8, "c4:8 eb4:8 | g4:12 bb4:4 | ab4:8 f4:8 | g4:16 | ab4:8 f4:8 | g4:8 b4:8 | c5:16", 0.28)
	line("main", "cello", 8, "ab2:8 c3:8 | bb2:16 | c3:8 ab2:8 | g2:16 | f3:8 db3:8 | d3:16 | eb3:16", 0.36)
	# --- it arrives
	for b in [0, 4, 8, 12]:
		beat("rise", "thunder", b, b + 1, "X", "c2", 0.4)
	beat("rise", "taiko", 0, 15, "X.x...x.X.x.x.xx", "c2", 0.7)
	ostinato("rise", "low", 0, roots, "xx.xxx.xxx.xxf.x", 0.4)
	line("rise", "tuba", 0, "c3:16 | g2:6 bb2:2 c3:8 | eb3:8 c3:8 | d3:12 bb2:4 | eb3:8 g3:8 | ab3:12 g3:4 | f3:8 db3:8 | d3:16", 0.36)
	line("rise", "tuba", 8, "c3:8 eb3:8 | g3:12 bb3:4 | ab3:8 f3:8 | g3:16 | ab3:8 f3:8 | g3:8 b3:8 | c3:16", 0.34)
	line("rise", "requiem", 0, "c4+g4:32 | c4+eb4:16 | d4+f4:16 | eb4+g4:16 | f4+ab4:16 | f4+ab4:16 | d4+g4:16", 0.17)


## IX. THE GRAVE REAPER - "Every Swing Echoes"
## B minor, 54 bpm. A funeral with nobody left to come. Every phrase returns
## from the far wall a moment later. Risen: the procession turns toward you.
func _reaper() -> void:
	setup(54, 16, 14, 9)
	var harmony := ["b1+f#2+d3", "b1+f#2+d3", "g2+d3+b3", "f#2+c#3+a#3", "e2+b2+g3", "c2+g2+e3", "f#2+c#3+a#3",
		"g2+d3+b3", "d2+a2+f#3", "e2+b2+g3", "b1+f#2+d3", "c2+g2+e3", "e2+b2+g3", "f#2+c#3+a#3"]
	var roots := roots_of(harmony)
	beat("main", "toll", 0, 14, "X...............", "b1", 0.3)
	beat("main", "gran", 0, 14, "X.o.......x.....", "b0", 0.9)
	chords("main", "organ", 0, harmony, 0.06)
	chords("main", "monks", 0, harmony, 0.17)
	ostinato("main", "contra", 0, roots, "x---------------", 0.36)
	var a := "f#3:8 b3:4 d4:4 | c#4:12 b3:4 | b3:8 g3:8 | a#3:16 | g3:8 b3:4 e4:4 | e4:8 c4:8 | c#4:8 a#3:8"
	var b := "d4:12 b3:4 | a3:8 f#4:8 | e4:12 g4:4 | f#4:16 | e4:8 g4:8 | g4:8 e4:8 | c#4:8 a#4:8"
	line("main", "cello", 0, a, 0.42)
	line("main", "ooh", 0.375, a, 0.11, 12)     # the echo
	line("main", "requiem", 7, b, 0.27)
	line("main", "celesta", 7.375, b, 0.12, 12)  # ...and its echo
	line("main", "cello", 7, "b2:16 | d3:16 | b2:8 e3:8 | d3:16 | c3:16 | b2:16 | c#3:16", 0.32)
	# --- it turns toward you
	beat("rise", "taiko", 0, 14, "X...x.x.X...x.xx", "b1", 0.75)
	ostinato("rise", "low", 0, roots, "x.xxx.xxx.xxx.xt", 0.4)
	line("rise", "tuba", 0, a, 0.36, -12)
	line("rise", "tuba", 7, b, 0.34, -12)
	line("rise", "requiem", 0, "d4+f#4:16 | d4+b4:16 | d4+g4:16 | c#4+f#4:16 | e4+b4:16 | e4+g4:16 | c#4+a#4:16", 0.17)
	beat("rise", "knell", 0, 14, "........X.......", "f#4", 0.13)


## X. THE VEILED FOX - "Behind You"
## A in the old scale, 69 bpm. A koto in a drowned forest, footsteps off the
## beat. Every eighth bar everything stops, and something is behind you.
func _fox() -> void:
	setup(69, 16, 16, 10)
	var cycle := ["a2+e3+b3", "f2+c3+e3", "a2+e3+b3", "e2+b2+f3", "d2+a2+f3", "f2+c3+e3", "e2+b2+f3", "e2+b2+f3"]
	var harmony := cycle + cycle
	var roots := roots_of(harmony)
	for s in [0, 8]:
		arp("main", "koto", s, harmony.slice(s, s + 7), [0, -1, -1, 2, -1, 1, -1, -1, 3, -1, 2, -1, -1, 1, -1, -1], 0.3, 5.0)
		ostinato("main", "contra", s, roots.slice(s, s + 7), "x-----------f---", 0.36)
		beat("main", "gran", s, s + 7, "..X......o..x...", "a1", 0.8)
		chords("main", "ooh", s, harmony.slice(s, s + 7), 0.1)
		beat("main", "gran", s + 7, s + 8, "X.o.............", "a1", 0.8)
		line("main", "scrape", s + 7, "f4:14", 0.09)
		beat("main", "boom", s + 7, s + 8, "..............X.", "a0", 0.6)
		beat("main", "knell", s + 7, s + 8, "..............X.", "f4", 0.24)
	line("main", "shaku", 0, "e5:10 f5:2 e5:4 | c5:12 b4:4 | a4:4 b4:4 e5:8 | f5:16 | a5:8 f5:8 | e5:8 c5:8 | b4:16", 0.32)
	line("main", "cello", 8, "e3:10 f3:2 e3:4 | c3:16 | b2:4 c3:4 e3:8 | f3:16 | a3:12 f3:4 | e3:8 c3:8 | b2:16", 0.44)
	line("main", "requiem", 8, "e4:16 | e4:16 | b4:16 | b4:16 | a4:16 | c5:16 | b4:16", 0.17)
	# --- no more hiding
	for s in [0, 8]:
		beat("rise", "taiko", s, s + 7, "..X..xX...X..xx.", "a1", 0.75)
		ostinato("rise", "low", s, roots.slice(s, s + 7), "x.xx.xx.x.xx.xf.", 0.38)
		beat("rise", "taiko", s + 7, s + 8, "X...........xxXX", "e2", 0.8)
		line("rise", "requiem", s, "e4+a4:16 | e4+c5:16 | e4+b4:16 | f4+b4:16 | f4+a4:16 | e4+c5:16 | f4+b4:16", 0.17)
	line("rise", "tuba", 0, "e3:10 f3:2 e3:4 | c3:12 b2:4 | a2:4 b2:4 e3:8 | f3:16 | a3:8 f3:8 | e3:8 c3:8 | b2:16", 0.32)
	line("rise", "tuba", 8, "e2:10 f2:2 e2:4 | c3:16 | b2:4 c3:4 e3:8 | f3:16 | a2:12 f2:4 | e2:8 c3:8 | b2:16", 0.36)


## XI. THE BELL TOLLER - "The Last Toll"
## C minor, 56 bpm. The great bell itself, over organ and choir: the last
## mass of the world. Risen: every bell in the city, and none of the ringers.
func _toller() -> void:
	setup(56, 16, 14, 11)
	var harmony := ["c2+g2+eb3", "ab1+eb2+c3", "f2+c3+ab3", "g1+d2+b2", "ab1+eb2+c3", "db2+ab2+f3", "g1+d2+b2",
		"c2+g2+eb3", "eb2+bb2+g3", "ab1+eb2+c3", "f2+c3+ab3", "db2+ab2+f3", "g1+d2+b2", "g1+d2+b2"]
	var roots := roots_of(harmony)
	beat("main", "toll", 0, 14, "X...............", "c2", 0.42)
	beat("main", "gran", 0, 14, "X.......x.......", "c1", 0.9)
	chords("main", "organ", 0, harmony, 0.075)
	chords("main", "monks", 0, harmony, 0.19)
	ostinato("main", "contra", 0, roots, "x-------x-------", 0.38)
	var a := "g3:8 c4:4 eb4:4 | eb4:10 d4:2 c4:4 | ab3:8 c4:8 | b3:16 | c4:4 eb4:4 ab4:8 | ab4:8 f4:8 | d4:8 b3:8"
	line("main", "cello", 0, a, 0.42)
	line("main", "requiem", 7, "c5:12 g4:4 | bb4:8 g4:8 | c5:8 ab4:8 | ab4:12 c5:4 | ab4:8 f4:8 | g4:16 | b4:16", 0.32)
	line("main", "requiem", 7, "eb4:16 | eb4:16 | eb4:16 | f4:16 | db4:16 | d4:16 | d4:16", 0.2)
	line("main", "cello", 7, "eb3:8 g3:8 | g3:16 | ab3:8 eb3:8 | f3:16 | f3:8 db3:8 | b2:16 | d3:16", 0.34)
	# --- every bell
	beat("rise", "toll", 0, 14, "........X.......", "g2", 0.32)
	beat("rise", "knell", 0, 14, "....X.......X.x.", "c4", 0.13)
	beat("rise", "taiko", 0, 14, "X..xX..xX.xxX.xx", "c2", 0.72)
	ostinato("rise", "low", 0, roots, "x.xxf.xxx.xxf.xx", 0.42)
	line("rise", "requiem", 0, a, 0.26, 12)
	line("rise", "tuba", 0, a, 0.34, -12)
	line("rise", "tuba", 7, "c3:12 g2:4 | bb2:8 g2:8 | c3:8 ab2:8 | ab2:12 c3:4 | ab2:8 f2:8 | g2:16 | b2:16", 0.38)
	roll("rise", 13, 4, 0.3)


## THE MAIN MENU - "Ash on the Wind"
## D minor, 50 bpm. Nobody is left. Low strings, a far choir, a bell that the
## wind rings, and a few notes of the song the Ronin used to know.
func _menu() -> void:
	setup(50, 16, 12, 12)
	var harmony := ["d2+a2+f3", "bb1+f2+d3", "g1+d2+bb2", "a1+e2+c#3", "d2+a2+f3", "f2+c3+a3",
		"bb1+f2+d3", "g1+d2+bb2", "eb2+bb2+g3", "a1+e2+c#3", "d2+a2+f3", "d2+a2+f3"]
	line("main", "drone", 0, "d2:96 d2:96", 0.16)
	chords("main", "monks", 0, harmony, 0.13)
	chords("main", "ooh", 0, harmony, 0.09)
	arp("main", "koto", 0, harmony, [0, -1, -1, -1, 2, -1, -1, 1, -1, -1, -1, -1, 3, -1, -1, -1], 0.22, 8.0)
	line("main", "cello", 0, "a2:8 d3:8 | f3:12 d3:4 | bb2:8 d3:8 | c#3:16 | f3:12 e3:4 | c3:16", 0.36)
	line("main", "shaku", 6, "f4:10 e4:2 d4:4 | bb4:12 a4:4 | g4:8 bb4:8 | a4:16 | d5:4 c5:2 a4:2 f4:8 | d4:16", 0.3)
	line("main", "requiem", 6, "d4:16 | d4:16 | eb4:16 | e4:16 | f4:16 | d4:16", 0.12)
	for b in [0, 4, 8]:
		beat("main", "toll", b, b + 1, "X", "d2", 0.24)
	for b in [2, 6, 10]:
		beat("main", "knell", b, b + 1, "......X.........", "a3", 0.13)
	chords("rise", "strings", 0, harmony, 0.1)


## XII. THE HOLLOW RONIN (the secret fight) - "Duel with a Shadow"
## The menu's song, remembered by someone who burned: D minor, 62 bpm. Koto
## and flute answer each other like two swords. Risen: ash and fury.
func _ronin() -> void:
	setup(62, 16, 16, 12)
	var harmony := ["d2+a2+f3", "bb1+f2+d3", "g1+d2+bb2", "a1+e2+c#3", "d2+a2+f3", "f2+c3+a3", "g1+d2+bb2", "a1+e2+c#3",
		"bb1+f2+d3", "c2+g2+e3", "f2+c3+a3", "d2+a2+f3", "g1+d2+bb2", "eb2+bb2+g3", "a1+e2+c#3", "a1+e2+c#3"]
	var roots := roots_of(harmony)
	chords("main", "monks", 0, harmony, 0.16)
	ostinato("main", "contra", 0, roots, "x---------x---f-", 0.38)
	arp("main", "koto", 0, harmony, [0, -1, 2, -1, 1, -1, -1, 2, 3, -1, -1, 2, -1, 1, -1, -1], 0.28, 5.0)
	_heart("main", 0, 16, "d1", 0.8)
	line("main", "shaku", 0, "a4:8 d5:8 | f5:12 d5:4 | bb4:8 d5:8 | c#5:16 | f5:10 e5:2 d5:4 | c5:16 | bb4:8 g4:8 | a4:16", 0.33)
	line("main", "cello", 8, "f3:10 e3:2 d3:4 | e3:12 g3:4 | a3:8 c4:8 | a3:16 | bb3:12 a3:4 | g3:8 eb3:8 | e3:16 | c#3:16", 0.46)
	line("main", "requiem", 8, "d4:16 | e4:16 | f4:16 | f4:8 a4:8 | g4:16 | g4:16 | a4:16 | a4:8 e4:8", 0.22)
	beat("main", "toll", 0, 1, "X", "d2", 0.36)
	beat("main", "toll", 8, 9, "X", "d2", 0.36)
	# --- ash and fury
	beat("rise", "taiko", 0, 16, "X..xx.x.X..xx.xx", "d2", 0.76)
	ostinato("rise", "low", 0, roots, "x.xxxxf.x.xxxxfx", 0.4)
	line("rise", "tuba", 0, "a2:8 d3:8 | f3:12 d3:4 | bb2:8 d3:8 | c#3:16 | f3:10 e3:2 d3:4 | c3:16 | bb2:8 g2:8 | a2:16", 0.36)
	line("rise", "tuba", 8, "f3:10 e3:2 d3:4 | e3:12 g3:4 | a3:8 c3:8 | a2:16 | bb2:12 a2:4 | g2:8 eb3:8 | e3:16 | c#3:16", 0.36)
	line("rise", "requiem", 0, "d4+a4:16 | d4+f4:16 | d4+g4:16 | c#4+e4:16 | f4+a4:16 | f4+c5:16 | d4+bb4:16 | e4+a4:16", 0.18)
	chords("rise", "tremolo", 8, harmony.slice(8), 0.09)


## XIII. THE BLACK SUN - "The Sun Went Out"
## C# minor sinking by half-steps, 48 bpm. Not a boss's song: the sound of the
## end of everything. A bell too big for any tower, a choir with no breath.
## Risen: the whole orchestra, dragged behind it like a chain.
func _black_sun() -> void:
	setup(48, 16, 12, 13)
	var harmony := ["c#2+g#2+e3", "c2+g2+eb3", "a1+e2+c#3", "g#1+d#2+b#2", "f#2+c#3+a3", "d2+a2+f#3",
		"c#2+g#2+e3", "g2+d3+bb3", "f#2+c#3+a3", "e2+b2+g3", "d2+a2+f#3", "g#1+d#2+b#2"]
	var roots := roots_of(harmony)
	line("main", "drone", 0, "c#1:96 c#1:96", 0.24)
	beat("main", "toll", 0, 12, "X...............", "c#1", 0.5)
	beat("main", "gran", 0, 12, "X.o.....x.o.....", "c#1", 0.95)
	chords("main", "monks", 0, harmony, 0.22)
	chords("main", "organ", 0, harmony, 0.06)
	ostinato("main", "contra", 0, roots, "x---x---x---x-f-", 0.4)
	var a := "g#3:12 e3:4 | g3:12 eb3:4 | e3:8 a3:8 | g#3:16 | a3:8 c#4:8 | d4:12 a3:4"
	var b := "g#4:12 c#5:4 | bb4:12 g4:4 | a4:8 c#5:8 | b4:12 g4:4 | a4:8 f#4:8 | g#4:16"
	line("main", "cello", 0, a, 0.46)
	line("main", "requiem", 6, b, 0.34)
	line("main", "requiem", 6, "e4:16 | d4:16 | c#4:16 | e4:16 | d4:16 | d#4:16", 0.22)
	line("main", "cello", 6, "c#3:16 | bb2:16 | a2:16 | b2:16 | f#3:8 d3:8 | b#2:16", 0.36)
	line("main", "scrape", 1, "g4:28", 0.1)
	line("main", "scrape", 7, "c#5:28", 0.09)
	# --- the end of everything
	beat("rise", "taiko", 0, 12, "X.xxX.x.X.xxXxxx", "c#2", 0.8)
	beat("rise", "boom", 0, 12, "X.......x.......", "c#1", 0.4)
	ostinato("rise", "low", 0, roots, "xxxxf.xxxxxxf.xt", 0.44)
	line("rise", "tuba", 0, a, 0.42, -12)
	line("rise", "tuba", 6, b, 0.4, -12)
	line("rise", "requiem", 0, a, 0.3, 12)
	line("rise", "requiem", 0, "c#4+e4:16 | c4+eb4:16 | c#4+e4:16 | d#4+g#4:16 | c#4+f#4:16 | d4+f#4:16", 0.2)
	beat("rise", "knell", 0, 12, "....X.......X...", "g#3", 0.16)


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
	_comb(mid, wet_mid, int(0.0437 * RATE), 0.86, 1.0)
	_comb(mid, wet_mid, int(0.0531 * RATE), 0.85, 1.0)
	_comb(mid, wet_mid, int(0.0617 * RATE), 0.84, 1.0)
	_comb(mid, wet_side, int(0.0473 * RATE), 0.86, 1.0)
	_comb(mid, wet_side, int(0.0571 * RATE), 0.84, -1.0)
	for i in length:
		mid[i] += wet_mid[i] * 0.055
		side[i] += wet_side[i] * 0.07


func _comb(src: PackedFloat32Array, dst: PackedFloat32Array, delay: int, feedback: float, sign_k: float) -> void:
	var line := PackedFloat32Array()
	line.resize(delay)
	line.fill(0.0)
	var pos: int = 0
	var damp: float = 0.0
	var warm: int = mini(int(3.0 * RATE), length)   # prime with the loop's end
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
