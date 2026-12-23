extends RefCounted
## THE SCULPTOR'S HANDS: every figure in tools/figures/ extends this and writes
## `func paint()`. Units and directions are the game's own: (0, 0) = between the
## feet, y goes UP into minus, the figure looks to the RIGHT (+x).
##
##   part("Visual", "Body")                  start a picture (= one node in the .tscn)
##   shape([V(..), ...], CLOTH, Color, {})   a filled shape, smooth; S(x, y) = sharp corner
##   limb([..], from, to, IRON, Color, {})   a tapering arm, bone, horn, branch
##   cut([..])                               a hole
## Later shapes lie on top and shade what is under them.

# Presets (every key is a setting of shape.gdshader; override in the last argument).
const CLOTH := {"bulge": 5.0, "depth": 0.7, "fray": 0.7, "fray_freq": 0.35, "fold": 1.0, "fold_freq": 0.3, "fibre": 0.25, "fibre_freq": 3.0, "stain": 0.5, "wear": 0.2, "ash": 0.3}
const IRON := {"bulge": 3.5, "depth": 0.9, "fray": 0.35, "fray_freq": 0.5, "dent": 0.5, "dent_freq": 0.25, "stain": 0.6, "wear": 0.75, "gloss": 0.4, "crack": 0.0, "ash": 0.35}
const STEEL := {"bulge": 2.0, "depth": 0.8, "fray": 0.15, "fray_freq": 0.9, "fibre": 0.15, "fibre_freq": 1.6, "stain": 0.35, "wear": 0.9, "gloss": 0.6, "ash": 0.0, "bevel_blade": 1.0, "grain_angle": 0.0, "low_dark": 0.0, "ink": 0.4}
const BONE := {"bulge": 3.0, "depth": 1.0, "fray": 0.3, "fray_freq": 0.5, "dent": 0.3, "dent_freq": 0.35, "crack": 0.6, "crack_freq": 0.16, "stain": 0.55, "wear": 0.35, "ash": 0.1}
const STRAW := {"bulge": 3.0, "depth": 0.7, "fray": 0.7, "fray_freq": 1.2, "fibre": 1.3, "fibre_freq": 1.5, "stain": 0.5, "wear": 0.35, "ash": 0.35}
const LEATHER := {"bulge": 2.5, "depth": 0.8, "fray": 0.3, "dent": 0.35, "dent_freq": 0.5, "stain": 0.5, "wear": 0.5, "gloss": 0.12, "ash": 0.2}
const FLESH := {"bulge": 4.0, "depth": 0.9, "fray": 0.15, "dent": 0.45, "dent_freq": 0.22, "stain": 0.5, "wear": 0.1, "gloss": 0.06, "ash": 0.15}
const STONE := {"bulge": 2.6, "depth": 0.9, "fray": 0.7, "fray_freq": 0.4, "dent": 0.8, "dent_freq": 0.3, "crack": 1.0, "crack_freq": 0.09, "stain": 0.45, "wear": 0.6, "ash": 0.55}
const WOOD := {"bulge": 2.5, "depth": 0.9, "fray": 0.35, "fibre": 0.8, "fibre_freq": 1.4, "crack": 0.2, "stain": 0.5, "wear": 0.4, "ash": 0.2}
const FEATHER := {"bulge": 1.6, "depth": 0.8, "fray": 0.3, "fray_freq": 1.0, "fibre": 0.9, "fibre_freq": 1.8, "stain": 0.3, "wear": 0.35, "ash": 0.15}
const EMBER := {"bulge": 1.6, "fray": 0.4, "fray_freq": 0.8, "glow": 1.0, "ink": 0.0, "shadow": 0.0, "ash": 0.0}
const FLAT := {"bulge": 1.0, "depth": 0.0, "fray": 0.1, "stain": 0.2, "wear": 0.0, "ash": 0.0, "low_dark": 0.0}

# The palette (docs/ART_DIRECTION.md).
const SOOT := Color("121215")
const COAL := Color("1c1c20")
const ASH := Color("2f2f34")
const GREY := Color("4a494c")
const PALE := Color("77736d")
const BONES := Color("a39a89")
const WHITE_BONE := Color("cbc3b1")
const BLOOD := Color("4a1215")
const OLD_BLOOD := Color("2a0b0d")
const RUST := Color("3a2218")
const FIRE := Color("e88a3c")
const COALS := Color("6e2a12")
const STEEL_GREY := Color("8d9298")

var pictures: Array = []      # {parent, name, at, shapes: [...]}
var keep: PackedStringArray = []
var size: float = 1.0         # the finished body (not the weapon) is drawn this much larger
var _n: int = 0


func paint() -> void:
	pass


## `at`: where the node sits (= the point it swings from); shapes are still
## given in the parent's own units.
func part(parent: String, called: String, at: Vector2 = Vector2.ZERO) -> void:
	pictures.append({"parent": parent, "name": called, "at": at, "shapes": []})


static func V(x: float, y: float) -> Vector3:
	return Vector3(x, y, 0.0)

static func S(x: float, y: float) -> Vector3:
	return Vector3(x, y, 1.0)


func shape(points: Array, stuff: Dictionary, color: Color, more: Dictionary = {}) -> void:
	_n += 1
	var look: Dictionary = stuff.duplicate()
	look.merge({"seed": float(_n)}, true)
	look.merge(more, true)
	look["tone"] = color
	if not look.has("tone2"):
		look["tone2"] = COALS if look.get("glow", 0.0) > 0.0 else color.darkened(0.65).lerp(RUST, 0.35)
	pictures[-1].shapes.append({"points": curve(points, true), "look": look})


## A tapering tube along `spine`: `widths` = [from, to] or one width per point.
func limb(spine: Array, from: float, to: float, stuff: Dictionary, color: Color, more: Dictionary = {}) -> void:
	var line: PackedVector2Array = curve(spine, false)
	var left: Array = []
	var right: Array = []
	var n: int = line.size()
	for k in n:
		var way: Vector2 = (line[mini(k + 1, n - 1)] - line[maxi(k - 1, 0)]).normalized()
		var side: Vector2 = way.orthogonal() * lerpf(from, to, float(k) / (n - 1)) * 0.5
		left.append(line[k] + side)
		right.append(line[k] - side)
	right.reverse()
	var all := PackedVector2Array(left + right)
	var look: Dictionary = more.duplicate()
	if not look.has("bulge"):
		look["bulge"] = maxf(maxf(from, to) * 0.5, 0.5)
	if not look.has("grain_angle"):
		look["grain_angle"] = (line[n - 1] - line[0]).angle()
	shape(Array(all).map(func(p): return Vector3(p.x, p.y, 1.0)), stuff, color, look)


func cut(points: Array, more: Dictionary = {}) -> void:
	shape(points, {"fray": 0.4, "fray_freq": 0.5}, Color.WHITE, more.merged({"cut": true}, true))


## An oval, turned by `turn`.
static func oval(x: float, y: float, rx: float, ry: float, turn: float = 0.0) -> Array:
	var out: Array = []
	for k in 14:
		var p: Vector2 = Vector2(cos(TAU * k / 14.0) * rx, sin(TAU * k / 14.0) * ry).rotated(turn) + Vector2(x, y)
		out.append(V(p.x, p.y))
	return out


## Mirrored left <-> right around x.
static func flip(points: Array, x: float = 0.0) -> Array:
	return points.map(func(p): return Vector3(2.0 * x - p.x, p.y, p.z if p is Vector3 else 0.0))


static func moved(points: Array, by: Vector2, turn: float = 0.0, size: float = 1.0) -> Array:
	return points.map(func(p):
		var q: Vector2 = Vector2(p.x, p.y).rotated(turn) * size + by
		return Vector3(q.x, q.y, p.z if p is Vector3 else 0.0))


## A smooth line through the points; sharp ones (S) keep their corner.
static func curve(points: Array, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = points.size()
	if n < 3 and closed:
		return out
	var per: int = clampi(230 / maxi(n, 1), 1, 9)
	for k in (n if closed else n - 1):
		var b = points[k]
		var c = points[(k + 1) % n]
		var a = points[(k - 1 + n) % n] if closed or k > 0 else b
		var e = points[(k + 2) % n] if closed or k + 2 < n else c
		var p1 := Vector2(b.x, b.y)
		var p2 := Vector2(c.x, c.y)
		var sharp1: bool = b is Vector3 and b.z > 0.5
		var sharp2: bool = c is Vector3 and c.z > 0.5
		if sharp1 and sharp2:
			out.append(p1)
			continue
		var p0: Vector2 = p1 - (p2 - p1) * 0.3 if sharp1 else Vector2(a.x, a.y)
		var p3: Vector2 = p2 + (p2 - p1) * 0.3 if sharp2 else Vector2(e.x, e.y)
		for i in per:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(i) / per))
	if not closed:
		out.append(Vector2(points[-1].x, points[-1].y))
	return out
