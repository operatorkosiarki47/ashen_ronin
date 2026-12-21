extends CharacterBody2D
## TEST EQUIPMENT ONLY (not in the game): a sparring dummy with a perfectly
## predictable rhythm, so the tests can check deflect timing, dodging,
## potions... to the frame. The tests folder is never exported with the game.
##
## (Originally: a training dummy that fights back, so you can practice deflecting.)
##
## It stands still and, when you're close, attacks with COMBO STRINGS:
## a series of 2-4 swings with a recognizable RHYTHM, like a drum pattern.
##   IDLE -> [WINDUP -> ATTACK] x number of hits -> RECOVER -> IDLE
## Each WINDUP pulls the weapon back and glows orange (the warning); its
## length sets the rhythm. One pattern has a DELAYED last hit: deflect on
## reflex and you'll be too early. Listen to the rhythm, don't mash.
##
## DEFLECTING doesn't stop the string (like Sekiro): the weapon bounces off
## and the next hit still comes, on beat. Deflect the LAST hit and the dummy
## staggers.
##
## POSTURE: every deflect fills its yellow posture bar (your hits a little
## too). Full bar = stance BROKEN: it staggers, drops its guard and a red
## CRITICAL MARKER appears. Attack it then for a CRITICAL HIT.
## Posture slowly drains back if you stop pressuring it.
##
## Note: your hits do NOT interrupt its attacks ("super armor").
##
## FOOTWORK: between combos it closes in if you're far, backs off if you
## crowd it, and otherwise circles you at its favorite distance. It creeps
## forward while winding up and lunges with each swing. A deflect knocks it
## back a little. Staggered or broken, it stands still.
enum State { IDLE, WINDUP, ATTACK, RECOVER, STAGGER, BROKEN, EXECUTED }

@export_group("Attack")
@export var attack_range: float = 160.0   # only starts a combo if you're this close
@export var idle_time: float = 1.2        # pause between combos
## Each pattern is one combo string. Each number = the WINDUP time (seconds)
## before that hit. Short numbers = fast hits; a long one = a delayed hit.
## Edit these in the Inspector to invent your own rhythms!
@export var combo_patterns: Array[PackedFloat32Array] = [
	PackedFloat32Array([0.55, 0.30]),              # "one - two"
	PackedFloat32Array([0.55, 0.25, 0.25]),        # "one - two - three" (steady)
	PackedFloat32Array([0.55, 0.25, 0.70]),        # "one - two ... THREE" (delayed: don't deflect early!)
	PackedFloat32Array([0.50, 0.22, 0.45, 0.22]),  # "one-two ... three-four" (syncopated)
]
@export var swing_time: float = 0.2       # each sweep, from one side to the other
# The hit lands when the blade is within this angle (radians) of pointing
# at you, i.e. at the moment it actually REACHES you.
@export var hit_arc: float = 0.35
@export var recover_time: float = 0.5
@export var attack_damage: float = 20.0

@export_group("Movement")
@export var can_move: bool = true             # turn off for a stationary training post
@export var move_speed: float = 120.0         # walking speed (the player walks at 260)
@export var preferred_distance: float = 110.0 # likes to fight at this range
@export var distance_tolerance: float = 25.0  # "close enough" band around that range
@export var strafe_speed: float = 55.0        # circling speed while waiting to attack
@export var windup_creep_speed: float = 30.0  # slow advance while winding up
@export var lunge_speed: float = 160.0        # step forward during each swing
@export var deflect_pushback: float = 140.0   # knocked back when you deflect it
@export var acceleration: float = 900.0

@export_group("Health and Posture")
@export var max_health: float = 100.0
@export var max_posture: float = 100.0
@export var deflected_posture_damage: float = 20.0  # posture added each time YOU deflect a hit
@export var stagger_time: float = 0.6               # stunned after you deflect the LAST hit
@export var broken_time: float = 2.5                # how long the critical-hit chance lasts
@export var posture_regen_delay: float = 2.0        # seconds without pressure before posture drains
@export var posture_regen_rate: float = 10.0        # posture drained per second

const COLOR_NORMAL := Color(0.42, 0.34, 0.24)
const COLOR_WINDUP := Color(1.0, 0.4, 0.15)
const COLOR_STAGGER := Color(0.6, 0.6, 0.75)
const COLOR_BROKEN := Color(0.4, 0.4, 0.55)
const PULL_ANGLE: float = 1.8   # how far back the weapon is pulled before a swing
const END_ANGLE: float = 1.5    # where a sweep ends, on the other side

@onready var visual: Node2D = $Visual
@onready var body: Polygon2D = $Visual/Body
@onready var aim_pivot: Node2D = $AimPivot
var weapon_outlines: Array[Line2D] = []
@onready var weapon_pivot: Node2D = $AimPivot/WeaponPivot
@onready var hitbox: Hitbox = $AimPivot/Hitbox
@onready var health_bar: Bar = $HealthBar
@onready var posture_bar: Bar = $PostureBar
@onready var critical_mark: Node2D = $CriticalMark

var state: State = State.IDLE
var state_time: float = 0.0
var health: float = 100.0
var posture: float = 0.0
var posture_regen_timer: float = 0.0
var player: Node2D

# The combo in progress
var pattern: PackedFloat32Array        # windup times of the current string
var combo_index: int = 0               # which hit of the string (0 = first)
var current_windup: float = 0.5        # windup time of THIS hit
var swing_side: float = 1.0            # +1 / -1: swings alternate direction
var windup_from: float = 0.0           # weapon angle when this windup began
var recover_from: float = 0.0          # weapon angle when recovery began
var swing_hit_started: bool = false    # has this swing's hitbox switched on yet?
var deflected_this_swing: bool = false # did the player deflect this swing?

var strafe_direction: float = 1.0      # +1 / -1: which way it circles
var walk_cycle: float = 0.0            # drives the little walking bob


func _ready() -> void:
	health = max_health
	hitbox.damage = attack_damage
	hitbox.hit_landed.connect(_on_hit_landed)
	critical_mark.visible = false
	_update_bars()
	weapon_outlines = WeaponLook.make_vivid(aim_pivot)


func _physics_process(delta: float) -> void:
	state_time += delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	_update_weapon_cue()

	# Posture slowly recovers when you stop pressuring the dummy.
	if state != State.BROKEN and state != State.EXECUTED:
		posture_regen_timer -= delta
		if posture_regen_timer <= 0.0:
			posture = maxf(posture - posture_regen_rate * delta, 0.0)
	_update_bars()

	match state:
		State.IDLE:
			_face_player()
			weapon_pivot.rotation = move_toward(weapon_pivot.rotation, 0.0, 6.0 * delta)
			if state_time >= idle_time and _player_in_range():
				_start_combo()

		State.WINDUP:
			# Pull the weapon back and glow orange: the TELEGRAPH.
			# How long this takes is what creates the combo's rhythm.
			var p: float = minf(state_time / current_windup, 1.0)
			var eased: float = 1.0 - (1.0 - p) * (1.0 - p)  # fast at first, then holds still: "coiled"
			weapon_pivot.rotation = lerpf(windup_from, -swing_side * PULL_ANGLE, eased)
			body.color = COLOR_NORMAL.lerp(COLOR_WINDUP, p)
			if state_time >= current_windup:
				_change_state(State.ATTACK)
				Sfx.play("enemy_swing")
				swing_hit_started = false
				deflected_this_swing = false

		State.ATTACK:
			if deflected_this_swing:
				# Deflected: the weapon BOUNCES back instead of finishing the sweep.
				weapon_pivot.rotation = move_toward(weapon_pivot.rotation, -swing_side * PULL_ANGLE * 0.8, 18.0 * delta)
			else:
				# The sweep: from pulled-back, THROUGH the player, to the other side.
				var p: float = state_time / swing_time
				weapon_pivot.rotation = lerpf(-swing_side * PULL_ANGLE, swing_side * END_ANGLE, p)
				# The blade is dangerous only while actually crossing the player.
				var crossing: bool = absf(weapon_pivot.rotation) <= hit_arc
				if crossing and not swing_hit_started:
					swing_hit_started = true
					hitbox.start()
				elif not crossing and swing_hit_started:
					hitbox.stop()

			# The rhythm never changes, deflected or not: each swing takes swing_time.
			if state_time >= swing_time:
				combo_index += 1
				if combo_index < pattern.size():
					# Next hit of the string. A normal swing ends on the other side,
					# so the next one swings back. A deflected swing bounced back,
					# so the next one comes from the same side again.
					if not deflected_this_swing:
						swing_side = -swing_side
					_start_windup()
				else:
					recover_from = weapon_pivot.rotation
					_change_state(State.RECOVER)

		State.RECOVER:
			weapon_pivot.rotation = lerpf(recover_from, 0.0, minf(state_time / recover_time, 1.0))
			if state_time >= recover_time:
				_change_state(State.IDLE)

		State.STAGGER:
			weapon_pivot.rotation = move_toward(weapon_pivot.rotation, 2.2, 10.0 * delta)
			if state_time >= stagger_time:
				_change_state(State.IDLE)

		State.BROKEN:
			# Stance broken: slumped, guard down, wobbling. Critical-hit chance!
			weapon_pivot.rotation = move_toward(weapon_pivot.rotation, 2.6, 10.0 * delta)
			visual.rotation = sin(state_time * 9.0) * 0.08
			# Pulse the marker so it catches your eye.
			critical_mark.scale = Vector2.ONE * (1.0 + 0.2 * sin(state_time * 12.0))
			if state_time >= broken_time:
				posture = 0.0
				_change_state(State.IDLE)  # too slow: the chance is gone

		State.EXECUTED:
			# Frozen while the player's critical-hit animation plays.
			# (Safety net: never stay stuck here.)
			if state_time >= 2.0:
				_change_state(State.IDLE)

	_move(delta)


# ================= FOOTWORK =================
func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if can_move and player != null:
		var to_player: Vector2 = player.global_position - global_position
		var toward: Vector2 = to_player.normalized()
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)  # where the weapon points
		match state:
			State.IDLE:
				var d: float = to_player.length()
				if d > preferred_distance + distance_tolerance:
					desired = toward * move_speed           # too far: close in
				elif d < preferred_distance - distance_tolerance:
					desired = -toward * move_speed * 0.7    # too close: back off
				else:
					# Good range: circle around the player. orthogonal() gives
					# the arrow at 90 degrees: sideways relative to the player.
					desired = toward.orthogonal() * strafe_direction * strafe_speed
			State.WINDUP:
				desired = aim * windup_creep_speed
			State.ATTACK:
				desired = -aim * deflect_pushback if deflected_this_swing else aim * lunge_speed
			# RECOVER, STAGGER, BROKEN, EXECUTED: stand still

	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()  # walls, pillars and the player all block it

	# Walking bob: hop slightly while moving at walking pace.
	if state == State.IDLE and velocity.length() > 20.0:
		walk_cycle += delta * 12.0
		visual.position.y = -absf(sin(walk_cycle)) * 3.0
	else:
		visual.position.y = 0.0


# ================= COMBOS =================
func _start_combo() -> void:
	pattern = combo_patterns.pick_random()
	combo_index = 0
	swing_side = 1.0
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -100), "!", COLOR_WINDUP, 26)
	_start_windup()


func _start_windup() -> void:
	_change_state(State.WINDUP)
	current_windup = pattern[combo_index]
	windup_from = weapon_pivot.rotation
	_face_player()  # re-aim at the player before every hit, then commit


func is_last_hit() -> bool:
	return combo_index >= pattern.size() - 1


## Seconds until the blade reaches the player (only meaningful while
## winding up or swinging). Handy for tests, and later for AI or sound cues.
func time_until_impact() -> float:
	# The blade reaches the hit arc this far into the sweep:
	var impact_in_swing: float = swing_time * (PULL_ANGLE - hit_arc) / (PULL_ANGLE + END_ANGLE)
	match state:
		State.WINDUP:
			return current_windup - state_time + impact_in_swing
		State.ATTACK:
			return impact_in_swing - state_time
	return INF


func _change_state(new_state: State) -> void:
	hitbox.stop()
	state = new_state
	state_time = 0.0
	# Reset the "broken" look; the BROKEN state turns it back on below.
	visual.rotation = 0.0
	visual.scale.y = 1.0
	critical_mark.visible = false
	match new_state:
		State.STAGGER:
			body.color = COLOR_STAGGER
		State.BROKEN, State.EXECUTED:
			body.color = COLOR_BROKEN
			visual.scale.y = 0.85  # slumped
			critical_mark.visible = new_state == State.BROKEN
		State.WINDUP, State.ATTACK:
			pass  # the windup animates the color itself
		State.IDLE:
			body.color = COLOR_NORMAL
			strafe_direction = [-1.0, 1.0].pick_random()  # circle a random way each time
		_:
			body.color = COLOR_NORMAL


func _face_player() -> void:
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	aim_pivot.rotation = to_player.angle()
	if absf(to_player.x) > 1.0:
		visual.scale.x = signf(to_player.x)


func _player_in_range() -> bool:
	return player != null and global_position.distance_to(player.global_position) <= attack_range


## Our hitbox reports what happened when it hit the player.
func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_swing = true
	hitbox.stop()
	# Knocked back INSTANTLY (it was lunging at you; easing out of that
	# would take too long to even be visible).
	if can_move:
		velocity = -Vector2.from_angle(aim_pivot.rotation) * deflect_pushback
	var was_last_hit: bool = is_last_hit()
	_add_posture(deflected_posture_damage)  # may break our stance!
	# Deflecting the final hit of the string staggers us.
	# Earlier hits: the weapon bounces, but the combo goes on.
	if state == State.ATTACK and was_last_hit:
		_change_state(State.STAGGER)


## The player's sword calls this for normal hits.
func receive_hit(attack: Hitbox) -> String:
	if state != State.BROKEN:
		_add_posture(attack.posture_damage)
	_take_damage(attack.damage)
	return "hit"


# ================= CRITICAL HITS =================
## The player asks this before starting a critical hit.
func can_be_critically_hit() -> bool:
	return state == State.BROKEN


## The player's critical animation is starting: hold still for it.
func begin_critical() -> void:
	_change_state(State.EXECUTED)


## The finishing blow lands.
func receive_critical(damage: float) -> void:
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -130), "CRITICAL!", Color(1.0, 0.25, 0.2), 30)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -32), Color(1.0, 0.3, 0.25), 48.0)
	posture = 0.0
	_take_damage(damage)
	if state == State.EXECUTED:
		_change_state(State.STAGGER)  # reel back, then recover with a fresh stance


func _take_damage(damage: float) -> void:
	health -= damage
	GameFeel.floating_text(get_parent(), global_position + Vector2(randf_range(-15, 15), -100), str(int(damage)), Color.WHITE)

	# Flash bright white for a moment (values above 1.0 = brighter than normal).
	visual.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.15)

	if health <= 0.0:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -150), "DUMMY DEFEATED!", Color(0.5, 1.0, 0.5), 22)
		health = max_health
		posture = 0.0
		_change_state(State.IDLE)

	_update_bars()


func _add_posture(amount: float) -> void:
	posture_regen_timer = posture_regen_delay
	if state == State.BROKEN or state == State.EXECUTED:
		return
	posture += amount
	if posture >= max_posture:
		posture = max_posture
		_change_state(State.BROKEN)
		Sfx.play("stance_break")
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -125), "STANCE BROKEN!", Color(1.0, 0.6, 0.2), 22)
		GameFeel.hitstop(self, 0.15)


func _update_bars() -> void:
	health_bar.set_ratio(health / max_health)
	posture_bar.set_ratio(posture / max_posture)


## Same cue as the bosses: the weapon's outline flashes WHITE in the last
## moment before the hit (deflect now!), RED if it can't be deflected.
func _update_weapon_cue() -> void:
	var color: Color = WeaponLook.OUTLINE_COLOR
	var width: float = 2.0
	if state == State.WINDUP or state == State.ATTACK:
		var t: float = time_until_impact()
		if t >= 0.0 and t <= BossBase.DEFLECT_CUE:
			color = BossBase.CUE_COLOR_UNBLOCKABLE if hitbox.unblockable else BossBase.CUE_COLOR
			width = 4.0
	for line in weapon_outlines:
		line.default_color = color
		line.width = width
