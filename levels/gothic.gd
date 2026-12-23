extends RefCounted
## THE MOTIFS OF THE DEAD WORLD, drawn with levels/brush.gd and shared by the
## props, the walls and the horizon: pointed arches and tracery, veiled and
## headless saints, kneeling mourners, drowned candles, prayer papers, swords
## planted as graves, crows, roots, spires.

const Brush = preload("res://levels/brush.gd")

const SOOT := Color(0.04, 0.04, 0.046)
const ASH := Color(0.44, 0.43, 0.43)
const BONE := Color(0.62, 0.585, 0.52)
const IRON := Color(0.2, 0.195, 0.2)
const WAX := Color(0.6, 0.57, 0.5)
const CLOTH := Color(0.17, 0.155, 0.16)
const BLOOD := Color(0.17, 0.06, 0.06)
const PAPER := Color(0.55, 0.51, 0.44)
const WOOD := Color(0.2, 0.18, 0.165)


static func tone(c: Color, by: float, rng: RandomNumberGenerator) -> Color:
	var v: float = rng.randf_range(-by, by)
	return c.lightened(v) if v > 0.0 else c.darkened(-v)


# ------------------------------------------------------------ ARCHES
## The curve of a pointed arch from its left foot over the tip to its right.
static func arch(cx: float, spring: float, half: float, rise: float, n: int = 9) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n + 1:
		var t: float = float(k) / n
		pts.append(Vector2(cx - half * cos(t * PI * 0.5) ** 0.92, spring - rise * sin(t * PI * 0.5) ** 1.12))
	for k in range(n - 1, -1, -1):
		pts.append(Vector2(2.0 * cx - pts[k].x, pts[k].y))
	return pts


## The stone ribs around an opening, with a deep shadow inside it.
static func archivolt(ci: CanvasItem, curve: PackedVector2Array, foot: float, color: Color, rng: RandomNumberGenerator, wide: float = 5.0) -> void:
	var path := PackedVector2Array([Vector2(curve[0].x, foot)])
	path.append_array(curve)
	path.append(Vector2(curve[-1].x, foot))
	var cx: float = (curve[0].x + curve[-1].x) * 0.5
	for ring in 3:
		var out := PackedVector2Array()
		var grow: float = wide * (0.5 + ring * 1.05)
		for p in path:
			out.append(Vector2(p.x + signf(p.x - cx) * grow, p.y - (grow if p.y < foot - 1.0 else 0.0)))
		Brush.line(ci, out, Color(Brush.INK, 0.9), wide * 1.15)
		for k in out.size() - 1:   # each stone of the rib has its own grey; some are gone
			if rng.randf() < 0.07:
				continue
			ci.draw_line(out[k], out[k + 1], tone(color.lightened(0.07 - ring * 0.05), 0.09, rng), wide * 0.8, true)
			if out[k].x < cx:
				ci.draw_line(out[k] + Vector2(-0.6, -0.6), out[k + 1] + Vector2(-0.6, -0.6), Color(color.lightened(0.45), 0.4), 1.0, true)


## Window ribs without glass: mullions, two small arches and an eye. Partly fallen.
static func tracery(ci: CanvasItem, cx: float, foot: float, spring: float, half: float, rise: float, color: Color, rng: RandomNumberGenerator, thick: float = 4.5) -> void:
	var bars: Array = []
	bars.append(PackedVector2Array([Vector2(cx, foot), Vector2(cx, spring + 4)]))
	for s in [-1.0, 1.0]:
		bars.append(arch(cx + s * half * 0.5, spring + 6, half * 0.5, rise * 0.42, 5))
		bars.append(PackedVector2Array([Vector2(cx + s * half * 0.5, foot), Vector2(cx + s * half * 0.5, spring - rise * 0.2)]))
	var eye := Vector2(cx, spring - rise * 0.5)
	var r: float = half * 0.36
	bars.append(Brush.ellipse(eye, Vector2(r, r), 16, 0.3, TAU + 0.2))
	for k in 4:
		bars.append(Brush.ellipse(eye + Vector2.from_angle(PI * 0.25 + PI * 0.5 * k) * r * 0.5, Vector2(r, r) * 0.42, 9, 0.0, TAU - 0.01))
	for bar in bars:
		var part: PackedVector2Array = bar
		if rng.randf() < 0.4 and part.size() > 2:   # broken off
			part = part.slice(0, rng.randi_range(2, part.size()))
		elif part.size() == 2 and rng.randf() < 0.35:
			part = PackedVector2Array([part[0], part[0].lerp(part[1], rng.randf_range(0.2, 0.7)) + Vector2(rng.randf_range(-3, 3), 0)])
		if part.size() < 2:
			continue
		var t: float = thick * (0.7 if part.size() < 11 and part.size() > 8 else 1.0)
		Brush.line(ci, part, Color(Brush.INK, 0.95), t + 2.4)
		Brush.line(ci, part, color, t)
		Brush.line(ci, Transform2D(0, Vector2(-0.9, -0.9)) * part, Color(color.lightened(0.5), 0.55), 1.1)


# ------------------------------------------------------------ FIGURES OF STONE
## A standing saint, `tall` high, feet at `at`.
## kind: "veiled", "headless", "thorns", "angel", "knight"
static func saint(ci: CanvasItem, at: Vector2, tall: float, color: Color, rng: RandomNumberGenerator, kind: String) -> void:
	var o := func(x: float, y: float) -> Vector2: return at + Vector2(x, -y) * tall
	if kind == "angel":
		for s in [-1.0, 1.0]:
			var short: bool = s > 0.0   # one wing has broken off
			for k in (4 if short else 8):
				var t: float = k / 7.0
				var root: Vector2 = o.call(s * 0.07, 0.72 - t * 0.12)
				var tip: Vector2 = o.call(s * (0.2 + 0.17 * sin(t * PI * 0.8 + 0.5)), 1.04 - t * 0.85) if not short else o.call(s * (0.2 + 0.03 * k), 0.86 - t * 0.5)
				var bow: Vector2 = root.lerp(tip, 0.5) + Vector2(s * tall * 0.06, -tall * 0.05)
				Brush.limb(ci, Brush.smooth(PackedVector2Array([root, bow, tip]), false, 4), tall * 0.05, tall * 0.018, tone(color.darkened(0.2 + t * 0.15), 0.06, rng), Brush.ROUND)
	# The back of the robe.
	var back := Brush.smooth(PackedVector2Array([o.call(-0.13, 0.76), o.call(0.13, 0.76), o.call(0.17, 0.5), o.call(0.17, 0.22), o.call(0.225, 0.01), o.call(0.08, -0.02), o.call(-0.1, -0.02), o.call(-0.225, 0.01), o.call(-0.17, 0.24), o.call(-0.165, 0.5)]))
	Brush.solid(ci, back, color.darkened(0.45), Brush.CLOTH)
	Brush.ink(ci, back, tall * 0.012 + 0.5)
	# Deep folds running down to the hem.
	var n: int = 8
	for k in n:
		var i: int = (k * 3) % n
		var t: float = (i + 0.5) / n * 2.0 - 1.0
		var sway: float = rng.randf_range(-0.02, 0.02)
		var fold := PackedVector2Array([o.call(t * 0.085, 0.6), o.call(t * 0.11 + sway, 0.38), o.call(t * 0.15 - sway, 0.17), o.call(t * 0.19, rng.randf_range(-0.012, 0.02))])
		Brush.limb(ci, Brush.smooth(fold, false, 3), tall * 0.034, tall * 0.062, tone(color.darkened(0.12 if i % 2 else 0.0), 0.08, rng), Brush.ROUND)
	# Chest and shoulders.
	var chest := Brush.smooth(PackedVector2Array([o.call(-0.05, 0.8), o.call(0.05, 0.8), o.call(0.125, 0.755), o.call(0.135, 0.66), o.call(0.09, 0.54), o.call(0.0, 0.5), o.call(-0.09, 0.54), o.call(-0.135, 0.66), o.call(-0.125, 0.755)]))
	Brush.solid(ci, chest, color.lightened(0.03), Brush.ROUND)
	Brush.ink(ci, chest, tall * 0.008 + 0.5, true, 0.6)
	if kind == "knight":   # both hands on a sword as long as himself
		var blade := PackedVector2Array([o.call(-0.028, 0.5), o.call(0.028, 0.5), o.call(0.022, 0.05), o.call(0.0, 0.0), o.call(-0.022, 0.05)])
		Brush.solid(ci, blade, color.lightened(0.16), Brush.ROUGH)
		Brush.ink(ci, blade, 1.3)
		ci.draw_line(o.call(0, 0.48), o.call(0, 0.06), Color(Brush.INK, 0.5), 1.2)
		Brush.limb(ci, PackedVector2Array([o.call(-0.1, 0.515), o.call(0.1, 0.515)]), tall * 0.026, tall * 0.026, color.lightened(0.1), Brush.ROUND)
		Brush.limb(ci, PackedVector2Array([o.call(0, 0.63), o.call(0, 0.52)]), tall * 0.026, tall * 0.026, color, Brush.ROUND)
	for s in [-1.0, 1.0]:   # long sleeves; the hands meet
		var hands: Vector2 = o.call(s * 0.012, 0.6 if kind == "knight" else 0.645)
		var arm := Brush.smooth(PackedVector2Array([o.call(s * 0.115, 0.735), o.call(s * 0.135, 0.6), o.call(s * 0.085, 0.545), hands]), false, 4)
		Brush.limb(ci, arm, tall * 0.062, tall * 0.036, color.lightened(0.02), Brush.ROUND)
		var hang := PackedVector2Array([o.call(s * 0.125, 0.6), o.call(s * 0.07, 0.56), o.call(s * 0.06, 0.38 + rng.randf_range(0.0, 0.05)), o.call(s * 0.1, 0.33), o.call(s * 0.135, 0.42)])
		Brush.solid(ci, Brush.smooth(hang), color.darkened(0.16), Brush.CLOTH)
		Brush.ink(ci, Brush.smooth(hang), 1.0, true, 0.6)
	if kind != "knight":
		var palms := Brush.smooth(PackedVector2Array([o.call(-0.02, 0.63), o.call(0.0, 0.725), o.call(0.02, 0.63), o.call(0.0, 0.6)]))
		Brush.solid(ci, palms, color.lightened(0.2), Brush.ROUND)
		Brush.ink(ci, palms, 1.0)
	match kind:
		"headless":
			var neck := Brush.rough(PackedVector2Array([o.call(-0.036, 0.84), o.call(-0.01, 0.86), o.call(0.034, 0.825), o.call(0.045, 0.78), o.call(-0.045, 0.78)]), tall * 0.006, rng, 5.0)
			Brush.solid(ci, neck, color.lightened(0.28), Brush.ROUGH)
			Brush.ink(ci, neck, 1.2)
			ci.draw_line(o.call(0.01, 0.8), o.call(0.03, 0.55), Color(0.03, 0.02, 0.02, 0.6), tall * 0.014, true)
		_:
			var veil := Brush.smooth(PackedVector2Array([o.call(0.0, 1.0), o.call(0.05, 0.975), o.call(0.068, 0.9), o.call(0.075, 0.82), o.call(0.125, 0.735), o.call(0.06, 0.7), o.call(0.03, 0.76), o.call(-0.03, 0.76), o.call(-0.06, 0.7), o.call(-0.125, 0.735), o.call(-0.075, 0.82), o.call(-0.068, 0.9), o.call(-0.05, 0.975)]))
			Brush.solid(ci, veil, color.lightened(0.06), Brush.ROUND)
			Brush.ink(ci, veil, tall * 0.009 + 0.5)
			if kind == "veiled":   # a face under wet cloth
				for s in [-1.0, 1.0]:
					Brush.soft(ci, o.call(s * 0.022, 0.895), Vector2(tall * 0.02, tall * 0.018), Color(0.01, 0.01, 0.015, 0.95))
				Brush.soft(ci, o.call(0, 0.845), Vector2(tall * 0.018, tall * 0.01), Color(0.01, 0.01, 0.015, 0.7))
				ci.draw_line(o.call(0.002, 0.91), o.call(0.0, 0.865), Color(color.lightened(0.5), 0.5), 1.6, true)
				for k in 5:
					var x: float = lerpf(-0.055, 0.055, k / 4.0)
					ci.draw_line(o.call(x * 0.8, 0.95 - absf(x)), o.call(x * 1.4, 0.76), Color(Brush.INK, 0.35), 1.2, true)
			else:   # an empty hood
				Brush.flat(ci, Brush.smooth(PackedVector2Array([o.call(0.0, 0.955), o.call(0.036, 0.91), o.call(0.034, 0.83), o.call(0.0, 0.795), o.call(-0.034, 0.83), o.call(-0.036, 0.91)])), Color(0.008, 0.008, 0.012))
	if kind == "thorns":   # a crown of thorns worn as a halo
		var c: Vector2 = o.call(0, 0.9)
		thorns(ci, c, tall * 0.15, color.darkened(0.5), rng)
	for k in 3:   # it has wept for centuries
		var x: float = rng.randf_range(-0.09, 0.09)
		ci.draw_line(o.call(x, 0.74), o.call(x * 1.3, rng.randf_range(0.2, 0.5)), Color(0.02, 0.02, 0.025, 0.5), rng.randf_range(1.0, 2.6), true)


static func thorns(ci: CanvasItem, c: Vector2, r: float, color: Color, rng: RandomNumberGenerator) -> void:
	for ring in 2:
		var pts := PackedVector2Array()
		for k in 25:
			pts.append(c + Vector2.from_angle(TAU * k / 24.0) * r * (1.0 + 0.07 * sin(k * 2.1 + ring * 3.0)))
		Brush.line(ci, pts, Brush.INK, r * 0.12 + 1.6)
		Brush.line(ci, pts, color.lightened(0.2), r * 0.12)
	for k in 17:
		var a: float = TAU * k / 17.0 + rng.randf_range(-0.1, 0.1)
		var p: Vector2 = c + Vector2.from_angle(a) * r
		var tip: Vector2 = c + Vector2.from_angle(a + rng.randf_range(-0.2, 0.2)) * r * rng.randf_range(1.25, 1.6)
		Brush.flat(ci, PackedVector2Array([p + Vector2.from_angle(a + PI * 0.5) * r * 0.06, tip, p - Vector2.from_angle(a + PI * 0.5) * r * 0.06]), color.lightened(0.12))


## Someone who knelt down to pray and turned to ash. `side` = which way (1 / -1).
static func mourner(ci: CanvasItem, at: Vector2, tall: float, color: Color, rng: RandomNumberGenerator, side: float = 1.0) -> void:
	var o := func(x: float, y: float) -> Vector2: return at + Vector2(x * side, -y) * tall
	var shape := PackedVector2Array([o.call(-0.52, 0.0), o.call(-0.5, 0.16), o.call(-0.32, 0.42), o.call(-0.2, 0.7), o.call(-0.02, 0.86), o.call(0.12, 0.97), o.call(0.27, 0.93), o.call(0.33, 0.78), o.call(0.28, 0.66), o.call(0.36, 0.5), o.call(0.33, 0.3), o.call(0.44, 0.1), o.call(0.46, 0.0), o.call(0.0, -0.05)])
	var body := Brush.smooth(shape)
	Brush.soft(ci, at + Vector2(tall * 0.05, 2), Vector2(tall * 0.75, tall * 0.2), Color(0, 0, 0, 0.7))
	Brush.solid(ci, body, color, Brush.CLOTH)
	for k in 7:   # the shroud drags in long folds from the neck
		var t: float = k / 6.0
		var fold := Brush.smooth(PackedVector2Array([o.call(0.08 - t * 0.12, 0.82 - t * 0.05), o.call(-0.05 - t * 0.17, 0.5), o.call(0.22 - t * 0.68, 0.02)]), false, 4)
		Brush.line(ci, fold, Color(Brush.INK, 0.6), tall * 0.022)
		Brush.line(ci, Transform2D(0, Vector2(-tall * 0.018, 0)) * fold, Color(color.lightened(0.5), 0.35), tall * 0.012 + 0.4)
	Brush.flat(ci, Brush.smooth(PackedVector2Array([o.call(0.2, 0.86), o.call(0.29, 0.8), o.call(0.26, 0.68), o.call(0.16, 0.7)])), Color(0.01, 0.01, 0.013))
	Brush.limb(ci, Brush.smooth(PackedVector2Array([o.call(0.02, 0.6), o.call(0.2, 0.42), o.call(0.36, 0.56)]), false, 4), tall * 0.11, tall * 0.05, color.lightened(0.06), Brush.ROUND)
	Brush.ink(ci, body, tall * 0.014 + 0.6)
	Brush.crack(ci, o.call(-0.1, 0.66), tall * 0.4, rng, 1.6)


# ------------------------------------------------------------ SMALL THINGS
## Where the candles of a heap stand: [foot, height, width, still burning].
static func candle_spots(key: int, spread: float, tall: float, n: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = key
	var spots: Array = []
	for k in n:
		var t: float = (k + 0.5) / n * 2.0 - 1.0
		var x: float = t * spread + r.randf_range(-2.0, 2.0)
		var h: float = tall * (1.0 - 0.6 * absf(t)) * r.randf_range(0.45, 1.0)
		spots.append([Vector2(x, r.randf_range(-3.0, 3.0)), maxf(h, 5.0), r.randf_range(4.0, 7.0), r.randf() < 0.42])
	spots.sort_custom(func(a, b): return a[0].y < b[0].y)
	return spots


## Drowned candles: they melted into one another long ago.
static func candles(ci: CanvasItem, at: Vector2, spots: Array, spread: float, rng: RandomNumberGenerator) -> void:
	var pool := PackedVector2Array()
	for k in 14:
		var a: float = TAU * k / 14.0
		pool.append(at + Vector2(cos(a) * spread * rng.randf_range(1.1, 1.5), 2.0 + sin(a) * 6.5 * rng.randf_range(0.8, 1.25)))
	pool = Brush.smooth(pool, true, 3)
	Brush.solid(ci, pool, WAX.darkened(0.3), Brush.BONE)
	Brush.ink(ci, pool, 1.2, true, 0.6)
	for s in spots:
		var p: Vector2 = at + s[0]
		var half: float = s[2] * 0.5
		var top: float = p.y - s[1]
		var c := tone(WAX, 0.1, rng)
		var body := Brush.smooth(PackedVector2Array([Vector2(p.x - half, top), Vector2(p.x, top + 1.6), Vector2(p.x + half, top - 1.0), Vector2(p.x + half * 1.05, lerpf(top, p.y, 0.5)), Vector2(p.x + half * 1.7, p.y + 1), Vector2(p.x - half * 1.8, p.y + 1), Vector2(p.x - half * 1.1, lerpf(top, p.y, 0.6))]), true, 3)
		Brush.solid(ci, body, c, Brush.BONE)
		Brush.ink(ci, body, 1.0, true, 0.7)
		for k in 2:   # runs of wax
			var x: float = p.x + rng.randf_range(-half, half)
			var end: float = lerpf(top, p.y + 3.0, rng.randf_range(0.4, 1.0))
			ci.draw_line(Vector2(x, top + 1), Vector2(x, end), c.lightened(0.12), 1.8, true)
			ci.draw_circle(Vector2(x, end), 1.3, c.lightened(0.16))
		ci.draw_line(Vector2(p.x, top + 1), Vector2(p.x + 0.6, top - 3), Brush.INK, 1.2)


## A prayer paper hanging from `at`, curled and stained.
static func paper(ci: CanvasItem, at: Vector2, long: float, rng: RandomNumberGenerator) -> void:
	var half: float = long * 0.17
	var lean: float = rng.randf_range(-0.25, 0.25) * long
	var pts := PackedVector2Array([at + Vector2(-half, 0), at + Vector2(half, 0.6), at + Vector2(half + lean * 0.4, long * 0.5), at + Vector2(half * 0.8 + lean, long * rng.randf_range(0.8, 1.05)), at + Vector2(-half * 0.3 + lean, long * rng.randf_range(0.7, 0.95)), at + Vector2(-half * 1.1 + lean, long), at + Vector2(-half + lean * 0.4, long * 0.5)])
	Brush.flat(ci, Transform2D(0, Vector2(1.6, 1.8)) * pts, Color(0, 0, 0, 0.5))
	Brush.solid(ci, pts, tone(PAPER, 0.16, rng), Brush.ROUGH)
	Brush.ink(ci, pts, 0.9, true, 0.7)
	for k in 4:   # one line of a prayer nobody can read
		var y: float = long * (0.16 + k * 0.17)
		var x: float = lean * 0.4 * (y / long)
		ci.draw_line(at + Vector2(x - half * 0.35, y), at + Vector2(x + half * rng.randf_range(0.0, 0.45), y + rng.randf_range(-1.0, 1.6)), Color(BLOOD, 0.85), 1.3)


## A sword stuck in the ground over someone.
static func sword(ci: CanvasItem, at: Vector2, tall: float, lean: float, rng: RandomNumberGenerator, wrap: bool = true) -> void:
	var up := Vector2(lean, -1.0).normalized()
	var side := Vector2(-up.y, up.x)
	var guard: Vector2 = at + up * tall * 0.7
	var steel := tone(Color(0.33, 0.33, 0.345), 0.12, rng)
	Brush.soft(ci, at + Vector2(2, 1), Vector2(tall * 0.2, tall * 0.07), Color(0, 0, 0, 0.75))
	var w: float = tall * 0.036
	var blade := PackedVector2Array([at - side * w, guard - side * w * 1.15, guard + side * w * 1.15, at + side * w])
	Brush.solid(ci, blade, steel, Brush.METAL)
	Brush.ink(ci, blade, 1.1)
	Brush.limb(ci, Brush.smooth(PackedVector2Array([guard - side * tall * 0.13 + up * tall * 0.02, guard, guard + side * tall * 0.13 + up * tall * 0.02]), false, 3), tall * 0.035, tall * 0.035, IRON, Brush.METAL)
	Brush.limb(ci, PackedVector2Array([guard, guard + up * tall * 0.25]), tall * 0.036, tall * 0.03, Color(0.14, 0.11, 0.1), Brush.WOOD)
	ci.draw_circle(guard + up * tall * 0.28, tall * 0.032 + 0.8, Brush.INK)
	ci.draw_circle(guard + up * tall * 0.28, tall * 0.032, IRON.lightened(0.15))
	if wrap and rng.randf() < 0.6:   # a rag tied to the hilt
		var p: Vector2 = guard + up * tall * 0.06
		var long: float = tall * rng.randf_range(0.25, 0.45)
		var rag := Brush.smooth(PackedVector2Array([p + Vector2(-2, 0), p + Vector2(3, 1), p + Vector2(10, long * 0.5), p + Vector2(7, long), p + Vector2(3, long * 0.7), p + Vector2(1, long * 0.95), p + Vector2(-1, long * 0.4)]))
		Brush.solid(ci, rag, BLOOD.lightened(0.06), Brush.CLOTH)
		Brush.ink(ci, rag, 1.0)
	Brush.soft(ci, at + Vector2(0, 1), Vector2(tall * 0.13, tall * 0.045), Color(ASH.darkened(0.45), 1.0))


## A crow. It does not fly away.
static func crow(ci: CanvasItem, at: Vector2, size: float, side: float) -> void:
	var o := func(x: float, y: float) -> Vector2: return at + Vector2(x * side, -y) * size
	for x in [-0.05, 0.12]:
		ci.draw_line(o.call(x, 0.3), o.call(x + 0.02, 0.0), Color(0.05, 0.05, 0.05), maxf(size * 0.05, 1.0))
	var body := Brush.smooth(PackedVector2Array([o.call(0.62, 0.86), o.call(0.42, 1.0), o.call(0.24, 0.92), o.call(0.1, 0.72), o.call(-0.3, 0.5), o.call(-0.85, 0.12), o.call(-0.8, 0.06), o.call(-0.3, 0.22), o.call(0.1, 0.24), o.call(0.32, 0.42), o.call(0.4, 0.72)]), true, 4)
	Brush.flat(ci, body, Color(0.035, 0.035, 0.042))
	Brush.flat(ci, PackedVector2Array([o.call(0.46, 0.92), o.call(0.8, 0.78), o.call(0.44, 0.78)]), Color(0.1, 0.1, 0.1))
	Brush.line(ci, Brush.smooth(PackedVector2Array([o.call(0.4, 1.0), o.call(0.22, 0.92), o.call(0.05, 0.72), o.call(-0.4, 0.47)]), false, 4), Color(0.34, 0.35, 0.38, 0.8), maxf(size * 0.05, 0.9))
	Brush.line(ci, PackedVector2Array([o.call(0.12, 0.55), o.call(-0.25, 0.36), o.call(-0.6, 0.2)]), Color(0.22, 0.23, 0.25, 0.8), maxf(size * 0.04, 0.8))


## Roots crawling from `at` in direction `angle`.
static func root(ci: CanvasItem, at: Vector2, angle: float, long: float, thick: float, color: Color, rng: RandomNumberGenerator, squash: float = 0.6, depth: int = 2) -> void:
	var pts := PackedVector2Array([at])
	var p := at
	var a := angle
	var n: int = maxi(3, roundi(long / 26.0))
	for k in n:
		a += rng.randf_range(-0.5, 0.5)
		p += Vector2(cos(a), sin(a) * squash) * long / n
		pts.append(p)
		if depth > 0 and k > 0 and rng.randf() < 0.45:
			root(ci, p, a + (0.8 if rng.randf() < 0.5 else -0.8), long * 0.45, thick * 0.5, color, rng, squash, depth - 1)
	var curve := Brush.smooth(pts, false, 4)
	Brush.line(ci, Transform2D(0, Vector2(thick * 0.2, thick * 0.55)) * curve, Color(0, 0, 0, 0.4), thick * 1.3)
	Brush.limb(ci, curve, thick, thick * 0.2, color, Brush.WOOD)


## A dead branch that forks and forks.
static func branch(ci: CanvasItem, from: Vector2, angle: float, long: float, thick: float, depth: int, color: Color, rng: RandomNumberGenerator) -> void:
	var spine := PackedVector2Array([from])
	var p := from
	var a: float = angle
	for k in 4:
		a += rng.randf_range(-0.34, 0.34)
		p += Vector2.from_angle(a) * long / 4.0
		spine.append(p)
	if depth > 0:
		branch(ci, p, a - rng.randf_range(0.3, 0.8), long * 0.62, thick * 0.55, depth - 1, color, rng)
		branch(ci, p, a + rng.randf_range(0.25, 0.75), long * 0.55, thick * 0.55, depth - 1, color, rng)
		if depth > 1:
			branch(ci, spine[2], a + (1.0 if rng.randf() < 0.5 else -1.0), long * 0.5, thick * 0.42, depth - 2, color, rng)
	Brush.limb(ci, Brush.smooth(spine, false, 3), thick, thick * 0.5 if depth > 0 else 0.7, color, Brush.WOOD)


## A ruined spire on the horizon, one flat grey (the fog does the rest).
static func spire(ci: CanvasItem, x: float, base: float, half: float, tall: float, color: Color, sky: Color, rng: RandomNumberGenerator) -> void:
	var lean: float = rng.randf_range(-0.05, 0.05)
	var t := Transform2D(Vector2(1, 0), Vector2(-lean, 1), Vector2(x, base))
	var broken: bool = rng.randf() < 0.45
	var shaft: float = tall * rng.randf_range(0.5, 0.65)
	Brush.flat(ci, t * PackedVector2Array([Vector2(-half, 0), Vector2(-half * 0.8, -shaft), Vector2(half * 0.8, -shaft), Vector2(half, 0)]), color)
	if broken:
		var pts := PackedVector2Array([Vector2(-half * 0.8, -shaft + 2)])
		for k in 7:
			pts.append(Vector2(lerpf(-half * 0.8, half * 0.8, k / 6.0), -shaft - rng.randf_range(0.0, tall * 0.2) * (1.0 if k < 4 else 0.4)))
		pts.append(Vector2(half * 0.8, -shaft + 2))
		Brush.flat(ci, t * pts, color)
	else:
		Brush.flat(ci, t * PackedVector2Array([Vector2(-half * 0.86, -shaft + 1), Vector2(-half * 0.3, -shaft - (tall - shaft) * 0.55), Vector2(0, -tall), Vector2(half * 0.3, -shaft - (tall - shaft) * 0.55), Vector2(half * 0.86, -shaft + 1)]), color)
		for k in 6:   # crockets
			var y: float = -shaft - (tall - shaft) * k / 7.0
			var s: float = half * 0.8 * (1.0 - k / 6.4) + 1.5
			for m in [-1.0, 1.0]:
				Brush.flat(ci, t * PackedVector2Array([Vector2(m * s * 0.7, y), Vector2(m * (s + half * 0.12), y - half * 0.2), Vector2(m * s * 0.6, y - half * 0.3)]), color)
	for m in [-1.0, 1.0]:   # small towers at its corners
		var s: float = shaft * rng.randf_range(0.95, 1.25)
		Brush.flat(ci, t * PackedVector2Array([Vector2(m * half * 1.15, 0), Vector2(m * half * 1.05, -shaft * 0.9), Vector2(m * half * 0.9, -s), Vector2(m * half * 0.75, -shaft * 0.9), Vector2(m * half * 0.7, 0)]), color)
	for row in 3:   # empty windows: the sky shows through
		var y: float = -shaft * (0.3 + row * 0.27)
		for m in ([-0.35, 0.35] if row < 2 else [0.0]):
			var slit := arch(m * half, y, half * 0.13, half * 0.32, 4)
			slit.append(Vector2(m * half + half * 0.13, y + shaft * 0.13))
			slit.append(Vector2(m * half - half * 0.13, y + shaft * 0.13))
			Brush.flat(ci, t * slit, sky)
