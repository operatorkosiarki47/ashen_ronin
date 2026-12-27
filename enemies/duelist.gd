extends BossBase
## THE MIRROR DUELIST: a fencer who plays YOUR game. He deflects too.
##
## HIS GUARD: between attacks he stands "en garde" (his blade glows blue).
##   Swing at him then and he PARRIES you: your sword is knocked aside,
##   you stagger back... and he answers at once with a RIPOSTE (fast thrust).
##   So don't mash attack! Hit him when his guard is DOWN:
##     - right after a combo (he catches his breath, blade lowered)
##     - while he's staggered, or winding up
##
## HIS MOVES:
##   CUT    - a quick sweep.                              Deflect it!
##   LUNGE  - a short dash behind the point of his blade.  Deflect it!
##   FEINT  - looks exactly like a cut... then stops.     DON'T deflect early!
##   RIPOSTE- his answer when he parries you.             Deflect it!
##   PIERCE - looks like a lunge, but his blade glows RED with a "!!".
##            UNBLOCKABLE: dodge it! (Read the color: white = deflect, red = dodge.)
##   STEP   - (phase 2) a quick sidestep around you between hits: re-aim!
##
## Phase 2: faster, and a long "Flurry" full of feints.
enum Move { CUT, LUNGE, FEINT, RIPOSTE, PIERCE, STEP }

@export_group("Duelist attacks")
@export var attack_range: float = 190.0
@export var cut_time: float = 0.14
@export var cut_damage: float = 18.0
@export var lunge_time: float = 0.18
@export var lunge_speed: float = 650.0
@export var lunge_damage: float = 22.0
@export var riposte_damage: float = 26.0
@export var riposte_windup: float = 0.45   # time to react after he parries you
@export var riposte_windup_max: float = 0.95 # ...or as late as this (random each time)
@export var pierce_damage: float = 30.0
@export var step_time: float = 0.18
@export var step_speed: float = 650.0
@export var feint_time: float = 0.22
@export var cut_deflect_posture: float = 14.0
@export var lunge_deflect_posture: float = 18.0

const COLOR_GUARD := Color(0.68, 0.78, 0.9)
const COLOR_WINDUP := Color(1.7, 1.25, 0.9)
const COLOR_PERIL := Color(2.6, 0.4, 0.3)   # (tints multiply the dark painting)
const PULL_ANGLE: float = 1.6
const END_ANGLE: float = 1.3
const HIT_ARC: float = 0.5

@onready var weapon_pivot: Node2D = $AimPivot/WeaponPivot
@onready var blade: Polygon2D = $AimPivot/WeaponPivot/Blade
@onready var cut_hitbox: Hitbox = $AimPivot/CutHitbox
@onready var lunge_hitbox: Hitbox = $AimPivot/LungeHitbox

## HIS ANSWERS when he parries you: picked at random, so you can't just
## mash deflect the moment you recover. Read what he does!
##   - a riposte, sometimes quick, sometimes held back  (deflect it)
##   - a feint first, THEN the riposte                  (don't bite on the feint)
##   - a red PIERCE                                      (dodge it!)
## A windup of -1 means "random, between riposte_windup and riposte_windup_max".
var riposte_answers: Array = [
	[[Move.RIPOSTE, -1.0]],
	[[Move.RIPOSTE, -1.0]],
	[[Move.FEINT, 0.4], [Move.RIPOSTE, 0.32]],
	[[Move.PIERCE, 0.6]],
]
var swing_side: float = 1.0
var swing_hit_started: bool = false
var deflected_this_swing: bool = false
var parries: int = 0   # how many times he parried you (for tests and stats)
var step_direction: Vector2 = Vector2.ZERO


func _init() -> void:
	signature_move = Move.FEINT   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_duelist"
	hit_material = "flesh"
	strike_kind = "blade"
	heavy_blows = false
	roar_pitch = 1.28
	signature_color = Color(0.62, 0.7, 0.8)
	display_name = "THE MIRROR DUELIST"
	player_potions = 3
	short_name = "DUELIST"
	death_hint = "Don't swing into his guard. Strike right after his combos."
	color_normal = Color(0.17, 0.16, 0.21)
	color_stagger = Color(0.72, 0.76, 0.86)
	color_broken = Color(0.5, 0.52, 0.6)
	aura_color = Color(0.7, 0.75, 0.84)
	color_enraged = Color(0.95, 0.68, 0.66)   # (these tint the painting)
	enrage_text_color = Color(0.75, 0.8, 0.88)
	head_height = 110.0
	body_center = 40.0
	spark_size = 50.0
	broken_squash = 0.86
	walk_bob_speed = 12.0
	walk_bob_height = 3.0
	combos = [
		[[Move.LUNGE, 0.55], [Move.CUT, 0.25]],                      # "Thrust and cut"
		[[Move.FEINT, 0.5], [Move.CUT, 0.3]],                        # "Feint": fake... then the real cut
		[[Move.CUT, 0.5], [Move.CUT, 0.22], [Move.CUT, 0.22]],       # "Triple cut"
		[[Move.FEINT, 0.45], [Move.FEINT, 0.3], [Move.LUNGE, 0.35]], # "Double feint"
		[[Move.LUNGE, 0.55], [Move.PIERCE, 0.5]],                    # "True or false": white lunge, then a RED one
		[[Move.CUT, 0.45], [Move.CUT, 0.22], [Move.PIERCE, 0.6]],    # "Cut, cut, pierce"
	]
	enraged_combos = [
		[[Move.CUT, 0.4], [Move.FEINT, 0.25], [Move.CUT, 0.2], [Move.STEP, 0.1], [Move.CUT, 0.25], [Move.LUNGE, 0.3]],  # "Flurry"
		[[Move.STEP, 0.15], [Move.CUT, 0.3], [Move.STEP, 0.1], [Move.PIERCE, 0.45]],  # "Shadow fencing"
	]
	chase_speed = 285.0
	rush_speed = 900.0
	rush_cooldown = 1.6
	far_combos = [      # you can't outrun your own reflection
		[[RUSH, 0.35], [Move.CUT, 0.42], [Move.CUT, 0.24]],
		[[RUSH, 0.35], [Move.LUNGE, 0.5]],
		[[RUSH, 0.3], [Move.FEINT, 0.4], [Move.CUT, 0.3]],
		[[RUSH, 0.3], [Move.STEP, 0.15], [Move.CUT, 0.42]],
		[[RUSH, 0.4], [Move.CUT, 0.42], [Move.PIERCE, 0.6]],
	]
	counter_combo = [[Move.RIPOSTE, 0.35]]   # hit too often while recovering: instant riposte
	# ---- SECOND PHASE: "Shattered" ----
	second_phase_name = "THE MIRROR DUELIST, SHATTERED"
	second_phase_color = Color(0.7, 0.72, 0.86)
	second_phase_aura = Color(0.62, 0.7, 0.86)
	second_phase_combos = [
		[[Move.STEP, 0.1], [Move.CUT, 0.25], [Move.STEP, 0.1], [Move.CUT, 0.22], [Move.STEP, 0.1], [Move.PIERCE, 0.4]],  # "Broken mirror"
		[[Move.FEINT, 0.3], [Move.FEINT, 0.25], [Move.CUT, 0.2], [Move.FEINT, 0.2], [Move.LUNGE, 0.3], [Move.PIERCE, 0.45]],  # "Hall of mirrors"
	]


func _setup() -> void:
	cut_hitbox.damage = cut_damage
	lunge_hitbox.damage = lunge_damage
	hitboxes = [cut_hitbox, lunge_hitbox]
	for hb in hitboxes:
		hb.hit_landed.connect(_on_hit_landed)


## Is he "en garde" right now (= will he parry your swing)?
func is_guarding() -> bool:
	# Second phase: his guard comes back up a moment after his combos, too.
	return state == State.IDLE or (second_phase and state == State.RECOVER and state_time >= 0.3)


func _animate(delta: float) -> void:
	match state:
		State.IDLE:
			_ease_weapon(-0.35, 0.0, delta)   # blade raised, pointing at you
			blade.modulate = Color.WHITE.lerp(Color(1.35, 1.55, 1.85), 0.5 + 0.5 * sin(state_time * 6.0))
		State.RECOVER:
			_ease_weapon(1.4, -6.0, delta, 6.0)  # blade lowered: guard DOWN
		State.STAGGER, State.BROKEN:
			_ease_weapon(2.4, -8.0, delta)
		State.ENRAGE:
			_ease_weapon(-1.2, 0.0, delta)  # salute


func _decide() -> void:
	var wait: float = _idle_wait()
	if state_time >= wait and _player_alive():
		if global_position.distance_to(player.global_position) <= attack_range:
			_start_combo(_pick_combo())
		else:
			_far_answer()


# ================= HIS GUARD: parrying YOU =================
func receive_hit(attack: Hitbox) -> String:
	if is_guarding() and state != State.DEAD:
		_parry(attack)
		return "deflected"   # the player's sword gets knocked aside
	return super(attack)


func _parry(attack: Hitbox) -> void:
	parries += 1
	Sfx.play("deflect", 2.0)
	var toward: Vector2 = (attack.attacker.global_position - global_position).normalized()
	GameFeel.spark(get_parent(), aim_pivot.global_position + toward * 40.0, COLOR_GUARD, 40.0)
	_face_player()
	weapon_pivot.rotation = -1.6  # flick
	_start_combo(_pick_riposte())


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	match current_move:
		Move.CUT, Move.FEINT:
			# A feint looks EXACTLY like a cut. That's the point.
			_ease_weapon(lerpf(0.0, -swing_side * PULL_ANGLE, eased), 0.0, delta, 20.0)
		Move.LUNGE, Move.RIPOSTE, Move.PIERCE:
			if current_windup - state_time > 0.2:
				_face_player()
			_ease_weapon(0.0, -26.0 * eased, delta, 20.0)
		Move.STEP:
			visual.scale.y = lerpf(1.0, 0.9, p)   # crouch to spring sideways
	if current_move == Move.PIERCE:
		# The ONLY difference from a lunge: the RED glow. Learn to read it!
		body.color = base_color.lerp(COLOR_PERIL, p)
		blade.modulate = Color.WHITE.lerp(Color(2.8, 0.4, 0.3), p)
	elif current_move != Move.STEP:
		body.color = base_color.lerp(COLOR_WINDUP, p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		swing_hit_started = false
		deflected_this_swing = false
		if current_move == Move.STEP:
			_start_step()
		elif current_move != Move.FEINT:
			Sfx.play("thrust" if current_move in [Move.LUNGE, Move.RIPOSTE, Move.PIERCE] else "enemy_swing")


# ================= ATTACK =================
func _process_attack(delta: float) -> void:
	var duration: float = cut_time
	match current_move:
		Move.CUT:
			if deflected_this_swing:
				_ease_weapon(-swing_side * PULL_ANGLE * 0.7, 0.0, delta, 15.0)
			else:
				var p: float = state_time / cut_time
				weapon_pivot.rotation = lerpf(-swing_side * PULL_ANGLE, swing_side * END_ANGLE, p)
				var crossing: bool = absf(weapon_pivot.rotation) <= HIT_ARC
				if crossing and not swing_hit_started:
					swing_hit_started = true
					cut_hitbox.start()
				elif not crossing and swing_hit_started:
					cut_hitbox.stop()
		Move.FEINT:
			# A tiny twitch toward the swing... then he pulls it back. No hitbox!
			duration = feint_time
			var p: float = state_time / feint_time
			weapon_pivot.rotation = -swing_side * PULL_ANGLE * (1.0 - 0.25 * sin(p * PI))
		Move.LUNGE, Move.RIPOSTE, Move.PIERCE:
			duration = lunge_time + 0.12
			_ease_weapon(0.0, 22.0, delta, 30.0)
			if not swing_hit_started:
				swing_hit_started = true
				match current_move:
					Move.RIPOSTE: lunge_hitbox.damage = riposte_damage
					Move.PIERCE: lunge_hitbox.damage = pierce_damage
					_: lunge_hitbox.damage = lunge_damage
				lunge_hitbox.unblockable = current_move == Move.PIERCE
				lunge_hitbox.start()
			elif state_time >= lunge_time:
				lunge_hitbox.stop()
		Move.STEP:
			duration = step_time
	if state_time >= duration:
		if current_move == Move.CUT and not deflected_this_swing:
			swing_side = -swing_side
		_next_hit()


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	var instant: bool = false
	if can_move and _player_alive():
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		var speed: float = move_speed * (1.2 if enraged else 1.0)
		match state:
			State.IDLE:
				desired = _idle_footwork(speed, speed * 0.8, strafe_speed)  # circles you like a fencer
			State.ATTACK:
				if current_move in [Move.LUNGE, Move.RIPOSTE, Move.PIERCE] and state_time < lunge_time and not deflected_this_swing:
					desired = aim * lunge_speed
					instant = true
				elif current_move == Move.CUT and not deflected_this_swing:
					desired = aim * 120.0
	if state == State.ATTACK and current_move == Move.STEP:
		desired = step_direction * step_speed   # (even if he's told not to walk: it's a move)
		instant = true
	if instant:
		velocity = desired
	else:
		velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


# ================= HOOKS =================
func _on_combo_start() -> void:
	swing_side = 1.0


func _on_windup_start() -> void:
	if current_move == Move.PIERCE:
		pass   # (the PERIL warning comes from BossBase)


func _on_state_changed(_new_state: State) -> void:
	blade.modulate = Color.WHITE


func _on_enrage() -> void:
	Sfx.play("deflect", -6.0, 0.0)


func time_until_impact() -> float:
	var offset: float = 0.0
	match current_move:
		Move.CUT:
			offset = cut_time * (PULL_ANGLE - HIT_ARC) / (PULL_ANGLE + END_ANGLE)
		Move.FEINT, Move.STEP:
			return INF  # never lands!
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			return offset - state_time
	return INF


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_swing = true
	cut_hitbox.stop()
	lunge_hitbox.stop()
	if can_move:
		velocity = -Vector2.from_angle(aim_pivot.rotation) * 160.0
	var was_last_hit: bool = is_last_hit()
	_add_posture(cut_deflect_posture if current_move == Move.CUT else lunge_deflect_posture)
	if state == State.ATTACK and was_last_hit:
		_change_state(State.STAGGER)


func _ease_weapon(rot: float, offset: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	weapon_pivot.rotation = lerpf(weapon_pivot.rotation, rot, t)
	weapon_pivot.position.x = lerpf(weapon_pivot.position.x, offset, t)


## STEP: dash sideways AROUND the player (a quarter circle), so the next
## hit comes from a new angle.
func _start_step() -> void:
	Sfx.play("leap", -4.0)
	if player == null:
		step_direction = Vector2.RIGHT
		return
	var to_player: Vector2 = (player.global_position - global_position).normalized()
	step_direction = to_player.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	# Don't step into a wall: if that side is blocked, step the other way.
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + step_direction * step_speed * step_time, 33)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		step_direction = -step_direction


## One of his answers to a parry, with the riposte's timing rolled fresh.
func _pick_riposte() -> Array:
	var pool: Array = riposte_answers.duplicate()
	if enraged:
		pool.append([[Move.STEP, 0.1], [Move.RIPOSTE, 0.3]])   # slips around you first
	var answer: Array = []
	for hit in pool.pick_random():
		var windup: float = hit[1]
		if windup < 0.0:
			windup = randf_range(riposte_windup, riposte_windup_max)
		answer.append([hit[0], windup])
	return answer


func is_unblockable_move() -> bool:
	return current_move in [Move.PIERCE]


# ================= SECOND PHASE =================
## Shattered: quicker answers to your mistakes (and more red piercings),
## and his guard returns partway through his rest after a combo.
func _on_second_phase() -> void:
	riposte_windup_max = 0.75
	riposte_answers.append([[Move.PIERCE, 0.45]])
	riposte_answers.append([[Move.FEINT, 0.3], [Move.PIERCE, 0.35]])
