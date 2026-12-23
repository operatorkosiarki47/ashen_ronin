extends Node2D
## A GROUND STRIKE: a boss marks a spot on the floor with a red circle.
## The circle fills up (a countdown)... then something crashes down on it.
## What it is depends on "style" (same danger, different look and sound):
##   "lightning" - the shaman's bolt from the sky
##   "arrows"    - the archer's arrow rain
##   "rubble"    - rocks falling after the rhino crashes into a wall
##   "eruption"  - the ground bursting after the warden's slam
##   "chain"     - the jailer's chain smashing down
##
## UNBLOCKABLE: a red circle can't be deflected. Step out of it, or dodge
## through the strike (the dodge's invincibility saves you).

@export var delay: float = 0.9      # from the warning circle appearing to the bolt
@export var radius: float = 70.0
@export var damage: float = 24.0
@export var style: String = "lightning"

const BOLT_TIME: float = 0.18

@onready var ring: Line2D = $Ring
@onready var fill: Polygon2D = $Fill
@onready var bolt: Line2D = $Bolt
@onready var hitbox: Hitbox = $Hitbox

var time: float = 0.0
var struck: bool = false
var caster: Node = null   # the shaman, for stats


func _ready() -> void:
	add_to_group("lightning")
	material = GameFeel.unshaded()   # the warning stays bright in the dark
	for child in get_children():
		if child is CanvasItem and child != hitbox:
			child.use_parent_material = true
	add_to_group("ground_strike")
	hitbox.damage = damage
	hitbox.unblockable = true
	hitbox.attacker = self   # knockback pushes you away from the circle's center
	# The hit area IS the drawn circle: it hits if your FEET are inside it.
	hitbox.ground_radii = Vector2(radius, radius * 0.5)
	var circle := PackedVector2Array()
	for i in 25:
		var a: float = TAU * i / 24.0
		circle.append(Vector2(cos(a) * radius, sin(a) * radius * 0.5))  # squashed: it's on the floor
	ring.points = circle
	fill.polygon = circle
	fill.scale = Vector2.ZERO
	bolt.visible = false


func _physics_process(delta: float) -> void:
	time += delta
	if not struck:
		var p: float = minf(time / delay, 1.0)
		fill.scale = Vector2.ONE * p                 # the circle fills up: a countdown
		ring.modulate.a = 0.5 + 0.5 * sin(time * 30.0) if p > 0.7 else 1.0  # flickers just before
		if time >= delay:
			_strike()
	elif time >= delay + BOLT_TIME:
		hitbox.stop()
		var tween := create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.25)
		tween.tween_callback(queue_free)
		set_physics_process(false)


func _strike() -> void:
	struck = true
	hitbox.start()
	fill.color = Color(1.0, 1.0, 1.0, 0.7)
	match style:
		"lightning":
			# A jagged bolt from the sky down to the circle.
			var points := PackedVector2Array()
			var y: float = -700.0
			while y < 0.0:
				points.append(Vector2(randf_range(-18.0, 18.0), y))
				y += randf_range(50.0, 90.0)
			points.append(Vector2.ZERO)
			bolt.points = points
			bolt.visible = true
			Sfx.play("thunder", -2.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.7, 0.85, 1.0, 0.9), radius * 1.3)
		"arrows":
			for i in 6:   # arrows stuck in the ground, feathers up
				_debris(PackedVector2Array([Vector2(-1, -22), Vector2(1, -22), Vector2(1, 0), Vector2(-1, 0)]), Color(0.55, 0.38, 0.2))
			Sfx.play("arrow_thunk", 0.0)
			Sfx.play("bow_release", -6.0)
		"rubble":
			for i in 4:
				_debris(PackedVector2Array([Vector2(-14, 0), Vector2(-10, -16), Vector2(6, -20), Vector2(15, -6), Vector2(10, 4)]), Color(0.5, 0.46, 0.42))
			Sfx.play("slam", -2.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.8, 0.72, 0.6, 0.8), radius * 1.2)
		"eruption":
			for i in 5:   # spikes of rock bursting up
				_debris(PackedVector2Array([Vector2(-9, 0), Vector2(0, -38), Vector2(9, 0)]), Color(0.85, 0.5, 0.25))
			Sfx.play("slam", -3.0)
			GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.6, 0.3, 0.9), radius * 1.3)
		"blood":
			for i in 5:   # spikes of blood bursting up
				_debris(PackedVector2Array([Vector2(-6, 0), Vector2(0, -30), Vector2(6, 0)]), Color(0.75, 0.05, 0.08))
			Sfx.play("slam", -6.0, 0.2)
			GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.15, 0.15, 0.8), radius * 1.2)
		"souls":
			for i in 4:   # pale hands clawing up
				_debris(PackedVector2Array([Vector2(-4, 0), Vector2(-6, -18), Vector2(-2, -26), Vector2(3, -24), Vector2(5, 0)]), Color(0.6, 0.95, 0.85))
			Sfx.play("thunder", -10.0, 0.2)
			GameFeel.shockwave(get_parent(), global_position, Color(0.5, 1.0, 0.85, 0.8), radius * 1.2)
		"ice":
			for i in 5:   # ice spikes
				_debris(PackedVector2Array([Vector2(-7, 0), Vector2(-2, -40), Vector2(2, -34), Vector2(7, 0)]), Color(0.7, 0.9, 1.0))
			Sfx.play("ice_break", -5.0, 0.12, 1.15)
			GameFeel.shockwave(get_parent(), global_position, Color(0.7, 0.9, 1.0, 0.85), radius * 1.2)
		"chain":
			for i in 3:
				_debris(PackedVector2Array([Vector2(-16, -3), Vector2(16, -3), Vector2(16, 3), Vector2(-16, 3)]), Color(0.6, 0.6, 0.65))
			Sfx.play("chain", -2.0)
			GameFeel.shockwave(get_parent(), global_position, Color(0.75, 0.75, 0.8, 0.8), radius * 1.1)
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player.global_position.distance_to(global_position) < 500.0:
		player.shake(5.0, 0.2)


## Seconds until the bolt lands (INF once it has).
func time_until_strike() -> float:
	return INF if struck else delay - time


## A bit of debris (arrow, rock, spike...) popping up somewhere in the circle.
func _debris(shape: PackedVector2Array, color: Color) -> void:
	var piece := Polygon2D.new()
	piece.polygon = shape
	piece.color = color
	var a: float = randf() * TAU
	var r: float = sqrt(randf()) * radius * 0.8
	piece.position = Vector2(cos(a) * r, sin(a) * r * 0.5)
	piece.rotation = randf_range(-0.4, 0.4)
	piece.z_index = 3   # above the circle
	add_child(piece)
	piece.scale = Vector2(1.0, 0.0)
	create_tween().tween_property(piece, "scale", Vector2.ONE, 0.08)
