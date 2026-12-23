extends RefCounted
## THE BRUSHES every arena drawing is made with (floor, walls, props).
##
## `solid()` paints a shape of some material. Everything here is painted once and kept as a picture
## (ArenaDecor.bake), so it can be as detailed as it likes.

const BLOCK := 0   # cut stone with bevelled edges
const ROUND := 1   # a column, a limb
const METAL := 2   # iron, bronze, gold
const CLOTH := 3   # hanging folds
const ROUGH := 4   # raw rock: only grain and cracks
const ICE := 5
const WOOD := 6    # bark and beams
const BONE := 7

const INK := Color(0.018, 0.014, 0.026)


static func bounds(pts: PackedVector2Array) -> Rect2:
	var box := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		box = box.expand(p)
	return box


## A filled shape made of `kind`. `box`: what it is part of (so that many
## stones can share the light and shadow of one pillar).
static func solid(ci: CanvasItem, pts: PackedVector2Array, color: Color, kind: int = BLOCK, box: Rect2 = Rect2()) -> void:
	if pts.size() < 3 or Geometry2D.triangulate_polygon(pts).is_empty():
		return
	if box.size.x <= 0.0 or box.size.y <= 0.0:
		box = bounds(pts)
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(Vector2(2.0 + 2.0 * kind + clampf((p.x - box.position.x) / maxf(box.size.x, 0.01), 0.0, 0.999), clampf((p.y - box.position.y) / maxf(box.size.y, 0.01), 0.0, 1.0)))
	ci.draw_polygon(pts, PackedColorArray([color]), uv)


## A plain filled shape (no material).
static func flat(ci: CanvasItem, pts: PackedVector2Array, color: Color) -> void:
	if pts.size() >= 3 and not Geometry2D.triangulate_polygon(pts).is_empty():
		ci.draw_colored_polygon(pts, color)


static func line(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float, closed: bool = false) -> void:
	if pts.size() < 2:
		return
	if closed:
		pts = pts.duplicate()
		pts.append(pts[0])
	ci.draw_polyline(pts, color, width, true)


## An ink contour: a thin line all around, heavier on the shadow side.
static func ink(ci: CanvasItem, pts: PackedVector2Array, width: float = 1.6, closed: bool = true, alpha: float = 0.9) -> void:
	line(ci, pts, Color(INK, alpha), width, closed)
	line(ci, Transform2D(0.0, Vector2(width, width) * 0.45) * pts, Color(INK, alpha * 0.8), width * 0.9, closed)


## A soft round smudge: shadows, soot, glows.
static func soft(ci: CanvasItem, at: Vector2, radii: Vector2, color: Color) -> void:
	ci.draw_texture_rect(FlickerLight.soft_texture(), Rect2(at - radii, radii * 2.0), false, color)


static func ellipse(at: Vector2, radii: Vector2, n: int = 24, from: float = 0.0, to: float = TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var closed: bool = is_equal_approx(to - from, TAU)
	for i in n + (0 if closed else 1):
		var a: float = from + (to - from) * i / n
		pts.append(at + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts


static func box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


## The same shape with a chipped, hand-cut edge.
static func rough(pts: PackedVector2Array, amount: float, rng: RandomNumberGenerator, step: float = 12.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in pts.size():
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var n: int = maxi(1, roundi(a.distance_to(b) / step))
		for i in n:
			var p: Vector2 = a.lerp(b, (i + (rng.randf_range(-0.25, 0.25) if i > 0 else 0.0)) / n)
			out.append(p + Vector2(rng.randf_range(-amount, amount), rng.randf_range(-amount, amount)))
	return out


## One cut stone: body, a lit upper lip, a dark lower lip, now and then a chip.
static func stone(ci: CanvasItem, r: Rect2, color: Color, rng: RandomNumberGenerator, group: Rect2 = Rect2(), chip: float = 1.0) -> void:
	if r.size.x < 3.0 or r.size.y < 3.0:
		return
	var c: float = minf(2.6, minf(r.size.x, r.size.y) * 0.2)
	var a := r.position
	var b := r.end
	var j := func(v: float) -> float: return rng.randf_range(0.3, 1.0) * v
	var pts := PackedVector2Array([a + Vector2(j.call(c), 0), Vector2(b.x - j.call(c), a.y), Vector2(b.x, a.y + j.call(c)), b - Vector2(0, j.call(c)), b - Vector2(j.call(c), 0), Vector2(a.x + j.call(c), b.y), Vector2(a.x, b.y - j.call(c)), a + Vector2(0, j.call(c))])
	if rng.randf() < 0.22 * chip and r.size.x > 14.0:   # a corner has broken off
		var s: float = rng.randf_range(3.0, 7.0)
		if rng.randf() < 0.5:
			pts[1] = Vector2(b.x - s, a.y)
			pts[2] = Vector2(b.x, a.y + s * 0.7)
		else:
			pts[5] = Vector2(a.x + s, b.y)
			pts[6] = Vector2(a.x, b.y - s * 0.7)
	solid(ci, pts, color, BLOCK if group.size.x <= 0.0 else ROUGH, group)
	ci.draw_line(pts[7] + Vector2(0.8, 0.5), pts[0] + Vector2(0, 0.8), Color(color.lightened(0.35), 0.7), 1.2)
	ci.draw_line(pts[0] + Vector2(0, 0.8), pts[1] + Vector2(0, 0.8), Color(color.lightened(0.35), 0.75), 1.5)
	ci.draw_line(pts[7] + Vector2(0.7, 0), pts[6] + Vector2(0.7, 0), Color(color.lightened(0.25), 0.45), 1.2)
	ci.draw_line(pts[5] - Vector2(0, 1.0), pts[4] - Vector2(0, 1.0), Color(color.darkened(0.6), 0.8), 2.0)
	ci.draw_line(pts[2] - Vector2(0.8, 0), pts[3] - Vector2(0.8, 0), Color(color.darkened(0.55), 0.6), 1.6)


## A crack wandering down from `at`, with a lit lip beside it.
static func crack(ci: CanvasItem, at: Vector2, length: float, rng: RandomNumberGenerator, width: float = 1.6, angle: float = PI * 0.5, color: Color = Color(INK, 0.85)) -> void:
	var pts := PackedVector2Array([at])
	var p := at
	var n: int = maxi(2, roundi(length / 8.0))
	for k in n:
		angle += rng.randf_range(-0.7, 0.7)
		p += Vector2.from_angle(angle) * length / n
		pts.append(p)
		if rng.randf() < 0.25 and length > 20.0:
			var q: Vector2 = p + Vector2.from_angle(angle + (1.0 if rng.randf() < 0.5 else -1.0)) * length * 0.22
			ci.draw_line(p, q, color, width * 0.6, true)
	line(ci, Transform2D(0.0, Vector2(1.1, 0.6)) * pts, Color(1, 1, 1, 0.13), width * 0.8)
	line(ci, pts, color, width)


## A tapering, bending limb through `spine` (branches, roots, horns, tails).
static func limb(ci: CanvasItem, spine: PackedVector2Array, from: float, to: float, color: Color, kind: int = WOOD) -> void:
	var n: int = spine.size()
	if n < 2:
		return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in n:
		var way: Vector2 = (spine[mini(k + 1, n - 1)] - spine[maxi(k - 1, 0)]).normalized()
		var side := Vector2(-way.y, way.x) * lerpf(from, to, float(k) / (n - 1)) * 0.5
		left.append(spine[k] - side)
		right.append(spine[k] + side)
	for k in n - 1:
		var quad := PackedVector2Array([left[k], left[k + 1], right[k + 1], right[k]])
		if left[k].x > right[k].x:
			quad = PackedVector2Array([right[k], right[k + 1], left[k + 1], left[k]])
		var u := PackedVector2Array([Vector2(2.0 + 2 * kind, 0), Vector2(2.0 + 2 * kind, 1), Vector2(2.999 + 2 * kind, 1), Vector2(2.999 + 2 * kind, 0)])
		if not Geometry2D.triangulate_polygon(quad).is_empty():
			ci.draw_polygon(quad, PackedColorArray([color]), u)
		if k > 0:
			ci.draw_circle(spine[k], left[k].distance_to(right[k]) * 0.46, color)
	line(ci, right, Color(INK, 0.75), minf(from * 0.16, 1.8) + 0.4)
	line(ci, left, Color(INK, 0.45), minf(from * 0.1, 1.2) + 0.3)


## A chain hanging from `a` to `b` with some slack.
static func chain(ci: CanvasItem, a: Vector2, b: Vector2, slack: float, color: Color, size: float = 4.5) -> void:
	var n: int = maxi(2, roundi((a.distance_to(b) + slack) / (size * 1.5)))
	for k in n + 1:
		var t: float = float(k) / n
		var p: Vector2 = a.lerp(b, t) + Vector2(0, slack * 4.0 * t * (1.0 - t))
		if k % 2 == 0:
			line(ci, ellipse(p, Vector2(size * 0.62, size), 10), Color(INK, 0.95), 3.2, true)
			line(ci, ellipse(p, Vector2(size * 0.62, size), 10), color, 1.7, true)
		else:
			ci.draw_line(p - Vector2(0, size), p + Vector2(0, size), Color(INK, 0.95), 4.0)
			ci.draw_line(p - Vector2(0, size * 0.9), p + Vector2(0, size * 0.9), color.lightened(0.15), 2.0)


static func skull(ci: CanvasItem, at: Vector2, r: float, color: Color, turn: float = 0.0) -> void:
	var t := Transform2D(turn, at)
	solid(ci, t * PackedVector2Array([Vector2(-r, -r * 0.2), Vector2(-r * 0.75, -r * 0.85), Vector2(0, -r * 1.1), Vector2(r * 0.75, -r * 0.85), Vector2(r, -r * 0.2), Vector2(r * 0.7, r * 0.45), Vector2(r * 0.5, r * 1.0), Vector2(-r * 0.5, r * 1.0), Vector2(-r * 0.7, r * 0.45)]), color, BONE)
	for s in [-1.0, 1.0]:
		ci.draw_circle(t * Vector2(s * r * 0.4, 0), r * 0.3, INK)
	flat(ci, t * PackedVector2Array([Vector2(0, r * 0.2), Vector2(r * 0.15, r * 0.48), Vector2(-r * 0.15, r * 0.48)]), INK)
	for k in 3:
		ci.draw_line(t * Vector2((k - 1) * r * 0.28, r * 0.66), t * Vector2((k - 1) * r * 0.28, r * 0.98), Color(INK, 0.8), maxf(r * 0.1, 0.7))


static func bone(ci: CanvasItem, at: Vector2, length: float, angle: float, color: Color) -> void:
	var d := Vector2.from_angle(angle) * length * 0.5
	var side := d.orthogonal().normalized() * length * 0.09
	ci.draw_line(at - d + Vector2(1, 2), at + d + Vector2(1, 2), Color(0, 0, 0, 0.45), length * 0.2)
	ci.draw_line(at - d, at + d, color, length * 0.14, true)
	for e in [at - d, at + d]:
		ci.draw_circle(e + side, length * 0.1, color)
		ci.draw_circle(e - side, length * 0.1, color)


static func grass(ci: CanvasItem, at: Vector2, size: float, color: Color, rng: RandomNumberGenerator, blades: int = 6) -> void:
	soft(ci, at, Vector2(size * 0.8, size * 0.3), Color(0, 0, 0, 0.4))
	for k in blades:
		var lean: float = rng.randf_range(-0.7, 0.7)
		var h: float = size * rng.randf_range(0.6, 1.2)
		var foot: Vector2 = at + Vector2(rng.randf_range(-0.35, 0.35) * size, rng.randf_range(-1, 1))
		var tip: Vector2 = foot + Vector2(lean * h * 0.7, -h)
		var mid: Vector2 = foot + Vector2(lean * h * 0.15, -h * 0.55)
		flat(ci, PackedVector2Array([foot - Vector2(1.4, 0), mid - Vector2(1.0, 0), tip, mid + Vector2(1.0, 0), foot + Vector2(1.4, 0)]), color.lightened(rng.randf_range(0.0, 0.18)) if k % 2 else color.darkened(rng.randf_range(0.0, 0.35)))


## The same points, joined by a smooth curve.
static func smooth(pts: PackedVector2Array, closed: bool = true, steps: int = 5) -> PackedVector2Array:
	var n: int = pts.size()
	var out := PackedVector2Array()
	for k in (n if closed else n - 1):
		var a: Vector2 = pts[(k - 1 + n) % n] if closed else pts[maxi(k - 1, 0)]
		var b: Vector2 = pts[k]
		var c: Vector2 = pts[(k + 1) % n]
		var d: Vector2 = pts[(k + 2) % n] if closed else pts[mini(k + 2, n - 1)]
		for i in steps:
			out.append(b.cubic_interpolate(c, a, d, float(i) / steps))
	if not closed:
		out.append(pts[n - 1])
	return out


## Corners given on the right side only, mirrored to the left.
static func mirrored(half: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(half)
	for k in range(half.size() - 1, -1, -1):
		if absf(half[k].x) > 0.01:
			out.append(Vector2(-half[k].x, half[k].y))
	return out
