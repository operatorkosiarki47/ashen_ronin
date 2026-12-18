extends CharacterBody2D
## THE WIND ARCHER: a fast, agile boss who fights from a distance.
##
## FOOTWORK: he wants to stay far away (about preferred_distance).
##   - Too far: walks closer.   Too close: backs off.   Just right: circles you.
##   - RUSH him and he LEAPS away (invincible mid-air), choosing the escape
##     route with the most open space. The leap has a cooldown...
##   - ...so if you CORNER him while it's recharging, he KICKS you away.
##     The kick can be deflected.
##
## ARROWS: every shot can be DEFLECTED (it bounces off and costs him posture).
##   SHOT   - one arrow.
##   SPREAD - three arrows in a fan.
##   POWER  - a long glowing draw, then a fast, heavy arrow. Deflecting it
##            costs him a LOT of posture.
## Pillars block arrows: use them as cover! Dodging lets arrows fly past.
##
## He's fragile compared to the Iron Warden: less health, less posture.
## At half health he's ENRAGED: faster draws, a 5-arrow barrage, shorter leap cooldown.
enum State { IDLE, WINDUP, ATTACK, RECOVER, STAGGER, BROKEN, EXECUTED, ENRAGE, DEAD, LEAP }
enum Move { SHOT, SPREAD, POWER, KICK }

signal defeated

const ARROW_SCENE: PackedScene = preload("res://enemies/arrow.tscn")

var display_name: String = "THE WIND ARCHER"
var death_hint: String = "Deflect his arrows. Corner him when his leap is recharging."

@export_group("Shooting")
@export var shoot_range: float = 750.0     # shoots if you're closer than this
@export var idle_time: float = 0.8
@export var release_time: float = 0.15     # after each release, before the next draw
@export var recover_time: float = 0.5
@export var aim_lock_time: float = 0.15    # stops tracking you this long before releasing
@export var arrow_speed: float = 650.0
@export var arrow_damage: float = 15.0
@export var power_speed: float = 1100.0
@export var power_damage: float = 30.0
@export var spread_angle: float = 0.22     # radians between the arrows of a fan
@export var enraged_speedup: float = 0.75

var combos: Array = [
	[[Move.SHOT, 0.65], [Move.SHOT, 0.30]],                      # "Quick draw": one - two
	[[Move.SHOT, 0.60], [Move.SHOT, 0.25], [Move.SHOT, 0.25]],   # "Volley": one - two - three
	[[Move.SHOT, 0.55], [Move.SHOT, 0.25], [Move.SHOT, 0.75]],   # "Hold": one - two ... THREE (don't deflect early!)
	[[Move.SPREAD, 0.80]],                                       # "Fan": three arrows at once
	[[Move.POWER, 1.10]],                                        # "Power shot"
	[[Move.SHOT, 0.60], [Move.SPREAD, 0.55], [Move.POWER, 0.90]],# "Crescendo"
]
var enraged_combos: Array = [
	[[Move.SHOT, 0.45], [Move.SHOT, 0.20], [Move.SHOT, 0.20], [Move.SHOT, 0.20], [Move.SHOT, 0.20]],  # "Barrage"
]
var kick_combo: Array = [[Move.KICK, 0.40]]

@export_group("Kick")
@export var kick_range: float = 150.0      # cornered and you're this close: kick
@export var kick_damage: float = 20.0
@export var kick_time: float = 0.25
@export var kick_lunge_speed: float = 380.0

@export_group("Movement")
@export var can_move: bool = true
@export var can_leap: bool = true
@export var move_speed: float = 170.0          # the platypus walks at 260: you CAN catch him...
@export var preferred_distance: float = 380.0
@export var distance_tolerance: float = 70.0
@export var strafe_speed: float = 110.0
@export var acceleration: float = 1100.0
@export var leap_trigger_distance: float = 230.0  # ...but get this close and he leaps away
@export var leap_speed: float = 900.0
@export var leap_time: float = 0.35
@export var leap_cooldown: float = 2.2

@export_group("Health and Posture")
@export var max_health: float = 250.0
@export var max_posture: float = 120.0
@export var shot_deflect_posture: float = 15.0
@export var power_deflect_posture: float = 30.0
@export var kick_deflect_posture: float = 20.0
@export var stagger_time: float = 0.8
@export var broken_time: float = 3.0
@export var posture_regen_delay: float = 2.5
@export var posture_regen_rate: float = 10.0
@export var enrage_time: float = 1.0

const COLOR_NORMAL := Color(0.25, 0.5, 0.3)
const COLOR_ENRAGED := Color(0.55, 0.3, 0.15)
const COLOR_DRAW := Color(0.5, 0.85, 0.4)
const COLOR_POWER := Color(1.0, 0.85, 0.3)
const COLOR_KICK := Color(1.0, 0.45, 0.15)
const COLOR_STAGGER := Color(0.55, 0.6, 0.7)
const COLOR_BROKEN := Color(0.3, 0.35, 0.4)
const STRING_REST: float = 6.0     # bowstring nock point at rest...
const STRING_DRAWN: float = -14.0  # ...and fully drawn

@onready var visual: Node2D = $Visual
@onready var body: ColorRect = $Visual/Body
@onready var aim_pivot: Node2D = $AimPivot
@onready var bow_string: Line2D = $AimPivot/Bow/String
@onready var nocked_arrow: Node2D = $AimPivot/Bow/NockedArrow
@onready var kick_hitbox: Hitbox = $AimPivot/KickHitbox
@onready var critical_mark: Node2D = $CriticalMark

var state: State = State.IDLE
var state_time: float = 0.0
var health: float = 250.0
var posture: float = 0.0
var posture_regen_timer: float = 0.0
var enraged: bool = false
var enrage_pending: bool = false
var player: Node2D
var base_color: Color = COLOR_NORMAL

var combo: Array = []
var last_combo: Array = []
var combo_index: int = 0
var current_move: Move = Move.SHOT
var current_windup: float = 0.5
var deflected_this_volley: bool = false
var leap_cooldown_timer: float = 0.0
var leap_direction: Vector2 = Vector2.ZERO
var quick_next_attack: bool = false   # after a leap: shoot sooner
var strafe_direction: float = 1.0
var walk_cycle: float = 0.0
var live_arrows: Array = []
var arrows_fired: int = 0   # total, for stats and tests


func _ready() -> void:
	health = max_health
	kick_hitbox.damage = kick_damage
	kick_hitbox.hit_landed.connect(_on_kick_landed)
	critical_mark.visible = false
	_pose_bow(0.0)


func _physics_process(delta: float) -> void:
	state_time += delta
	leap_cooldown_timer = maxf(leap_cooldown_timer - delta, 0.0)
	live_arrows = live_arrows.filter(func(a): return is_instance_valid(a))
	if player == null:
		player = get_tree().get_first_node_in_group("player")

	if state == State.DEAD:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
		move_and_slide()
		return

	if state != State.BROKEN and state != State.EXECUTED:
		posture_regen_timer -= delta
		if posture_regen_timer <= 0.0:
			posture = maxf(posture - posture_regen_rate * delta, 0.0)

	match state:
		State.IDLE:
			_face_player()
			_pose_bow(0.0)
			_process_idle()
		State.WINDUP:
			_process_windup()
		State.ATTACK:
			_process_attack()
		State.RECOVER:
			_pose_bow(0.0)
			if state_time >= recover_time:
				_change_state(State.IDLE)
		State.STAGGER:
			if state_time >= stagger_time:
				_change_state(State.IDLE)
		State.BROKEN:
			visual.rotation = sin(state_time * 9.0) * 0.08
			critical_mark.scale = Vector2.ONE * (1.0 + 0.2 * sin(state_time * 12.0))
			if state_time >= broken_time:
				posture = 0.0
				_change_state(State.IDLE)
		State.EXECUTED:
			if state_time >= 2.0:
				_change_state(State.IDLE)
		State.ENRAGE:
			visual.position.x = sin(state_time * 60.0) * 2.0
			if state_time >= enrage_time:
				visual.position.x = 0.0
				_change_state(State.IDLE)
		State.LEAP:
			# A high hop: up and down while flying backwards.
			var p: float = minf(state_time / leap_time, 1.0)
			visual.position.y = -sin(p * PI) * 34.0
			if state_time >= leap_time:
				visual.position.y = 0.0
				quick_next_attack = true
				_change_state(State.IDLE)

	_move(delta)


# ================= DECIDING WHAT TO DO =================
func _process_idle() -> void:
	if not _player_alive():
		return
	if enrage_pending:
		_start_enrage()
		return
	var d: float = global_position.distance_to(player.global_position)
	# Rushed? Leap away right now, no waiting.
	if d < leap_trigger_distance and _leap_ready():
		_start_leap()
		return
	var wait: float = idle_time * (0.6 if enraged else 1.0)
	if quick_next_attack:
		wait = 0.25
	if state_time < wait:
		return
	if d < kick_range:
		_start_combo(kick_combo)      # cornered: kick
	elif d <= shoot_range:
		_start_combo(_pick_combo())


func _leap_ready() -> bool:
	return can_leap and can_move and leap_cooldown_timer <= 0.0 and _best_leap_direction() != Vector2.ZERO


## Which way to leap? Mostly away from you, but if a wall is behind him,
## he leaps diagonally. He "feels" for walls with RAYCASTS: invisible
## lines that report the first wall they touch.
func _best_leap_direction() -> Vector2:
	var away: Vector2 = (global_position - player.global_position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.UP
	var space := get_world_2d().direct_space_state
	var best: Vector2 = Vector2.ZERO
	var best_score: float = -INF
	for angle in [0.0, 0.7, -0.7, 1.3, -1.3]:
		var dir: Vector2 = away.rotated(angle)
		var query := PhysicsRayQueryParameters2D.create(global_position, global_position + dir * 330.0, 1)  # mask 1 = world
		var hit: Dictionary = space.intersect_ray(query)
		var room: float = 330.0 if hit.is_empty() else global_position.distance_to(hit.position)
		var score: float = room - absf(angle) * 60.0  # prefer straight away
		if room > 130.0 and score > best_score:
			best_score = score
			best = dir
	return best


func _start_leap() -> void:
	leap_direction = _best_leap_direction()
	leap_cooldown_timer = leap_cooldown * (0.7 if enraged else 1.0)
	_change_state(State.LEAP)
	velocity = leap_direction * leap_speed
	Sfx.play("leap")


# ================= DRAWING THE BOW =================
func _process_windup() -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	match current_move:
		Move.KICK:
			# Crouch, then spring.
			visual.scale.y = lerpf(1.0, 0.88, p)
			body.color = base_color.lerp(COLOR_KICK, p)
		_:
			# Keep aiming at you until just before the release, then commit:
			# sidestep at the last moment and the arrow misses!
			if current_windup - state_time > aim_lock_time:
				_face_player()
			_pose_bow(p)
			body.color = base_color.lerp(COLOR_POWER if current_move == Move.POWER else COLOR_DRAW, p)
			if current_move == Move.POWER:
				nocked_arrow.modulate = Color.WHITE.lerp(Color(2.2, 1.7, 0.6), p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		_release()


func _release() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	match current_move:
		Move.SHOT:
			_shoot(aim, arrow_speed, arrow_damage, false)
		Move.SPREAD:
			for k in [-1, 0, 1]:
				_shoot(aim.rotated(k * spread_angle), arrow_speed, arrow_damage, false)
		Move.POWER:
			_shoot(aim, power_speed, power_damage, true)
			if player != null and player.has_method("shake"):
				player.shake(4.0, 0.15)
		Move.KICK:
			kick_hitbox.start()
			Sfx.play("enemy_swing")
			return
	_pose_bow(0.0)
	Sfx.play("bow_release")


func _shoot(direction: Vector2, speed: float, damage: float, is_power: bool) -> void:
	var arrow = ARROW_SCENE.instantiate()
	get_parent().add_child(arrow)
	arrow.launch(aim_pivot.global_position + direction * 24.0, direction, speed, damage, self, is_power)
	live_arrows.append(arrow)
	arrows_fired += 1


func _process_attack() -> void:
	var duration: float = kick_time if current_move == Move.KICK else release_time
	if current_move == Move.KICK:
		visual.scale.y = 1.0
	if state_time >= duration:
		kick_hitbox.stop()
		combo_index += 1
		if combo_index < combo.size():
			_start_windup()
		else:
			_change_state(State.RECOVER)


## Animate the bow: draw = 0.0 (relaxed) to 1.0 (fully drawn).
func _pose_bow(draw: float) -> void:
	var nock_x: float = lerpf(STRING_REST, STRING_DRAWN, draw)
	bow_string.points = PackedVector2Array([Vector2(8, -26), Vector2(nock_x, 0), Vector2(8, 26)])
	nocked_arrow.position.x = nock_x
	nocked_arrow.visible = draw > 0.02 and state == State.WINDUP and current_move != Move.KICK
	if draw <= 0.02:
		nocked_arrow.modulate = Color.WHITE


# ================= FOOTWORK =================
func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if state == State.LEAP:
		# Flies backwards fast, slowing toward the landing.
		velocity = leap_direction * leap_speed * (1.0 - 0.6 * state_time / leap_time)
		move_and_slide()
		return
	if can_move and _player_alive():
		var to_player: Vector2 = player.global_position - global_position
		var toward: Vector2 = to_player.normalized()
		var speed_mult: float = 1.2 if enraged else 1.0
		match state:
			State.IDLE:
				var d: float = to_player.length()
				if d > preferred_distance + distance_tolerance:
					desired = toward * move_speed * speed_mult
				elif d < preferred_distance - distance_tolerance:
					desired = -toward * move_speed * speed_mult       # backpedal
				else:
					desired = toward.orthogonal() * strafe_direction * strafe_speed * speed_mult
			State.WINDUP:
				if current_move != Move.KICK:
					# Keeps drifting sideways while drawing: a moving target.
					desired = toward.orthogonal() * strafe_direction * strafe_speed * 0.4
			State.ATTACK:
				if current_move == Move.KICK:
					desired = Vector2.from_angle(aim_pivot.rotation) * kick_lunge_speed
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	# Bumped into a wall while circling? Circle the other way.
	if state == State.IDLE and get_slide_collision_count() > 0 and velocity.length() < 30.0:
		strafe_direction = -strafe_direction

	if state == State.IDLE and velocity.length() > 20.0:
		walk_cycle += delta * 14.0
		visual.position.y = -absf(sin(walk_cycle)) * 3.0
	elif state != State.LEAP:
		visual.position.y = 0.0


# ================= COMBOS =================
func _pick_combo() -> Array:
	var pool: Array = combos.duplicate()
	if enraged:
		pool.append_array(enraged_combos)
	var choice: Array = pool.pick_random()
	for i in 10:
		if choice != last_combo:
			break
		choice = pool.pick_random()
	return choice


func _start_combo(chosen: Array) -> void:
	combo = chosen
	last_combo = chosen
	combo_index = 0
	deflected_this_volley = false
	quick_next_attack = false
	_start_windup()


func _start_windup() -> void:
	_change_state(State.WINDUP)
	current_move = combo[combo_index][0]
	current_windup = combo[combo_index][1] * (enraged_speedup if enraged else 1.0)
	_face_player()
	if current_move == Move.POWER:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -110), "!", COLOR_POWER, 30)
	if current_move != Move.KICK:
		Sfx.play("bow_draw", -6.0)


func is_last_hit() -> bool:
	return combo_index >= combo.size() - 1


## Seconds until the next arrow (or kick) reaches the player.
func time_until_impact() -> float:
	if player == null:
		return INF
	var chest: Vector2 = player.global_position + Vector2(0, -30)
	var best: float = INF
	for arrow in live_arrows:
		if is_instance_valid(arrow):
			best = minf(best, arrow.time_to_reach(chest))
	if state == State.WINDUP:
		var travel: float = 0.0
		if current_move != Move.KICK:
			var speed: float = power_speed if current_move == Move.POWER else arrow_speed
			travel = maxf(aim_pivot.global_position.distance_to(chest) - 52.0, 0.0) / speed
		best = minf(best, current_windup - state_time + travel)
	return best


func _start_enrage() -> void:
	enrage_pending = false
	enraged = true
	base_color = COLOR_ENRAGED
	_change_state(State.ENRAGE)
	Sfx.play("leap", 2.0, 0.0)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -120), "THE ARCHER IS ENRAGED!", Color(1.0, 0.4, 0.2), 26)


func _change_state(new_state: State) -> void:
	kick_hitbox.stop()
	state = new_state
	state_time = 0.0
	visual.rotation = 0.0
	visual.scale.y = 1.0
	critical_mark.visible = false
	match new_state:
		State.STAGGER:
			body.color = COLOR_STAGGER
		State.BROKEN, State.EXECUTED:
			body.color = COLOR_BROKEN
			visual.scale.y = 0.85
			critical_mark.visible = new_state == State.BROKEN
		State.WINDUP, State.ATTACK, State.DEAD:
			pass
		State.IDLE:
			body.color = base_color
			strafe_direction = [-1.0, 1.0].pick_random()
		_:
			body.color = base_color
	if new_state != State.WINDUP:
		_pose_bow(0.0)


func _face_player() -> void:
	if player == null:
		return
	var target: Vector2 = player.global_position + Vector2(0, -30)
	aim_pivot.rotation = (target - aim_pivot.global_position).angle()
	var dx: float = player.global_position.x - global_position.x
	if absf(dx) > 1.0:
		visual.scale.x = signf(dx)


func _player_alive() -> bool:
	return player != null and player.health > 0.0


# ================= GETTING DEFLECTED =================
## An arrow tells us it was deflected.
func on_arrow_deflected(arrow: Node) -> void:
	_add_posture(power_deflect_posture if arrow.power else shot_deflect_posture)
	# Deflecting the LAST arrow of a volley staggers him: run in!
	if state != State.BROKEN and state != State.DEAD and is_last_hit() and not deflected_this_volley:
		if state == State.RECOVER or state == State.ATTACK or state == State.IDLE:
			deflected_this_volley = true
			_change_state(State.STAGGER)


func _on_kick_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	kick_hitbox.stop()
	velocity = -Vector2.from_angle(aim_pivot.rotation) * 200.0
	_add_posture(kick_deflect_posture)
	if state == State.ATTACK and is_last_hit():
		_change_state(State.STAGGER)


func receive_hit(attack: Hitbox) -> String:
	if state == State.DEAD or state == State.LEAP:
		return "dodged"  # mid-leap: too quick to hit
	if state != State.BROKEN:
		_add_posture(attack.posture_damage)
	_take_damage(attack.damage)
	return "hit"


# ================= CRITICAL HITS =================
func can_be_critically_hit() -> bool:
	return state == State.BROKEN


func begin_critical() -> void:
	_change_state(State.EXECUTED)


func receive_critical(damage: float) -> void:
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -130), "CRITICAL!", Color(1.0, 0.25, 0.2), 30)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -36), Color(1.0, 0.3, 0.25), 48.0)
	posture = 0.0
	_take_damage(damage)
	if state == State.EXECUTED:
		_change_state(State.STAGGER)


func _take_damage(damage: float) -> void:
	health -= damage
	GameFeel.floating_text(get_parent(), global_position + Vector2(randf_range(-15, 15), -100), str(int(damage)), Color.WHITE)
	visual.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.15)
	if health <= 0.0:
		_die()
	elif not enraged and health <= max_health * 0.5:
		enrage_pending = true


func _die() -> void:
	health = 0.0
	_change_state(State.DEAD)
	body.color = COLOR_BROKEN
	remove_from_group("enemy")
	$CollisionShape2D.set_deferred("disabled", true)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -130), "ARCHER DEFEATED", Color(1.0, 0.85, 0.3), 30)
	GameFeel.hitstop(self, 0.35, 0.1)
	Sfx.play("stance_break", 2.0, 0.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(visual, "rotation", -1.45 * visual.scale.x, 0.5).set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "modulate", Color(0.6, 0.6, 0.6, 1.0), 0.5)
	tween.tween_property(aim_pivot, "modulate:a", 0.0, 0.4)
	defeated.emit()


func _add_posture(amount: float) -> void:
	posture_regen_timer = posture_regen_delay
	if state == State.BROKEN or state == State.EXECUTED or state == State.DEAD:
		return
	posture += amount
	if posture >= max_posture:
		posture = max_posture
		_change_state(State.BROKEN)
		Sfx.play("stance_break")
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -120), "STANCE BROKEN!", Color(1.0, 0.6, 0.2), 24)
		GameFeel.hitstop(self, 0.15)
