class_name Prop
extends StaticBody2D
## A SOLID THING IN AN ARENA: pillar, brazier, standing stone, boulder,
## dead tree, iron cage, candelabra...
##
## It draws itself (no image files needed), and its collision is built from
## the SAME numbers as the drawing: the dark "footprint" you see at its base
## is exactly what blocks you, arrows, hooks and charging rhinos.
##
## Set `kind`, `footprint` (width, depth of the base) and `height`.

@export_enum("pillar", "broken_column", "brazier", "menhir", "boulder", "tree", "cage", "candelabra", "statue", "gravestone") var kind: String = "pillar"
@export var footprint: Vector2 = Vector2(56, 22)   # the solid base: width, depth
@export var height: float = 130.0
@export var stone: Color = Color(0.32, 0.3, 0.3)   # main material color
@export var accent: Color = Color(1.0, 0.55, 0.2)  # fire, runes, glow
@export var glow: bool = false                     # adds a light (fire or rune)

var _rng := RandomNumberGenerator.new()
var _t: float = 0.0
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
		var light := FlickerLight.make(accent, 260.0 if fire else 170.0, 1.1 if fire else 0.7, fire)
		light.position = Vector2(0, -height)
		if fire:
			GameFeel.soft_shadows(light)
		add_child(light)
	set_process(kind in ["brazier", "candelabra"] or glow)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()   # flames move


## The footprint outline in local space (also used by tests).
func footprint_polygon() -> PackedVector2Array:
	if _round:
		return _ellipse(Vector2.ZERO, footprint * 0.5, 16)
	var w: float = footprint.x * 0.5
	return PackedVector2Array([Vector2(-w, -footprint.y), Vector2(w, -footprint.y), Vector2(w, 0), Vector2(-w, 0)])


# ============================ DRAWING ============================
func _draw() -> void:
	_rng.seed = hash(Vector2i(global_position))   # same random details every frame
	# A soft shadow, then the footprint (the solid part), darker than the rest.
	draw_colored_polygon(_ellipse(Vector2(6, -footprint.y * 0.3), Vector2(footprint.x * 0.75, footprint.y * 0.9), 18), Color(0, 0, 0, 0.35))
	draw_colored_polygon(footprint_polygon(), stone.darkened(0.55))
	match kind:
		"pillar": _draw_pillar(false)
		"broken_column": _draw_pillar(true)
		"brazier": _draw_brazier()
		"menhir": _draw_menhir()
		"boulder": _draw_boulder()
		"tree": _draw_tree()
		"cage": _draw_cage()
		"candelabra": _draw_candelabra()
		"statue": _draw_statue()
		"gravestone": _draw_gravestone()
	if cracks > 0:
		_draw_cracks()


func _draw_pillar(broken: bool) -> void:
	var w: float = footprint.x * 0.5
	var top: float = -footprint.y - height
	# Front face, made of stacked blocks.
	var face := PackedVector2Array([Vector2(-w, -footprint.y * 0.5), Vector2(w, -footprint.y * 0.5), Vector2(w, top), Vector2(-w, top)])
	if broken:
		face = PackedVector2Array([Vector2(-w, -footprint.y * 0.5), Vector2(w, -footprint.y * 0.5), Vector2(w, top + 30), Vector2(w * 0.4, top + 10), Vector2(0, top + 34), Vector2(-w * 0.5, top), Vector2(-w, top + 22)])
	draw_colored_polygon(face, stone)
	# Light from the left, shadow on the right.
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.45, -footprint.y * 0.5), Vector2(w, -footprint.y * 0.5), Vector2(w, top + (30 if broken else 0)), Vector2(w * 0.45, top + (18 if broken else 0))]), stone.darkened(0.3))
	draw_line(Vector2(-w + 2, top + 4), Vector2(-w + 2, -footprint.y * 0.5), stone.lightened(0.18), 2.0)
	var y: float = -footprint.y * 0.5 - 26.0
	var row: int = 0
	while y > top + 24:
		draw_line(Vector2(-w, y), Vector2(w, y), stone.darkened(0.45), 1.5)
		var x: float = -w * 0.3 if row % 2 == 0 else w * 0.2
		draw_line(Vector2(x, y), Vector2(x, y - 26.0), stone.darkened(0.45), 1.5)
		y -= 26.0
		row += 1
	# A crack.
	var cx: float = _rng.randf_range(-w * 0.6, w * 0.3)
	var cy: float = top + _rng.randf_range(30, maxf(height * 0.6, 40))
	draw_polyline(PackedVector2Array([Vector2(cx, cy), Vector2(cx + 5, cy + 12), Vector2(cx + 1, cy + 22), Vector2(cx + 8, cy + 34)]), stone.darkened(0.6), 1.5)
	if not broken:
		# Capital: a wider slab on top.
		draw_colored_polygon(PackedVector2Array([Vector2(-w - 6, top), Vector2(w + 6, top), Vector2(w + 6, top - 14), Vector2(-w - 6, top - 14)]), stone.lightened(0.08))
		draw_line(Vector2(-w - 6, top - 14), Vector2(w + 6, top - 14), stone.lightened(0.25), 2.0)
	if glow:
		_draw_rune(Vector2(0, top + height * 0.4), 9.0)


func _draw_brazier() -> void:
	var r: float = footprint.x * 0.5
	var iron := Color(0.16, 0.14, 0.14)
	# Three legs and a bowl.
	for k in [-1.0, 0.0, 1.0]:
		draw_line(Vector2(k * r * 0.8, -2), Vector2(k * r * 0.35, -height + 16), iron, 4.0)
	var bowl := PackedVector2Array([Vector2(-r - 4, -height), Vector2(r + 4, -height), Vector2(r * 0.6, -height + 20), Vector2(-r * 0.6, -height + 20)])
	draw_colored_polygon(bowl, iron)
	draw_line(Vector2(-r - 4, -height), Vector2(r + 4, -height), Color(0.4, 0.3, 0.25), 2.0)
	_draw_flames(Vector2(0, -height), r * 0.9, 1.0)


func _draw_flames(base: Vector2, width: float, size: float) -> void:
	for i in 5:
		var off: float = (i - 2) * width * 0.35
		var h: float = (26.0 + 10.0 * sin(_t * 9.0 + i * 1.7)) * size * (1.0 - absf(i - 2) * 0.2)
		var sway: float = sin(_t * 6.0 + i) * 4.0
		var flame := PackedVector2Array([base + Vector2(off - 7 * size, 0), base + Vector2(off + sway, -h), base + Vector2(off + 7 * size, 0)])
		draw_colored_polygon(flame, Color(accent.r, accent.g * 0.7, accent.b * 0.5, 0.85))
		var inner := PackedVector2Array([base + Vector2(off - 3 * size, 0), base + Vector2(off + sway * 0.6, -h * 0.55), base + Vector2(off + 3 * size, 0)])
		draw_colored_polygon(inner, Color(1.0, 0.92, 0.6, 0.9))


func _draw_menhir() -> void:
	var w: float = footprint.x * 0.5
	var pts := PackedVector2Array([Vector2(-w, -2), Vector2(-w * 0.85, -height * 0.55), Vector2(-w * 0.6, -height * 0.92), Vector2(-w * 0.1, -height), Vector2(w * 0.55, -height * 0.9), Vector2(w * 0.8, -height * 0.5), Vector2(w, -2)])
	draw_colored_polygon(pts, stone)
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.3, -2), Vector2(w * 0.4, -height * 0.85), Vector2(w * 0.55, -height * 0.9), Vector2(w * 0.8, -height * 0.5), Vector2(w, -2)]), stone.darkened(0.3))
	# Lichen.
	for i in 4:
		var p := Vector2(_rng.randf_range(-w * 0.7, w * 0.3), _rng.randf_range(-height * 0.8, -12))
		draw_circle(p, _rng.randf_range(3, 7), Color(0.35, 0.42, 0.3, 0.6))
	if glow:
		_draw_rune(Vector2(-w * 0.1, -height * 0.55), 12.0)


func _draw_rune(at: Vector2, s: float) -> void:
	var a: float = 0.6 + 0.4 * sin(_t * 2.5 + at.y)
	var c := Color(accent.r, accent.g, accent.b, a)
	draw_line(at + Vector2(0, -s), at + Vector2(0, s), c, 2.5)
	draw_line(at + Vector2(0, -s * 0.3), at + Vector2(s * 0.7, -s), c, 2.5)
	draw_line(at + Vector2(0, s * 0.1), at + Vector2(-s * 0.7, -s * 0.5), c, 2.5)
	draw_arc(at, s * 1.4, 0.0, TAU, 20, Color(c.r, c.g, c.b, a * 0.35), 1.5)


func _draw_boulder() -> void:
	var rx: float = footprint.x * 0.5
	var pts := PackedVector2Array()
	var n: int = 11
	for i in n + 1:
		var a: float = PI + PI * i / n   # the upper half
		var bump: float = _rng.randf_range(0.85, 1.1)
		pts.append(Vector2(cos(a) * rx * bump, sin(a) * height * bump - footprint.y * 0.2))
	pts.append(Vector2(rx, -footprint.y * 0.2))
	draw_colored_polygon(pts, stone)
	# Shading: a darker lower-right half, a lit top-left edge.
	var shade := PackedVector2Array()
	for i in range(n / 2, n + 1):
		shade.append(pts[i])
	shade.append(Vector2(rx * 0.1, -footprint.y * 0.2))
	draw_colored_polygon(shade, stone.darkened(0.28))
	draw_polyline(pts.slice(1, n / 2 + 1), stone.lightened(0.2), 2.0)
	for i in 3:
		var p := Vector2(_rng.randf_range(-rx * 0.6, rx * 0.4), _rng.randf_range(-height * 0.8, -height * 0.25))
		draw_polyline(PackedVector2Array([p, p + Vector2(8, 6), p + Vector2(4, 16)]), stone.darkened(0.55), 1.5)


func _draw_tree() -> void:
	var bark := stone
	var w: float = footprint.x * 0.5
	# A twisted trunk...
	var trunk := PackedVector2Array([Vector2(-w - 6, 0), Vector2(-w, -height * 0.4), Vector2(-w * 0.6, -height * 0.8), Vector2(w * 0.4, -height * 0.82), Vector2(w * 0.8, -height * 0.45), Vector2(w + 8, 0), Vector2(w * 0.3, -6), Vector2(-w * 0.4, -4)])
	draw_colored_polygon(trunk, bark)
	draw_line(Vector2(w * 0.3, -8), Vector2(w * 0.5, -height * 0.7), bark.darkened(0.45), 2.0)
	# ...and bare, clawing branches.
	_branch(Vector2(0, -height * 0.78), -PI / 2.0 - 0.3, height * 0.42, 6.0, 3, bark)
	_branch(Vector2(0, -height * 0.78), -PI / 2.0 + 0.5, height * 0.36, 5.0, 3, bark)
	_branch(Vector2(-w * 0.5, -height * 0.55), PI + 0.5, height * 0.3, 4.0, 2, bark)
	if glow:   # a hanging lantern of pale witch-fire
		var at := Vector2(height * 0.28, -height * 0.62)
		draw_line(at + Vector2(0, -16), at, bark.darkened(0.3), 1.5)
		draw_circle(at + Vector2(0, 6), 6.0, Color(accent.r, accent.g, accent.b, 0.85 + 0.15 * sin(_t * 3.0)))


func _branch(from: Vector2, angle: float, length: float, width: float, depth: int, c: Color) -> void:
	var to: Vector2 = from + Vector2.from_angle(angle) * length
	draw_line(from, to, c, width)
	if depth > 0:
		_branch(to, angle - _rng.randf_range(0.3, 0.7), length * 0.62, width * 0.65, depth - 1, c)
		_branch(to, angle + _rng.randf_range(0.2, 0.6), length * 0.55, width * 0.65, depth - 1, c)


func _draw_cage() -> void:
	var w: float = footprint.x * 0.5
	var top: float = -footprint.y - height
	var iron := Color(0.2, 0.19, 0.2)
	# Back bars, a hunched skeleton, front bars.
	draw_colored_polygon(PackedVector2Array([Vector2(-w, -footprint.y * 0.5), Vector2(w, -footprint.y * 0.5), Vector2(w, top), Vector2(-w, top)]), Color(0.05, 0.05, 0.06, 0.6))
	var bone := Color(0.78, 0.74, 0.62)
	draw_circle(Vector2(-4, -footprint.y - 34), 8.0, bone)
	draw_line(Vector2(-4, -footprint.y - 26), Vector2(4, -footprint.y - 6), bone, 3.0)
	draw_line(Vector2(0, -footprint.y - 16), Vector2(14, -footprint.y - 22), bone, 2.0)
	var x: float = -w
	while x <= w + 0.1:
		draw_line(Vector2(x, -footprint.y * 0.5), Vector2(x, top), iron, 3.0)
		x += footprint.x / 5.0
	draw_line(Vector2(-w - 3, top), Vector2(w + 3, top), iron, 5.0)
	draw_line(Vector2(-w - 3, -footprint.y * 0.5), Vector2(w + 3, -footprint.y * 0.5), iron, 5.0)
	draw_line(Vector2(0, top), Vector2(0, top - 40), iron, 2.0)   # the chain it hangs from


func _draw_candelabra() -> void:
	var gold := Color(0.45, 0.36, 0.2)
	draw_line(Vector2(0, -2), Vector2(0, -height), gold, 4.0)
	draw_line(Vector2(-18, -height + 4), Vector2(18, -height + 4), gold, 3.0)
	for x in [-18.0, 0.0, 18.0]:
		draw_rect(Rect2(x - 3, -height - 14 + 4, 6, 14), Color(0.85, 0.82, 0.7))
		var f: float = 1.0 + 0.2 * sin(_t * 11.0 + x)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, -height - 10), Vector2(x, -height - 10 - 12 * f), Vector2(x + 3, -height - 10)]), Color(1.0, 0.8, 0.4, 0.9))
	draw_colored_polygon(_ellipse(Vector2(0, -3), Vector2(footprint.x * 0.5, footprint.y * 0.5), 12), gold.darkened(0.3))


func _draw_statue() -> void:
	# A hooded, faceless knight on a plinth, resting on a sword.
	var w: float = footprint.x * 0.5
	draw_rect(Rect2(-w, -30, w * 2, 28), stone.darkened(0.15))
	var robe := PackedVector2Array([Vector2(-w * 0.7, -30), Vector2(-w * 0.45, -height * 0.75), Vector2(-w * 0.3, -height * 0.92), Vector2(0, -height), Vector2(w * 0.3, -height * 0.92), Vector2(w * 0.45, -height * 0.75), Vector2(w * 0.7, -30)])
	draw_colored_polygon(robe, stone)
	draw_colored_polygon(_ellipse(Vector2(0, -height * 0.86), Vector2(w * 0.22, w * 0.26), 10), Color(0.02, 0.02, 0.03))
	draw_line(Vector2(0, -height * 0.6), Vector2(0, -34), stone.lightened(0.25), 4.0)
	draw_line(Vector2(-12, -height * 0.6), Vector2(12, -height * 0.6), stone.lightened(0.25), 4.0)


func _draw_gravestone() -> void:
	var w: float = footprint.x * 0.5
	var pts := PackedVector2Array([Vector2(-w, -footprint.y * 0.5)])
	for i in 9:
		var a: float = PI + PI * i / 8.0
		pts.append(Vector2(cos(a) * w, -height + w + sin(a) * w))
	pts.append(Vector2(w, -footprint.y * 0.5))
	draw_colored_polygon(pts, stone)
	draw_line(Vector2(0, -height + 10), Vector2(0, -height * 0.45), stone.darkened(0.5), 2.0)
	draw_line(Vector2(-8, -height * 0.75), Vector2(8, -height * 0.75), stone.darkened(0.5), 2.0)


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
	queue_redraw()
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


func _draw_cracks() -> void:
	var w: float = footprint.x * 0.5
	var c := Color(0.06, 0.05, 0.05, 0.9)
	for k in cracks:
		var x: float = lerpf(-w * 0.4, w * 0.35, k)
		var pts := PackedVector2Array()
		var y: float = -height * 0.9
		while y < -footprint.y:
			pts.append(Vector2(x + _rng.randf_range(-7, 7), y))
			y += _rng.randf_range(10, 22)
		if pts.size() >= 2:
			draw_polyline(pts, c, 2.5)
