extends BossBase
## THE GRAVE REAPER: a tall shrouded thing with a scythe, in a candlelit crypt.
##
## HIS TRICK - THE ECHO: every REAP leaves a GHOST of the scythe hanging in
## the air. A moment later the ghost swings AGAIN, in the very same place
## and direction. Deflect the swing, then deflect its echo (or step out of it).
##
## HIS MOVES:
##   REAP     - a huge, slow scythe sweep. Long reach.                 Deflect it!
##   ECHO     - the ghost of his last reap swings again (pale green).  Deflect it, or step away!
##   SOULS    - he strikes the floor: a LINE of grasping souls marches
##              toward you, circle after circle.                       UNBLOCKABLE: step aside!
##   HARVEST  - he spins, scythe out, all around him (glows RED).       UNBLOCKABLE: dodge or run!
##   GLIDE    - he floats toward you, fast (no hit by itself).
##
## Phase 2 "UNBURIED": echoes come back TWICE, and the souls march in three lines.
enum Move { REAP, ECHO, SOULS, HARVEST, GLIDE }

@export_group("Reaper attacks")
@export var attack_range: float = 210.0
@export var reap_time: float = 0.2
@export var reap_damage: float = 22.0
@export var reap_deflect_posture: float = 20.0
@export var echo_damage: float = 16.0
@export var echo_deflect_posture: float = 16.0
@export var harvest_time: float = 0.45
@export var harvest_damage: float = 26.0
@export var souls_damage: float = 18.0
@export var souls_count: int = 6
@export var souls_spacing: float = 85.0
@export var glide_time: float = 0.35
@export var glide_speed: float = 700.0

const COLOR_WINDUP := Color(1.7, 1.95, 1.85)   # (tints on the painted shroud)
const COLOR_PERIL := Color(2.7, 0.45, 0.4)
const COLOR_GHOST := Color(0.7, 0.88, 0.8, 0.6)
const PULL: float = 1.9
const END: float = 1.5

@onready var scythe_pivot: Node2D = $AimPivot/ScythePivot
@onready var reap_hitbox: Hitbox = $AimPivot/ReapHitbox
@onready var echo_pivot: Node2D = $EchoPivot
@onready var echo_hitbox: Hitbox = $EchoPivot/EchoHitbox
@onready var echo_ghost: Node2D = $EchoPivot/Ghost
@onready var harvest_hitbox: Hitbox = $HarvestHitbox

var hit_started: bool = false
var deflected_this_hit: bool = false
var swing_side: float = 1.0
var echo_angle: float = 0.0     # where the last reap swung (its ghost swings there again)
var echo_side: float = 1.0
var echoes_swung: int = 0
var glide_direction: Vector2 = Vector2.ZERO


func _init() -> void:
	signature_move = Move.ECHO   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_reaper"
	hit_material = "bone"
	strike_kind = "blade"
	heavy_blows = true
	roar_pitch = 0.78
	signature_color = Color(0.6, 1.0, 0.85)
	display_name = "THE GRAVE REAPER"
	short_name = "REAPER"
	player_potions = 3
	death_hint = "Each reap swings twice: once for real, once as a ghost."
	color_normal = Color(0.1, 0.11, 0.12)
	color_enraged = Color(0.88, 1.06, 0.98)
	enrage_text_color = Color(0.5, 1.0, 0.8)
	aura_color = Color(0.7, 0.78, 0.74)
	head_height = 130.0
	step_sound = "none"   # (he floats)
	body_center = 50.0
	spark_size = 56.0
	walk_bob_speed = 4.0
	walk_bob_height = 4.0
	combos = [
		[[Move.REAP, 0.7], [Move.ECHO, 0.5]],                                     # "Reap and echo"
		[[Move.REAP, 0.65], [Move.REAP, 0.4], [Move.ECHO, 0.35]],                 # "Twin reap" (the echo repeats the 2nd)
		[[Move.SOULS, 0.6], [Move.REAP, 0.5], [Move.ECHO, 0.45]],                 # "Souls, then the scythe"
		[[Move.GLIDE, 0.35], [Move.REAP, 0.35], [Move.ECHO, 0.4]],                # "Glide in"
		[[Move.REAP, 0.6], [Move.ECHO, 0.4], [Move.HARVEST, 0.5]],                # "Full harvest"
	]
	enraged_combos = [
		[[Move.REAP, 0.5], [Move.REAP, 0.3], [Move.ECHO, 0.3], [Move.SOULS, 0.4]],
		[[Move.GLIDE, 0.25], [Move.HARVEST, 0.45], [Move.REAP, 0.35], [Move.ECHO, 0.35]],
	]
	chase_speed = 240.0
	rush_speed = 820.0
	rush_cooldown = 2.4
	far_combos = [
		[[Move.SOULS, 0.6]],
		[[Move.SOULS, 0.55], [RUSH, 0.3], [Move.REAP, 0.5], [Move.ECHO, 0.45]],   # he floats in behind them
		[[RUSH, 0.4], [Move.REAP, 0.5], [Move.ECHO, 0.4]],
		[[RUSH, 0.4], [Move.HARVEST, 0.6]],
	]
	counter_combo = [[Move.HARVEST, 0.4]]
	second_phase_name = "THE GRAVE REAPER, UNBURIED"
	second_phase_color = Color(0.8, 1.14, 1.0)
	second_phase_aura = Color(0.55, 0.8, 0.7)
	second_phase_combos = [
		[[Move.REAP, 0.45], [Move.ECHO, 0.35], [Move.ECHO, 0.3], [Move.REAP, 0.35], [Move.ECHO, 0.3]],   # "Choir of ghosts"
		[[Move.SOULS, 0.45], [Move.GLIDE, 0.2], [Move.HARVEST, 0.4], [Move.SOULS, 0.4]],
	]


func _setup() -> void:
	reap_hitbox.damage = reap_damage
	echo_hitbox.damage = echo_damage
	echo_hitbox.trail_color = COLOR_GHOST
	harvest_hitbox.damage = harvest_damage
	harvest_hitbox.unblockable = true
	hitboxes = [reap_hitbox, echo_hitbox, harvest_hitbox]
	for hb in hitboxes:
		hb.hit_landed.connect(_on_hit_landed)
	echo_ghost.visible = false
	preload("res://enemies/calm_outline.gd").calm(weapon_outlines, 5.0)
	echo_hitbox.attacker = echo_pivot   # deflect toward the GHOST, not him


func _animate(delta: float) -> void:
	match state:
		State.IDLE, State.RECOVER:
			_ease_scythe(0.9 * swing_side, delta, 6.0)   # scythe held low, blade trailing
		State.STAGGER, State.BROKEN:
			_ease_scythe(2.2, delta)
	if echo_ghost.visible and not (state == State.ATTACK and current_move == Move.ECHO) and not (state == State.WINDUP and current_move == Move.ECHO):
		echo_ghost.modulate.a = maxf(echo_ghost.modulate.a - delta * 0.8, 0.0)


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
		# Out of reach: souls crawl to you, or he glides in (a short way, or all of it).
		_far_answer([[[Move.GLIDE, 0.3], [Move.REAP, 0.35], [Move.ECHO, 0.4]]] if d <= 400.0 else [])


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	match current_move:
		Move.REAP:
			if current_windup - state_time > 0.15:
				_face_player()
			_ease_scythe(-swing_side * PULL * eased, delta, 18.0)
			body.color = base_color.lerp(COLOR_WINDUP, p * 0.6)
		Move.ECHO:
			# The ghost fades in where the last reap was, raised for the swing.
			echo_ghost.visible = true
			echo_ghost.modulate.a = 0.3 + 0.6 * p
			echo_ghost.rotation = -echo_side * PULL * eased
		Move.SOULS:
			_ease_scythe(-2.4, delta, 10.0)   # raised high, to strike the floor
			body.color = base_color.lerp(COLOR_PERIL, p * 0.6)
		Move.HARVEST:
			_ease_scythe(-swing_side * 2.6, delta, 10.0)
			body.color = base_color.lerp(COLOR_PERIL, p)
		Move.GLIDE:
			visual.modulate.a = lerpf(1.0, 0.6, p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		hit_started = false
		deflected_this_hit = false
		match current_move:
			Move.REAP:
				Sfx.play("heavy_swing", 0.0)
			Move.ECHO:
				Sfx.play("vanish", -2.0)
			Move.HARVEST:
				Sfx.play("heavy_swing", 2.0)
			Move.SOULS:
				_raise_souls()
			Move.GLIDE:
				glide_direction = (player.global_position - global_position).normalized() if player != null else Vector2.DOWN
				Sfx.play("vanish", -6.0)


# ================= ATTACK =================
func _process_attack(_delta: float) -> void:
	var duration: float = reap_time + 0.2
	match current_move:
		Move.REAP:
			if not deflected_this_hit:
				var p: float = minf(state_time / reap_time, 1.0)
				scythe_pivot.rotation = lerpf(-swing_side * PULL, swing_side * END, 1.0 - (1.0 - p) * (1.0 - p))
			if not hit_started:
				hit_started = true
				reap_hitbox.start()
				# Remember this swing: its ghost will repeat it.
				echo_angle = aim_pivot.rotation
				echo_side = swing_side
				echo_pivot.global_position = aim_pivot.global_position
				echo_pivot.rotation = echo_angle
			elif state_time >= reap_time:
				reap_hitbox.stop()
		Move.ECHO:
			var p: float = minf(state_time / reap_time, 1.0)
			echo_ghost.rotation = lerpf(-echo_side * PULL, echo_side * END, 1.0 - (1.0 - p) * (1.0 - p))
			if not hit_started:
				hit_started = true
				echoes_swung += 1
				echo_hitbox.start()
			elif state_time >= reap_time:
				echo_hitbox.stop()
		Move.HARVEST:
			duration = harvest_time + 0.15
			scythe_pivot.rotation += 0.6
			if not hit_started:
				hit_started = true
				harvest_hitbox.start()
			elif state_time >= harvest_time:
				harvest_hitbox.stop()
		Move.SOULS:
			duration = 0.3
			_ease_scythe(0.6, 0.016, 30.0)
		Move.GLIDE:
			duration = glide_time
	if state_time >= duration:
		if current_move == Move.REAP and not deflected_this_hit:
			swing_side = -swing_side
		if current_move == Move.GLIDE:
			visual.modulate.a = 1.0
		if current_move == Move.HARVEST:
			_face_player()
		_next_hit()


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	var instant: bool = false
	if can_move and _player_alive():
		match state:
			State.IDLE:
				desired = _idle_footwork(move_speed * (1.2 if enraged else 1.0), move_speed * 0.6, strafe_speed)
			State.ATTACK:
				if current_move == Move.GLIDE and state_time < glide_time:
					desired = glide_direction * glide_speed
					instant = true
				elif current_move == Move.HARVEST:
					desired = (player.global_position - global_position).normalized() * 120.0
	if instant:
		velocity = desired
	else:
		velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


## SOULS: a line of circles from his feet toward you, each one a beat later.
func _raise_souls() -> void:
	Sfx.play("slam", -2.0)
	if player == null:
		return
	var lines: Array = [0.0]
	if second_phase:
		lines = [0.0, -0.45, 0.45]
	var dir: Vector2 = (player.global_position - global_position).normalized()
	# (Enough of them to reach you, and one more.)
	var many: int = clampi(ceili(global_position.distance_to(player.global_position) / souls_spacing) + 1, souls_count, 12)
	for spread in lines:
		var d: Vector2 = dir.rotated(spread)
		for i in many:
			var where: Vector2 = global_position + Vector2(d.x, d.y * 0.8) * souls_spacing * (i + 1)
			ground_strike(where, 0.55 + 0.12 * i, souls_damage, "souls", 52.0)


# ================= HOOKS =================
func _on_combo_start() -> void:
	swing_side = 1.0


func _on_windup_start() -> void:
	if current_move == Move.HARVEST:
		pass   # (the PERIL warning comes from BossBase)


func _on_state_changed(new_state: State) -> void:
	if new_state != State.ATTACK and new_state != State.WINDUP:
		visual.modulate.a = 1.0
	if new_state in [State.STAGGER, State.BROKEN, State.REBORN, State.DEAD]:
		echo_ghost.visible = false
		echo_hitbox.stop()


func _on_enrage() -> void:
	Sfx.play("vanish", 2.0, 0.0)


func time_until_impact() -> float:
	if current_move in [Move.SOULS, Move.GLIDE]:
		return INF
	var offset: float = 0.0
	if current_move in [Move.REAP, Move.ECHO]:
		offset = 0.0   # the swing's wedge covers its whole arc from the first frame
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			return 0.0 if not hit_started else INF
	return INF


func is_unblockable_move() -> bool:
	return current_move == Move.HARVEST


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_hit = true
	reap_hitbox.stop()
	echo_hitbox.stop()
	if current_move == Move.ECHO:
		echo_ghost.modulate.a = 0.2   # the ghost shatters
	var was_last: bool = is_last_hit()
	_add_posture(reap_deflect_posture if current_move == Move.REAP else echo_deflect_posture)
	if state == State.ATTACK and was_last:
		_change_state(State.STAGGER)


func _ease_scythe(rot: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	scythe_pivot.rotation = lerpf(scythe_pivot.rotation, rot, t)


# ================= SECOND PHASE =================
func _on_second_phase() -> void:
	souls_count = 7
	glide_speed *= 1.15
