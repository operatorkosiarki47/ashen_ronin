extends "res://tools/paint/figure.gd"
## MORE HANDS for the arena set pieces (tools/figures/props_*.gd): broken
## edges, pointed arches, carved cloth, candles, chains, skulls, bones, roots.
## Every part of a props recipe is one piece, named; (0, 0) = the middle of its
## foot. levels/pieces.gd puts them in the arenas.

const CARVED := {"bulge": 4.5, "depth": 0.9, "fray": 0.5, "fray_freq": 0.4, "fold": 0.9, "fold_freq": 0.22, "dent": 0.35, "dent_freq": 0.3, "crack": 0.8, "crack_freq": 0.07, "stain": 0.5, "wear": 0.55, "ash": 0.6}
const WAX := {"bulge": 3.0, "depth": 0.9, "fray": 0.5, "fray_freq": 0.5, "dent": 0.5, "dent_freq": 0.3, "stain": 0.45, "wear": 0.35, "gloss": 0.12, "ash": 0.15}
const PAPER := {"bulge": 0.8, "depth": 0.5, "fray": 0.5, "fray_freq": 0.8, "fold": 0.2, "stain": 0.7, "wear": 0.3, "ash": 0.0}
const ROCK := {"bulge": 7.0, "depth": 0.8, "fray": 1.3, "fray_freq": 0.25, "dent": 1.7, "dent_freq": 0.13, "crack": 1.1, "crack_freq": 0.05, "stain": 0.5, "wear": 0.6, "ash": 0.65}
const GLASS_ICE := {"bulge": 5.0, "depth": 0.9, "fray": 0.4, "dent": 0.6, "dent_freq": 0.12, "crack": 0.7, "crack_freq": 0.05, "stain": 0.2, "wear": 0.9, "gloss": 0.55, "ash": 0.5}
const HOLE := {"bulge": 2.0, "depth": 0.0, "fray": 0.5, "stain": 0.0, "wear": 0.0, "ash": 0.0, "low_dark": 0.0, "shadow": 0.0, "ink": 0.0}

const STONE_1 := Color("5c5a5b")
const STONE_2 := Color("4b4a4c")
const STONE_3 := Color("3a393c")
const STONE_4 := Color("29292c")
const WAX_C := Color("8c8475")
const NIGHT := Color("070709")
const TIMBER := Color("33302d")

var rng := RandomNumberGenerator.new()


func begin(called: String, key: int = 1) -> void:
	part("Piece", called)
	rng.seed = key * 977 + 13


func r(a: float, b: float) -> float:
	return rng.randf_range(a, b)


## Straight-edged block with corners knocked about.
func block(x: float, y: float, w: float, h: float, color: Color, more: Dictionary = {}, stuff: Dictionary = STONE) -> void:
	var j: float = minf(minf(w, h) * 0.12, 2.5)
	var p: Array = [S(x + r(0, j), y + r(-j, j) * 0.4), S(x + w * r(0.3, 0.7), y + r(-j, j) * 0.5), S(x + w - r(0, j), y + r(-j, j) * 0.4), S(x + w + r(-j, j) * 0.3, y + h * r(0.4, 0.6)), S(x + w - r(0, j) * 0.6, y + h), S(x + r(0, j) * 0.6, y + h)]
	if w > 16.0 and rng.randf() < 0.35:   # a corner is gone
		p[2] = S(x + w - r(3, 7), y)
		p.insert(3, S(x + w, y + r(3, 6)))
	shape(p, stuff, color, more)


## Points along a broken top edge from (x0, y) to (x1, y).
func torn(x0: float, x1: float, y: float, amount: float, n: int = 8) -> Array:
	var out: Array = []
	for k in n + 1:
		out.append(S(lerpf(x0, x1, float(k) / n) + (r(-2, 2) if k > 0 and k < n else 0.0), y + (r(-amount, 0) if k % 2 else r(0, amount * 0.7))))
	return out


## A pointed arch: left foot -> tip -> right foot. n points on each side.
func arch(cx: float, spring: float, half: float, rise: float, n: int = 5) -> Array:
	var left: Array = []
	for k in n + 1:
		var t: float = float(k) / n * PI * 0.5
		left.append(Vector2(cx - half * pow(maxf(cos(t), 0.0), 0.9), spring - rise * pow(sin(t), 1.15)))
	var out: Array = []
	for p in left:
		out.append(S(p.x, p.y) if p == left[n] else V(p.x, p.y))
	for k in range(n - 1, -1, -1):
		out.append(V(2.0 * cx - left[k].x, left[k].y))
	return out


## A thin shaft of a pier with its base.
func shaft(x: float, y0: float, y1: float, w: float, color: Color) -> void:
	shape([S(x - w * 0.5, y0), S(x - w * 0.5, y1), S(x + w * 0.5, y1), S(x + w * 0.5, y0)], STONE, color, {"bulge": w * 0.5, "crack": 0.8, "dent": 0.5, "fray": 0.5})
	shape([S(x - w * 0.72, y0), S(x - w * 0.6, y0 - 5), S(x + w * 0.6, y0 - 5), S(x + w * 0.72, y0)], STONE, color.lightened(0.08))


func candle(x: float, y: float, h: float, w: float) -> void:
	var c: Color = WAX_C.darkened(r(0.0, 0.3))
	shape([S(x - w * 0.5, y - h), V(x, y - h + 1.2), S(x + w * 0.5, y - h - r(0, 1.5)), V(x + w * 0.55, y - h * 0.5), V(x + w * r(0.7, 1.1), y), V(x - w * r(0.7, 1.1), y), V(x - w * 0.55, y - h * 0.4)], WAX, c)
	for k in 2:
		var dx: float = r(-w * 0.4, w * 0.4)
		limb([V(x + dx, y - h + 1), V(x + dx + r(-0.6, 0.6), y - h * r(0.2, 0.7))], 1.0, 1.9, WAX, c.lightened(0.12), {"shadow": 0.3})
	limb([V(x, y - h + 0.5), V(x + r(-0.6, 0.6), y - h - 2.6)], 0.7, 0.5, FLAT, SOOT, {"shadow": 0.0})


func chain(a: Vector2, b: Vector2, slack: float, size: float = 5.0, color: Color = STONE_4) -> void:
	var n: int = maxi(2, roundi((a.distance_to(b) + slack) / (size * 1.25)))
	for k in n + 1:
		var t: float = float(k) / n
		var p: Vector2 = a.lerp(b, t) + Vector2(0, slack * 4.0 * t * (1.0 - t))
		var q: Vector2 = a.lerp(b, t + 0.02) + Vector2(0, slack * 4.0 * (t + 0.02) * (0.98 - t))
		var turn: float = (q - p).angle()
		if k % 2 == 0:
			shape(oval(p.x, p.y, size * 0.95, size * 0.62, turn), IRON, color, {"bulge": size * 0.3})
			shape(oval(p.x, p.y, size * 0.5, size * 0.22, turn), HOLE, NIGHT)
		else:
			shape(oval(p.x, p.y, size * 0.9, size * 0.24, turn), IRON, color.lightened(0.06), {"bulge": size * 0.2})


func skull(x: float, y: float, s: float, turn: float = 0.0, color: Color = BONES) -> void:
	var at := Vector2(x, y)
	shape(moved([V(-s, -0.25 * s), V(-0.7 * s, -0.95 * s), V(0.1 * s, -1.15 * s), V(0.85 * s, -0.8 * s), V(s, -0.1 * s), V(0.62 * s, 0.35 * s), S(0.5 * s, 0.95 * s), S(-0.42 * s, 0.98 * s), V(-0.6 * s, 0.35 * s)], at, turn), BONE, color, {"bulge": s * 0.7})
	for k in [-1.0, 1.0]:
		shape(moved(oval(k * s * 0.4, 0.02 * s, s * 0.28, s * 0.3), at, turn), HOLE, NIGHT)
	shape(moved([S(0, 0.2 * s), S(0.14 * s, 0.5 * s), S(-0.14 * s, 0.5 * s)], at, turn), HOLE, NIGHT)
	for k in 3:
		shape(moved([S((k - 1) * 0.27 * s - 0.04 * s, 0.68 * s), S((k - 1) * 0.27 * s + 0.04 * s, 0.68 * s), S((k - 1) * 0.27 * s, s)], at, turn), HOLE, SOOT)


func bone(x: float, y: float, long: float, turn: float, color: Color = BONES) -> void:
	var at := Vector2(x, y)
	var h: float = long * 0.5
	shape(moved([V(-h, -long * 0.1), V(-h * 0.7, -long * 0.045), V(h * 0.7, -long * 0.045), V(h, -long * 0.1), V(h * 1.04, 0), V(h, long * 0.1), V(h * 0.7, long * 0.045), V(-h * 0.7, long * 0.045), V(-h, long * 0.1), V(-h * 1.04, 0)], at, turn), BONE, color, {"bulge": long * 0.06})


func rubble(n: int, x0: float, x1: float, y: float, big: float, color: Color) -> void:
	for k in n:
		var x: float = r(x0, x1)
		var s: float = big * r(0.35, 1.0)
		var yy: float = y + r(-2, 5)
		var p: Array = []
		var m: int = rng.randi_range(5, 7)
		var off: float = r(0, 1)
		for i in m:
			var a: float = TAU * (i + off) / m
			p.append(S(x + cos(a) * s * r(0.75, 1.15), yy - s * 0.4 + sin(a) * s * 0.68 * r(0.75, 1.15)))
		shape(p, STONE, color.darkened(r(0.0, 0.3)), {"bulge": s * 0.45, "crack": 0.4})


## A dead branch, forking until it is thin.
func branch(from: Vector2, angle: float, long: float, thick: float, depth: int, color: Color) -> void:
	var line: Array = [V(from.x, from.y)]
	var p := from
	var a: float = angle
	for k in 4:
		a += r(-0.36, 0.36)
		p += Vector2.from_angle(a) * long / 4.0
		line.append(V(p.x, p.y))
	if depth > 0:
		branch(p, a - r(0.3, 0.8), long * 0.62, thick * 0.55, depth - 1, color)
		branch(p, a + r(0.25, 0.75), long * 0.54, thick * 0.52, depth - 1, color)
		if depth > 1:
			branch(Vector2(line[2].x, line[2].y), a + (1.0 if rng.randf() < 0.5 else -1.0), long * 0.5, thick * 0.42, depth - 2, color)
	limb(line, thick, maxf(thick * 0.5, 0.9), WOOD, color.darkened(0.08 * depth), {"fibre": 0.6})


## A root crawling over the ground.
func root(from: Vector2, angle: float, long: float, thick: float, color: Color, depth: int = 1, flat: float = 0.4) -> void:
	var line: Array = [V(from.x, from.y)]
	var p := from
	var a: float = angle
	for k in 5:
		a += r(-0.45, 0.45)
		p += Vector2(cos(a), sin(a) * flat) * long / 5.0
		line.append(V(p.x, p.y))
		if depth > 0 and k == 2:
			root(p, a + (0.8 if rng.randf() < 0.5 else -0.8), long * 0.5, thick * 0.5, color, depth - 1, flat)
	limb(line, thick, thick * 0.2, WOOD, color)


func paper(x: float, y: float, long: float) -> void:
	var w: float = long * 0.32
	var lean: float = r(-0.22, 0.22) * long
	shape([S(x - w * 0.5, y), S(x + w * 0.5, y + 0.4), V(x + w * 0.55 + lean * 0.4, y + long * 0.5), S(x + w * 0.4 + lean, y + long * r(0.85, 1.05)), S(x - w * 0.1 + lean, y + long * r(0.75, 0.92)), S(x - w * 0.55 + lean, y + long), V(x - w * 0.5 + lean * 0.4, y + long * 0.5)], PAPER, BONES.darkened(r(0.1, 0.4)))
	for k in 4:
		var t: float = 0.18 + k * 0.16
		limb([V(x + lean * 0.4 * t - w * 0.15, y + long * t), V(x + lean * 0.4 * t + w * r(0.0, 0.25), y + long * (t + 0.03))], 1.0, 0.7, FLAT, OLD_BLOOD, {"shadow": 0.0})


## A sword planted over someone.
func grave_sword(x: float, y: float, tall: float, lean: float, rag: bool = true) -> void:
	var at := Vector2(x, y)
	var w: float = tall * 0.036
	var g: float = -tall * 0.7
	shape(moved([S(-w, 0), S(-w * 1.15, g), S(w * 1.15, g), S(w, 0)], at, lean), STEEL, Color("6d7074"), {"bulge": w, "grain_angle": 1.5708 + lean, "wear": 0.6, "stain": 0.6, "gloss": 0.4})
	limb(moved([V(-tall * 0.13, g - tall * 0.015), V(0, g + tall * 0.01), V(tall * 0.13, g - tall * 0.015)], at, lean), tall * 0.036, tall * 0.036, IRON, STONE_3)
	limb(moved([V(0, g), V(0, g - tall * 0.24)], at, lean), tall * 0.036, tall * 0.032, LEATHER, COAL)
	var top: Array = moved([V(0, g - tall * 0.27)], at, lean)
	shape(oval(top[0].x, top[0].y, tall * 0.032, tall * 0.032), IRON, STONE_2, {"bulge": 1.5})
	if rag:
		var p: Array = moved([V(0, g - tall * 0.04)], at, lean)
		shape([V(p[0].x - 2, p[0].y - 1), V(p[0].x + 2.5, p[0].y), V(p[0].x + tall * 0.08, p[0].y + tall * 0.2), S(p[0].x + tall * 0.06, p[0].y + tall * 0.38), S(p[0].x + tall * 0.03, p[0].y + tall * 0.27), S(p[0].x + tall * 0.01, p[0].y + tall * 0.33), V(p[0].x - 1.5, p[0].y + tall * 0.14)], CLOTH, OLD_BLOOD.lightened(0.05), {"bulge": 2.0})


## A crow, looking to the right.
func crow(x: float, y: float, s: float, side: float = 1.0) -> void:
	var at := Vector2(x, y)
	var o := func(p: Array) -> Array: return p.map(func(q): return Vector3(q.x * side * s + at.x, q.y * s + at.y, q.z))
	for f in [-0.02, 0.14]:
		limb(o.call([V(f, -0.32), V(f + 0.03, 0.0)]), s * 0.05, s * 0.04, FLAT, SOOT)
	shape(o.call([V(0.6, -0.86), V(0.42, -1.0), V(0.24, -0.93), V(0.08, -0.72), V(-0.35, -0.5), S(-0.95, -0.12), S(-0.85, -0.03), V(-0.3, -0.2), V(0.1, -0.24), V(0.34, -0.42), V(0.42, -0.72)]), FEATHER, Color("1b1b20"), {"bulge": s * 0.16, "grain_angle": 2.7 if side > 0.0 else 0.45, "ash": 0.1, "gloss": 0.15})
	shape(o.call([S(0.5, -0.93), S(0.88, -0.76), S(0.48, -0.78)]), BONE, STONE_4, {"bulge": s * 0.05})
	shape(o.call([V(0.12, -0.66), V(-0.3, -0.46), S(-0.78, -0.14), V(-0.2, -0.26), V(0.12, -0.38)]), FEATHER, Color("26262c"), {"bulge": s * 0.1, "grain_angle": 2.7 if side > 0.0 else 0.45, "ash": 0.1})


## Standing saint, `h` tall, feet at (x, y). kind: veiled headless angel thorns
func saint(x: float, y: float, h: float, kind: String, color: Color = STONE_1) -> void:
	var at := Vector2(x, y)
	var u: float = h / 100.0
	var o := func(p: Array) -> Array: return p.map(func(q): return Vector3(q.x * u + at.x, q.y * u + at.y, q.z))
	if kind == "angel":
		for side in [-1.0, 1.0]:
			var n: int = 8 if side < 0.0 else 4   # one wing broke off
			for k in n:
				var t: float = k / 7.0
				var tip := Vector2(side * (18 + 20 * sin(t * 2.4 + 0.5)), -112 + t * 92) if side < 0.0 else Vector2(side * (17 + 3 * k), -92 + t * 34)
				limb(o.call([V(side * 6, -74 + t * 12), V(side * (12 + 9 * sin(t * 2.4 + 0.4)), -92 + t * 48), V(tip.x, tip.y)]), 6.5 * u, 2.4 * u, STONE, color.darkened(0.12 + t * 0.25), {"fibre": 0.6, "crack": 0.3})
	if kind == "thorns":
		for k in 13:
			var a: float = TAU * k / 13.0
			var p := Vector2(0, -90) + Vector2.from_angle(a) * 17
			var q := Vector2(0, -90) + Vector2.from_angle(a + 0.12) * r(22, 27)
			limb(o.call([V(p.x, p.y), V(q.x, q.y)]), 2.6 * u, 0.6 * u, IRON, STONE_4)
		var ring: Array = []
		for k in 20:
			ring.append(V(cos(TAU * k / 19.0) * 17.0 * (1.0 + 0.05 * sin(k * 2.0)), -90 + sin(TAU * k / 19.0) * 17.0))
		limb(o.call(ring), 2.8 * u, 2.8 * u, IRON, STONE_4)
	# The mantle behind, then the robe in long carved folds.
	shape(o.call([V(-12, -78), V(0, -82), V(12, -78), V(16, -58), V(16, -30), V(20, -8), S(23, 0), V(8, 2), V(-8, 2), S(-23, 0), V(-20, -10), V(-16, -32), V(-16, -58)]), CARVED, color.darkened(0.42), {"bulge": 6.0 * u})
	for k in 7:
		var i: int = [0, 6, 1, 5, 2, 4, 3][k]
		var t: float = i / 6.0 * 2.0 - 1.0
		limb(o.call([V(t * 7.0, -62), V(t * 9.0 + r(-1, 1), -40), V(t * 13.5 + r(-1.5, 1.5), -18), V(t * 17.0, r(-1, 2))]), 5.0 * u, 8.0 * u, CARVED, color.darkened(0.2 if i % 2 else 0.04), {"fold": 0.4, "crack": 0.5})
	shape(o.call([V(-5, -82), V(5, -82), V(12.5, -77), V(13.5, -66), V(9, -55), V(0, -51), V(-9, -55), V(-13.5, -66), V(-12.5, -77)]), CARVED, color, {"bulge": 6.0 * u, "grain_angle": 1.2})
	for side in [-1.0, 1.0]:   # wide sleeves, praying hands
		shape(o.call([V(side * 12, -75), V(side * 14.5, -62), V(side * 13.5, -48), S(side * 13, -34), S(side * 9, -30), V(side * 6, -42), V(side * 2, -56), V(side * 2, -63), V(side * 7, -60)]), CARVED, color.darkened(0.08), {"grain_angle": 1.5708 + side * 0.3, "bulge": 4.0 * u})
	shape(o.call([V(-2.6, -60), V(-1.6, -66), S(0, -73), V(1.6, -66), V(2.6, -60), V(0, -57)]), STONE, color.lightened(0.12), {"bulge": 2.0 * u, "crack": 0.0})
	limb(o.call([V(0, -71), V(0, -59)]), 0.7 * u, 0.7 * u, FLAT, SOOT, {"shadow": 0.0})
	if kind == "headless":
		shape(o.call([S(-4.2, -80), S(-4.4, -85), S(-1.5, -87), S(1, -84.5), S(4, -86.5), S(4.6, -80), V(0, -77)]), STONE, color.lightened(0.18), {"bulge": 2.5 * u, "crack": 0.4})
		return
	# A head under a heavy veil.
	shape(o.call([V(0, -103), V(5.4, -100), V(7.4, -92), V(7.8, -84), V(11.5, -76), S(13, -66), V(7, -70), V(3.5, -77), V(-3.5, -77), V(-7, -70), S(-13, -66), V(-11.5, -76), V(-7.8, -84), V(-7.4, -92), V(-5.4, -100)]), CARVED, color.lightened(0.05), {"bulge": 5.0 * u, "fold": 0.6, "crack": 0.5})
	if kind == "veiled":   # the face shows through
		for side in [-1.0, 1.0]:
			shape(o.call(oval(side * 2.7, -90.5, 1.9, 1.7)), HOLE, SOOT, {"tone2": SOOT, "bulge": 1.5})
			limb(o.call([V(side * 2.8, -87), V(side * 3.2, -80)]), 0.9 * u, 0.5 * u, FLAT, SOOT, {"shadow": 0.0})
		limb(o.call([V(0, -92), V(0.2, -86.5)]), 1.6 * u, 2.2 * u, STONE, color.lightened(0.12), {"shadow": 0.3, "crack": 0.0})
		shape(o.call(oval(0, -83, 1.7, 1.0)), HOLE, SOOT)
	else:
		shape(o.call([V(0, -98), V(3.8, -94), V(3.9, -85), V(0, -80), V(-3.9, -85), V(-3.8, -94)]), HOLE, NIGHT)


## Someone who knelt and turned to ash, looking to the right.
func mourner(x: float, y: float, h: float, side: float = 1.0, color: Color = STONE_2) -> void:
	var u: float = h / 100.0
	var o := func(p: Array) -> Array: return p.map(func(q): return Vector3(q.x * u * side + x, q.y * u + y, q.z))
	var g: float = 1.5708 + side * 0.35
	shape(o.call([S(-58, 1), V(-52, -14), V(-34, -40), V(-24, -66), V(-8, -84), V(8, -97), V(22, -95), V(31, -82), V(29, -68), V(36, -52), V(35, -30), V(46, -10), S(50, 1), V(0, 4)]), CARVED, color, {"bulge": 11.0 * u, "grain_angle": g, "fold": 1.5, "fold_freq": 0.2 / maxf(u, 0.3)})
	for k in 4:
		limb(o.call([V(0 - k * 5, -80 + k * 4), V(-12 - k * 7, -46), V(4 - k * 17, -1)]), 7 * u, 12 * u, CARVED, color.darkened(0.12 * (k % 2)), {"grain_angle": g, "crack": 0.4})
	limb(o.call([V(2, -62), V(20, -42), V(37, -57)]), 13 * u, 6 * u, CARVED, color.lightened(0.06), {"grain_angle": 0.3})
	shape(o.call([V(-2, -84), V(6, -98), V(20, -99), V(32, -86), S(33, -76), V(26, -68), V(14, -66), V(2, -70)]), CARVED, color.lightened(0.08), {"bulge": 7.0 * u, "grain_angle": g, "fold": 0.7})
	shape(o.call([V(23, -90), V(31, -84), V(30, -74), V(22, -70), V(19, -80)]), HOLE, NIGHT)
