extends BossBase
## THE STONE RHINO: a living boulder with a horn. Use the ARENA against it.
##
## CHARGE: a red "!!", it paws the ground... then THUNDERS straight at you.
##   UNBLOCKABLE: dodge it! It runs until it's well past you and skids to
##   a stop... unless a WALL or PILLAR is in the way. Then it CRASHES:
##   DAZED for a long moment, and the crash costs it a lot of posture.
##   So: stand in front of a pillar, and dodge aside at the last moment!
## GORE: a quick horn toss up close.                  Deflect it!
## STOMP: it rears up and stomps, a shockwave all around. Deflect it!
## THROW: it scoops up a ROCK and hurls it at you.    Deflect it (posture!)
## RUBBLE: a crash shakes rocks loose from above: red circles around it.
##   Rushing in to punish? Mind where you stand!
## QUAKE: it rears up and slams the floor: three lines of rubble burst out
##   toward you. UNBLOCKABLE: step or dodge between the lines.
## Its charge STEERS after you: dodge at the LAST moment, not early.
## Pillars CRACK when it crashes into them... and shatter the second time.
##
## Very tanky; your sword barely dents its posture. Crashes and deflects do.
## Phase 2: STAMPEDE, three charges in a row.
enum Move { CHARGE, GORE, STOMP, THROW, QUAKE }

@export_group("Rhino attacks")
@export var attack_range: float = 200.0
@export var charge_range: float = 900.0
@export var charge_speed: float = 820.0
@export var charge_overshoot: float = 260.0   # keeps running this far past where you stood
@export var charge_damage: float = 35.0
@export var crash_posture: float = 55.0        # running into a wall hurts its posture...
@export var crash_damage: float = 20.0         # ...and its health
@export var daze_time: float = 1.6             # stunned this long after a crash
@export var gore_time: float = 0.22
@export var gore_damage: float = 26.0
@export var stomp_drop: float = 0.1
@export var stomp_time: float = 0.45
@export var stomp_damage: float = 30.0
@export var gore_deflect_posture: float = 16.0
@export var stomp_deflect_posture: float = 24.0
@export var rock_speed: float = 600.0
@export var rock_damage: float = 24.0
@export var rock_deflect_posture: float = 22.0
@export var rubble_count: int = 3
@export var rubble_delay: float = 0.9
@export var rubble_damage: float = 18.0
@export var charge_turn_rate: float = 1.1   # radians per second it steers toward you mid-charge
@export var quake_damage: float = 22.0
@export var quake_lines: int = 3
@export var quake_length: int = 5           # rubble circles per line

const COLOR_WINDUP := Color(1.7, 1.25, 0.9)   # (tints multiply the dark painting)
const COLOR_DREAD := Color(0.86, 0.16, 0.12)   # (words)
const COLOR_PERIL := Color(2.6, 0.4, 0.3)
const GORE_REACH: float = 18.0   # the horn thrusts this far forward as it tosses
const WORLD_MASK: int = 33   # walls, pillars and pits
const ROCK_SCENE: PackedScene = preload("res://enemies/arrow.tscn")

@onready var horn: Node2D = $AimPivot/Horn
@onready var charge_hitbox: Hitbox = $AimPivot/ChargeHitbox
@onready var gore_hitbox: Hitbox = $AimPivot/GoreHitbox
@onready var stomp_hitbox: Hitbox = $StompHitbox

var ranged_combos: Array = [
	[[Move.CHARGE, 0.9]],
	[[Move.THROW, 0.7]],
	[[Move.THROW, 0.65], [Move.CHARGE, 0.6]],   # the rock first, then the charge right behind it
	[[Move.QUAKE, 0.75], [Move.CHARGE, 0.55]],  # rubble lines to herd you... then the charge
	[[Move.THROW, 0.6], [Move.THROW, 0.45]],    # two rocks
]
var live_rocks: Array = []
var rocks_thrown: int = 0
var charge_direction: Vector2 = Vector2.ZERO
var charge_left: float = 0.0        # distance still to run
var skidding: bool = false
var swing_hit_started: bool = false
var deflected_this_swing: bool = false
var crashes: int = 0
var normal_mask: int = 9


func _init() -> void:
	signature_move = Move.STOMP   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_rhino"
	hit_material = "stone"
	strike_kind = "blunt"
	heavy_blows = true
	roar_pitch = 0.68
	signature_color = Color(0.8, 0.62, 0.46)
	display_name = "THE STONE RHINO"
	player_potions = 3
	short_name = "RHINO"
	death_hint = "Dodge its charge in front of a pillar: let it crash."
	color_normal = Color(0.42, 0.4, 0.38)
	aura_color = Color(0.9, 0.7, 0.54)
	color_enraged = Color(1.05, 0.78, 0.7)   # (these tint the painting)
	color_broken = Color(0.5, 0.48, 0.5)
	enrage_text_color = COLOR_DREAD
	head_height = 140.0
	body_center = 50.0
	spark_size = 70.0
	broken_squash = 0.9
	broken_wobble = 0.04
	enrage_tremble = 3.0
	walk_bob_speed = 7.0
	walk_bob_height = 3.0
	combos = [
		[[Move.CHARGE, 0.9]],                                     # "Charge"
		[[Move.GORE, 0.6], [Move.GORE, 0.35], [Move.STOMP, 0.6]], # "Toss and stomp"
		[[Move.STOMP, 0.75], [Move.CHARGE, 0.6]],                 # "Stomp, then run"
		[[Move.GORE, 0.5], [Move.CHARGE, 0.7]],                   # "Gore and charge"
		[[Move.QUAKE, 0.8]],                                      # "Quake"
		[[Move.GORE, 0.45], [Move.STOMP, 0.4], [Move.QUAKE, 0.5]], # "Rampage"
	]
	enraged_combos = [
		[[Move.CHARGE, 0.7], [Move.CHARGE, 0.5], [Move.CHARGE, 0.5]],  # "Stampede"
		[[Move.QUAKE, 0.55], [Move.QUAKE, 0.45], [Move.CHARGE, 0.5]],  # "Earthbreaker"
	]
	counter_combo = [[Move.GORE, 0.3]]   # breaking free: a quick horn toss
	# ---- SECOND PHASE: "Molten core" ----
	second_phase_name = "THE STONE RHINO, MOLTEN CORE"
	second_phase_color = Color(0.98, 0.7, 0.62)
	second_phase_aura = Color(0.95, 0.42, 0.22)
	second_phase_combos = [
		[[Move.CHARGE, 0.55], [Move.QUAKE, 0.4], [Move.CHARGE, 0.45], [Move.CHARGE, 0.45]],  # "Avalanche"
		[[Move.THROW, 0.4], [Move.THROW, 0.35], [Move.THROW, 0.35], [Move.CHARGE, 0.5]],    # "Rockfall"
	]


func _setup() -> void:
	normal_mask = collision_mask
	charge_hitbox.damage = charge_damage
	charge_hitbox.unblockable = true
	gore_hitbox.damage = gore_damage
	stomp_hitbox.damage = stomp_damage
	hitboxes = [charge_hitbox, gore_hitbox, stomp_hitbox]
	for hb in [gore_hitbox, stomp_hitbox]:
		hb.hit_landed.connect(_on_hit_landed)


func _animate(delta: float) -> void:
	var t: float = 1.0 - exp(-10.0 * delta)
	match state:
		State.IDLE, State.RECOVER:
			horn.position.x = lerpf(horn.position.x, 0.0, t)
			horn.rotation = lerpf(horn.rotation, 0.0, t)
		State.STAGGER:
			# Dazed after a crash: little stars spin over its head.
			if stagger_length > stagger_time and fmod(state_time, 0.5) < delta:
				GameFeel.floating_text(get_parent(), global_position + Vector2(randf_range(-30, 30), -120), "*", Color(0.75, 0.71, 0.64), 26)
			visual.rotation = sin(state_time * 6.0) * 0.05 if stagger_length > stagger_time else 0.0


func _decide() -> void:
	var wait: float = _idle_wait()
	if state_time >= wait and _player_alive():
		var d: float = global_position.distance_to(player.global_position)
		if d <= attack_range:
			_start_combo(_pick_combo())
		elif d <= charge_range:
			_start_combo(_choose(ranged_combos))


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var t: float = 1.0 - exp(-14.0 * delta)
	match current_move:
		Move.CHARGE:
			# Pawing the ground, head down. Keeps aiming until the last moment.
			if current_windup - state_time > 0.25:
				_face_player()
			horn.position.x = lerpf(horn.position.x, -12.0, t)
			visual.position.x = sin(state_time * 40.0) * 2.0
			body.color = base_color.lerp(COLOR_PERIL, p)
		Move.GORE:
			horn.position.x = lerpf(horn.position.x, -16.0, t)
			horn.rotation = lerpf(horn.rotation, 0.5, t)
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.STOMP, Move.QUAKE:
			visual.scale.y = lerpf(1.0, 1.15 if current_move == Move.STOMP else 1.25, p)   # rearing up
			if current_move == Move.QUAKE:
				body.color = base_color.lerp(COLOR_PERIL, p)   # red: unblockable
				if current_windup - state_time > 0.2:
					_face_player()
			else:
				body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.THROW:
			# Head down, scooping up a rock... keeps aiming until the end.
			if current_windup - state_time > 0.15:
				_face_player()
			horn.position.x = lerpf(horn.position.x, -18.0, t)
			horn.rotation = lerpf(horn.rotation, 0.7, t)
			body.color = base_color.lerp(COLOR_WINDUP, p)
	if state_time >= current_windup:
		visual.position.x = 0.0
		_change_state(State.ATTACK)
		swing_hit_started = false
		deflected_this_swing = false
		if current_move == Move.CHARGE:
			_start_charge()
		elif current_move == Move.THROW:
			_throw_rock()
		else:
			Sfx.play("heavy_swing")


func _start_charge() -> void:
	charge_direction = Vector2.from_angle(aim_pivot.rotation)
	var to_player: float = global_position.distance_to(player.global_position) if player != null else 300.0
	charge_left = to_player + charge_overshoot
	skidding = false
	collision_mask = WORLD_MASK   # runs THROUGH the player (the horn hurts, the body doesn't block)
	charge_hitbox.start()
	Sfx.play("thrust", 3.0, 0.0)


# ================= ATTACK =================
func _process_attack(delta: float) -> void:
	var t: float = 1.0 - exp(-20.0 * delta)
	match current_move:
		Move.CHARGE:
			horn.position.x = lerpf(horn.position.x, 10.0, t)
			if skidding and velocity.length() < 20.0:
				_end_charge()
				_next_hit()
		Move.GORE:
			var p: float = minf(state_time / gore_time, 1.0)
			if not deflected_this_swing:
				horn.position.x = lerpf(-16.0, GORE_REACH, p)
				horn.rotation = lerpf(0.5, -0.9, p)
				if p >= 0.3 and not swing_hit_started:
					swing_hit_started = true
					gore_hitbox.start()
				elif p >= 0.75:
					gore_hitbox.stop()
			if state_time >= gore_time + 0.15:
				_next_hit()
		Move.STOMP:
			visual.scale.y = lerpf(1.15, 0.92, minf(state_time / stomp_drop, 1.0))
			if state_time >= stomp_drop and not swing_hit_started:
				swing_hit_started = true
				stomp_hitbox.start()
				Sfx.play("slam")
				GameFeel.shockwave(get_parent(), stomp_hitbox.ground_center(), Color(0.85, 0.75, 0.6, 0.9), stomp_hitbox.ground_radii.x, stomp_hitbox.ground_radii.y / stomp_hitbox.ground_radii.x)   # exactly the area that hurts
				if player != null:
					player.shake(8.0, 0.25)
			elif swing_hit_started and state_time >= stomp_drop + 0.1:
				stomp_hitbox.stop()
			if state_time >= stomp_time:
				_next_hit()
		Move.THROW:
			horn.position.x = lerpf(horn.position.x, 10.0, t)
			horn.rotation = lerpf(horn.rotation, -0.6, t)
			if state_time >= 0.3:
				_next_hit()
		Move.QUAKE:
			visual.scale.y = lerpf(1.25, 0.9, minf(state_time / stomp_drop, 1.0))
			if state_time >= stomp_drop and not swing_hit_started:
				swing_hit_started = true
				_quake()
			if state_time >= stomp_time:
				_next_hit()


func _end_charge() -> void:
	collision_mask = normal_mask
	charge_hitbox.stop()


## Ran into a wall or a pillar at full speed!
func _crash() -> void:
	crashes += 1
	_end_charge()
	velocity = -charge_direction * 120.0
	Sfx.play("slam", 4.0, 0.0)
	GameFeel.shockwave(get_parent(), global_position + charge_direction * 50.0, Color(0.9, 0.8, 0.6, 0.9), 140.0)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -text_height() - 20), "CRASH!", Color(0.84, 0.72, 0.58), 30)
	# A pillar it hit cracks... the second crash shatters it.
	var hit = get_last_slide_collision().get_collider() if get_slide_collision_count() > 0 else null
	if hit != null and hit.has_method("crack"):
		hit.crack()
	# RUBBLE: rocks shaken loose fall around the crash.
	var spin: float = randf() * TAU
	for k in rubble_count:
		var spot: Vector2 = global_position + Vector2.from_angle(spin + k * TAU / rubble_count) * Vector2(170.0, 110.0)
		ground_strike(spot, rubble_delay + 0.15 * k, rubble_damage, "rubble", 65.0)
	if player != null:
		player.shake(12.0, 0.4)
	health -= crash_damage
	if health <= 0.0:
		_die()
		return
	_add_posture(crash_posture)
	if state != State.BROKEN:
		_change_state(State.STAGGER)
		stagger_length = daze_time   # DAZED: a long stagger
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -text_height() - 50), "DAZED", Color(0.84, 0.81, 0.75), 22)
	if not enraged and health <= max_health * 0.5:
		enrage_pending = true


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if state == State.ATTACK and current_move == Move.CHARGE:
		if not skidding:
			# It STEERS toward you while you're still ahead of it: dodge late!
			if player != null:
				var to_player: Vector2 = player.global_position - global_position
				if to_player.dot(charge_direction) > 70.0:
					var max_turn: float = charge_turn_rate * (1.5 if enraged else 1.0) * delta
					var turn: float = clampf(charge_direction.angle_to(to_player), -max_turn, max_turn)
					charge_direction = charge_direction.rotated(turn)
					aim_pivot.rotation = charge_direction.angle()
			velocity = charge_direction * charge_speed
			charge_left -= charge_speed * delta
			if charge_left <= 0.0:
				skidding = true
				charge_hitbox.stop()
		else:
			velocity = velocity.move_toward(Vector2.ZERO, 2400.0 * delta)
		move_and_slide()
		if not skidding and get_slide_collision_count() > 0:
			_crash()
		return
	if can_move and _player_alive():
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		var speed: float = move_speed * (1.25 if enraged else 1.0)
		match state:
			State.IDLE:
				desired = _idle_footwork(speed, speed * 0.5, strafe_speed)
			State.ATTACK:
				if current_move == Move.GORE and not deflected_this_swing:
					desired = aim * 160.0
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


# ================= HOOKS =================
func _on_state_changed(_new_state: State) -> void:
	if collision_mask != normal_mask:
		_end_charge()   # interrupted mid-charge (stance break...): solid again


func _on_enrage() -> void:
	Sfx.play("slam", -1.0, 0.0)
	if player != null:
		player.shake(10.0, enrage_time * 0.7)


func time_until_impact() -> float:
	var offset: float = 0.0
	match current_move:
		Move.CHARGE:
			if player != null:
				offset = maxf(global_position.distance_to(player.global_position) - 90.0, 0.0) / charge_speed
		Move.GORE:
			offset = gore_time * 0.3
		Move.STOMP:
			offset = stomp_drop
		Move.THROW:
			if player != null:
				offset = maxf(aim_pivot.global_position.distance_to(player.global_position + Vector2(0, -30)) - 50.0, 0.0) / rock_speed
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			if current_move == Move.CHARGE:
				return offset if charge_hitbox.active else INF
			if current_move == Move.THROW:
				return _rock_time()
			return offset - state_time
	return INF


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_swing = true
	gore_hitbox.stop()
	stomp_hitbox.stop()
	var was_last_hit: bool = is_last_hit()
	_add_posture(stomp_deflect_posture if current_move == Move.STOMP else gore_deflect_posture)
	if state == State.ATTACK and was_last_hit:
		_change_state(State.STAGGER)


# ================= ROCKS =================
func _throw_rock() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var rock = ROCK_SCENE.instantiate()
	rock.skin = "tomb_chunk"   # flies, deflects and hits like an arrow, but it is a piece of a grave
	get_parent().add_child(rock)
	rock.launch(aim_pivot.global_position + aim * 40.0, aim, rock_speed, rock_damage, self)
	live_rocks.append(rock)
	rocks_thrown += 1
	Sfx.play("heavy_swing")


## A rock tells us it was deflected (rocks are arrows underneath).
func on_arrow_deflected(_rock: Node) -> void:
	_add_posture(rock_deflect_posture)


func _rock_time() -> float:
	var best: float = INF
	if player == null:
		return best
	var chest: Vector2 = player.global_position + Vector2(0, -30)
	for rock in live_rocks:
		if is_instance_valid(rock):
			best = minf(best, rock.time_to_reach(chest))
	return best


func is_unblockable_move() -> bool:
	return current_move in [Move.CHARGE, Move.QUAKE]


## QUAKE: lines of rubble burst out of the floor toward you, one after
## another (a fan of lines: step or dodge into a gap between them).
func _quake() -> void:
	Sfx.play("slam", 3.0)
	GameFeel.shockwave(get_parent(), global_position, Color(0.9, 0.7, 0.5, 0.9), 90.0)
	if player != null:
		player.shake(10.0, 0.3)
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var spread: float = 0.5
	for line in quake_lines:
		var angle: float = (line - (quake_lines - 1) * 0.5) * spread
		var dir: Vector2 = aim.rotated(angle)
		for i in quake_length:
			var spot: Vector2 = global_position + dir * (110.0 + i * 85.0)
			ground_strike(spot, 0.3 + i * 0.12, quake_damage, "rubble", 55.0)


# ================= SECOND PHASE =================
## Molten core: steers its charge harder, shakes off crashes faster, and
## every crash brings down more rubble.
func _on_second_phase() -> void:
	charge_turn_rate *= 1.4
	daze_time = 1.2
	rubble_count = 5


## The horn always grows out of his NOSE, wherever he aims: only the picture
## is moved (the hit areas stay on the aim).
const NOSE := Vector2(58, 0)   # from the aim pivot, looking right

func _process(_delta: float) -> void:
	var side: float = -1.0 if visual.scale.x < 0.0 else 1.0
	var off: Vector2 = Vector2(NOSE.x * side, 0).rotated(-aim_pivot.rotation) - NOSE
	off = off.rotated(-horn.rotation)
	for c in horn.get_children():
		if c is Node2D:
			c.position = off
