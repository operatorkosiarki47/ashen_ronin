class_name FoxShade
extends CharacterBody2D
## A SHADOW CLONE of the Veiled Fox (made by his SPLIT move).
##
## It looks just like him... but it casts NO SHADOW (look at the feet!).
## It fights on its own: creeps up, winds up its dagger, slashes.
##   - Deflect its slash and it bursts into smoke (and the fox loses a
##     little posture: you beat part of him).
##   - One hit of your sword pops it too.
##   - It fades away by itself after `lifetime` seconds.
## While any shade is alive, the real fox can SWAP places with one when you
## hit him (see fox.gd): clear the shades first!

enum Phase { STALK, WINDUP, SLASH, REST }

const PULL_ANGLE: float = 1.4
const END_ANGLE: float = 1.2
const HIT_ARC: float = 0.5

var fox: Node = null           # the real one (told when we're deflected)
var lifetime: float = 9.0
var speed: float = 150.0
var windup_time: float = 0.5
var slash_time: float = 0.12
var rest_time: float = 1.1
var reach: float = 80.0        # starts its windup this close to you

var phase: Phase = Phase.STALK
var phase_time: float = 0.0
var life: float = 0.0
var swing_side: float = 1.0
var hit_started: bool = false
var popped: bool = false

var visual: Node2D
var aim_pivot: Node2D
var weapon_pivot: Node2D
var hitbox: Hitbox
var outlines: Array[Line2D] = []
var player: Node2D


## Build a shade from the fox's own pieces (so it looks exactly like him).
static func create(from_fox: Node, where: Vector2, delay: float) -> FoxShade:
	var shade := FoxShade.new()
	shade.fox = from_fox
	shade.add_to_group("fox_shade")
	shade.collision_layer = 0
	shade.collision_mask = 33         # walls stop it
	var feet := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26, 10)
	feet.shape = rect
	shade.add_child(feet)
	# Looks: the fox's body, smoky and violet-tinged. NO shadow node.
	shade.visual = from_fox.visual.duplicate()
	shade.visual.modulate = Color(0.75, 0.65, 0.95, 0.82)
	shade.visual.scale = Vector2.ONE
	shade.visual.rotation = 0.0
	shade.add_child(shade.visual)
	# Its dagger arm and hit area: copies of the fox's.
	shade.aim_pivot = Node2D.new()
	shade.aim_pivot.position = from_fox.aim_pivot.position
	shade.add_child(shade.aim_pivot)
	shade.weapon_pivot = from_fox.weapon_pivot.duplicate()
	for child in shade.weapon_pivot.get_children():
		if child.name == "Outline":
			child.queue_free()
	shade.aim_pivot.add_child(shade.weapon_pivot)
	shade.hitbox = from_fox.slash_hitbox.duplicate()
	shade.aim_pivot.add_child(shade.hitbox)
	# Where it can be hurt: like the fox's hurtbox.
	var hurt := Hurtbox.new()
	hurt.collision_layer = 4
	hurt.collision_mask = 0
	var hurt_shape := CollisionShape2D.new()
	var hurt_rect := RectangleShape2D.new()
	hurt_rect.size = Vector2(34, 62)
	hurt_shape.shape = hurt_rect
	hurt_shape.position = Vector2(0, -32)
	hurt.add_child(hurt_shape)
	shade.add_child(hurt)
	from_fox.get_parent().add_child(shade)
	shade.global_position = where
	hurt.entity = shade
	shade.hitbox.attacker = shade
	shade.hitbox.damage = from_fox.shade_damage
	shade.hitbox.stop()
	shade.hitbox.hit_landed.connect(shade._on_hit_landed)
	shade.outlines = WeaponLook.make_vivid(shade.weapon_pivot)
	shade.phase_time = -delay   # they don't all come at once
	GameFeel.spark(shade.get_parent(), where + Vector2(0, -40), Color(0.5, 0.4, 0.7), 55.0)
	return shade


## Toward the player, around pits and trees.
func _way() -> Vector2:
	var place: Node = get_tree().get_first_node_in_group("arena_decor")
	if place == null:
		return (player.global_position - global_position).normalized()
	return place.way(global_position, player.global_position)


func _physics_process(delta: float) -> void:
	if popped:
		return
	life += delta
	phase_time += delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if life >= lifetime or player == null or player.health <= 0.0 or not is_instance_valid(fox) or fox.health <= 0.0:
		pop(false)
		return
	var to_player: Vector2 = player.global_position - global_position
	var desired: Vector2 = Vector2.ZERO
	match phase:
		Phase.STALK:
			_aim()
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, 0.6, 0.2)
			if phase_time >= 0.0:
				desired = _way() * speed if to_player.length() > reach else Vector2.ZERO
				if to_player.length() <= reach:
					_set_phase(Phase.WINDUP)
		Phase.WINDUP:
			if windup_time - phase_time > 0.15:
				_aim()
			var p: float = minf(phase_time / windup_time, 1.0)
			var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
			weapon_pivot.rotation = lerpf(0.6, -swing_side * PULL_ANGLE, eased)
			if phase_time >= windup_time:
				_set_phase(Phase.SLASH)
				Sfx.play("enemy_swing", -4.0, 0.15)
		Phase.SLASH:
			var p: float = phase_time / slash_time
			weapon_pivot.rotation = lerpf(-swing_side * PULL_ANGLE, swing_side * END_ANGLE, p)
			var crossing: bool = absf(weapon_pivot.rotation) <= HIT_ARC
			if crossing and not hit_started:
				hit_started = true
				hitbox.start()
			elif not crossing and hit_started:
				hitbox.stop()
			desired = Vector2.from_angle(aim_pivot.rotation) * 200.0
			if phase_time >= slash_time:
				swing_side = -swing_side
				_set_phase(Phase.REST)
		Phase.REST:
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, 0.6, 0.15)
			desired = -to_player.normalized() * speed * 0.5   # slinks back
			if phase_time >= rest_time:
				_set_phase(Phase.STALK)
	velocity = velocity.move_toward(desired, 1400.0 * delta)
	move_and_slide()
	_update_cue()
	# Fading out near the end of its life.
	if lifetime - life < 1.0:
		visual.modulate.a = 0.82 * (lifetime - life)


func _set_phase(p: Phase) -> void:
	phase = p
	phase_time = 0.0
	hit_started = false
	hitbox.stop()


func _aim() -> void:
	var target: Vector2 = player.global_position + Vector2(0, -30)
	aim_pivot.rotation = (target - aim_pivot.global_position).angle()
	var dx: float = player.global_position.x - global_position.x
	if absf(dx) > 1.0:
		visual.scale.x = signf(dx)


## Seconds until its slash can hit (for the deflect cue and tests).
func time_until_impact() -> float:
	var offset: float = slash_time * (PULL_ANGLE - HIT_ARC) / (PULL_ANGLE + END_ANGLE)
	match phase:
		Phase.WINDUP:
			return windup_time - phase_time + offset
		Phase.SLASH:
			return offset - phase_time if phase_time <= offset else INF
	return INF


## Same deflect cue as the bosses: the outline flashes when it's time.
func _update_cue() -> void:
	var t: float = time_until_impact()
	var on: bool = t >= 0.0 and t <= BossBase.DEFLECT_CUE
	for line in outlines:
		line.default_color = BossBase.CUE_COLOR if on else WeaponLook.OUTLINE_COLOR
		line.width = 4.0 if on else 2.0


## Your sword hits it: it bursts.
func receive_hit(_attack: Hitbox) -> String:
	if popped:
		return "dodged"
	pop(true)
	return "hit"


func _on_hit_landed(_target: Node, result: String) -> void:
	if result == "deflected":
		if is_instance_valid(fox):
			fox.on_shade_deflected(self)
		pop(true)


## Gone in a puff of smoke.
func pop(by_player: bool) -> void:
	if popped:
		return
	popped = true
	hitbox.stop()
	remove_from_group("fox_shade")
	GameFeel.spark(get_parent(), global_position + Vector2(0, -40), Color(0.55, 0.45, 0.75), 60.0)
	if by_player:
		Sfx.play("vanish", -2.0)
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_callback(queue_free)
