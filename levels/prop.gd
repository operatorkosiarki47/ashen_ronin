class_name Prop
extends StaticBody2D
## A SOLID THING IN AN ARENA: pillar, brazier, standing stone, boulder,
## dead tree, iron cage, candelabra...
##
## It shows a sculpted piece (levels/pieces.gd), sized by the SAME numbers its
## collision is built from: the foot you see is what blocks you, arrows, hooks and charging rhinos.
##
## Set `kind`, `footprint` (width, depth of the base) and `height`.

@export_enum("pillar", "broken_column", "brazier", "menhir", "boulder", "tree", "cage", "candelabra", "statue", "gravestone") var kind: String = "pillar"
@export var footprint: Vector2 = Vector2(56, 22)   # the solid base: width, depth
@export var height: float = 130.0
@export var stone: Color = Color(0.32, 0.3, 0.3)   # main material color
@export var accent: Color = Color(1.0, 0.55, 0.2)  # fire, glow
@export var glow: bool = false                     # adds a light (fire or candles)

const Pieces = preload("res://levels/pieces.gd")
const Flame = preload("res://levels/flame.gd")
const Brush = preload("res://levels/brush.gd")

var _rng := RandomNumberGenerator.new()
var _round: bool = false   # round footprint (ellipse) instead of a box
var cracks: int = 0       # a charging rhino cracks it... twice and it SHATTERS


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_rng.seed = hash(Vector2i(global_position))
	_round = kind in ["brazier", "menhir", "boulder", "tree", "candelabra", "statue"]
	var shape := CollisionShape2D.new()
	if _round:
		# An ellipse, as a polygon: exactly the drawn footprint.
		var poly := ConvexPolygonShape2D.new()
		poly.points = _ellipse(Vector2.ZERO, footprint * 0.5, 16)
		shape.shape = poly
	else:
		var rect := RectangleShape2D.new()
		rect.size = footprint
		shape.shape = rect
		shape.position = Vector2(0, -footprint.y * 0.5)
	add_child(shape)
	if not glow and kind != "candelabra":   # it blocks torchlight: a shadow on the floor
		var blocker := LightOccluder2D.new()
		var occ := OccluderPolygon2D.new()
		occ.polygon = footprint_polygon()
		blocker.occluder = occ
		add_child(blocker)
	if glow:
		var fire: bool = kind in ["brazier", "candelabra"]
		var light := FlickerLight.make(accent, 270.0 if fire else 130.0, 0.95 if fire else 0.7)
		light.position = _light_spot()
		if fire:
			GameFeel.soft_shadows(light)
		add_child(light)
	_build()


## The footprint outline in local space (also used by tests).
func footprint_polygon() -> PackedVector2Array:
	if _round:
		return _ellipse(Vector2.ZERO, footprint * 0.5, 16)
	var w: float = footprint.x * 0.5
	return PackedVector2Array([Vector2(-w, -footprint.y), Vector2(w, -footprint.y), Vector2(w, 0), Vector2(-w, 0)])


# ============================ DRAWING ============================
## What stands for each kind: [pieces, natural width, natural height]
const LOOKS := {
	"pillar": [["Pier"], 66.0, 194.0], "broken_column": [["Stump"], 62.0, 112.0], "brazier": [["Brazier"], 52.0, 74.0],
	"menhir": [["Menhir", "MenhirBroken"], 56.0, 165.0], "boulder": [["TombHeap", "TombHeapB"], 132.0, 84.0],
	"tree": [["Tree0", "Tree1", "Tree2"], 34.0, 236.0], "cage": [["Cage"], 60.0, 108.0], "candelabra": [["CandleTree"], 30.0, 100.0],
	"statue": [["Saint_veiled"], 58.0, 158.0], "gravestone": [["Grave", "GraveCross"], 40.0, 56.0],
}
const HEAP_FLAMES := [Vector2(-20, -13), Vector2(6, -18), Vector2(27, -6)]   # the burning ones of "CandleHeap"

var theme: String = ""     # which arena it stands in
var _art: Node2D           # everything you see of it


## The sculpted piece (levels/pieces.gd), its fires, its shadow.
func _build() -> void:
	_art = Node2D.new()
	_art.name = "Art"
	_art.position.y = footprint.y * 0.28 if _round else -2.0
	add_child(_art)
	var look: Array = LOOKS[kind]
	var names: Array = look[0]
	var wide: float = look[1]
	var high: float = look[2]
	match [kind, theme]:
		["pillar", "shrine"]:
			names = ["Post"]
			wide = 50.0
			high = 172.0
		["menhir", "glacier"]: names = ["Frozen"]
		["boulder", "peak"]:
			names = ["Crag"]
			high = 100.0
		["statue", "shrine"]: names = ["Saint_thorns"]
		["statue", "crypt"]: names = ["Saint_angel"]
		["statue", "peak"], ["statue", "eclipse"]: names = ["Saint_headless"]
	if kind == "menhir" and height > 160.0:
		names = names.slice(0, 1)
	var sx: float = footprint.x / wide
	var sy: float = (height + (0.0 if _round else footprint.y)) / high
	sx = clampf(sx, sy * 0.8, sy * 1.35)
	var piece: Polygon2D = Pieces.make(names[_rng.randi() % names.size()], Vector2.ZERO, Vector2(sx, sy))
	_art.add_child(piece)
	var s := Vector2(sx, sy)
	match kind:
		"brazier":
			_art.add_child(Flame.make(Vector2(0, -71) * s, Vector2(46, 60), accent, 9))
		"candelabra":
			for spot in [Vector2(-18, -101), Vector2(0, -105), Vector2(18, -101), Vector2(-14, -10), Vector2(11, -4), Vector2(25, -2)]:
				_art.add_child(Flame.make(spot * s, Vector2(10, 17), accent))
		"statue":
			if glow:
				_art.add_child(Flame.make(Vector2(-25, -5) * s, Vector2(10, 17), accent))
		"menhir":
			if glow:   # someone still lights a candle here
				_art.add_child(Pieces.make("CandleHeapS", Vector2(-footprint.x * 0.55, 6)))
				for spot in [Vector2(-8, -9), Vector2(10, -2)]:
					_art.add_child(Flame.make(spot + Vector2(-footprint.x * 0.55, 6), Vector2(9, 15), accent))
		"tree":
			if glow:
				_art.add_child(Pieces.make("CandleHeapS", Vector2(footprint.x * 0.9, 8)))
				for spot in [Vector2(-8, -9), Vector2(10, -2)]:
					_art.add_child(Flame.make(spot + Vector2(footprint.x * 0.9, 8), Vector2(9, 15), accent))
	if cracks > 0:
		_add_cracks()


## Where its light hangs.
func _light_spot() -> Vector2:
	match kind:
		"menhir": return Vector2(-footprint.x * 0.55, -6)
		"tree": return Vector2(footprint.x * 0.9, -6)
		"statue": return Vector2(-24, -12)
	return Vector2(0, -height)


func _draw() -> void:   # it stands ON the floor: a soft dark patch under it
	var soft: Texture2D = FlickerLight.soft_texture()
	var middle := Vector2(5, 0.0 if _round else -footprint.y * 0.4)
	for k in [1.0, 0.66]:
		var r: Vector2 = Vector2(footprint.x * 1.05 + 10.0, footprint.y * 1.25 + 8.0) * k
		draw_texture_rect(soft, Rect2(middle - r, r * 2.0), false, Color(0, 0, 0, 0.6))


static func _ellipse(center: Vector2, radii: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts


# ============================ BREAKING ============================
## Something heavy crashed into it (the Stone Rhino). The first time it
## cracks; the second time it SHATTERS into rubble and is gone: cover runs out!
## Returns true if it shattered.
func crack() -> bool:
	cracks += 1
	_add_cracks()
	if cracks < 2:
		return false
	GameFeel.spark(get_parent(), global_position + Vector2(0, -height * 0.5), Color(0.85, 0.78, 0.65), 90.0)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -height - 20), "SHATTERED!", Color(0.9, 0.82, 0.65), 22)
	collision_layer = 0
	if get_parent().has_method("map_things"):
		get_parent().map_things()   # the way is clear now
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.15, 0.05), 0.25).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)
	return true


## Fresh splits through the stone.
func _add_cracks() -> void:
	var split := Node2D.new()
	var at: int = cracks
	split.draw.connect(func() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = at * 7
		for k in 3:
			Brush.crack(split, Vector2(lerpf(-0.3, 0.3, k / 2.0) * footprint.x, -height * rng.randf_range(0.6, 0.85)), height * 0.6, rng, 3.4))
	_art.add_child(split)
