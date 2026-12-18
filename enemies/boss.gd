extends CharacterBody2D
## THE IRON WARDEN: the boss. Big, tanky, and it hits HARD.
##
## It fights like the training dummy (combo strings with a rhythm, posture,
## stance break, critical hit), but every hit of a combo is one of three MOVES:
##
##   SLASH  - a wide sweep from one side to the other.          Deflect it!
##   SLAM   - weapon raised overhead (it rears up), then smashed
##            down with a shockwave. Heavy hit.                  Deflect it!
##   THRUST - a red "!!" warning, then it DASHES across the arena
##            behind its blade. UNBLOCKABLE: deflecting fails.   DODGE it!
##
## If you keep your distance, it closes the gap with a thrust.
## At half health it becomes ENRAGED (phase 2): it turns red, attacks
## faster, moves faster and unlocks a 5-hit combo.
##
## It's TANKY: lots of health, a big posture bar, and your sword barely
## dents its posture. Deflecting is how you win. A critical hit on a broken
## stance deals 2.5x damage.
enum State { IDLE, WINDUP, ATTACK, RECOVER, STAGGER, BROKEN, EXECUTED, ENRAGE, DEAD }
enum Move { SLASH, SLAM, THRUST }

## Sent once, when its health reaches zero. The level shows the victory screen.
signal defeated

var display_name: String = "THE IRON WARDEN"
var death_hint: String = "Deflect the slashes and slams. Dodge the red thrust."

@export_group("Attacks")
@export var attack_range: float = 190.0   # starts a melee combo if you're this close
@export var thrust_range: float = 460.0   # ...or a lunging thrust if you're this far
@export var idle_time: float = 1.0        # pause between combos
@export var recover_time: float = 0.7     # catching its breath after a combo
@export var slash_time: float = 0.22      # one sweep
@export var slash_damage: float = 25.0
@export var slam_drop: float = 0.08       # weapon falling from overhead to the floor
@export var slam_active: float = 0.1      # the impact is dangerous this long
@export var slam_time: float = 0.45       # whole slam, including pulling the weapon back up
@export var slam_damage: float = 35.0
@export var thrust_time: float = 0.3      # the dash
@export var thrust_speed: float = 950.0
@export var thrust_skid: float = 0.25     # sliding to a stop afterwards
@export var thrust_damage: float = 40.0
@export var hit_arc: float = 0.35         # a slash hits when the blade crosses this angle
@export var enraged_speedup: float = 0.78 # phase 2: windups are this much shorter

## COMBOS. Each combo is a list of hits: [move, windup seconds before it].
## The windup times make the RHYTHM. Edit them to invent new combos!
var combos: Array = [
	[[Move.SLASH, 0.70], [Move.SLASH, 0.30], [Move.SLAM, 0.65]],                      # "Cleave": slash, slash ... SLAM
	[[Move.SLAM, 0.85], [Move.SLAM, 0.55]],                                           # "Hammer": two heavy slams
	[[Move.SLASH, 0.60], [Move.SLASH, 0.28], [Move.THRUST, 0.75]],                    # "Feint": slash, slash, then THRUST (dodge!)
	[[Move.SLASH, 0.65], [Move.SLAM, 0.40], [Move.SLASH, 0.30], [Move.SLASH, 0.30]],  # "Avalanche"
]
## Used when you stand far away: it closes the distance.
var ranged_combos: Array = [
	[[Move.THRUST, 0.80], [Move.SLASH, 0.35]],  # "Lunge": thrust across the arena, then a slash
]
## Unlocked in phase 2.
var enraged_combos: Array = [
	[[Move.SLASH, 0.50], [Move.SLASH, 0.22], [Move.SLASH, 0.22], [Move.SLAM, 0.50], [Move.THRUST, 0.45]],  # "Fury"
]

@export_group("Movement")
@export var can_move: bool = true
@export var move_speed: float = 95.0
@export var preferred_distance: float = 150.0
@export var distance_tolerance: float = 30.0
@export var strafe_speed: float = 40.0
@export var windup_creep_speed: float = 20.0
@export var slash_lunge_speed: float = 200.0
@export var deflect_pushback: float = 60.0    # heavy: a deflect barely moves it
@export var acceleration: float = 700.0

@export_group("Health and Posture")
@export var max_health: float = 400.0
@export var max_posture: float = 200.0
@export var slash_deflect_posture: float = 14.0  # posture it loses when you deflect a slash
@export var slam_deflect_posture: float = 22.0   # ...a slam (heavier hit = bigger deflect)
@export var hit_posture_factor: float = 0.5      # your sword only does half posture damage to it
@export var stagger_time: float = 0.7
@export var broken_time: float = 3.0
@export var posture_regen_delay: float = 3.0
@export var posture_regen_rate: float = 8.0
@export var critical_multiplier: float = 2.5     # critical hits deal this much more damage
@export var critical_stand_distance: float = 95.0  # where the player stands for the finisher
@export var enrage_time: float = 1.3

const COLOR_NORMAL := Color(0.36, 0.4, 0.48)
const COLOR_ENRAGED := Color(0.55, 0.22, 0.22)
const COLOR_WINDUP := Color(1.0, 0.45, 0.15)
const COLOR_PERIL := Color(1.0, 0.08, 0.08)
const COLOR_STAGGER := Color(0.55, 0.55, 0.7)
const COLOR_BROKEN := Color(0.3, 0.3, 0.4)
const PULL_ANGLE: float = 1.8
const END_ANGLE: float = 1.5
const SLAM_RAISED_SCALE: float = 0.35   # weapon foreshortened = held up overhead
const SLAM_IMPACT_DISTANCE: float = 130.0

@onready var visual: Node2D = $Visual
@onready var body: ColorRect = $Visual/Body
@onready var aim_pivot: Node2D = $AimPivot
@onready var weapon_pivot: Node2D = $AimPivot/WeaponPivot
@onready var weapon: Node2D = $AimPivot/WeaponPivot/Weapon
@onready var slash_hitbox: Hitbox = $AimPivot/SlashHitbox
@onready var slam_hitbox: Hitbox = $AimPivot/SlamHitbox
@onready var thrust_hitbox: Hitbox = $AimPivot/ThrustHitbox
@onready var critical_mark: Node2D = $CriticalMark

var state: State = State.IDLE
var state_time: float = 0.0
var health: float = 400.0
var posture: float = 0.0
var posture_regen_timer: float = 0.0
var enraged: bool = false
var enrage_pending: bool = false
var player: Node2D
var base_color: Color = COLOR_NORMAL

# The combo in progress
var combo: Array = []
var last_combo: Array = []
var combo_index: int = 0
var current_move: Move = Move.SLASH
var current_windup: float = 0.5
var swing_side: float = 1.0
var windup_from: float = 0.0
var swing_hit_started: bool = false
var deflected_this_swing: bool = false

var strafe_direction: float = 1.0
var walk_cycle: float = 0.0


func _ready() -> void:
	health = max_health
	slash_hitbox.damage = slash_damage
	slam_hitbox.damage = slam_damage
	thrust_hitbox.damage = thrust_damage
	thrust_hitbox.unblockable = true
	for hb in [slash_hitbox, slam_hitbox, thrust_hitbox]:
		hb.hit_landed.connect(_on_hit_landed)
	critical_mark.visible = false


func _physics_process(delta: float) -> void:
	state_time += delta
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
			_ease_weapon(0.0, 1.0, 0.0, delta)
			var wait: float = idle_time * (0.6 if enraged else 1.0)
			if enrage_pending:
				_start_enrage()
			elif state_time >= wait and _player_alive():
				var d: float = global_position.distance_to(player.global_position)
				if d <= attack_range:
					_start_combo(_pick_combo())
				elif d <= thrust_range:
					_start_combo(ranged_combos.pick_random())

		State.WINDUP:
			_process_windup(delta)

		State.ATTACK:
			_process_attack(delta)

		State.RECOVER:
			_ease_weapon(0.0, 1.0, 0.0, delta, 6.0)
			if state_time >= recover_time:
				_change_state(State.IDLE)

		State.STAGGER:
			_ease_weapon(2.2, 1.0, 0.0, delta)
			if state_time >= stagger_time:
				_change_state(State.IDLE)

		State.BROKEN:
			_ease_weapon(2.6, 1.0, 0.0, delta)
			visual.rotation = sin(state_time * 7.0) * 0.06
			critical_mark.scale = Vector2.ONE * (1.0 + 0.2 * sin(state_time * 12.0))
			if state_time >= broken_time:
				posture = 0.0
				_change_state(State.IDLE)

		State.EXECUTED:
			if state_time >= 2.0:  # safety net
				_change_state(State.IDLE)

		State.ENRAGE:
			# Roaring: weapon raised, trembling.
			_ease_weapon(0.0, SLAM_RAISED_SCALE, 0.0, delta)
			visual.position.x = sin(state_time * 60.0) * 2.5
			if state_time >= enrage_time:
				visual.position.x = 0.0
				_change_state(State.IDLE)

	_move(delta)


# ================= WINDUP: the telegraph =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	match current_move:
		Move.SLASH:
			# Pull the blade back to one side.
			weapon_pivot.rotation = lerpf(windup_from, -swing_side * PULL_ANGLE, eased)
			_ease_weapon(weapon_pivot.rotation, 1.0, 0.0, delta)
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.SLAM:
			# Raise the weapon overhead and rear up.
			_ease_weapon(0.0, SLAM_RAISED_SCALE, 0.0, delta, 8.0)
			visual.scale.y = lerpf(1.0, 1.12, eased)
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.THRUST:
			# Draw the blade back, glowing red. Keeps tracking you until
			# the last moment, then commits to a direction.
			if current_windup - state_time > 0.25:
				_face_player()
			_ease_weapon(0.0, 1.0, -45.0, delta, 8.0)
			body.color = base_color.lerp(COLOR_PERIL, p)
			weapon.modulate = Color.WHITE.lerp(Color(2.5, 0.4, 0.3), p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		Sfx.play("thrust" if current_move == Move.THRUST else "heavy_swing")
		swing_hit_started = false
		deflected_this_swing = false


# ================= ATTACK: the strike =================
func _process_attack(delta: float) -> void:
	var duration: float = slash_time
	match current_move:
		Move.SLASH:
			duration = slash_time
			if deflected_this_swing:
				weapon_pivot.rotation = move_toward(weapon_pivot.rotation, -swing_side * PULL_ANGLE * 0.8, 15.0 * delta)
			else:
				var p: float = state_time / slash_time
				weapon_pivot.rotation = lerpf(-swing_side * PULL_ANGLE, swing_side * END_ANGLE, p)
				var crossing: bool = absf(weapon_pivot.rotation) <= hit_arc
				if crossing and not swing_hit_started:
					swing_hit_started = true
					slash_hitbox.start()
				elif not crossing and swing_hit_started:
					slash_hitbox.stop()

		Move.SLAM:
			duration = slam_time
			if deflected_this_swing:
				_ease_weapon(0.0, 0.6, 0.0, delta)
			else:
				# Weapon comes crashing down (grows back to full length, a bit beyond).
				var p: float = minf(state_time / slam_drop, 1.0)
				weapon_pivot.rotation = 0.0
				weapon_pivot.scale.x = lerpf(SLAM_RAISED_SCALE, 1.15, p * p)
				if state_time >= slam_drop and not swing_hit_started:
					swing_hit_started = true
					slam_hitbox.start()
					_slam_impact_effects()
				elif swing_hit_started and state_time >= slam_drop + slam_active:
					slam_hitbox.stop()

		Move.THRUST:
			duration = thrust_time + thrust_skid
			_ease_weapon(0.0, 1.0, 35.0, delta, 20.0)
			if not swing_hit_started:
				swing_hit_started = true
				thrust_hitbox.start()
			elif state_time >= thrust_time:
				thrust_hitbox.stop()

	if state_time >= duration:
		combo_index += 1
		if combo_index < combo.size():
			if current_move == Move.SLASH and not deflected_this_swing:
				swing_side = -swing_side  # next slash sweeps back the other way
			_start_windup()
		else:
			_change_state(State.RECOVER)


func _slam_impact_effects() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var floor_point: Vector2 = global_position + aim * SLAM_IMPACT_DISTANCE
	Sfx.play("slam")
	GameFeel.shockwave(get_parent(), floor_point, Color(1.0, 0.75, 0.4, 0.9), 110.0)
	GameFeel.spark(get_parent(), floor_point + Vector2(0, -10), Color(1.0, 0.8, 0.5), 30.0)
	if player != null and player.has_method("shake"):
		player.shake(10.0, 0.3)


# ================= FOOTWORK =================
func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	var instant: bool = false
	if can_move and _player_alive():
		var to_player: Vector2 = player.global_position - global_position
		var toward: Vector2 = to_player.normalized()
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		var speed: float = move_speed * (1.25 if enraged else 1.0)
		match state:
			State.IDLE:
				var d: float = to_player.length()
				if d > preferred_distance + distance_tolerance:
					desired = toward * speed
				elif d < preferred_distance - distance_tolerance:
					desired = -toward * speed * 0.6
				else:
					desired = toward.orthogonal() * strafe_direction * strafe_speed
			State.WINDUP:
				if current_move != Move.THRUST:
					desired = aim * windup_creep_speed
			State.ATTACK:
				match current_move:
					Move.SLASH:
						desired = -aim * deflect_pushback if deflected_this_swing else aim * slash_lunge_speed
					Move.THRUST:
						if state_time < thrust_time:
							desired = aim * thrust_speed
							instant = true  # a dash starts at full speed
	if instant:
		velocity = desired
	else:
		var accel: float = acceleration * (4.0 if state == State.ATTACK else 1.0)  # skids stop fast
		velocity = velocity.move_toward(desired, accel * delta)
	move_and_slide()

	if state == State.IDLE and velocity.length() > 20.0:
		walk_cycle += delta * 9.0
		visual.position.y = -absf(sin(walk_cycle)) * 4.0
	elif state != State.ENRAGE:
		visual.position.y = 0.0


# ================= COMBOS =================
func _pick_combo() -> Array:
	var pool: Array = combos.duplicate()
	if enraged:
		pool.append_array(enraged_combos)
	var choice: Array = pool.pick_random()
	for i in 10:  # avoid the same combo twice in a row
		if choice != last_combo:
			break
		choice = pool.pick_random()
	return choice


func _start_combo(chosen: Array) -> void:
	combo = chosen
	last_combo = chosen
	combo_index = 0
	swing_side = 1.0
	_start_windup()


func _start_windup() -> void:
	_change_state(State.WINDUP)
	current_move = combo[combo_index][0]
	current_windup = combo[combo_index][1] * (enraged_speedup if enraged else 1.0)
	windup_from = weapon_pivot.rotation
	_face_player()
	if current_move == Move.THRUST:
		# The PERIL warning: this one can't be deflected!
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -170), "!!", COLOR_PERIL, 40)
		Sfx.play("peril")
	elif combo_index == 0:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -165), "!", COLOR_WINDUP, 30)


func is_last_hit() -> bool:
	return combo_index >= combo.size() - 1


## Seconds until the current attack can hit (for tests, AI, sounds...).
func time_until_impact() -> float:
	var offset: float = 0.0
	match current_move:
		Move.SLASH:
			offset = slash_time * (PULL_ANGLE - hit_arc) / (PULL_ANGLE + END_ANGLE)
		Move.SLAM:
			offset = slam_drop
		Move.THRUST:
			offset = 0.0
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			return offset - state_time
	return INF


func _start_enrage() -> void:
	enrage_pending = false
	enraged = true
	base_color = COLOR_ENRAGED
	_change_state(State.ENRAGE)
	Sfx.play("slam", 3.0, 0.0)  # a deep roar-boom
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -160), "THE WARDEN IS ENRAGED!", COLOR_PERIL, 28)
	if player != null and player.has_method("shake"):
		player.shake(8.0, enrage_time * 0.7)


func _change_state(new_state: State) -> void:
	slash_hitbox.stop()
	slam_hitbox.stop()
	thrust_hitbox.stop()
	state = new_state
	state_time = 0.0
	visual.rotation = 0.0
	visual.scale.y = 1.0
	critical_mark.visible = false
	weapon.modulate = Color.WHITE
	match new_state:
		State.STAGGER:
			body.color = COLOR_STAGGER
		State.BROKEN, State.EXECUTED:
			body.color = COLOR_BROKEN
			visual.scale.y = 0.88
			critical_mark.visible = new_state == State.BROKEN
		State.WINDUP, State.ATTACK, State.DEAD:
			pass
		State.IDLE:
			body.color = base_color
			strafe_direction = [-1.0, 1.0].pick_random()
		_:
			body.color = base_color


## Smoothly move the weapon toward a pose: angle, length (scale), and how far
## it's pulled back (-) or pushed forward (+).
func _ease_weapon(rot: float, length: float, offset: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	weapon_pivot.rotation = lerpf(weapon_pivot.rotation, rot, t)
	weapon_pivot.scale.x = lerpf(weapon_pivot.scale.x, length, t)
	weapon_pivot.position.x = lerpf(weapon_pivot.position.x, offset, t)


func _face_player() -> void:
	if player == null:
		return
	# Aim at the player's body (chest height), from our weapon's height.
	var target: Vector2 = player.global_position + Vector2(0, -30)
	aim_pivot.rotation = (target - aim_pivot.global_position).angle()
	var dx: float = player.global_position.x - global_position.x
	if absf(dx) > 1.0:
		visual.scale.x = signf(dx)


func _player_alive() -> bool:
	return player != null and player.health > 0.0


## One of our hitboxes reports what happened.
func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_swing = true
	slash_hitbox.stop()
	slam_hitbox.stop()
	if can_move:
		velocity = -Vector2.from_angle(aim_pivot.rotation) * deflect_pushback
	var was_last_hit: bool = is_last_hit()
	_add_posture(slam_deflect_posture if current_move == Move.SLAM else slash_deflect_posture)
	if state == State.ATTACK and was_last_hit:
		_change_state(State.STAGGER)


## The player's sword hits us. Super armor: it never interrupts our attacks.
func receive_hit(attack: Hitbox) -> String:
	if state == State.DEAD:
		return "dodged"
	if state != State.BROKEN:
		_add_posture(attack.posture_damage * hit_posture_factor)
	_take_damage(attack.damage)
	return "hit"


# ================= CRITICAL HITS =================
func can_be_critically_hit() -> bool:
	return state == State.BROKEN


func begin_critical() -> void:
	_change_state(State.EXECUTED)


func receive_critical(damage: float) -> void:
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -200), "CRITICAL!", Color(1.0, 0.25, 0.2), 34)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -64), Color(1.0, 0.3, 0.25), 64.0)
	posture = 0.0
	_take_damage(damage * critical_multiplier)
	if state == State.EXECUTED:
		_change_state(State.STAGGER)


func _take_damage(damage: float) -> void:
	health -= damage
	GameFeel.floating_text(get_parent(), global_position + Vector2(randf_range(-25, 25), -150), str(int(damage)), Color.WHITE)
	visual.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.15)
	if health <= 0.0:
		_die()
	elif not enraged and health <= max_health * 0.5:
		enrage_pending = true  # roars as soon as its current action finishes


func _die() -> void:
	health = 0.0
	_change_state(State.DEAD)
	body.color = COLOR_BROKEN
	remove_from_group("enemy")
	$CollisionShape2D.set_deferred("disabled", true)  # you can walk over it
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -200), "WARDEN DEFEATED", Color(1.0, 0.85, 0.3), 32)
	GameFeel.hitstop(self, 0.35, 0.1)
	Sfx.play("stance_break", 2.0, 0.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(visual, "rotation", -1.45 * visual.scale.x, 0.6).set_ease(Tween.EASE_IN)
	tween.tween_property(visual, "modulate", Color(0.6, 0.6, 0.6, 1.0), 0.6)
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
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -185), "STANCE BROKEN!", Color(1.0, 0.6, 0.2), 26)
		GameFeel.hitstop(self, 0.15)
