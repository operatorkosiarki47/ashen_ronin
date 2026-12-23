extends Node2D
## A THROWING KNIFE (the player's, Ctrl). Flies straight at the cursor, at
## chest height, like the archer's arrows:
##   hits a boss      -> a little damage, a good chip at its posture; gone
##   deflected        -> knocked aside, it drops to the floor
##   hits a wall      -> it falls at the wall's foot
##   hits a barrel    -> BOOM (levels/barrel.gd)
## A knife on the floor glints; walk over it to pick it back up.
##
## Walls only have collision at floor level, so (like an arrow) the knife
## casts a ray along the floor point below it, from last frame to this one.

const WeaponArt = preload("res://player/weapon_art.gd")

const FLOOR_OFFSET: float = 30.0
const PICKUP_RADIUS: float = 42.0
const LIFE: float = 1.1           # seconds in the air before it drops

var velocity: Vector2 = Vector2.ZERO
var thrower: Node2D
var flying: bool = true
var on_floor: bool = false
var _life: float = LIFE
var _t: float = 0.0
var hitbox: Hitbox


func _init() -> void:
	# The cutting edge: a small box along the blade.
	hitbox = Hitbox.new()
	hitbox.name = "Hitbox"
	hitbox.collision_layer = 0
	hitbox.collision_mask = 4          # enemy hurtboxes (bosses, barrels)
	hitbox.area_kind = "shape"
	hitbox.show_trail = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(34, 14)
	shape.shape = rect
	hitbox.add_child(shape)
	add_child(hitbox)


func launch(from: Vector2, direction: Vector2, speed: float, damage: float, posture: float, by: Node2D) -> void:
	global_position = from
	velocity = direction.normalized() * speed
	rotation = velocity.angle()
	thrower = by
	hitbox.attacker = by
	hitbox.damage = damage
	hitbox.posture_damage = posture
	hitbox.start()


func _ready() -> void:
	add_to_group("knife")
	material = GameFeel.unshaded()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 3
	hitbox.hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	_t += delta
	if on_floor:
		_check_pickup()
		queue_redraw()
		return
	if not flying:
		return
	_life -= delta
	if _life <= 0.0:
		_drop(global_position + Vector2(0, FLOOR_OFFSET))
		return
	var floor_before: Vector2 = global_position + Vector2(0, FLOOR_OFFSET)
	position += velocity * delta
	var query := PhysicsRayQueryParameters2D.create(floor_before, global_position + Vector2(0, FLOOR_OFFSET), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var thing: Object = hit.collider
		if thing != null and thing.has_method("receive_hit"):
			thing.receive_hit(hitbox)   # a barrel: it goes off
			_vanish()
			return
		get_node("/root/Sfx").play("arrow_thunk", -8.0, 0.1, 1.4)
		_drop(hit.position - velocity.normalized() * 14.0)


func _on_hit_landed(target: Node, result: String) -> void:
	if not flying:
		return
	match result:
		"hit":
			get_node("/root/Sfx").play("hit", -6.0, 0.08, 1.3)
			if target is Node2D:
				var center: float = target.get("body_center") if target.get("body_center") != null else 30.0
				GameFeel.impact(get_parent(), target.global_position + Vector2(0, -center), velocity.normalized(), Color(0.85, 0.9, 1.0), 0.5)
			_vanish()
		"deflected":
			get_node("/root/Sfx").play("deflect", -6.0, 0.1, 1.5)
			GameFeel.spark(get_parent(), global_position, Color(0.7, 0.85, 1.0), 18.0)
			_drop(global_position + Vector2(0, FLOOR_OFFSET) - velocity.normalized() * 60.0)
		# "dodged": flies on


## Spent: it stays in the wound.
func _vanish() -> void:
	flying = false
	hitbox.stop()
	queue_free()


## Falls to the floor at `spot` and waits there to be picked up.
func _drop(spot: Vector2) -> void:
	flying = false
	hitbox.stop()
	velocity = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(self, "global_position", spot, 0.18).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "rotation", rotation + randf_range(3.0, 6.0), 0.18)
	tween.tween_callback(func():
		on_floor = true
		z_index = -1
		add_to_group("knife_on_floor"))


func _check_pickup() -> void:
	if thrower == null or not is_instance_valid(thrower):
		return
	if thrower.global_position.distance_to(global_position) <= PICKUP_RADIUS and thrower.pick_up_knife():
		queue_free()


func _draw() -> void:
	if flying:   # a hair of cold air behind it
		draw_colored_polygon(PackedVector2Array([Vector2(-62, 0), Vector2(-14, -1.3), Vector2(10, 0), Vector2(-14, 1.3)]), Color(0.72, 0.76, 0.8, 0.4))
	if not WeaponArt.paint(self, "Knife"):   # (painted in tools/figures/weapons.gd)
		draw_colored_polygon(PackedVector2Array([Vector2(-2, -3), Vector2(16, -1.5), Vector2(22, 0), Vector2(16, 1.5), Vector2(-2, 3)]), Color(0.6, 0.62, 0.65))
		draw_rect(Rect2(-12, -2.5, 10, 5), Color(0.13, 0.12, 0.12))
	if on_floor:
		# A glint every second or so: "pick me up".
		var g: float = maxf(sin(_t * 4.0), 0.0)
		g = g * g * g
		if g > 0.05:
			var c := Color(1.0, 0.97, 0.88, g)
			draw_colored_polygon(PackedVector2Array([Vector2(8 - 13 * g, 0), Vector2(8, -1), Vector2(8 + 13 * g, 0), Vector2(8, 1)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(8, -13 * g), Vector2(9, 0), Vector2(8, 13 * g), Vector2(7, 0)]), c)
