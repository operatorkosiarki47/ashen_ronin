extends BossBase
## THE WIND ARCHER: a fast, agile boss who fights from a distance.
##
## Health, posture, stance break, critical hits, enrage, combos and dying
## all come from BossBase (boss_base.gd). This file only has what makes
## the archer unique:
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
##   RAIN   - he shoots high into the sky: red circles mark where the arrows
##            will fall. UNBLOCKABLE: get out of the circles!
## LEAP SHOT: at the top of his leap he fires an arrow at you. Deflect it.
## Pillars block arrows: use them as cover! Dodging lets arrows fly past.
##
## His numbers (health 250, posture 120...) are set in archer.tscn.
## At half health he's ENRAGED: faster draws, a 5-arrow barrage, shorter leap cooldown.
enum Move { SHOT, SPREAD, POWER, KICK, RAIN }

const ARROW_SCENE: PackedScene = preload("res://enemies/arrow.tscn")

@export_group("Shooting")
@export var shoot_range: float = 750.0     # shoots if you're closer than this
@export var release_time: float = 0.15     # after each release, before the next draw
@export var aim_lock_time: float = 0.15    # stops tracking you this long before releasing
@export var arrow_speed: float = 650.0
@export var arrow_damage: float = 15.0
@export var power_speed: float = 1100.0
@export var power_damage: float = 30.0
@export var spread_angle: float = 0.22     # radians between the arrows of a fan
@export var rain_count: int = 5           # circles of falling arrows
@export var rain_delay: float = 1.0       # from the shot into the sky to the arrows landing
@export var rain_damage: float = 14.0
@export var leap_shot: bool = true        # fire an arrow at the top of each leap
@export var shot_deflect_posture: float = 15.0
@export var power_deflect_posture: float = 30.0

@export_group("Kick")
@export var kick_range: float = 150.0      # cornered and you're this close: kick
@export var kick_damage: float = 20.0
@export var kick_time: float = 0.25
@export var kick_lunge_speed: float = 380.0
@export var kick_deflect_posture: float = 20.0

@export_group("Leap")
@export var can_leap: bool = true
@export var leap_trigger_distance: float = 230.0  # get this close and he leaps away
@export var leap_speed: float = 900.0
@export var leap_time: float = 0.35
@export var leap_cooldown: float = 2.2

var kick_combo: Array = [[Move.KICK, 0.40]]

const COLOR_DRAW := Color(0.5, 0.85, 0.4)
const COLOR_POWER := Color(1.0, 0.85, 0.3)
const COLOR_KICK := Color(1.0, 0.45, 0.15)
const STRING_REST: float = 6.0     # bowstring nock point at rest...
const STRING_DRAWN: float = -14.0  # ...and fully drawn

@onready var bow_string: Line2D = $AimPivot/Bow/String
@onready var nocked_arrow: Node2D = $AimPivot/Bow/NockedArrow
@onready var kick_hitbox: Hitbox = $AimPivot/KickHitbox

var deflected_this_volley: bool = false
var leap_cooldown_timer: float = 0.0
var leap_direction: Vector2 = Vector2.ZERO
var quick_next_attack: bool = false   # after a leap: shoot sooner
var live_arrows: Array = []
var arrows_fired: int = 0   # total, for stats and tests
var leap_shot_fired: bool = false


func _init() -> void:
	display_name = "THE WIND ARCHER"
	short_name = "ARCHER"
	death_hint = "Deflect his arrows. Corner him when his leap is recharging."
	color_normal = Color(0.24, 0.29, 0.24)
	aura_color = Color(0.7, 1.0, 0.7)
	color_enraged = Color(0.42, 0.2, 0.12)
	color_stagger = Color(0.55, 0.6, 0.7)
	color_broken = Color(0.3, 0.35, 0.4)
	enrage_text_color = Color(1.0, 0.4, 0.2)
	head_height = 100.0
	body_center = 36.0
	spark_size = 48.0
	broken_squash = 0.85
	broken_wobble_speed = 9.0
	broken_wobble = 0.08
	enrage_tremble = 2.0
	death_fall_time = 0.5
	walk_bob_speed = 14.0
	walk_bob_height = 3.0
	combos = [
		[[Move.SHOT, 0.65], [Move.SHOT, 0.30]],                      # "Quick draw": one - two
		[[Move.SHOT, 0.60], [Move.SHOT, 0.25], [Move.SHOT, 0.25]],   # "Volley": one - two - three
		[[Move.SHOT, 0.55], [Move.SHOT, 0.25], [Move.SHOT, 0.75]],   # "Hold": one - two ... THREE (don't deflect early!)
		[[Move.SPREAD, 0.80]],                                       # "Fan": three arrows at once
		[[Move.POWER, 1.10]],                                        # "Power shot"
		[[Move.SHOT, 0.60], [Move.SPREAD, 0.55], [Move.POWER, 0.90]],# "Crescendo"
		[[Move.RAIN, 0.80]],                                         # "Rain"
		[[Move.RAIN, 0.70], [Move.SHOT, 0.55], [Move.SHOT, 0.25]],   # "Rain and pin": dodge the rain INTO his arrows?
	]
	enraged_combos = [
		[[Move.SHOT, 0.45], [Move.SHOT, 0.20], [Move.SHOT, 0.20], [Move.SHOT, 0.20], [Move.SHOT, 0.20]],  # "Barrage"
	]
	counter_combo = [[Move.KICK, 0.3]]   # breaking free: a quick kick


func _setup() -> void:
	kick_hitbox.damage = kick_damage
	kick_hitbox.hit_landed.connect(_on_kick_landed)
	hitboxes = [kick_hitbox]
	_pose_bow(0.0)


func _tick(delta: float) -> void:
	leap_cooldown_timer = maxf(leap_cooldown_timer - delta, 0.0)
	live_arrows = live_arrows.filter(func(a): return is_instance_valid(a))


func _animate(_delta: float) -> void:
	if state == State.IDLE or state == State.RECOVER:
		_pose_bow(0.0)


# ================= DECIDING WHAT TO DO =================
func _decide() -> void:
	if not _player_alive():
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


# ================= THE LEAP =================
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
	leap_shot_fired = false
	_change_state(State.LEAP)
	velocity = leap_direction * leap_speed
	Sfx.play("leap")


## LEAP isn't a state BossBase knows, so it hands it to us here.
func _process_other_state(_delta: float) -> void:
	if state == State.LEAP:
		# A high hop: up and down while flying backwards.
		var p: float = minf(state_time / leap_time, 1.0)
		visual.position.y = -sin(p * PI) * 34.0
		# LEAP SHOT: at the top of the hop, an arrow at you.
		if leap_shot and not leap_shot_fired and p >= 0.5 and _player_alive():
			leap_shot_fired = true
			_face_player()
			_shoot(Vector2.from_angle(aim_pivot.rotation), arrow_speed, arrow_damage, false)
			Sfx.play("bow_release")
		if state_time >= leap_time:
			visual.position.y = 0.0
			quick_next_attack = true
			_change_state(State.IDLE)


func _is_invulnerable() -> bool:
	return state == State.LEAP  # mid-leap: too quick to hit


# ================= DRAWING THE BOW =================
func _process_windup(_delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	match current_move:
		Move.KICK:
			# Crouch, then spring.
			visual.scale.y = lerpf(1.0, 0.88, p)
			body.color = base_color.lerp(COLOR_KICK, p)
		Move.RAIN:
			# Bow pointed at the SKY.
			aim_pivot.rotation = lerp_angle(aim_pivot.rotation, -PI / 2.0, 0.2)
			_pose_bow(p)
			body.color = base_color.lerp(COLOR_DRAW, p)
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
		Move.RAIN:
			# One circle where you stand, the rest scattered around you.
			ground_strike(player.global_position, rain_delay, rain_damage, "arrows", 60.0)
			for k in rain_count - 1:
				var spot: Vector2 = Vector2.from_angle(randf() * TAU) * Vector2(randf_range(110.0, 220.0), randf_range(70.0, 140.0))
				ground_strike(player.global_position + spot, rain_delay + randf_range(0.0, 0.2), rain_damage, "arrows", 60.0)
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


func _process_attack(_delta: float) -> void:
	var duration: float = kick_time if current_move == Move.KICK else release_time
	if current_move == Move.KICK:
		visual.scale.y = 1.0
	if state_time >= duration:
		_next_hit()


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
		var toward: Vector2 = (player.global_position - global_position).normalized()
		var speed_mult: float = 1.2 if enraged else 1.0
		match state:
			State.IDLE:
				var speed: float = move_speed * speed_mult
				desired = _idle_footwork(speed, speed, strafe_speed * speed_mult)  # backpedals at full speed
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
	_walk_bob(delta)


# ================= HOOKS from BossBase =================
func _on_combo_start() -> void:
	deflected_this_volley = false
	quick_next_attack = false


func _on_windup_start() -> void:
	if current_move == Move.POWER:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -110), "!", COLOR_POWER, 30)
	if current_move != Move.KICK:
		Sfx.play("bow_draw", -6.0)


func _on_state_changed(new_state: State) -> void:
	if new_state != State.WINDUP:
		_pose_bow(0.0)


func _on_enrage() -> void:
	Sfx.play("leap", 2.0, 0.0)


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
		if current_move == Move.RAIN:
			travel = rain_delay
		elif current_move != Move.KICK:
			var speed: float = power_speed if current_move == Move.POWER else arrow_speed
			travel = maxf(aim_pivot.global_position.distance_to(chest) - 52.0, 0.0) / speed
		best = minf(best, current_windup - state_time + travel)
	best = minf(best, next_strike_time())   # falling arrow rain
	return best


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
