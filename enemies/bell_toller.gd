extends BossBase
## THE BELL TOLLER: a hunched giant with a church bell strapped to his back
## and its iron clapper for a club. In a ruined belfry.
##
## HIS TRICK - THE TOLL: he strikes his bell and a RING OF SOUND rolls out
## along the floor, growing faster than you can run. You can't deflect
## sound: DODGE THROUGH THE RING just as it reaches you.
##
## HIS MOVES:
##   SWING  - a heavy clapper swing.                           Deflect it!
##   UPPER  - a rising swing right after a SWING.             Deflect it!
##   SLAM   - the clapper crashes down in front of him (RED).  UNBLOCKABLE: dodge!
##   TOLL   - he rings the bell: a ring of sound rolls out.    Dodge THROUGH it!
##
## Phase 2 "CRACKED BELL": tolls come in pairs and triplets, and each slam tolls too.
enum Move { SWING, UPPER, SLAM, TOLL }

const RING_SCENE: PackedScene = preload("res://enemies/shock_ring.tscn")

@export_group("Toller attacks")
@export var attack_range: float = 190.0
@export var swing_time: float = 0.2
@export var swing_damage: float = 24.0
@export var upper_damage: float = 20.0
@export var swing_deflect_posture: float = 22.0
@export var slam_time: float = 0.18
@export var slam_damage: float = 30.0
@export var toll_damage: float = 20.0
@export var ring_speed: float = 430.0

const COLOR_WINDUP := Color(1.7, 1.25, 0.9)   # (tints multiply the dark painting)
const COLOR_DREAD := Color(0.86, 0.16, 0.12)   # (words)
const COLOR_PERIL := Color(2.6, 0.4, 0.3)
const PULL: float = 1.8
const END: float = 1.3

@onready var club_pivot: Node2D = $AimPivot/ClubPivot
@onready var swing_hitbox: Hitbox = $AimPivot/SwingHitbox
@onready var slam_hitbox: Hitbox = $AimPivot/SlamHitbox
@onready var bell: Node2D = $Visual/Bell

var hit_started: bool = false
var deflected_this_hit: bool = false
var swing_side: float = 1.0
var tolls: int = 0
var bell_swing: float = 0.0


func _init() -> void:
	signature_move = Move.TOLL   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_toller"
	hit_material = "metal"
	strike_kind = "blunt"
	heavy_blows = true
	roar_pitch = 0.76
	signature_color = Color(0.8, 0.62, 0.46)
	display_name = "THE BELL TOLLER"
	short_name = "TOLLER"
	player_potions = 3
	death_hint = "You can't outrun the toll. Dodge THROUGH the ring."
	color_normal = Color(0.3, 0.26, 0.22)
	color_enraged = Color(1.05, 0.78, 0.7)   # (these tint the painting)
	enrage_text_color = COLOR_DREAD
	aura_color = Color(0.9, 0.7, 0.54)
	head_height = 118.0
	body_center = 48.0
	spark_size = 60.0
	walk_bob_speed = 5.0
	walk_bob_height = 5.0
	combos = [
		[[Move.SWING, 0.75], [Move.UPPER, 0.35]],                       # "Ding-dong"
		[[Move.TOLL, 0.7], [Move.SWING, 0.6]],                          # "Toll, then the clapper"
		[[Move.SWING, 0.7], [Move.SWING, 0.45], [Move.SLAM, 0.55]],     # "Two swings and a slam"
		[[Move.SLAM, 0.8], [Move.TOLL, 0.4]],                           # "Slam and toll"
		[[Move.SWING, 0.65], [Move.UPPER, 0.3], [Move.TOLL, 0.5]],
	]
	enraged_combos = [
		[[Move.TOLL, 0.55], [Move.TOLL, 0.45], [Move.SWING, 0.4]],
		[[Move.SWING, 0.5], [Move.UPPER, 0.25], [Move.SWING, 0.35], [Move.SLAM, 0.45]],
	]
	chase_speed = 200.0
	rush_speed = 640.0
	rush_cooldown = 3.5
	far_combos = [
		[[Move.TOLL, 0.6]],
		[[Move.TOLL, 0.6], [Move.TOLL, 0.75]],
		[[Move.TOLL, 0.6], [RUSH, 0.4], [Move.SWING, 0.55]],              # he comes in behind the sound
		[[RUSH, 0.5], [Move.SWING, 0.55], [Move.UPPER, 0.35]],
		[[RUSH, 0.5], [Move.SLAM, 0.7]],
	]
	counter_combo = [[Move.TOLL, 0.35]]
	second_phase_name = "THE BELL TOLLER, CRACKED BELL"
	second_phase_color = Color(0.98, 0.7, 0.62)
	second_phase_aura = Color(0.95, 0.42, 0.22)
	second_phase_combos = [
		[[Move.TOLL, 0.45], [Move.TOLL, 0.35], [Move.TOLL, 0.35], [Move.SLAM, 0.45]],   # "Funeral peal"
		[[Move.SWING, 0.45], [Move.UPPER, 0.25], [Move.SWING, 0.3], [Move.UPPER, 0.25], [Move.TOLL, 0.35]],
	]


func _setup() -> void:
	swing_hitbox.damage = swing_damage
	slam_hitbox.damage = slam_damage
	slam_hitbox.unblockable = true
	hitboxes = [swing_hitbox, slam_hitbox]
	for hb in hitboxes:
		hb.hit_landed.connect(_on_hit_landed)


func _tick(delta: float) -> void:
	bell_swing = move_toward(bell_swing, 0.0, delta * 2.0)
	bell.rotation = sin(state_time * 14.0) * 0.3 * bell_swing


func _animate(delta: float) -> void:
	match state:
		State.IDLE, State.RECOVER:
			_ease_club(1.1 * swing_side, delta, 6.0)   # dragging the clapper
		State.STAGGER, State.BROKEN:
			_ease_club(2.0, delta)


func _decide() -> void:
	if not _player_alive():
		return
	var wait: float = _idle_wait()
	if state_time < wait:
		return
	var d: float = global_position.distance_to(player.global_position)
	if d <= attack_range:
		_start_combo(_pick_combo())
	else:
		_far_answer()   # far away? the toll reaches you anyway, and so does he


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	if current_move != Move.TOLL and current_windup - state_time > 0.15:
		_face_player()
	match current_move:
		Move.SWING:
			_ease_club(-swing_side * PULL * eased, delta, 16.0)
		Move.UPPER:
			_ease_club(swing_side * 1.6, delta, 20.0)
		Move.SLAM:
			_ease_club(-2.6 * eased, delta, 12.0)   # raised over his head
			visual.scale.y = lerpf(1.0, 1.08, p)
		Move.TOLL:
			_ease_club(-2.2, delta, 12.0)
			visual.rotation = lerpf(0.0, -0.2 * visual.scale.x, p)   # leans forward, bell up
	body.color = base_color.lerp(COLOR_PERIL if current_move in [Move.SLAM, Move.TOLL] else COLOR_WINDUP, p * 0.7)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		hit_started = false
		deflected_this_hit = false
		match current_move:
			Move.SWING, Move.UPPER: Sfx.play("heavy_swing")
			Move.SLAM: Sfx.play("heavy_swing", 2.0)
			Move.TOLL: _toll()


# ================= ATTACK =================
func _process_attack(_delta: float) -> void:
	var duration: float = swing_time + 0.2
	match current_move:
		Move.SWING, Move.UPPER:
			if not deflected_this_hit:
				var p: float = minf(state_time / swing_time, 1.0)
				var from: float = -swing_side * PULL if current_move == Move.SWING else swing_side * 1.6
				club_pivot.rotation = lerpf(from, -from * END / PULL, 1.0 - (1.0 - p) * (1.0 - p))
			if not hit_started:
				hit_started = true
				swing_hitbox.damage = swing_damage if current_move == Move.SWING else upper_damage
				swing_hitbox.start()
			elif state_time >= swing_time:
				swing_hitbox.stop()
		Move.SLAM:
			duration = slam_time + 0.35
			club_pivot.rotation = lerpf(-2.6, 0.3, minf(state_time / slam_time, 1.0))
			if not hit_started and state_time >= slam_time * 0.6:
				hit_started = true
				slam_hitbox.start()
				Sfx.play("slam")
				GameFeel.shockwave(get_parent(), slam_hitbox.ground_center(), Color(1.0, 0.5, 0.3, 0.8), slam_hitbox.ground_radii.x)
				if player != null and player.has_method("shake"):
					player.shake(6.0, 0.25)
				if second_phase:
					_toll(slam_hitbox.ground_center())
			elif hit_started and state_time >= slam_time + 0.1:
				slam_hitbox.stop()
		Move.TOLL:
			duration = 0.45
	if state_time >= duration:
		if current_move == Move.SWING and not deflected_this_hit:
			swing_side = -swing_side
		visual.rotation = 0.0
		visual.scale.y = 1.0
		_next_hit()


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if can_move and _player_alive():
		match state:
			State.IDLE:
				desired = _idle_footwork(move_speed * (1.2 if enraged else 1.0), move_speed * 0.5, strafe_speed)
			State.ATTACK:
				if current_move == Move.SWING and not deflected_this_hit:
					desired = Vector2.from_angle(aim_pivot.rotation) * 110.0
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


## DONG. A ring of sound rolls out from `where` (his feet by default).
func _toll(where: Vector2 = Vector2.INF) -> void:
	tolls += 1
	bell_swing = 1.0
	Sfx.play("toll", 0.0, 0.01)
	Sfx.play("slam", -7.0, 0.02)
	var ring = RING_SCENE.instantiate()
	ring.speed = ring_speed
	ring.damage = toll_damage
	ring.caster = self
	get_parent().add_child(ring)
	ring.global_position = global_position if where == Vector2.INF else where
	if player != null and player.has_method("shake"):
		player.shake(4.0, 0.3)


# ================= HOOKS =================
func _on_combo_start() -> void:
	swing_side = 1.0


func _on_windup_start() -> void:
	if current_move == Move.SLAM:
		pass   # (the PERIL warning comes from BossBase)


func _on_state_changed(new_state: State) -> void:
	if new_state != State.ATTACK and new_state != State.WINDUP:
		visual.rotation = 0.0 if new_state != State.DEAD and new_state != State.REBORN else visual.rotation
	if new_state == State.REBORN:
		for ring in get_tree().get_nodes_in_group("shock_ring"):
			ring.queue_free()


func _on_enrage() -> void:
	_toll()


func time_until_impact() -> float:
	if current_move == Move.TOLL:
		return INF
	var offset: float = slam_time * 0.6 if current_move == Move.SLAM else 0.0
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			return offset - state_time if not hit_started else INF
	return INF


func is_unblockable_move() -> bool:
	return current_move == Move.SLAM


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_hit = true
	swing_hitbox.stop()
	var was_last: bool = is_last_hit()
	_add_posture(swing_deflect_posture)
	if state == State.ATTACK and was_last:
		_change_state(State.STAGGER)


func _ease_club(rot: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	club_pivot.rotation = lerpf(club_pivot.rotation, rot, t)


func _on_second_phase() -> void:
	ring_speed *= 1.1
