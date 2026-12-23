extends RefCounted
## PAINTERS for the menu's dead city (ui/menu_backdrop.gd bakes each depth once).
## Shapes only: ui/menu_layer.gdshader turns them into weathered stone. Colours:
##   red = light on this face (0..1), green = fire inside, blue = a hole.
## Everything is broken: spires snapped, roofs down to their ribs, arches gone.

static func tone(v: float) -> Color:
	return Color(v, 0, 0)

const HOLE := Color(0, 0, 1)


static func poly(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void:
	if pts.size() >= 3 and not Geometry2D.triangulate_polygon(pts).is_empty():
		ci.draw_colored_polygon(pts, c)


static func box(ci: CanvasItem, x: float, y: float, w: float, h: float, c: Color) -> void:
	ci.draw_rect(Rect2(x, y, w, h), c)


## A pointed arch standing on `base`, `w` wide, `h` tall.
static func lancet(x: float, base: float, w: float, h: float, sharp: float = 1.0) -> PackedVector2Array:
	var r: float = w * sharp
	var rise: float = minf(sqrt(maxf(r * r - pow(r - w * 0.5, 2.0), 1.0)), h * 0.8)
	var y: float = base - h + rise
	var pts := PackedVector2Array([Vector2(x - w * 0.5, base)])
	for i in 7:
		var a: float = float(i) / 6.0
		var u: float = lerpf(0.0, asin(minf(rise / r, 1.0)), a)
		pts.append(Vector2(x - w * 0.5 + r - cos(u) * r, y - sin(u) * r))
	for i in range(6, -1, -1):
		var u: float = lerpf(0.0, asin(minf(rise / r, 1.0)), float(i) / 6.0)
		pts.append(Vector2(x + w * 0.5 - r + cos(u) * r, y - sin(u) * r))
	pts.append(Vector2(x + w * 0.5, base))
	return pts


## A traceried window: two lights under a circle, stone left between them.
static func window(ci: CanvasItem, x: float, base: float, w: float, h: float, rng: RandomNumberGenerator, lit: float = 0.0) -> void:
	var fill: Color = HOLE if lit <= 0.0 else Color(0.05, lit, 0)
	poly(ci, lancet(x, base + 2, w * 1.35, h * 1.12), tone(0.62))
	poly(ci, lancet(x, base, w * 1.12, h * 1.04), tone(0.16))
	poly(ci, lancet(x, base, w, h), fill)
	if w > 9.0:
		var t: Color = tone(0.42)
		var m: float = maxf(w * 0.07, 1.2)
		if rng.randf() < 0.75:
			ci.draw_line(Vector2(x, base), Vector2(x, base - h * rng.randf_range(0.5, 0.75)), t, m)
		if rng.randf() < 0.7:
			ci.draw_arc(Vector2(x, base - h * 0.74), w * 0.2, 0, TAU, 14, t, m)
		if rng.randf() < 0.6:
			ci.draw_line(Vector2(x - w * 0.5, base - h * 0.4), Vector2(x + w * 0.5, base - h * 0.4), t, m * 0.8)


## A tower with buttresses, windows in tiers and a thorned spire, or a stump.
## `side`: where the light is (-1 left, 1 right).
static func tower(ci: CanvasItem, x: float, base: float, w: float, h: float, broken: float, side: float, rng: RandomNumberGenerator, fire: float = 0.0) -> void:
	var body: float = h * (0.6 if broken < 0.5 else rng.randf_range(0.62, 0.9))
	var top: float = base - body
	var l: float = x - w * 0.5
	# the two faces
	box(ci, l, top, w, body + 6, tone(0.3))
	box(ci, l if side < 0 else l + w * 0.6, top, w * 0.4, body + 6, tone(0.55))
	# buttresses stepping out toward the foot
	for s in [-1.0, 1.0]:
		for k in 3:
			var bw: float = w * (0.09 + 0.05 * k)
			var by: float = top + body * (0.08 + 0.3 * k)
			var bx: float = x + s * w * 0.5 - bw * 0.5 + s * w * 0.03 * k
			box(ci, bx, by, bw, base - by, tone(0.72 if s == side else 0.2))
			poly(ci, PackedVector2Array([Vector2(bx, by), Vector2(bx + bw * 0.5, by - bw * 1.7), Vector2(bx + bw, by)]), tone(0.8 if s == side else 0.3))
	# tiers
	var tiers: int = clampi(int(body / (w * 1.25)), 1, 5)
	for k in tiers:
		var th: float = body / tiers
		var yb: float = top + th * (k + 1) - th * 0.16
		box(ci, l - w * 0.05, yb + th * 0.1, w * 1.1, maxf(w * 0.035, 1.5), tone(0.85))
		box(ci, l - w * 0.05, yb + th * 0.1 + maxf(w * 0.035, 1.5), w * 1.1, maxf(w * 0.05, 1.5), tone(0.1))
		var pair: bool = w > 46.0
		var burning: float = fire if rng.randf() < 0.3 else 0.0
		if pair:
			window(ci, x - w * 0.19, yb, w * 0.2, th * 0.62, rng, burning)
			window(ci, x + w * 0.19, yb, w * 0.2, th * 0.62, rng, burning)
		else:
			window(ci, x, yb, w * 0.27, th * 0.6, rng, burning)
	if broken < 0.5:
		# the spire: two faces, crockets like thorns, a bent cross
		var sh: float = h - body
		var bend: float = rng.randf_range(-0.05, 0.05) * sh
		var tip := Vector2(x + bend, top - sh)
		poly(ci, PackedVector2Array([Vector2(l + w * 0.06, top), tip, Vector2(l + w * 0.94, top)]), tone(0.26))
		var mid := Vector2(x + side * w * 0.1, top)
		poly(ci, PackedVector2Array([mid, tip, Vector2(x + side * w * 0.44, top)]), tone(0.6))
		for k in range(1, 9):
			var u: float = k / 9.0
			for s in [-1.0, 1.0]:
				var e: Vector2 = Vector2(x + s * w * 0.44, top).lerp(tip, u)
				var z: float = w * 0.09 * (1.1 - u * 0.6)
				poly(ci, PackedVector2Array([e + Vector2(0, z), e + Vector2(s * z * 1.3, -z * 1.1), e + Vector2(0, -z * 0.3)]), tone(0.65 if s == side else 0.22))
		for s in [-1.0, 1.0]:   # corner pinnacles
			var bx: float = x + s * w * 0.46
			poly(ci, PackedVector2Array([Vector2(bx - w * 0.07, top + 2), Vector2(bx, top - sh * 0.24), Vector2(bx + w * 0.07, top + 2)]), tone(0.7 if s == side else 0.25))
		ci.draw_line(tip + Vector2(0, 4), tip - Vector2(bend * 0.1, w * 0.36), tone(0.4), maxf(w * 0.03, 1.4))
		ci.draw_line(tip + Vector2(-w * 0.09, -w * 0.2), tip + Vector2(w * 0.09, -w * 0.24), tone(0.4), maxf(w * 0.03, 1.4))
	else:
		# snapped: teeth of masonry, a leaning splinter of the old spire
		var pts := PackedVector2Array([Vector2(l, top + 3)])
		var n: int = 8
		for i in n + 1:
			var u: float = float(i) / n
			var up: float = absf(u - (0.15 if side > 0 else 0.85))
			pts.append(Vector2(l + w * u, top - up * w * rng.randf_range(0.5, 1.5) - rng.randf_range(0, w * 0.16)))
		pts.append(Vector2(l + w, top + 3))
		poly(ci, pts, tone(0.4))
		if rng.randf() < 0.6:
			var sx: float = x + side * -w * 0.3
			poly(ci, PackedVector2Array([Vector2(sx - w * 0.16, top), Vector2(sx - side * w * 0.12, top - h * 0.2), Vector2(sx + w * 0.1, top)]), tone(0.33))
		poly(ci, PackedVector2Array([Vector2(x - w * 0.24, top + w * 0.7), Vector2(x - w * 0.05, top - 4), Vector2(x + w * 0.2, top - 4), Vector2(x + w * 0.1, top + w * 0.35)]), HOLE)


## A wall of pointed arches with the sky behind; the roof is gone.
static func arcade(ci: CanvasItem, x: float, base: float, n: int, w: float, h: float, side: float, rng: RandomNumberGenerator) -> void:
	for i in n:
		var cx: float = x + i * w
		var gone: float = rng.randf()
		var hh: float = h * (1.0 if gone < 0.62 else rng.randf_range(0.35, 0.8))
		var top := PackedVector2Array([Vector2(cx - w * 0.5, base)])
		for k in 7:
			top.append(Vector2(cx - w * 0.5 + w * k / 6.0, base - hh - rng.randf_range(0, h * (0.05 if gone < 0.62 else 0.22))))
		top.append(Vector2(cx + w * 0.5, base))
		poly(ci, top, tone(0.33))
		box(ci, cx - w * 0.58, base - hh * 0.98, w * 0.16, hh, tone(0.62 if side < 0 else 0.5))
		if gone < 0.62:
			window(ci, cx, base - h * 0.08, w * 0.56, h * 0.76, rng)
			box(ci, cx - w * 0.5, base - h * 0.95, w, h * 0.03, tone(0.8))
			poly(ci, PackedVector2Array([Vector2(cx - w * 0.6, base - hh), Vector2(cx - w * 0.5, base - hh - h * 0.22), Vector2(cx - w * 0.4, base - hh)]), tone(0.55))
		else:
			poly(ci, lancet(cx, base - h * 0.08, w * 0.56, h * 0.9), HOLE)


## THE CATHEDRAL: two towers (one snapped), a gable with a blind rose window,
## three portals, bare roof ribs and flying buttresses going back.
static func cathedral(ci: CanvasItem, x: float, base: float, s: float, side: float, rng: RandomNumberGenerator) -> void:
	# the nave behind, its roof fallen: only the ribs still stand
	for i in 9:
		var nx: float = x + side * -1.0 * s * (0.42 + i * 0.13)
		var nh: float = s * (0.72 - i * 0.012) * (1.0 if rng.randf() < 0.75 else 0.62)
		box(ci, nx - s * 0.014, base - nh, s * 0.028, nh, tone(0.42))
		var rib := PackedVector2Array()
		var whole: int = 11 if rng.randf() < 0.55 else 6
		for k in whole:
			var a: float = PI * 0.5 * k / 10.0
			rib.append(Vector2(nx - side * (1.0 - cos(a)) * s * 0.2, base - nh - sin(a) * s * 0.2))
		ci.draw_polyline(rib, tone(0.5), s * 0.014)
		# flying buttress
		var fly := PackedVector2Array()
		for k in 9:
			var u: float = k / 8.0
			fly.append(Vector2(nx - side * u * s * 0.12, base - nh * 0.74 + u * u * s * 0.24))
		if i % 3 != 2:
			ci.draw_polyline(fly, tone(0.36), s * 0.02)
		box(ci, nx - side * s * 0.12 - s * 0.018, base - nh * 0.5, s * 0.036, nh * 0.5, tone(0.3))
		poly(ci, PackedVector2Array([Vector2(nx - side * s * 0.12 - s * 0.018, base - nh * 0.5), Vector2(nx - side * s * 0.12, base - nh * 0.62), Vector2(nx - side * s * 0.12 + s * 0.018, base - nh * 0.5)]), tone(0.55))
	box(ci, x - side * s * 0.95 - s * 0.5, base - s * 0.34, s * 1.05, s * 0.34, tone(0.22))
	for i in 6:
		window(ci, x - side * s * (0.5 + i * 0.16), base - s * 0.06, s * 0.055, s * 0.22, rng)
	# the west front
	var fw: float = s * 0.5
	poly(ci, PackedVector2Array([Vector2(x - fw * 0.5, base), Vector2(x - fw * 0.5, base - s * 0.7), Vector2(x - fw * 0.05, base - s * 1.02), Vector2(x + fw * 0.1, base - s * 0.93), Vector2(x + fw * 0.24, base - s * 0.86), Vector2(x + fw * 0.5, base - s * 0.68), Vector2(x + fw * 0.5, base)]), tone(0.36))
	for k in 7:
		var u: float = k / 7.0
		var e: Vector2 = Vector2(x - fw * 0.5, base - s * 0.7).lerp(Vector2(x - fw * 0.05, base - s * 1.02), u)
		poly(ci, PackedVector2Array([e + Vector2(-6, 2) * s / 400.0, e + Vector2(-2, -14) * s / 400.0, e + Vector2(5, -2) * s / 400.0]), tone(0.5))
	# the rose: a wheel with most of its glass and half its spokes gone
	var rc := Vector2(x, base - s * 0.63)
	var rr: float = fw * 0.3
	ci.draw_circle(rc, rr * 1.18, tone(0.68))
	ci.draw_circle(rc, rr * 1.06, tone(0.12))
	ci.draw_circle(rc, rr, HOLE)
	for k in 12:
		if rng.randf() < 0.3:
			continue
		var d := Vector2.from_angle(TAU * k / 12.0)
		ci.draw_line(rc + d * rr * 0.26, rc + d * rr * (1.0 if rng.randf() < 0.7 else 0.6), tone(0.42), rr * 0.055)
		ci.draw_arc(rc + d * rr * 0.79, rr * 0.19, 0, TAU, 12, tone(0.4), rr * 0.04)
	ci.draw_arc(rc, rr * 0.27, 0, TAU, 20, tone(0.5), rr * 0.07)
	# gallery and portals
	for k in 9:
		poly(ci, lancet(x - fw * 0.4 + fw * 0.1 * k, base - s * 0.34, fw * 0.06, s * 0.09), tone(0.08))
		box(ci, x - fw * 0.4 + fw * 0.1 * k - fw * 0.012, base - s * 0.4, fw * 0.024, s * 0.05, tone(0.6))
	box(ci, x - fw * 0.5, base - s * 0.45, fw, s * 0.012, tone(0.85))
	box(ci, x - fw * 0.5, base - s * 0.335, fw, s * 0.012, tone(0.8))
	for k in [-1.0, 1.0, 0.0]:
		var pw: float = fw * (0.32 if k == 0.0 else 0.2)
		var ph: float = s * (0.3 if k == 0.0 else 0.2)
		for m in 4:
			poly(ci, lancet(x + k * fw * 0.31, base, pw * (1.0 - m * 0.13), ph * (1.0 - m * 0.09)), tone([0.66, 0.24, 0.5, 0.04][m]))
	# the towers
	tower(ci, x - side * -fw * 0.66, base, fw * 0.44, s * 1.62, 0.0, side, rng)
	tower(ci, x - side * fw * 0.66, base, fw * 0.44, s * 1.3, 1.0, side, rng)


## A tree that died standing.
static func tree(ci: CanvasItem, at: Vector2, length: float, angle: float, width: float, depth: int, rng: RandomNumberGenerator, t: float = 0.12) -> void:
	var p := at
	var steps: int = 5
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var a: float = angle
	for i in steps + 1:
		var u: float = float(i) / steps
		var side := Vector2.from_angle(a).orthogonal() * width * 0.5 * lerpf(1.0, 0.55, u)
		left.append(p - side)
		right.append(p + side)
		if i > 0 and i < steps and depth > 0 and rng.randf() < 0.55:
			tree(ci, p, length * rng.randf_range(0.35, 0.6), a + rng.randf_range(0.5, 1.15) * (1.0 if rng.randf() < 0.5 else -1.0), width * 0.42, depth - 1, rng, t)
		if i < steps:
			a += rng.randf_range(-0.3, 0.3)
			p += Vector2.from_angle(a) * length / steps
	right.reverse()
	left.append_array(right)
	poly(ci, left, tone(t))
	if depth > 0:
		for s in [-1.0, 1.0]:
			tree(ci, p, length * rng.randf_range(0.55, 0.8), a + s * rng.randf_range(0.2, 0.65), width * 0.55, depth - 1, rng, t)


## A SWORD GRAVE: a blade driven into the ash, a rag tied to its guard.
static func sword(ci: CanvasItem, at: Vector2, h: float, lean: float, v: float, rng: RandomNumberGenerator) -> void:
	ci.draw_set_transform(at, lean)
	var w: float = h * 0.052
	poly(ci, PackedVector2Array([Vector2(-w * 0.42, 4), Vector2(-w * 0.55, -h * 0.66), Vector2(0, -h * 0.67), Vector2(0, 4)]), tone(v * 0.55))
	poly(ci, PackedVector2Array([Vector2(0, 4), Vector2(0, -h * 0.67), Vector2(w * 0.55, -h * 0.66), Vector2(w * 0.42, 4)]), tone(v * 1.5))
	var g: float = h * rng.randf_range(0.11, 0.17)
	poly(ci, PackedVector2Array([Vector2(-g, -h * 0.655), Vector2(-g * 1.05, -h * 0.69), Vector2(0, -h * 0.7), Vector2(g * 1.05, -h * 0.695), Vector2(g, -h * 0.66), Vector2(0, -h * 0.665)]), tone(v * 1.2))
	box(ci, -w * 0.32, -h * 0.94, w * 0.64, h * 0.26, tone(v * 0.7))
	ci.draw_circle(Vector2(0, -h * 0.955), w * 0.62, tone(v * 1.3))
	if rng.randf() < 0.6:   # a rag
		var s: float = 1.0 if rng.randf() < 0.5 else -1.0
		poly(ci, PackedVector2Array([Vector2(-w, -h * 0.7), Vector2(w, -h * 0.7), Vector2(s * g * 1.2, -h * 0.5), Vector2(s * g * 0.7, -h * 0.36), Vector2(s * g * 0.5, -h * 0.47), Vector2(s * w, -h * 0.4)]), tone(v * 0.8))
	ci.draw_set_transform(Vector2.ZERO)
	poly(ci, PackedVector2Array([at + Vector2(-h * 0.16, 7), at + Vector2(-h * 0.05, -h * 0.025), at + Vector2(h * 0.06, -h * 0.02), at + Vector2(h * 0.17, 7)]), tone(v * 1.1))


## A leaning headstone with a pointed top.
static func stone(ci: CanvasItem, at: Vector2, h: float, lean: float, v: float) -> void:
	ci.draw_set_transform(at, lean)
	poly(ci, lancet(0, 8, h * 0.52, h), tone(v))
	poly(ci, lancet(h * 0.06, 8, h * 0.5, h * 0.98), tone(v * 0.55))
	poly(ci, lancet(h * 0.05, -h * 0.12, h * 0.3, h * 0.66), tone(v * 0.35))
	box(ci, h * 0.035, -h * 0.62, h * 0.03, h * 0.36, tone(v * 0.9))
	box(ci, -h * 0.04, -h * 0.52, h * 0.18, h * 0.03, tone(v * 0.9))
	ci.draw_set_transform(Vector2.ZERO)


## A crow, sitting. `face` -1 looks left.
static func crow(ci: CanvasItem, at: Vector2, s: float, face: float, v: float = 0.05) -> void:
	var f := func(x: float, y: float) -> Vector2: return at + Vector2(x * face, y) * s
	poly(ci, PackedVector2Array([f.call(-9, -3), f.call(-3, -9), f.call(2, -13), f.call(5, -16), f.call(9, -16), f.call(11, -14), f.call(16, -12.5), f.call(11, -11.5), f.call(9, -7), f.call(5, -2), f.call(0, 0), f.call(-6, 1), f.call(-15, 5), f.call(-13, 1)]), tone(v))
