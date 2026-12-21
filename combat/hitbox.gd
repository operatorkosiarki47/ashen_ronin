class_name Hitbox
extends Area2D
## A HITBOX: the area of an attack that hurts. Put it on a weapon, set
## damage, and call start() / stop() during the swing.
##
## WHAT YOU SEE IS WHAT HITS: while it's active, a hitbox DRAWS ITS OWN AREA
## (a slash arc, a thrust streak, a ring on the floor), built from the very
## same numbers as its collision. No invisible reach.
##
## Three kinds of area:
##   "shape"  - whatever CollisionShape2D you gave it (thrusts, kicks, chains)
##   "arc"    - a SWING: a wedge from the shoulder out to the weapon's tip
##              (arc_radius), arc_half_angle degrees to each side. The weapon
##              drawing should end at arc_radius.
##   "ground" - something hitting the FLOOR (stomps, slams, lightning): an
##              ellipse on the ground. It only hits you if your FEET are in it.

signal hit_landed(target: Node, result: String)

@export var damage: float = 10.0
@export var posture_damage: float = 10.0
var unblockable: bool = false

@export_enum("shape", "arc", "ground") var area_kind: String = "shape"
@export var arc_radius: float = 80.0
@export var arc_half_angle: float = 50.0       # degrees
@export var ground_radii: Vector2 = Vector2(100, 60)
@export var ground_drop: float = 0.0           # how high above the floor this node sits
## A slam's ring ORBITS the attacker's feet along the floor, toward its target
## (squashed like the floor): it reaches right up to the attacker, so standing
## close is never a blind spot. position.x = how far out its center lands.
@export var ground_orbit: bool = false
@export var show_trail: bool = true            # draw the area while it's active
@export var trail_color: Color = Color(1.0, 0.93, 0.85, 1.0)

const TRAIL_FADE: float = 0.16
const PERIL_COLOR := Color(1.0, 0.22, 0.15, 1.0)

var active: bool = false
var attacker: Node  # who is swinging this (the scene's root node)
var _already_hit: Array[Node] = []
var _trail: float = 0.0   # 1 = fully drawn, fades to 0 after stop()


func _ready() -> void:
	attacker = owner
	monitorable = false  # nobody needs to detect a hitbox; it does the detecting
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if area_kind == "arc":
		if shape_node == null:
			shape_node = CollisionShape2D.new()
			add_child(shape_node)
		var poly := ConvexPolygonShape2D.new()
		poly.points = arc_polygon()
		shape_node.shape = poly
		shape_node.position = Vector2.ZERO
	elif area_kind == "ground":
		# The collision only finds who's NEAR; the feet test decides the hit.
		if shape_node == null:
			shape_node = CollisionShape2D.new()
			add_child(shape_node)
		var circle := CircleShape2D.new()
		circle.radius = maxf(ground_radii.x, ground_radii.y) + absf(ground_drop) + 90.0
		shape_node.shape = circle
		shape_node.position = Vector2.ZERO
	material = GameFeel.unshaded()   # bright even in the dark (one shared material)
	z_index = 2


## Change a swing's reach and width (the player's weapons do).
func set_arc(radius: float, half_angle: float) -> void:
	arc_radius = radius
	arc_half_angle = half_angle
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if area_kind == "arc" and shape_node != null:
		var poly := ConvexPolygonShape2D.new()
		poly.points = arc_polygon()
		shape_node.shape = poly
		shape_node.position = Vector2.ZERO
	queue_redraw()


func start() -> void:
	active = true
	_already_hit.clear()
	_trail = 1.0
	queue_redraw()


func stop() -> void:
	active = false


func _process(delta: float) -> void:
	if _trail <= 0.0:
		return
	if not active:
		_trail = maxf(_trail - delta / TRAIL_FADE, 0.0)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for area in get_overlapping_areas():
		if area is Hurtbox and area.entity != attacker and not _already_hit.has(area.entity):
			if area_kind == "ground" and not feet_inside(area.entity.global_position):
				continue   # near, but your feet aren't in the circle: safe (for now)
			_already_hit.append(area.entity)
			var result: String = area.entity.receive_hit(self)
			hit_landed.emit(area.entity, result)
			if not active:
				return  # the attacker reacted (e.g. got deflected) and stopped this swing


# ---------------------------------------------------------------- AREAS
## The swing wedge, in this node's own space.
func arc_polygon() -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2.ZERO])
	var half: float = deg_to_rad(arc_half_angle)
	var steps: int = 10
	for i in steps + 1:
		pts.append(Vector2.from_angle(-half + 2.0 * half * i / steps) * arc_radius)
	return pts


## The middle of a ground area, in the world (always flat on the floor).
func ground_center() -> Vector2:
	if ground_orbit and attacker is Node2D and "floor_aim" in attacker:
		var dir: Vector2 = attacker.floor_aim
		return attacker.global_position + Vector2(dir.x * position.x, dir.y * position.x * ground_radii.y / ground_radii.x)
	return global_position + Vector2(0, ground_drop)


func feet_inside(feet: Vector2) -> bool:
	var d: Vector2 = feet - ground_center()
	return (d.x * d.x) / (ground_radii.x * ground_radii.x) + (d.y * d.y) / (ground_radii.y * ground_radii.y) <= 1.0


# ---------------------------------------------------------------- DRAWING
func _draw() -> void:
	if not show_trail or _trail <= 0.0:
		return
	var c: Color = PERIL_COLOR if unblockable else trail_color
	var a: float = _trail
	match area_kind:
		"arc":
			# A pale wedge, and a bright crescent along the edge: the slash.
			draw_colored_polygon(arc_polygon(), Color(c.r, c.g, c.b, 0.13 * a))
			var half: float = deg_to_rad(arc_half_angle)
			draw_arc(Vector2.ZERO, arc_radius - 4.0, -half, half, 16, Color(c.r, c.g, c.b, 0.85 * a), 6.0)
			draw_arc(Vector2.ZERO, arc_radius - 12.0, -half * 0.8, half * 0.8, 14, Color(c.r, c.g, c.b, 0.35 * a), 4.0)
		"ground":
			# Flat on the floor, whatever way the weapon is turned.
			draw_set_transform_matrix(global_transform.affine_inverse() * Transform2D(0.0, ground_center()))
			var ring := _ellipse(ground_radii, 32)
			draw_colored_polygon(ring, Color(c.r, c.g, c.b, 0.18 * a))
			ring.append(ring[0])
			draw_polyline(ring, Color(c.r, c.g, c.b, 0.9 * a), 4.0)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		_:
			for child in get_children():
				if child is CollisionShape2D and child.shape != null:
					_draw_shape(child, c, a)


func _draw_shape(node: CollisionShape2D, c: Color, a: float) -> void:
	draw_set_transform(node.position, node.rotation)
	var fill := Color(c.r, c.g, c.b, 0.2 * a)
	var edge := Color(c.r, c.g, c.b, 0.85 * a)
	var s: Shape2D = node.shape
	if s is RectangleShape2D:
		var r := Rect2(-s.size * 0.5, s.size)
		draw_rect(r, fill)
		draw_rect(r, edge, false, 3.0)
	elif s is CircleShape2D:
		draw_circle(Vector2.ZERO, s.radius, fill)
		draw_arc(Vector2.ZERO, s.radius, 0.0, TAU, 32, edge, 3.0)
	elif s is ConvexPolygonShape2D:
		draw_colored_polygon(s.points, fill)
	draw_set_transform(Vector2.ZERO, 0.0)


static func _ellipse(radii: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var t: float = TAU * i / n
		pts.append(Vector2(cos(t) * radii.x, sin(t) * radii.y))
	return pts
