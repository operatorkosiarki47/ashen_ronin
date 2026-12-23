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
	material = preload("res://effects/paint_noise.gd").material("res://enemies/dust_ring.gdshader")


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


const PIECES: int = 72

## A band of dust, ash and one red line (enemies/dust_ring.gdshader). It is as
## wide as it hurts: `thickness` to each side of the line, plus a soft skirt.
func _draw() -> void:
	var fade: float = 1.0 - radius / max_radius
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var inner: float = maxf(radius - thickness * 2.3, 0.0)
	var outer: float = radius + thickness * 0.9      # (the shader's line sits at 0.72 of the way)
	for i in PIECES + 1:
		var a: float = TAU * i / PIECES
		var way := Vector2(cos(a), sin(a) * squash)
		pts.append(way * inner)
		pts.append(way * outer)
		uvs.append(Vector2(float(i) / PIECES * 4.0, 0.0))   # (whole turns: no seam)
		uvs.append(Vector2(float(i) / PIECES * 4.0, 1.0))
		colors.append(Color.WHITE)
		colors.append(Color.WHITE)
		if i < PIECES:
			var k: int = i * 2
			indices.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	(material as ShaderMaterial).set_shader_parameter("strength", clampf(fade * 1.5, 0.0, 1.0))
	(material as ShaderMaterial).set_shader_parameter("roll", radius * 0.0016)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, pts, colors, uvs)
