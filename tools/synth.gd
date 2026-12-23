extends RefCounted
## THE FORGE: builds one sound in stereo out of physical-ish pieces.
## (Used only by tools/build_sounds.gd; the game plays the finished files.)
##   punch   - a body blow: a sine that drops fast in pitch
##   noise   - air, cloth, grit: noise through a moving resonant filter
##   whoosh  - a blade's flight: air whose pitch and loudness follow its speed
##   modal   - ringing metal, bells, ice: many inharmonic modes, each dying
##             at its own rate, each doubled so it shimmers
##   grains  - debris, sparks, shards, embers
##   flesh / crack - meat and bone
##   throat  - a beast or a voice
##   hall    - a dark stone hall around it all

const RATE := 44100.0
const BLADE := [1.0, 1.83, 2.756, 3.91, 5.404, 6.7, 8.933, 13.34]
const BELL := [0.5, 1.0, 1.2, 1.5, 2.0, 2.5, 2.67, 3.0, 4.0, 5.33]   # (1.2 = a minor third: a dark bell)
const PLATE := [1.0, 1.41, 1.73, 2.24, 2.65, 3.16, 3.87, 4.58, 5.39, 6.4, 7.7]
const GLASS := [1.0, 2.32, 4.25, 6.63, 9.38]

var l := PackedFloat32Array()
var r := PackedFloat32Array()
var send := PackedFloat32Array()   # what the hall hears
var rng := RandomNumberGenerator.new()
var v: float = 1.0                 # this take's small difference in pitch


func begin(seconds: float) -> void:
	var n: int = int(seconds * RATE)
	l.resize(n)
	r.resize(n)
	send.resize(n)
	l.fill(0.0)
	r.fill(0.0)
	send.fill(0.0)


## Value of an envelope [[time, value], ...] at time t.
static func env(pts: Array, t: float) -> float:
	if t <= pts[0][0]:
		return pts[0][1]
	for i in range(1, pts.size()):
		if t < pts[i][0]:
			return lerpf(pts[i - 1][1], pts[i][1], (t - pts[i - 1][0]) / (pts[i][0] - pts[i - 1][0]))
	return pts[-1][1]


## Lay a mono layer into the mix. pan -1..1, may travel from pan to pan_to.
func lay(x: PackedFloat32Array, at: float, gain: float, pan: float = 0.0, wet: float = 1.0, pan_to: float = 99.0) -> void:
	var first: int = int(at * RATE)
	var n: int = mini(x.size(), l.size() - first)
	if pan_to > 90.0:
		pan_to = pan
	for i in n:
		var p: float = pan + (pan_to - pan) * i / n
		var y: float = x[i] * gain
		l[first + i] += y * minf(1.0 - p, 1.0)
		r[first + i] += y * minf(1.0 + p, 1.0)
		send[first + i] += y * wet


func punch(at: float, dur: float, from: float, to: float, sweep: float, decay: float, gain: float, drive: float = 1.5, wet: float = 0.5) -> void:
	var n: int = int(dur * RATE)
	var x := PackedFloat32Array()
	x.resize(n)
	var phase: float = 0.0
	var k: float = exp(-1.0 / (sweep * RATE))
	var slide: float = 1.0
	var norm: float = 1.0 / tanh(drive)
	for i in n:
		var t: float = i / RATE
		phase += TAU * (to + (from - to) * slide) / RATE
		slide *= k
		var e: float = minf(t / 0.0012, 1.0) * exp(-t * decay) * minf((dur - t) / (dur * 0.45), 1.0)
		x[i] = tanh(sin(phase) * drive * e) * norm
	lay(x, at, gain * 0.62, 0.0, wet)


## kind: "band", "low", "high". freq and amp are envelopes over seconds.
## rough: 0..1, how much the air tears and flutters.
func noise(dur: float, freq: Array, q: float, amp: Array, kind: String = "band", rough: float = 0.0) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var x := PackedFloat32Array()
	x.resize(n)
	var ic1: float = 0.0
	var ic2: float = 0.0
	var k: float = 1.0 / q
	var a1: float = 0.0
	var a2: float = 0.0
	var a3: float = 0.0
	var g: float = 0.0
	var amp_now: float = env(amp, 0.0)
	var amp_step: float = 0.0
	var flutter: float = 1.0
	var even: float = 1.0   # a narrow band carries less energy: keep every layer equally loud
	var mode: int = 0 if kind == "band" else (1 if kind == "low" else 2)
	for i in n:
		if i % 32 == 0:
			var t: float = i / RATE
			var hz: float = clampf(env(freq, t), 20.0, 19000.0)
			g = tan(PI * hz / RATE)
			even = 1.0 if mode == 2 else 0.5 * sqrt(RATE * 0.32 * maxf(q, 0.7) / hz)
			a1 = 1.0 / (1.0 + g * (g + k))
			a2 = g * a1
			a3 = g * a2
			flutter += 0.25 * (rng.randf_range(1.0 - rough, 1.0 + rough) - flutter)
			amp_step = (env(amp, t + 32.0 / RATE) * flutter - amp_now) / 32.0
		amp_now += amp_step
		var w: float = rng.randf() * 2.0 - 1.0
		var v3: float = w - ic2
		var v1: float = a1 * ic1 + a2 * v3
		var v2: float = ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		x[i] = amp_now * even * (v1 * k if mode == 0 else (v2 if mode == 1 else w - k * v1 - v2))
	return x


## A burst that starts at once and dies away (the commonest noise shape).
func burst(at: float, dur: float, f0: float, f1: float, q: float, gain: float, kind: String = "band", rough: float = 0.0, width: float = 0.0, wet: float = 1.0) -> void:
	gain *= 1.9   # (grit must be heard through the weight)
	var fr := [[0.0, f0], [dur, f1]]
	var am := [[0.0, 0.0], [0.0008, 1.0], [dur * 0.25, 0.36], [dur * 0.55, 0.1], [dur, 0.0]]
	if width <= 0.0:
		lay(noise(dur, fr, q, am, kind, rough), at, gain, 0.0, wet)
	else:   # two different noises left and right: wide
		lay(noise(dur, fr, q, am, kind, rough), at, gain * 0.8, -width, wet)
		lay(noise(dur, fr, q, am, kind, rough), at, gain * 0.8, width, wet)


## The first two milliseconds of a hard contact.
func snap(at: float, gain: float) -> void:
	var x := PackedFloat32Array()
	var n: int = int(0.0025 * RATE)
	x.resize(n)
	for i in n:
		var p: float = float(i) / n
		x[i] = (rng.randf() * 2.0 - 1.0) * pow(1.0 - p, 3.0) * 0.75 + (0.45 * sin(PI * i / 14.0) if i < 14 else 0.0)
	lay(x, at, gain, 0.0, 0.5)


## A blade or a limb cutting air. peak = when it's fastest.
func whoosh(at: float, dur: float, peak: float, low: float, high: float, gain: float, song: float = 0.25, side: float = 0.5, rough: float = 0.12) -> void:
	var f := []
	var a := []
	for i in 17:
		var t: float = dur * i / 16.0
		var s: float = t / peak if t < peak else 1.0 - (t - peak) / (dur - peak)
		s = clampf(s, 0.0, 1.0)
		s = s * s * (3.0 - 2.0 * s)      # the speed of the swing
		var doppler: float = 1.12 if t < peak else 0.84
		f.append([t, (low + (high - low) * s) * doppler])
		a.append([t, pow(s, 1.7)])
	var dir: float = -side if rng.randf() < 0.5 else side
	lay(noise(dur, f, 1.1, a, "band", rough), at, gain, dir, 0.8, -dir)
	var deep := []
	var airy := []
	for p in f:
		deep.append([p[0], p[1] * 0.32])
		airy.append([p[0], minf(p[1] * 3.4, 15000.0)])
	lay(noise(dur, deep, 0.9, a, "band", rough), at, gain * 0.95, dir * 0.4, 0.6, -dir * 0.4)
	lay(noise(dur, airy, 0.8, a, "band", rough), at, gain * 0.28, dir, 1.0, -dir)
	if song > 0.0:   # the edge sings
		var sing := []
		for p in f:
			sing.append([p[0], p[1] * 1.5])
		lay(noise(dur, sing, 22.0, a), at, gain * song * 2.2, dir * 0.7, 1.4, -dir * 0.7)


## Something struck that RINGS. t60 = seconds until its lowest mode is gone;
## hard = how high the strike reaches (Hz); beat = shimmer between twins.
func modal(at: float, f0: float, ratios: Array, gain: float, t60: float, hard: float, beat: float = 0.0025, width: float = 0.5, wet: float = 1.0, glide: float = 0.0) -> void:
	var first: int = int(at * RATE)
	for ratio in ratios:
		var f: float = f0 * ratio * rng.randf_range(0.994, 1.006)
		if f > 17500.0:
			continue
		var a: float = gain * exp(-f / hard) * rng.randf_range(0.65, 1.0)
		var life: float = t60 / (1.0 + pow(f / 2600.0, 1.15))
		var pan: float = rng.randf_range(-width, width)
		for twin in 2:
			var ff: float = f * (1.0 + beat * twin * rng.randf_range(0.6, 1.4))
			var amp: float = a * (1.0 if twin == 0 else 0.6)
			var damp: float = pow(0.001, 1.0 / (life * RATE))
			var w: float = TAU * ff / RATE
			var n: int = mini(int(life * 1.25 * RATE), l.size() - first)
			var side: float = clampf(pan + (0.35 * width if twin == 1 else -0.35 * width), -1.0, 1.0)
			var gl: float = amp * minf(1.0 - side, 1.0)
			var gr: float = amp * minf(1.0 + side, 1.0)
			var gs: float = amp * wet
			if glide == 0.0:
				var c: float = 2.0 * damp * cos(w)
				var d2: float = damp * damp
				var y1: float = 0.0
				var y2: float = -sin(w) / damp
				for i in n:
					var y: float = c * y1 - d2 * y2
					y2 = y1
					y1 = y
					l[first + i] += y * gl
					r[first + i] += y * gr
					send[first + i] += y * gs
			else:
				var ph: float = 0.0
				var e: float = 1.0
				for i in n:
					ph += w * (1.0 + glide * i / n)
					e *= damp
					var y: float = sin(ph) * e
					l[first + i] += y * gl
					r[first + i] += y * gr
					send[first + i] += y * gs


## Many tiny ringing bits scattered over time, thick at first, then thinning.
func grains(at: float, dur: float, count: int, low: float, high: float, life: float, gain: float, width: float = 0.8, bunch: float = 2.0) -> void:
	for k in count:
		var p: float = pow(rng.randf(), bunch)
		var f: float = low * pow(high / low, rng.randf())
		modal(at + p * dur, f, [1.0, 1.63, 2.41], gain * (1.0 - p * 0.75) * rng.randf_range(0.25, 1.0), life * rng.randf_range(0.5, 1.5), 9000.0, 0.004, width, 1.0)


## Pops with grit in them (stone, embers).
func pops(at: float, dur: float, count: int, low: float, high: float, gain: float, width: float = 0.8, bunch: float = 1.6) -> void:
	gain *= 1.7
	for k in count:
		var p: float = pow(rng.randf(), bunch)
		var f: float = low * pow(high / low, rng.randf())
		var d: float = rng.randf_range(0.006, 0.03)
		lay(noise(d, [[0.0, f], [d, f * 0.6]], 2.5, [[0.0, 0.0], [0.0004, 1.0], [d * 0.4, 0.25], [d, 0.0]]), at + p * dur, gain * (1.0 - p * 0.7) * rng.randf_range(0.2, 1.0), rng.randf_range(-width, width), 1.0)


## Meat: a dull slap that tears wetly.
func flesh(at: float, gain: float, size: float = 1.0) -> void:
	gain *= 1.6
	burst(at, 0.05 * size, 1500.0 * v, 500.0, 0.8, gain * 0.55, "band", 0.2)
	var d: float = 0.15 * size
	lay(noise(d, [[0.0, 520.0 * v], [d * 0.4, 900.0 * v], [d, 260.0]], 1.8, [[0.0, 0.0], [0.004, 0.9], [d * 0.3, 0.6], [d * 0.5, 0.25], [d, 0.0]], "band", 0.95), at, gain * 1.3, 0.12, 0.7)
	lay(noise(d, [[0.0, 2600.0], [d, 1100.0]], 1.2, [[0.0, 0.0], [0.006, 0.5], [d * 0.4, 0.22], [d, 0.0]], "band", 1.0), at + 0.004, gain * 0.55, -0.25, 0.8)
	for k in int(4 * size):   # little wet clicks
		var f: float = rng.randf_range(350.0, 800.0)
		punch(at + rng.randf_range(0.015, d), 0.018, f, f * 1.9, 0.02, 180.0, gain * 0.2, 1.0)


## Bone or wood giving way.
func crack(at: float, gain: float, count: int = 4, low: float = 900.0) -> void:
	gain *= 1.7
	var t: float = at
	for k in count:
		snap(t, gain * 0.6)
		modal(t, low * v * rng.randf_range(0.8, 1.5), [1.0, 1.58, 2.3, 3.4], gain * (1.0 - 0.15 * k), 0.05, 5000.0, 0.01, 0.3)
		t += rng.randf_range(0.006, 0.02)


## A throat: a buzzing source torn by roughness, shaped by an open mouth.
func throat(at: float, dur: float, pitch: Array, mouth: Array, amp: Array, rough: float, breath: float, gain: float, pan: float = 0.0) -> void:
	var n: int = int(dur * RATE)
	var src := PackedFloat32Array()
	src.resize(n)
	var ph: float = 0.0
	var sub: float = 0.0
	var tear: float = 1.0
	var f: float = 0.0
	var a: float = 0.0
	var air: float = 0.0
	for i in n:
		if i % 32 == 0:
			var t: float = i / RATE
			f = env(pitch, t) * (1.0 + rough * 0.12 * (rng.randf() - 0.5))
			a = env(amp, t)
			tear += 0.22 * (rng.randf_range(1.0 - rough, 1.0 + rough) - tear)
		ph = fmod(ph + f / RATE, 1.0)
		sub = fmod(sub + f * 0.5 / RATE, 1.0)
		var s: float = (1.0 - 2.0 * ph) * 0.7 + (sin(TAU * sub) + 0.4 * sin(TAU * 3.0 * sub)) * 0.5
		air += 0.35 * ((rng.randf() * 2.0 - 1.0) - air)
		src[i] = (s * tear + air * breath * 2.2) * a
	# the mouth: resonances that open and close
	var out := PackedFloat32Array()
	out.resize(n)
	out.fill(0.0)
	for band in [[1.0, 1.0, 4.0], [2.3, 0.6, 6.0], [4.6, 0.3, 7.0], [0.35, 0.8, 2.0]]:
		var ic1: float = 0.0
		var ic2: float = 0.0
		var k: float = 1.0 / band[2]
		var a1: float = 0.0
		var a2: float = 0.0
		var a3: float = 0.0
		for i in n:
			if i % 64 == 0:
				var g: float = tan(PI * minf(env(mouth, i / RATE) * band[0], 15000.0) / RATE)
				a1 = 1.0 / (1.0 + g * (g + k))
				a2 = g * a1
				a3 = g * a2
			var v3: float = src[i] - ic2
			var v1: float = a1 * ic1 + a2 * v3
			var v2: float = ic2 + a2 * ic1 + a3 * v3
			ic1 = 2.0 * v1 - ic1
			ic2 = 2.0 * v2 - ic2
			out[i] += v1 * k * band[1]
	lay(out, at, gain, pan, 1.0)


## Squash everything so far: thicker, angrier. The deep part and the rest are
## squashed APART, so the weight never swallows the crack and the grit (and a
## blow still speaks on small speakers). grit = how loud the upper part is.
func drive(amount: float, grit: float = 1.0) -> void:
	var c: float = 1.0 - exp(-TAU * 170.0 / RATE)
	var deep := [PackedFloat32Array(), PackedFloat32Array()]
	var top_deep: float = 0.0001
	var top_high: float = 0.0001
	for ch in 2:
		var x: PackedFloat32Array = l if ch == 0 else r
		var d := PackedFloat32Array()
		d.resize(x.size())
		var a: float = 0.0
		var b: float = 0.0
		for i in x.size():
			a += c * (x[i] - a)
			b += c * (a - b)
			d[i] = b
			top_deep = maxf(top_deep, absf(b))
			if i > 60:   # (the first click doesn't count)
				top_high = maxf(top_high, absf(x[i] - b))
		deep[ch] = d
	var norm: float = 1.0 / tanh(amount)
	for ch in 2:
		var x: PackedFloat32Array = l if ch == 0 else r
		var d: PackedFloat32Array = deep[ch]
		for i in x.size():
			x[i] = tanh(d[i] / top_deep * amount) * norm * 0.5 + tanh((x[i] - d[i]) / top_high * amount * 1.25) * norm * 0.7 * grit
	for i in send.size():
		send[i] = (l[i] + r[i]) * 0.5


## THE HALL: early echoes off the near walls, then eight long delays feeding
## each other, each bounce darker. seconds = how long it rings, dark = Hz.
func hall(wet: float, seconds: float, dark: float = 3200.0, size: float = 1.0) -> void:
	var dry: int = l.size()
	var n: int = dry + int(seconds * 0.85 * RATE)
	l.resize(n)
	r.resize(n)
	send.resize(n)
	for i in range(dry, n):
		l[i] = 0.0
		r[i] = 0.0
		send[i] = 0.0
	# The hall doesn't boom: its input loses the deepest lows.
	var lp: float = 0.0
	for i in n:
		lp += 0.02 * (send[i] - lp)
		send[i] -= lp
	for tap in [[0.0113, 0.5, -0.8], [0.0171, 0.42, 0.7], [0.0237, 0.36, -0.35], [0.0319, 0.3, 0.9], [0.0431, 0.24, -0.9], [0.0587, 0.19, 0.4]]:
		var d: int = int(tap[0] * size * RATE)
		var gl: float = wet * tap[1] * minf(1.0 - tap[2], 1.0)
		var gr: float = wet * tap[1] * minf(1.0 + tap[2], 1.0)
		var s: float = 0.0
		for i in range(d, n):
			s += 0.4 * (send[i - d] - s)
			l[i] += s * gl
			r[i] += s * gr
	var lens: Array[int] = []
	var at: Array[int] = []
	var pos: Array[int] = []
	var gains: Array[float] = []
	var low: Array[float] = []
	var total: int = 0
	for base in [1123, 1277, 1433, 1597, 1789, 1949, 2137, 2351]:
		var len: int = int(base * size)
		lens.append(len)
		at.append(total)
		pos.append(0)
		low.append(0.0)
		gains.append(pow(10.0, -3.0 * len / (seconds * RATE)))
		total += len
	var line := PackedFloat32Array()
	line.resize(total)
	line.fill(0.0)
	var soft: float = 1.0 - exp(-TAU * dark / RATE)
	var pre: int = int(0.018 * size * RATE)
	var g: float = wet * 0.42
	for i in n:
		var x: float = send[i - pre] if i >= pre else 0.0
		var sum: float = 0.0
		for k in 8:
			var q: int = at[k] + pos[k]
			low[k] += soft * (line[q] - low[k])
			sum += low[k]
		sum *= 0.25
		for k in 8:
			var p: int = pos[k]
			line[at[k] + p] = x + (low[k] - sum) * gains[k]
			p += 1
			pos[k] = 0 if p == lens[k] else p
		l[i] += (low[0] - low[2] + low[4] - low[6]) * g
		r[i] += (low[1] - low[3] + low[5] - low[7]) * g


## How loud it FEELS: the loudest 50 ms, ignoring the deepest rumble (dB).
static func loudness(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var win: int = int(RATE / 20.0)
	var k: float = 1.0 - TAU * 90.0 / RATE
	var ha: float = 0.0
	var hb: float = 0.0
	var pa: float = 0.0
	var pb: float = 0.0
	var acc: float = 0.0
	var best: float = 0.0
	for i in a.size():
		ha = k * (ha + a[i] - pa)
		hb = k * (hb + b[i] - pb)
		pa = a[i]
		pb = b[i]
		acc += (ha * ha + hb * hb) * 0.5
		if i % win == win - 1:
			best = maxf(best, acc / win)
			acc = 0.0
	best = maxf(best, acc / win)
	return 10.0 * log(best + 1e-12) / log(10.0)


## Level it, round off the peaks, trim the silence, make it a playable file.
func finish(loud_db: float, mono: bool = false, loop_fade: float = 0.0) -> AudioStreamWAV:
	# no rumble below hearing, no DC
	for ch in [l, r]:
		var y: float = 0.0
		var px: float = 0.0
		for i in ch.size():
			y = 0.9965 * (y + ch[i] - px)
			px = ch[i]
			ch[i] = y
	var top: float = 0.0001
	for i in l.size():
		top = maxf(top, maxf(absf(l[i]), absf(r[i])))
	var gain: float = pow(10.0, (loud_db - loudness(l, r)) / 20.0)
	gain = minf(gain, 1.9 / top)     # (the peaks may be rounded off, not flattened)
	var n: int = l.size()
	if loop_fade > 0.0:
		var f: int = int(loop_fade * RATE)
		n -= f
		for i in f:
			var k: float = float(i) / f
			l[i] = l[i] * sqrt(k) + l[n + i] * sqrt(1.0 - k)
			r[i] = r[i] * sqrt(k) + r[n + i] * sqrt(1.0 - k)
	else:
		while n > 2000 and absf(l[n - 1] * gain) < 0.0006 and absf(r[n - 1] * gain) < 0.0006:
			n -= 1
	var tail: int = mini(int(0.03 * RATE), n)
	var pcm := PackedByteArray()
	var channels: int = 1 if mono else 2
	pcm.resize(44 + n * 2 * channels)
	for i in n:
		var g: float = gain
		if loop_fade == 0.0 and i > n - tail:
			g *= float(n - i) / tail
		var a: float = _round(l[i] * g)
		var b: float = _round(r[i] * g)
		if mono:
			pcm.encode_s16(44 + i * 2, int((a + b) * 0.5 * 32600.0))
		else:
			pcm.encode_s16(44 + i * 4, int(a * 32600.0))
			pcm.encode_s16(46 + i * 4, int(b * 32600.0))
	var tag := func(at: int, s: String):
		for i in 4:
			pcm[at + i] = s.unicode_at(i)
	tag.call(0, "RIFF")
	pcm.encode_u32(4, pcm.size() - 8)
	tag.call(8, "WAVE")
	tag.call(12, "fmt ")
	pcm.encode_u32(16, 16)
	pcm.encode_u16(20, 1)
	pcm.encode_u16(22, channels)
	pcm.encode_u32(24, int(RATE))
	pcm.encode_u32(28, int(RATE) * 2 * channels)
	pcm.encode_u16(32, 2 * channels)
	pcm.encode_u16(34, 16)
	tag.call(36, "data")
	pcm.encode_u32(40, pcm.size() - 44)
	var wav := AudioStreamWAV.load_from_buffer(pcm, {"compress/mode": 2, "edit/trim": false, "edit/normalize": false})
	if loop_fade > 0.0:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


static func _round(x: float) -> float:
	var a: float = absf(x)
	if a <= 0.7:
		return x
	return signf(x) * (0.7 + 0.28 * tanh((a - 0.7) / 0.28))
