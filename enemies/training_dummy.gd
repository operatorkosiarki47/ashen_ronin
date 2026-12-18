extends CharacterBody2D
## A training dummy that fights back, so you can practice deflecting.
##
## It stands still and, when you're close, attacks on a steady rhythm:
##   IDLE -> WINDUP (turns orange: "get ready!") -> ATTACK -> RECOVER -> IDLE
##
## POSTURE (like Sekiro): deflecting its attacks fills its yellow posture bar.
## Your hits fill it a little too. When it's full, its stance BREAKS:
## it staggers, slumps and drops its guard, and a red CRITICAL MARKER appears.
## While the marker is up, attack it to perform a CRITICAL HIT (a short
## finishing animation that deals heavy damage).
## Posture slowly drains back if you stop pressuring it.
##
## Note: your hits do NOT interrupt its attacks ("super armor"). You can't
## just mash attack: you have to deflect.
enum State { IDLE, WINDUP, ATTACK, RECOVER, STAGGER, BROKEN, EXECUTED }

@export_group("Attack")
@export var attack_range: float = 160.0   # only attacks if you're this close
@export var idle_time: float = 1.2        # pause between attacks
@export var windup_time: float = 0.55     # warning time: weapon pulled back, glowing orange
@export var swing_time: float = 0.2       # the full sweep, from one side to the other
# The hit lands when the blade is within this angle (radians) of pointing
# at you, i.e. at the moment it actually REACHES you.
@export var hit_arc: float = 0.35
@export var recover_time: float = 0.5
@export var attack_damage: float = 20.0

@export_group("Health and Posture")
@export var max_health: float = 100.0
@export var max_posture: float = 100.0
@export var deflected_posture_damage: float = 30.0  # posture added when YOU deflect it
@export var stagger_time: float = 0.6               # stunned after being deflected
@export var broken_time: float = 2.5                # how long the critical-hit chance lasts
@export var posture_regen_delay: float = 2.0        # seconds without pressure before posture drains
@export var posture_regen_rate: float = 10.0        # posture drained per second

const COLOR_NORMAL := Color(0.75, 0.6, 0.4)
const COLOR_WINDUP := Color(1.0, 0.4, 0.15)
const COLOR_STAGGER := Color(0.6, 0.6, 0.75)
const COLOR_BROKEN := Color(0.4, 0.4, 0.55)
const SWING_ANGLE: float = 1.5

@onready var visual: Node2D = $Visual
@onready var body: ColorRect = $Visual/Body
@onready var aim_pivot: Node2D = $AimPivot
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
var swing_hit_started: bool = false  # has this swing's hitbox switched on yet?


func _ready() -> void:
	health = max_health
	hitbox.damage = attack_damage
	hitbox.hit_landed.connect(_on_hit_landed)
	critical_mark.visible = false
	_update_bars()


func _physics_process(delta: float) -> void:
	state_time += delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")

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
				_change_state(State.WINDUP)
				GameFeel.floating_text(get_parent(), global_position + Vector2(0, -100), "!", COLOR_WINDUP, 26)

		State.WINDUP:
			# Raise the weapon and glow orange: this is the TELEGRAPH, the
			# warning that lets a skilled player time the deflect.
			# The attack direction is locked: it was set when the windup started.
			var p: float = state_time / windup_time
			weapon_pivot.rotation = lerpf(0.0, -SWING_ANGLE, p)
			body.color = COLOR_NORMAL.lerp(COLOR_WINDUP, p)
			if state_time >= windup_time:
				_change_state(State.ATTACK)
				swing_hit_started = false

		State.ATTACK:
			# The sweep: from pulled-back, THROUGH the player, to the other side.
			weapon_pivot.rotation = lerpf(-SWING_ANGLE, SWING_ANGLE, state_time / swing_time)
			# The blade is dangerous only while it's actually crossing the
			# player (pointing within "hit_arc" of them). That's the moment of
			# IMPACT, and the moment your deflect has to cover.
			var crossing: bool = absf(weapon_pivot.rotation) <= hit_arc
			if crossing and not swing_hit_started:
				swing_hit_started = true
				hitbox.start()
			elif not crossing and swing_hit_started:
				hitbox.stop()
			if state_time >= swing_time:
				_change_state(State.RECOVER)

		State.RECOVER:
			weapon_pivot.rotation = lerpf(SWING_ANGLE, 0.0, state_time / recover_time)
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
		State.WINDUP:
			_face_player()  # aim once, then commit
		_:
			body.color = COLOR_NORMAL


## Seconds until the blade reaches the player (only meaningful while
## winding up or swinging). Handy for tests, and later for AI or sound cues.
func time_until_impact() -> float:
	# The blade reaches the hit arc this far into the sweep:
	var impact_in_swing: float = swing_time * (SWING_ANGLE - hit_arc) / (2.0 * SWING_ANGLE)
	match state:
		State.WINDUP:
			return windup_time - state_time + impact_in_swing
		State.ATTACK:
			return impact_in_swing - state_time
	return INF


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
	if result == "deflected":
		_add_posture(deflected_posture_damage)
		if state != State.BROKEN:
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
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -125), "STANCE BROKEN!", Color(1.0, 0.6, 0.2), 22)
		GameFeel.hitstop(self, 0.15)


func _update_bars() -> void:
	health_bar.set_ratio(health / max_health)
	posture_bar.set_ratio(posture / max_posture)
