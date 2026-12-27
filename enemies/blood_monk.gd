extends BossBase
## THE BLOOD MONK: a bare-fisted ascetic in a crimson shrine. FAST.
##
## HIS MOVES:
##   PALM     - a lightning jab. Comes in long CHAINS with a shifting rhythm.  Deflect each!
##   KICK     - a heavy spinning kick, slower.                                  Deflect it!
##   SWEEP    - a low leg sweep all around him, his feet glow RED.             UNBLOCKABLE: dodge!
##   DASH     - closes the gap in a blink (no hit by itself).
##   MEDITATE - stay away too long and he sits down and HEALS.
##              Hit him while he meditates: he's thrown off balance (big posture).
##
## The trick: his palm chains change tempo (slow, slow, fast-fast-fast).
## Don't deflect on a beat: watch for the white flash on his fists.
## Phase 2 "AWAKENED": longer chains, and every kick bursts blood from the floor.
enum Move { PALM, KICK, SWEEP, DASH, MEDITATE }

@export_group("Monk attacks")
@export var attack_range: float = 150.0
@export var palm_time: float = 0.09
@export var palm_damage: float = 9.0
@export var palm_deflect_posture: float = 9.0
@export var kick_time: float = 0.16
@export var kick_damage: float = 17.0
@export var kick_deflect_posture: float = 18.0
@export var sweep_time: float = 0.2
@export var sweep_damage: float = 20.0
@export var dash_time: float = 0.2
@export var dash_speed: float = 900.0
@export var meditate_time: float = 3.0
@export var meditate_heal: float = 14.0         # health per second
@export var meditate_range: float = 330.0       # you're this far away: he may meditate
@export var meditate_break_posture: float = 45.0

const COLOR_WINDUP := Color(1.0, 0.45, 0.25)
const COLOR_PERIL := Color(1.0, 0.1, 0.08)
const COLOR_CALM := Color(0.93, 0.74, 0.5)
const TINT_PERIL := Color(2.6, 0.4, 0.3)     # (the painted robe is dark: a tint has to burn)
const TINT_WINDUP := Color(2.1, 1.05, 0.6)

@onready var fist_pivot: Node2D = $AimPivot/FistPivot
@onready var palm_hitbox: Hitbox = $AimPivot/PalmHitbox
@onready var kick_hitbox: Hitbox = $AimPivot/KickHitbox
@onready var sweep_hitbox: Hitbox = $SweepHitbox
@onready var halo: Polygon2D = $Visual/Halo

var hit_started: bool = false
var deflected_this_hit: bool = false
var dash_direction: Vector2 = Vector2.ZERO
var meditations: int = 0    # how many times he sat down (tests, stats)
var healed: float = 0.0     # total health won back by meditating
var meditate_cooldown: float = 0.0
var punch_side: float = 1.0


func _init() -> void:
	signature_move = Move.DASH   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_monk"
	hit_material = "flesh"
	strike_kind = "blunt"
	heavy_blows = false
	roar_pitch = 1.02
	signature_color = Color(1.0, 0.35, 0.3)
	display_name = "THE BLOOD MONK"
	short_name = "MONK"
	player_potions = 3
	death_hint = "His palms come in chains. Watch his fists, not the rhythm."
	color_normal = Color(0.46, 0.07, 0.08)
	color_enraged = Color(1.3, 0.78, 0.7)   # (tints on the painted robe)
	enrage_text_color = Color(1.0, 0.3, 0.2)
	aura_color = Color(0.86, 0.68, 0.58)
	head_height = 100.0
	body_center = 40.0
	spark_size = 44.0
	walk_bob_speed = 13.0
	walk_bob_height = 3.0
	combos = [
		[[Move.PALM, 0.5], [Move.PALM, 0.16], [Move.PALM, 0.16], [Move.PALM, 0.16], [Move.KICK, 0.35]],   # "Hundred palms"
		[[Move.PALM, 0.55], [Move.PALM, 0.45], [Move.PALM, 0.14], [Move.PALM, 0.14]],                       # "Slow, slow, quick-quick"
		[[Move.KICK, 0.55], [Move.KICK, 0.3], [Move.SWEEP, 0.45]],                                          # "Wheel"
		[[Move.DASH, 0.35], [Move.PALM, 0.15], [Move.PALM, 0.2], [Move.SWEEP, 0.4]],                        # "Blink and sweep"
		[[Move.SWEEP, 0.55], [Move.PALM, 0.25], [Move.KICK, 0.3]],                                          # "Low, then high"
	]
	enraged_combos = [
		[[Move.PALM, 0.4], [Move.PALM, 0.13], [Move.PALM, 0.13], [Move.PALM, 0.13], [Move.PALM, 0.13], [Move.PALM, 0.13], [Move.KICK, 0.25]],
		[[Move.DASH, 0.25], [Move.KICK, 0.2], [Move.DASH, 0.15], [Move.SWEEP, 0.35]],
	]
	chase_speed = 295.0
	rush_speed = 940.0
	rush_cooldown = 1.8
	far_combos = [
		[[RUSH, 0.35], [Move.PALM, 0.4], [Move.PALM, 0.16], [Move.KICK, 0.3]],
		[[RUSH, 0.35], [Move.KICK, 0.45], [Move.SWEEP, 0.45]],
		[[RUSH, 0.3], [Move.PALM, 0.4], [Move.PALM, 0.4], [Move.PALM, 0.14], [Move.PALM, 0.14]],
	]
	counter_combo = [[Move.SWEEP, 0.3]]   # hit too often: he sweeps your legs
	second_phase_name = "THE BLOOD MONK, AWAKENED"
	second_phase_color = Color(1.45, 0.66, 0.62)
	second_phase_aura = Color(0.9, 0.36, 0.3)
	second_phase_combos = [
		[[Move.PALM, 0.35], [Move.PALM, 0.12], [Move.PALM, 0.3], [Move.PALM, 0.12], [Move.PALM, 0.12], [Move.KICK, 0.22], [Move.SWEEP, 0.3]],  # "Thousand palms"
		[[Move.DASH, 0.2], [Move.PALM, 0.12], [Move.DASH, 0.15], [Move.PALM, 0.12], [Move.KICK, 0.2]],
	]


func _setup() -> void:
	palm_hitbox.damage = palm_damage
	kick_hitbox.damage = kick_damage
	sweep_hitbox.damage = sweep_damage
	sweep_hitbox.unblockable = true
	hitboxes = [palm_hitbox, kick_hitbox, sweep_hitbox]
	for hb in hitboxes:
		hb.hit_landed.connect(_on_hit_landed)
	halo.material = GameFeel.unshaded()   # the wreath smoulders by itself
	preload("res://enemies/calm_outline.gd").calm(weapon_outlines)
	halo.visible = false


func _tick(delta: float) -> void:
	meditate_cooldown -= delta


func _animate(delta: float) -> void:
	match state:
		State.IDLE, State.RECOVER:
			_ease_fist(0.0, 14.0, delta)   # guard up, fists near the chest
		State.STAGGER, State.BROKEN:
			_ease_fist(1.6, 6.0, delta)


func _decide() -> void:
	if not _player_alive():
		return
	var wait: float = _idle_wait()
	if state_time < wait:
		return
	var d: float = global_position.distance_to(player.global_position)
	# Left alone, far away, hurt: he sits down to heal.
	if d >= meditate_range and health < max_health * 0.92 and meditate_cooldown <= 0.0 and randf() < 0.5:
		meditate_cooldown = 9.0
		_start_combo([[Move.MEDITATE, 0.4]])
	elif d <= attack_range:
		_start_combo(_pick_combo())
	elif not _far_answer() and d <= attack_range * 2.0 and state_time >= wait * 1.5:
		# Just too far for his fists: blink in and strike.
		_start_combo([[Move.DASH, 0.3], [Move.PALM, 0.16], [Move.PALM, 0.16], [Move.KICK, 0.3]])


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	match current_move:
		Move.PALM:
			_ease_fist(0.0, lerpf(14.0, 2.0, p), delta, 25.0)   # pull the fist back
		Move.KICK:
			_ease_fist(-0.9 * punch_side, 4.0, delta, 12.0)
			visual.rotation = lerpf(0.0, -0.15 * visual.scale.x, p)
		Move.SWEEP:
			visual.scale.y = lerpf(1.0, 0.8, p)   # drops low
		Move.DASH:
			visual.scale.y = lerpf(1.0, 0.9, p)
		Move.MEDITATE:
			visual.scale.y = lerpf(1.0, 0.75, p)   # sits down
	if current_move == Move.SWEEP:
		body.color = base_color.lerp(TINT_PERIL, p)
	elif current_move == Move.MEDITATE:
		body.color = base_color.lerp(COLOR_CALM, p * 0.4)
	elif current_move != Move.DASH:
		body.color = base_color.lerp(TINT_WINDUP, p * 0.7)
	if current_move in [Move.PALM, Move.KICK] and current_windup - state_time > 0.12:
		_face_player()
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		hit_started = false
		deflected_this_hit = false
		match current_move:
			Move.PALM:
				Sfx.play("enemy_swing", -4.0, 0.15)
			Move.KICK, Move.SWEEP:
				Sfx.play("enemy_swing", 0.0, 0.1)
			Move.DASH:
				Sfx.play("leap", -4.0)
				dash_direction = (player.global_position - global_position).normalized() if player != null else Vector2.DOWN
			Move.MEDITATE:
				meditations += 1
				halo.visible = true


# ================= ATTACK =================
func _process_attack(delta: float) -> void:
	var duration: float = palm_time
	match current_move:
		Move.PALM:
			duration = palm_time + 0.08
			_ease_fist(0.0, 40.0 if not deflected_this_hit else 10.0, delta, 40.0)
			if not hit_started:
				hit_started = true
				palm_hitbox.start()
			elif state_time >= palm_time:
				palm_hitbox.stop()
		Move.KICK:
			duration = kick_time + 0.12
			var p: float = minf(state_time / kick_time, 1.0)
			fist_pivot.rotation = lerpf(-0.9, 0.9, 1.0 - (1.0 - p) * (1.0 - p)) * punch_side
			fist_pivot.position.x = 30.0
			visual.rotation = lerpf(-0.15, 0.2, p) * visual.scale.x
			if not hit_started:
				hit_started = true
				kick_hitbox.start()
			elif state_time >= kick_time:
				kick_hitbox.stop()
		Move.SWEEP:
			duration = sweep_time + 0.15
			visual.rotation = sin(state_time * 40.0) * 0.12
			if not hit_started:
				hit_started = true
				sweep_hitbox.start()
				GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.25, 0.2, 0.7), sweep_hitbox.ground_radii.x)
			elif state_time >= sweep_time:
				sweep_hitbox.stop()
		Move.DASH:
			duration = dash_time
		Move.MEDITATE:
			duration = meditate_time
			var before: float = health
			health = minf(health + meditate_heal * delta, max_health)
			healed += health - before
			halo.modulate.a = 0.6 + 0.4 * sin(state_time * 5.0)
	if state_time >= duration:
		if current_move == Move.PALM:
			punch_side = -punch_side
		if current_move == Move.MEDITATE:
			halo.visible = false
		_next_hit()


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	var instant: bool = false
	if can_move and _player_alive():
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		match state:
			State.IDLE:
				desired = _idle_footwork(move_speed * (1.25 if enraged else 1.0), move_speed * 0.7, strafe_speed)
			State.ATTACK:
				if current_move == Move.DASH and state_time < dash_time:
					desired = dash_direction * dash_speed
					instant = true
				elif current_move == Move.PALM and not deflected_this_hit and state_time < palm_time:
					desired = aim * 160.0   # steps into each palm
					instant = true
	if instant:
		velocity = desired
	else:
		velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


# ================= GETTING HIT =================
## Interrupting his meditation knocks him off balance.
func receive_hit(attack: Hitbox) -> String:
	if is_meditating():
		halo.visible = false
		var result: String = super(attack)
		_add_posture(meditate_break_posture)
		if state == State.ATTACK:
			_change_state(State.STAGGER)
		return result
	return super(attack)


func is_meditating() -> bool:
	return state == State.ATTACK and current_move == Move.MEDITATE


# ================= HOOKS =================
func _on_combo_start() -> void:
	punch_side = 1.0


func _on_windup_start() -> void:
	if current_move == Move.SWEEP:
		pass   # (the PERIL warning comes from BossBase)


func _on_state_changed(new_state: State) -> void:
	if new_state != State.ATTACK:
		halo.visible = false


func _on_enrage() -> void:
	Sfx.play("slam", -2.0, 0.1)


func time_until_impact() -> float:
	if current_move in [Move.DASH, Move.MEDITATE]:
		return INF
	match state:
		State.WINDUP:
			return current_windup - state_time
		State.ATTACK:
			return 0.0 if not hit_started else INF
	return INF


func is_unblockable_move() -> bool:
	return current_move == Move.SWEEP


func _on_hit_landed(_target: Node, result: String) -> void:
	if second_phase and current_move == Move.KICK and result != "dodged":
		_blood_burst()
	if result != "deflected":
		return
	deflected_this_hit = true
	palm_hitbox.stop()
	kick_hitbox.stop()
	var was_last: bool = is_last_hit()
	_add_posture(palm_deflect_posture if current_move == Move.PALM else kick_deflect_posture)
	if state == State.ATTACK and was_last:
		_change_state(State.STAGGER)


func _ease_fist(rot: float, reach: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	fist_pivot.rotation = lerpf(fist_pivot.rotation, rot, t)
	fist_pivot.position.x = lerpf(fist_pivot.position.x, reach, t)


# ================= SECOND PHASE =================
## Awakened: he heals faster, and his kicks burst blood from the floor around you.
func _on_second_phase() -> void:
	meditate_heal *= 1.4
	attack_range *= 1.1


func _blood_burst() -> void:
	if player == null:
		return
	for i in 3:
		var a: float = randf() * TAU
		ground_strike(player.global_position + Vector2(cos(a) * 90.0, sin(a) * 50.0), 0.7 + 0.15 * i, 14.0, "blood", 55.0)
