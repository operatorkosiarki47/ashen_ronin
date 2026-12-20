extends Node2D
## A SHOCK RING: the bell toller's toll. A ring of sound GROWS outward along
## the floor from where the bell was struck.
##
## It only hurts where the RING itself is (a band, not the whole circle):
## inside it or far outside you're safe. It grows faster than you can run,
## and you can't deflect sound. So: DODGE THROUGH IT as it reaches you
## (the dodge's invincibility lets the ring pass).

@export var speed: float = 420.0        # how fast the ring grows (pixels per second)
@export var max_radius: float = 950.0
@export var thickness: float = 26.0     # how wide the hurting band is
@export var damage: float = 20.0
@export var squash: float = 0.55        # flat on the floor, like every ground circle

var radius: float = 30.0
var caster: Node = null
var _hit: Array[Node] = []

@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	add_to_group("shock_ring")
	hitbox.damage = damage
	hitbox.unblockable = true
	hitbox.attacker = self   # knocked away from the bell
	material = GameFeel.unshaded()


func _physics_process(delta: float) -> void:
	radius += speed * delta
	if radius >= max_radius:
		queue_free()
		return
	for player in get_tree().get_nodes_in_group("player"):
		if _hit.has(player) or not player is Node2D:
			continue
		var d: Vector2 = player.global_position - global_position
		var r: float = Vector2(d.x, d.y / squash).length()   # distance "on the floor"
		if absf(r - radius) <= thickness:
			_hit.append(player)
			player.receive_hit(hitbox)
	queue_redraw()


## Seconds until the ring reaches `point` (INF if it already passed).
func time_to_reach(point: Vector2) -> float:
	var d: Vector2 = point - global_position
	var r: float = Vector2(d.x, d.y / squash).length()
	if r < radius - thickness:
		return INF
	return maxf(r - radius - thickness, 0.0) / speed


func _draw() -> void:
	var fade: float = 1.0 - radius / max_radius
	var pts := PackedVector2Array()
	for i in 49:
		var a: float = TAU * i / 48.0
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * squash))
	draw_polyline(pts, Color(1.0, 0.3, 0.2, 0.9 * fade), thickness * 0.8)
	draw_polyline(pts, Color(1.0, 0.85, 0.6, 0.9 * fade), 3.0)
