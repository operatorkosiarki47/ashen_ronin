extends BossBase
## THE IRON WARDEN: big, tanky, and it hits HARD.
##
## Health, posture, stance break, critical hits, enrage, combos and dying
## all come from BossBase (boss_base.gd). This file only has what makes
## the Warden unique: its three MOVES.
##
##   SLASH  - a wide sweep from one side to the other.          Deflect it!
##   SLAM   - weapon raised overhead (it rears up), then smashed
##            down with a shockwave. Heavy hit.                  Deflect it!
##   THRUST - a red "!!" warning, then it DASHES across the arena
##            behind its blade. UNBLOCKABLE: deflecting fails.   DODGE it!
##   GRAB   - a red "!!", arms wide, then it lunges to SEIZE you and
##            hurl you away. UNBLOCKABLE and very painful.         DODGE it!
##
## Phase 2: its slams make the ground ERUPT in a line toward you
## (red circles: step aside or dodge).
##
## If you keep your distance, it closes the gap with a thrust.
## At half health it becomes ENRAGED (phase 2): it turns red, attacks
## faster, moves faster and unlocks a 5-hit combo.
##
## Its numbers (health 400, posture 200...) are set in iron_warden.tscn.
enum Move { SLASH, SLAM, THRUST, GRAB }

@export_group("Warden attacks")
@export var attack_range: float = 190.0   # starts a melee combo if you're this close
@export var thrust_range: float = 460.0   # ...or a lunging thrust if you're this far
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
@export var grab_time: float = 0.28        # the lunge to seize you
@export var grab_speed: float = 420.0
@export var grab_damage: float = 40.0
@export var eruption_damage: float = 22.0  # phase 2: the ground bursting after a slam
@export var eruption_delay: float = 0.45
@export var hit_arc: float = 0.35         # a slash hits when the blade crosses this angle
@export var slash_deflect_posture: float = 14.0  # posture it loses when you deflect a slash
@export var slam_deflect_posture: float = 22.0   # ...a slam (heavier hit = bigger deflect)

@export_group("Warden movement")
@export var windup_creep_speed: float = 20.0
@export var slash_lunge_speed: float = 200.0
@export var deflect_pushback: float = 60.0    # heavy: a deflect barely moves it

## Used when you stand far away: it closes the distance.
var ranged_combos: Array = [
	[[Move.THRUST, 0.80], [Move.SLASH, 0.35]],  # "Lunge": thrust across the arena, then a slash
]

const COLOR_WINDUP := Color(1.7, 1.25, 0.9)   # (tints multiply the dark painting)
const COLOR_DREAD := Color(0.86, 0.16, 0.12)   # (words)
const COLOR_PERIL := Color(2.6, 0.4, 0.3)
const PULL_ANGLE: float = 1.8
const END_ANGLE: float = 1.5
const SLAM_RAISED_SCALE: float = 0.35   # weapon foreshortened = held up overhead
const SLAM_IMPACT_DISTANCE: float = 120.0

@onready var weapon_pivot: Node2D = $AimPivot/WeaponPivot
@onready var weapon: Node2D = $AimPivot/WeaponPivot/Weapon
@onready var slash_hitbox: Hitbox = $AimPivot/SlashHitbox
@onready var slam_hitbox: Hitbox = $AimPivot/SlamHitbox
@onready var thrust_hitbox: Hitbox = $AimPivot/ThrustHitbox
@onready var grab_hitbox: Hitbox = $AimPivot/GrabHitbox

var swing_side: float = 1.0
var windup_from: float = 0.0
var swing_hit_started: bool = false
var deflected_this_swing: bool = false


func _init() -> void:
	signature_move = Move.SLAM   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_warden"
	hit_material = "metal"
	strike_kind = "blade"
	heavy_blows = true
	roar_pitch = 0.82
	signature_color = Color(0.8, 0.62, 0.46)
	display_name = "THE IRON WARDEN"
	player_potions = 3
	short_name = "WARDEN"
	death_hint = "Deflect the slashes and slams. Dodge the red thrust."
	color_normal = Color(0.3, 0.31, 0.35)
	aura_color = Color(0.9, 0.7, 0.54)
	color_enraged = Color(1.05, 0.78, 0.7)   # (these tint the painting)
	enrage_text_color = COLOR_DREAD
	head_height = 150.0
	body_center = 64.0
	spark_size = 64.0
	## COMBOS. Each combo is a list of hits: [move, windup seconds before it].
	## The windup times make the RHYTHM. Edit them to invent new combos!
	combos = [
		[[Move.SLASH, 0.70], [Move.SLASH, 0.30], [Move.SLAM, 0.65]],                      # "Cleave": slash, slash ... SLAM
		[[Move.SLAM, 0.85], [Move.SLAM, 0.55]],                                           # "Hammer": two heavy slams
		[[Move.SLASH, 0.60], [Move.SLASH, 0.28], [Move.THRUST, 0.75]],                    # "Feint": slash, slash, then THRUST (dodge!)
		[[Move.SLASH, 0.65], [Move.SLAM, 0.40], [Move.SLASH, 0.30], [Move.SLASH, 0.30]],  # "Avalanche"
		[[Move.SLASH, 0.60], [Move.GRAB, 0.70]],                                          # "Seize": a slash... then it GRABS
		[[Move.SLAM, 0.80], [Move.SLASH, 0.45], [Move.SLASH, 0.25], [Move.SLAM, 0.90]],  # "Patience": the last slam is DELAYED
	]
	enraged_combos = [
		[[Move.SLASH, 0.50], [Move.SLASH, 0.22], [Move.SLASH, 0.22], [Move.SLAM, 0.50], [Move.THRUST, 0.45]],  # "Fury"
		[[Move.SLAM, 0.50], [Move.GRAB, 0.55], [Move.SLAM, 0.40]],  # "Crusher"
	]
	chase_speed = 215.0
	rush_speed = 680.0
	far_combos = [
		[[Move.SLAM, 0.85]],                                              # the floor bursts all the way to you
		[[RUSH, 0.5], [Move.SLASH, 0.5], [Move.SLAM, 0.6]],
		[[Move.SLAM, 0.8], [RUSH, 0.35], [Move.SLASH, 0.5]],
	]
	counter_combo = [[Move.SLASH, 0.3]]   # breaking free: a quick slash
	# ---- SECOND PHASE: "Unchained" ----
	second_phase_name = "THE IRON WARDEN, UNCHAINED"
	second_phase_color = Color(0.98, 0.7, 0.62)
	second_phase_aura = Color(0.95, 0.42, 0.22)
	second_phase_combos = [
		[[Move.SLAM, 0.45], [Move.SLAM, 0.35], [Move.SLAM, 0.6]],                          # "Earthshaker": three slams, the last one late
		[[Move.SLASH, 0.4], [Move.SLASH, 0.2], [Move.GRAB, 0.4], [Move.SLAM, 0.3]],          # "Executioner"
		[[Move.THRUST, 0.5], [Move.SLASH, 0.25], [Move.THRUST, 0.45]],                       # "Impaler": dodge, deflect, dodge
	]


func _setup() -> void:
	slash_hitbox.damage = slash_damage
	slam_hitbox.damage = slam_damage
	thrust_hitbox.damage = thrust_damage
	thrust_hitbox.unblockable = true
	grab_hitbox.damage = grab_damage
	grab_hitbox.unblockable = true
	grab_hitbox.hit_landed.connect(_on_grab_landed)
	hitboxes = [slash_hitbox, slam_hitbox, thrust_hitbox, grab_hitbox]
	for hb in [slash_hitbox, slam_hitbox, thrust_hitbox]:
		hb.hit_landed.connect(_on_hit_landed)


## The weapon's resting pose in each state.
func _animate(delta: float) -> void:
	match state:
		State.IDLE:
			_ease_weapon(0.0, 1.0, 0.0, delta)
		State.RECOVER:
			_ease_weapon(0.0, 1.0, 0.0, delta, 6.0)
		State.STAGGER:
			_ease_weapon(2.2, 1.0, 0.0, delta)
		State.BROKEN:
			_ease_weapon(2.6, 1.0, 0.0, delta)
		State.ENRAGE:
			_ease_weapon(0.0, SLAM_RAISED_SCALE, 0.0, delta)  # roaring, weapon raised


func _decide() -> void:
	var wait: float = _idle_wait()
	if state_time >= wait and _player_alive():
		var d: float = global_position.distance_to(player.global_position)
		if d <= attack_range:
			_start_combo(_pick_combo())
		elif not _far_answer(ranged_combos if d <= thrust_range else []) and d <= thrust_range:
			_start_combo(_choose(ranged_combos))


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
		Move.GRAB:
			# Weapon swung aside, arms wide, crouching: it's going to SEIZE you.
			if current_windup - state_time > 0.2:
				_face_player()
			_ease_weapon(2.0, 0.8, 0.0, delta, 8.0)
			visual.scale.y = lerpf(1.0, 0.9, eased)
			body.color = base_color.lerp(COLOR_PERIL, p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		Sfx.play("thrust" if current_move in [Move.THRUST, Move.GRAB] else "heavy_swing")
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

		Move.GRAB:
			duration = grab_time + 0.35   # lunging... then straightening up
			if not swing_hit_started:
				swing_hit_started = true
				grab_hitbox.start()
			elif state_time >= grab_time:
				grab_hitbox.stop()

	if state_time >= duration:
		if current_move == Move.SLASH and not deflected_this_swing:
			swing_side = -swing_side  # next slash sweeps back the other way
		_next_hit()


func _slam_impact_effects() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var floor_point: Vector2 = slam_hitbox.ground_center()   # exactly where the ring lands
	aim = floor_aim
	Sfx.play("slam")
	GameFeel.shockwave(get_parent(), floor_point, Color(1.0, 0.75, 0.4, 0.9), slam_hitbox.ground_radii.x, slam_hitbox.ground_radii.y / slam_hitbox.ground_radii.x)   # exactly the area that hurts
	GameFeel.spark(get_parent(), floor_point + Vector2(0, -10), Color(1.0, 0.8, 0.5), 30.0)
	if player != null and player.has_method("shake"):
		player.shake(10.0, 0.3)
	# PHASE 2, or when you keep away: the ground ERUPTS in a line toward you, one burst after another.
	# Spaced so the LAST burst lands right where you stand (no safe gaps).
	var gap: float = floor_point.distance_to(player.global_position) if player != null else 0.0
	if player != null and (enraged or gap > 200.0):
		var bursts: int = clampi(ceili(gap / 150.0), 3, 7)
		var step: float = clampf(gap / bursts, 70.0, 150.0)
		for k in bursts:
			ground_strike(floor_point + aim * (step * (k + 1)), eruption_delay + 0.15 * k, eruption_damage, "eruption", 60.0)
	if second_phase:
		_second_phase_ring()


# ================= FOOTWORK =================
func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	var instant: bool = false
	if can_move and _player_alive():
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		var speed: float = move_speed * (1.25 if enraged else 1.0)
		match state:
			State.IDLE:
				desired = _idle_footwork(speed, speed * 0.6, strafe_speed)
			State.WINDUP:
				if current_move != Move.THRUST and current_move != Move.GRAB:
					desired = aim * windup_creep_speed
			State.ATTACK:
				match current_move:
					Move.SLASH:
						desired = -aim * deflect_pushback if deflected_this_swing else aim * slash_lunge_speed
					Move.THRUST:
						if state_time < thrust_time:
							desired = aim * thrust_speed
							instant = true  # a dash starts at full speed
					Move.GRAB:
						if state_time < grab_time:
							desired = aim * grab_speed
							instant = true
	if instant:
		velocity = desired
	else:
		var accel: float = acceleration * (4.0 if state == State.ATTACK else 1.0)  # skids stop fast
		velocity = velocity.move_toward(desired, accel * delta)
	move_and_slide()
	_walk_bob(delta)


# ================= HOOKS from BossBase =================
func _on_combo_start() -> void:
	swing_side = 1.0


func _on_windup_start() -> void:
	windup_from = weapon_pivot.rotation
	if current_move == Move.THRUST or current_move == Move.GRAB:
		# The PERIL warning: this one can't be deflected!
		pass   # (the PERIL warning comes from BossBase)
	elif combo_index == 0:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -165), "!", Color(0.84, 0.72, 0.58), 30)


func _on_state_changed(_new_state: State) -> void:
	weapon.modulate = Color.WHITE


func _on_enrage() -> void:
	Sfx.play("slam", -2.0, 0.0)
	if player != null and player.has_method("shake"):
		player.shake(8.0, enrage_time * 0.7)


## Seconds until the current attack can hit (for tests, AI, sounds...).
func time_until_impact() -> float:
	var offset: float = 0.0
	match current_move:
		Move.SLASH:
			offset = slash_time * (PULL_ANGLE - hit_arc) / (PULL_ANGLE + END_ANGLE)
		Move.SLAM:
			offset = slam_drop
		Move.THRUST, Move.GRAB:
			offset = 0.0
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			return offset - state_time
	return INF


## The GRAB caught you: you're hurled away (the hit's knockback, much stronger).
func _on_grab_landed(target: Node, result: String) -> void:
	if result != "hit":
		return
	grab_hitbox.stop()
	var away: Vector2 = (target.global_position - global_position).normalized()
	target.velocity = away * 900.0
	if target.has_method("shake"):
		target.shake(12.0, 0.35)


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


## Smoothly move the weapon toward a pose: angle, length (scale), and how far
## it's pulled back (-) or pushed forward (+).
func _ease_weapon(rot: float, length: float, offset: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	weapon_pivot.rotation = lerpf(weapon_pivot.rotation, rot, t)
	weapon_pivot.scale.x = lerpf(weapon_pivot.scale.x, length, t)
	weapon_pivot.position.x = lerpf(weapon_pivot.position.x, offset, t)


func is_unblockable_move() -> bool:
	return current_move in [Move.THRUST, Move.GRAB]


# ================= SECOND PHASE =================
## Unchained: every slam also bursts the ground in a RING around him, so
## hugging him after a slam is no longer safe.
func _on_second_phase() -> void:
	move_speed *= 1.1


func _second_phase_ring() -> void:
	for k in 6:
		var spot: Vector2 = global_position + Vector2.from_angle(k * TAU / 6.0 + 0.3) * Vector2(190.0, 120.0)
		ground_strike(spot, 0.7 + 0.05 * k, eruption_damage, "eruption", 60.0)
