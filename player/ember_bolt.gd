extends Node2D
## An ASH BOLT from the Ember Talisman: a burning shard that flies at the
## cursor (chest height, like the knives). A FIREBALL (a charged cast) is
## bigger, slower, and sets the boss BURNING (player/afflictions.gd).
## Walls stop it (a ray along the floor point below it, like the knives).

const WeaponArt = preload("res://player/weapon_art.gd")

const FLOOR_OFFSET: float = 30.0
const LIFE: float = 1.0

var velocity: Vector2 = Vector2.ZERO
var big: bool = false
var second: bool = false  # (the twin arrow: its own skills don't count again)
var arrow: bool = false   # the bow's arrow: a thin shaft, no fire
var hitbox: Hitbox
var _life: float = LIFE
var _t: float = 0.0
var _done: bool = false


func _init() -> void:
	hitbox = Hitbox.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 0
	hitbox.collision_mask = 4
	hitbox.area_kind = "shape"
	hitbox.show_trail = false
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = 12.0
	hitbox.add_child(shape)
	add_child(hitbox)


func launch(from: Vector2, direction: Vector2, speed: float, damage: float, posture: float, by: Node2D, fireball: bool) -> void:
	global_position = from
	velocity = direction.normalized() * speed
	big = fireball
	hitbox.attacker = by
	hitbox.damage = damage
	hitbox.posture_damage = posture
	if big:
		(hitbox.get_child(0).shape as CircleShape2D).radius = 26.0
		_life = 1.3
	if arrow:
		(hitbox.get_child(0).shape as CircleShape2D).radius = 10.0
		_life = 0.9
	hitbox.start()


func _ready() -> void:
	add_to_group("ember_bolt")
	material = GameFeel.unshaded()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 3
	hitbox.hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_life -= delta
	if _life <= 0.0:
		_burst(false)
		return
	var floor_before: Vector2 = global_position + Vector2(0, FLOOR_OFFSET)
	position += velocity * delta
	var query := PhysicsRayQueryParameters2D.create(floor_before, global_position + Vector2(0, FLOOR_OFFSET), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var thing: Object = hit.collider
		if thing != null and thing.has_method("receive_hit"):
			thing.receive_hit(hitbox)   # a barrel: it goes off
		_burst(false)
	queue_redraw()


func _on_hit_landed(target: Node, result: String) -> void:
	if _done:
		return
	if result == "hit":
		if big and target is Node2D and target.has_method("can_take_status"):
			if hitbox.attacker != null and hitbox.attacker.has_method("burn"):
				hitbox.attacker.burn(target, 6.0, 5.0)
			else:
				(load("res://player/afflictions.gd") as GDScript).of(target).burn(6.0, 5.0)
		if not second and hitbox.attacker != null and hitbox.attacker.has_method("shot_landed"):
			hitbox.attacker.shot_landed(target, arrow, hitbox.damage)
		_burst(true)
	elif result == "deflected":
		_burst(false)


func _burst(on_target: bool) -> void:
	_done = true
	hitbox.stop()
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null:
		if arrow:
			sfx.play("hit_bow" if on_target and sfx.sounds.has("hit_bow") else ("hit" if on_target else "step"), -4.0, 0.08, 1.2)
		else:
			sfx.play("hit" if on_target else "orb", -6.0 if not big else 0.0, 0.08, 0.7 if big else 1.5)
	GameFeel.impact(get_parent(), global_position, velocity.normalized(), (Color(0.95, 0.95, 0.85) if arrow else Color(1.0, 0.55, 0.2)), 1.6 if big else 0.6)
	if big:
		GameFeel.shockwave(get_parent(), global_position + Vector2(0, FLOOR_OFFSET), Color(1.0, 0.5, 0.2, 0.9), 120.0)
	queue_free()


func _draw() -> void:
	var dir: Vector2 = velocity.normalized()
	var angle: float = dir.angle()
	if arrow:
		var n: Vector2 = dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([-dir * 96.0, -dir * 30.0 + n * 1.3, dir * 4.0, -dir * 30.0 - n * 1.3]), Color(0.72, 0.74, 0.76, 0.3))
		if not WeaponArt.paint(self, "Arrow", dir * 12.0, angle, Vector2(0.85, 1.0)):
			draw_line(-dir * 38.0, dir * 12.0, Color(0.5, 0.46, 0.4), 2.0)
		return
	var r: float = 16.0 if big else 7.0
	# Smoke and dying fire dragged behind, then the burning clinker.
	for k in range(6, 0, -1):
		var back: Vector2 = -dir * (k * r * 1.05) + Vector2(sin(_t * 30.0 + k), cos(_t * 27.0 + k)) * r * 0.22
		var s: float = r * (1.7 - k * 0.1)
		draw_set_transform(back, k * 1.7 + _t * 6.0)
		draw_texture_rect(GameFeel.puff_texture(k), Rect2(-s, -s, s * 2.0, s * 2.0), false, Color(0.2, 0.18, 0.17, 0.7 - k * 0.09))
	draw_set_transform(Vector2.ZERO)
	var flick: float = 1.0 + 0.1 * sin(_t * 41.0)
	WeaponArt.glow(self, -dir * r * 0.9, r * 3.4 * flick, Color(0.66, 0.24, 0.07, 0.5))
	draw_set_transform(-dir * r * 1.9, angle, Vector2(3.4 * flick, 0.62))
	WeaponArt.glow(self, Vector2.ZERO, r * 1.2, Color(0.9, 0.4, 0.13, 0.75))
	draw_set_transform(Vector2.ZERO)
	WeaponArt.glow(self, Vector2.ZERO, r * 1.8, Color(1.0, 0.6, 0.25, 0.7))
	if not WeaponArt.paint(self, "Coal", Vector2.ZERO, angle + _t * 5.0, Vector2.ONE * r / 10.0, Color(1.3, 1.2, 1.1)):
		draw_circle(Vector2.ZERO, r, Color(0.91, 0.5, 0.2))
	WeaponArt.glow(self, Vector2.ZERO, r * 1.25, Color(1.0, 0.66, 0.3, 0.5))
