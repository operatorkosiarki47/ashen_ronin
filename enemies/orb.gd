extends "res://enemies/arrow.gd"
## A STORM ORB: the shaman's magic: a lost soul burning with cold ghost fire. It's built on top of the arrow
## (same flying, same wall checks, same deflect rules), with one twist:
##
##   DEFLECT it and it doesn't just bounce off: it flies BACK at the shaman,
##   homing in on him, and hurts HIM (damage + lots of posture).
##
## To hit the shaman, the reflected orb's hitbox switches which layer it
## looks at: from "player hurtbox" (layer 2) to "enemy hurtbox" (layer 3).

const ENEMY_HURTBOX_MASK: int = 4   # layer 3 = bit value 4 (layers count 1, 2, 4, 8...)

@export var reflect_speed_factor: float = 1.8
@export var reflect_damage: float = 20.0
@export var reflect_posture: float = 40.0

var reflected: bool = false
var homing_target: Node2D = null   # a SEEKER orb slowly turns toward this (the player)
var homing_rate: float = 1.6      # how hard it turns (bigger = tighter)
var returns: int = 0             # times the shaman batted it back at you (a RALLY)
var rally_checked: bool = false  # he decides once per approach whether to bat it
var player_mask: int = 2
var base_damage: float = 20.0
var base_posture: float = 0.0


func _init() -> void:
	outline_width = 0.0


func _ready() -> void:
	super()
	life = 5.0
	player_mask = hitbox.collision_mask
	base_posture = hitbox.posture_damage
	remove_from_group("arrow")
	add_to_group("orb")
	# The picture: ghost fire (in a light of its own, tinted by visual.modulate).
	var core: Polygon2D = $Visual/Core
	core.use_parent_material = false
	core.material = preload("res://effects/paint_noise.gd").material("res://enemies/ghost_fire.gdshader", {"seed": randf()})


func _physics_process(delta: float) -> void:
	# Reflected orbs home in on the shaman (he can't just sidestep).
	if reflected and flying and is_instance_valid(shooter) and shooter.health > 0.0:
		var target: Vector2 = shooter.aim_pivot.global_position
		# Close to him: will he BAT it back at you? (He decides once.)
		if not rally_checked and global_position.distance_to(target) < 95.0:
			rally_checked = true
			if shooter.has_method("try_bat_orb") and shooter.try_bat_orb(self):
				super(delta)
				return
		var wanted: Vector2 = (target - global_position).normalized() * velocity.length()
		velocity = velocity.lerp(wanted, minf(8.0 * delta, 1.0))
	elif flying and is_instance_valid(homing_target):
		# SEEKER: gently curves toward the player (you can still outrun its turn).
		var chest: Vector2 = homing_target.global_position + Vector2(0, -30)
		var wanted: Vector2 = (chest - global_position).normalized() * velocity.length()
		velocity = velocity.lerp(wanted, minf(homing_rate * delta, 1.0)).normalized() * velocity.length()
	super(delta)
	visual.scale = Vector2.ONE * (1.0 + 0.12 * sin(life * 20.0))  # crackling


func _on_hit_landed(target: Node, result: String) -> void:
	match result:
		"deflected":
			_reflect(target)
		"hit":
			GameFeel.spark(get_parent(), global_position, Color(0.72, 0.8, 0.86), 30.0)
			if reflected:
				Sfx.play("thunder", -8.0)
				GameFeel.floating_text(get_parent(), global_position + Vector2(0, -40), "REFLECTED!", Color(1.0, 0.9, 0.4), 20)
			queue_free()


func _reflect(by: Node) -> void:
	reflected = true
	rally_checked = false
	if returns == 0:
		base_damage = hitbox.damage
	life = 3.0
	hitbox.collision_mask = ENEMY_HURTBOX_MASK
	hitbox.attacker = by          # it's the PLAYER's attack now
	hitbox.damage = reflect_damage
	hitbox.posture_damage = reflect_posture
	hitbox.start()                # (forgets who it already hit)
	var back: Vector2 = Vector2.DOWN
	if is_instance_valid(shooter):
		back = (shooter.aim_pivot.global_position - global_position).normalized()
	velocity = back * velocity.length() * reflect_speed_factor
	visual.modulate = Color(1.45, 1.05, 0.55)  # glowing gold: it's YOURS now
	if is_instance_valid(shooter) and shooter.has_method("on_orb_reflected"):
		shooter.on_orb_reflected(self)


## Bouncing doesn't apply to orbs; they're reflected instead.
func _bounce() -> void:
	pass


## The shaman BATS it back at you: hostile again, faster and stronger each
## time. Deflect it again to send it back... a rally!
func bat_back(target: Node2D) -> void:
	reflected = false
	returns += 1
	life = 4.0
	hitbox.collision_mask = player_mask
	hitbox.attacker = shooter
	hitbox.damage = base_damage * (1.0 + 0.25 * returns)
	hitbox.posture_damage = base_posture
	hitbox.start()
	var chest: Vector2 = target.global_position + Vector2(0, -30)
	velocity = (chest - global_position).normalized() * velocity.length() * 1.1
	visual.modulate = Color(1.25, 0.6, 1.05)   # angry violet: it's HIS again
