extends Node2D
## An ARROW: a projectile. The archer creates ("spawns") one per shot and
## it flies on its own in a straight line.
##
## It carries a Hitbox, so the player's normal rules apply to it:
##   deflected -> it bounces off, and the archer loses posture
##   hit       -> it hurts and disappears
##   dodged    -> it flies straight past you
##
## HEIGHT: the arrow flies at chest height, but walls and pillars only have
## collision at floor level (where the feet are). So the arrow tracks the
## point on the floor below it (where its shadow is), and each frame casts a
## RAY (an invisible line) from last frame's floor point to the new one: if
## the line crosses a wall or pillar, the arrow thunks into it. A ray can't
## skip over a thin wall, however fast the arrow flies (no "tunneling").

const FLOOR_OFFSET: float = 35.0   # how far below the arrow its floor point is

var velocity: Vector2 = Vector2.ZERO
var shooter: Node = null           # the archer (told when we get deflected)
var power: bool = false            # the big glowing power shot?
var flying: bool = true
var life: float = 3.0

@onready var visual: Node2D = $Visual
@onready var hitbox: Hitbox = $Hitbox


## Called by the archer right after creating the arrow.
func launch(from: Vector2, direction: Vector2, speed: float, damage: float, by: Node, is_power: bool = false) -> void:
	global_position = from
	velocity = direction.normalized() * speed
	shooter = by
	power = is_power
	hitbox.damage = damage
	hitbox.attacker = by  # deflecting = facing the ARCHER, like any attack
	if power:
		visual.scale = Vector2(1.35, 1.35)
		visual.modulate = Color(2.4, 1.15, 0.5)  # burning


var outline_width: float = 1.5   # the orb glows on its own: no outline (0)
var skin: String = ""            # painted as this instead ("bone_knife"); set before it enters the scene


func _ready() -> void:
	add_to_group("arrow")
	preload("res://effects/figure_skin.gd").wear(self, skin if skin != "" else scene_file_path.get_file().get_basename())
	# Bright and outlined in the dark, with a pale streak behind it: easy to read.
	WeaponLook.make_vivid($Visual, outline_width)
	if outline_width > 0.0:
		var streak := Line2D.new()
		streak.points = PackedVector2Array([Vector2(-70, 0), Vector2(-20, 0)])
		streak.width = 3.0
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(0.84, 0.81, 0.75, 0.0), Color(0.84, 0.81, 0.75, 0.5)])
		streak.gradient = fade
		streak.use_parent_material = true
		$Visual.add_child(streak)
		$Visual.move_child(streak, 0)
	hitbox.hit_landed.connect(_on_hit_landed)
	hitbox.start()


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	var floor_before: Vector2 = global_position + Vector2(0, FLOOR_OFFSET)
	position += velocity * delta
	if flying:
		visual.rotation = velocity.angle()
		var query := PhysicsRayQueryParameters2D.create(floor_before, global_position + Vector2(0, FLOOR_OFFSET), 1)  # mask 1 = world
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			global_position = hit.position - Vector2(0, FLOOR_OFFSET)  # stuck right at the wall
			_on_wall()


func _on_hit_landed(_target: Node, result: String) -> void:
	match result:
		"deflected":
			_bounce()
			if shooter != null and shooter.has_method("on_arrow_deflected"):
				shooter.on_arrow_deflected(self)
		"hit":
			queue_free()
		# "dodged": keep flying, straight past you


## Knocked aside: spin off sideways, fall and fade. Harmless now.
func _bounce() -> void:
	flying = false
	hitbox.stop()
	velocity = -velocity.rotated(randf_range(-0.9, 0.9)) * 0.35
	var tween := create_tween().set_parallel(true)
	tween.tween_property(visual, "rotation", visual.rotation + randf_range(8.0, 14.0), 0.45)
	tween.tween_property(self, "modulate:a", 0.0, 0.45)
	tween.chain().tween_callback(queue_free)


## Hit a wall or pillar: stick in it for a moment, then vanish.
func _on_wall() -> void:
	if not flying:
		return
	flying = false
	velocity = Vector2.ZERO
	hitbox.stop()
	Sfx.play("arrow_thunk", -4.0)
	var tween := create_tween()
	tween.tween_interval(0.6)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)


## Seconds until this arrow reaches a target at `point` (INF if it won't).
func time_to_reach(point: Vector2) -> float:
	if not flying or not hitbox.active or velocity.length() < 1.0:
		return INF
	var to_point: Vector2 = point - global_position
	if to_point.dot(velocity) <= 0.0:
		return INF  # already flew past
	return maxf(to_point.length() - 28.0, 0.0) / velocity.length()
