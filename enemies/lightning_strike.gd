extends Node2D
## A LIGHTNING STRIKE: the shaman marks a spot on the floor with a circle.
## The circle fills up... then a bolt crashes down on it.
##
## UNBLOCKABLE: you can't deflect lightning. Step out of the circle,
## or dodge through the strike (the dodge's invincibility saves you).

@export var delay: float = 0.9      # from the warning circle appearing to the bolt
@export var radius: float = 70.0
@export var damage: float = 24.0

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
	hitbox.damage = damage
	hitbox.unblockable = true
	hitbox.attacker = self   # knockback pushes you away from the circle's center
	# The hit area is a flat box matching the floor circle: it hits if the
	# platypus's FEET are (about) inside the circle. (Its hurtbox is 34 wide.)
	(hitbox.get_node("CollisionShape2D").shape as RectangleShape2D).size = Vector2(radius * 2.0 - 34.0, 24.0)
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
	var player = get_tree().get_first_node_in_group("player")
	if player != null and player.global_position.distance_to(global_position) < 500.0:
		player.shake(5.0, 0.2)


## Seconds until the bolt lands (INF once it has).
func time_until_strike() -> float:
	return INF if struck else delay - time
