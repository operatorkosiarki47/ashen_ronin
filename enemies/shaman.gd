extends BossBase
## THE STORM SHAMAN: a floating mystic who fights with lightning.
##
## ORBS: slow balls of storm. DEFLECT one and it flies BACK at him, homing,
##   and hurts HIM: damage and a big chunk of posture. Reflecting his own
##   magic is the way to break his stance!
## LIGHTNING: a red circle appears under your feet and fills up... then a
##   bolt crashes down. UNBLOCKABLE: step out of the circle, or dodge.
## STORM: four circles at once around you. Find the gap!
## STAFF: get too close and he swats you with his staff. Deflect it.
## SEEKER: a slow orb that CURVES after you. Deflect it back like any orb.
## BLINK: crowd him (or hit him too often) and he may vanish in a flash and
##   reappear far away... then fire an orb at once. Chasing him is a game.
## NOVA: crowd him and the air crackles: a red ring AROUND HIM, then a burst
##   of static. UNBLOCKABLE: back off (or dodge out).
## RALLY: he can BAT a reflected orb back at you with his staff, faster!
##   Deflect it again... the rally goes on until one of you misses.
## His LIGHTNING aims where you are GOING: change direction!
##
## He drifts away from you, but slowly: chase him and he's vulnerable.
## Phase 2: faster casting, and a chain of lightning that follows you.
enum Move { ORB, TWIN, LIGHTNING, STORM, STAFF, SEEKER, BLINK, NOVA, FAN }

const ORB_SCENE: PackedScene = preload("res://enemies/orb.tscn")

@export_group("Magic")
@export var cast_range: float = 800.0
@export var staff_range: float = 140.0
@export var orb_speed: float = 420.0
@export var orb_damage: float = 20.0
@export var seeker_speed: float = 260.0
@export var blink_distance: float = 380.0   # how far from you he reappears
@export var blink_chance: float = 0.5       # crowded: chance to blink away instead of the staff
@export var nova_chance: float = 0.35        # crowded: chance of a static burst around him
@export var nova_radius: float = 165.0
@export var nova_delay: float = 0.6
@export var nova_damage: float = 22.0
## A reflected orb coming at him: chance he bats it back (and the most times per orb).
@export var return_chance: float = 0.45
@export var max_returns: int = 2
@export var strike_lead: float = 0.55        # lightning aims this much ahead of where you run
@export var strike_delay: float = 0.8
@export var strike_damage: float = 24.0
@export var cast_time: float = 0.3          # after a cast, before the next windup
@export var staff_time: float = 0.18
@export var staff_damage: float = 16.0
@export var staff_deflect_posture: float = 14.0
@export var orb_deflect_posture: float = 6.0  # a little posture just for deflecting (the real damage is the reflection)

const COLOR_CAST := Color(1.6, 1.85, 2.05)      # (tints on the painted roots)
const COLOR_STORM := Color(2.5, 0.65, 0.5)
const HOVER_HEIGHT: float = 14.0

@onready var staff: Node2D = $AimPivot/Staff
@onready var staff_gem: Polygon2D = $AimPivot/Staff/Gem
@onready var staff_hitbox: Hitbox = $AimPivot/StaffHitbox

var staff_combo: Array = [[Move.STAFF, 0.45]]
var blink_combo: Array = [[Move.BLINK, 0.3], [Move.ORB, 0.45]]
var nova_combo: Array = [[Move.NOVA, 0.25], [Move.ORB, 0.5]]
var returns: int = 0   # orbs he batted back (stats, tests)
var blinks: int = 0
var live_orbs: Array = []
var orbs_cast: int = 0
var orbs_reflected: int = 0
var hover_time: float = 0.0
var storm_timer: float = 2.0
@export var storm_interval: float = 3.2   # second phase: a bolt at you this often


func _init() -> void:
	signature_move = Move.LIGHTNING   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_shaman"
	hit_material = "flesh"
	strike_kind = "blunt"
	heavy_blows = false
	roar_pitch = 1.22
	signature_color = Color(0.75, 0.75, 1.0)
	display_name = "THE STORM SHAMAN"
	player_potions = 3
	short_name = "SHAMAN"
	death_hint = "Deflect his orbs back at him. Step out of the red circles."
	color_normal = Color(0.2, 0.18, 0.32)
	aura_color = Color(0.7, 0.76, 0.8)
	color_enraged = Color(0.86, 0.95, 1.12)
	enrage_text_color = Color(0.6, 0.8, 1.0)
	head_height = 120.0
	body_center = 50.0
	spark_size = 52.0
	broken_squash = 0.9
	walk_bob_height = 0.0   # he floats, no footsteps
	combos = [
		[[Move.ORB, 0.7]],                          # "Orb"
		[[Move.TWIN, 0.75]],                        # "Twin orbs"
		[[Move.LIGHTNING, 0.5]],                    # "Strike"
		[[Move.LIGHTNING, 0.45], [Move.ORB, 0.55]], # "Strike and orb"
		[[Move.STORM, 0.8]],                        # "Storm"
		[[Move.ORB, 0.6], [Move.ORB, 0.5]],         # "Double orb"
		[[Move.SEEKER, 0.8]],                       # "Seeker"
		[[Move.SEEKER, 0.7], [Move.LIGHTNING, 0.45]],  # "Hunt": an orb chasing you INTO a circle
		[[Move.FAN, 0.75]],                         # "Fan": five orbs in a wide fan
		[[Move.TWIN, 0.6], [Move.LIGHTNING, 0.35], [Move.LIGHTNING, 0.3]],  # "Cross-fire"
		[[Move.STORM, 0.7], [Move.ORB, 0.4]],       # "Caged": find the gap... with an orb coming
	]
	enraged_combos = [
		[[Move.LIGHTNING, 0.3], [Move.LIGHTNING, 0.3], [Move.LIGHTNING, 0.3], [Move.ORB, 0.4]],  # "Chain lightning"
		[[Move.SEEKER, 0.5], [Move.SEEKER, 0.4], [Move.STORM, 0.5]],  # "The hunt"
	]
	counter_combo = [[Move.BLINK, 0.2], [Move.ORB, 0.4]]   # breaking free: blinks away and fires
	# ---- SECOND PHASE: "Eye of the storm" ----
	second_phase_name = "THE STORM SHAMAN, EYE OF THE STORM"
	second_phase_color = Color(0.78, 0.92, 1.2)
	second_phase_aura = Color(0.6, 0.72, 0.84)
	second_phase_combos = [
		[[Move.FAN, 0.5], [Move.STORM, 0.5], [Move.FAN, 0.45]],              # "Tempest"
		[[Move.NOVA, 0.3], [Move.BLINK, 0.2], [Move.SEEKER, 0.4], [Move.SEEKER, 0.35]],  # "Hunted"
	]


func _setup() -> void:
	staff_hitbox.damage = staff_damage
	staff_hitbox.hit_landed.connect(_on_staff_landed)
	hitboxes = [staff_hitbox]
	preload("res://enemies/calm_outline.gd").calm(weapon_outlines, 3.5)


func _tick(delta: float) -> void:
	live_orbs = live_orbs.filter(func(o): return is_instance_valid(o))
	# Floating: a slow bob up and down (unless he's knocked out).
	if state != State.BROKEN and state != State.EXECUTED and state != State.DEAD:
		hover_time += delta
		visual.position.y = -HOVER_HEIGHT - sin(hover_time * 2.5) * 5.0
	staff_gem.modulate = Color.WHITE.lerp(Color(1.35, 1.42, 1.5), 0.5 + 0.5 * sin(hover_time * 5.0))
	# SECOND PHASE: the storm rages on its own: a bolt at you every few seconds.
	if second_phase and _player_alive() and not state in [State.REBORN, State.DEAD, State.BROKEN, State.EXECUTED]:
		storm_timer -= delta
		if storm_timer <= 0.0:
			storm_timer = storm_interval
			_strike_at(player.global_position + player.velocity * strike_delay * strike_lead)


func _animate(delta: float) -> void:
	var t: float = 1.0 - exp(-10.0 * delta)
	match state:
		State.IDLE, State.RECOVER:
			staff.rotation = lerpf(staff.rotation, -0.9, t)   # staff held upright
		State.STAGGER, State.BROKEN:
			staff.rotation = lerpf(staff.rotation, 1.8, t)


func _decide() -> void:
	if not _player_alive():
		return
	var wait: float = _idle_wait()
	if state_time < wait:
		return
	var d: float = global_position.distance_to(player.global_position)
	if d < staff_range:
		var roll: float = randf()
		if roll < blink_chance:
			_start_combo(blink_combo)
		elif roll < blink_chance + nova_chance:
			_start_combo(nova_combo)
		else:
			_start_combo(staff_combo)
	elif d <= cast_range:
		_start_combo(_pick_combo())


# ================= CASTING =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var t: float = 1.0 - exp(-14.0 * delta)
	if current_move == Move.BLINK:
		visual.modulate.a = 1.0 - 0.6 * p   # fading out...
	elif current_move == Move.STAFF:
		staff.rotation = lerpf(staff.rotation, -2.2, t)   # raised to swat
	else:
		staff.rotation = lerpf(staff.rotation, -1.5, t)   # raised to the sky
		if current_windup - state_time > 0.15:
			_face_player()
	var glow: Color = COLOR_STORM if current_move in [Move.LIGHTNING, Move.STORM, Move.NOVA] else COLOR_CAST
	body.color = base_color.lerp(glow, p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		_cast()


func _cast() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	match current_move:
		Move.ORB:
			_shoot_orb(aim)
		Move.TWIN:
			_shoot_orb(aim.rotated(0.18))
			_shoot_orb(aim.rotated(-0.18))
		Move.LIGHTNING:
			# Aimed where you're HEADING, not where you are.
			_strike_at(player.global_position + player.velocity * strike_delay * strike_lead)
		Move.FAN:
			for k in [-2, -1, 0, 1, 2]:
				_shoot_orb(aim.rotated(k * 0.26))
		Move.NOVA:
			# Static all around HIM: get out of the ring!
			ground_strike(global_position, nova_delay, nova_damage, "lightning", nova_radius)
			Sfx.play("thunder", -6.0)
		Move.STORM:
			# The center, plus three around it: there are gaps between them.
			var spin: float = randf() * TAU
			_strike_at(player.global_position)
			for k in 4:
				_strike_at(player.global_position + Vector2.from_angle(spin + k * TAU / 4.0) * Vector2(150.0, 90.0))
		Move.STAFF:
			staff_hitbox.start()
			Sfx.play("enemy_swing")
		Move.SEEKER:
			var orb = _shoot_orb(aim, seeker_speed)
			orb.homing_target = player
			orb.life = 6.0
			orb.visual.modulate = Color(1.12, 0.72, 1.08)   # a sick violet: it follows you
		Move.BLINK:
			_blink()


func _shoot_orb(direction: Vector2, speed: float = -1.0) -> Node:
	var orb = ORB_SCENE.instantiate()
	get_parent().add_child(orb)
	orb.launch(aim_pivot.global_position + direction * 30.0, direction, orb_speed if speed < 0.0 else speed, orb_damage, self)
	live_orbs.append(orb)
	orbs_cast += 1
	Sfx.play("orb", -2.0)
	return orb


func _strike_at(where: Vector2) -> void:
	ground_strike(where, strike_delay, strike_damage, "lightning")


func _process_attack(delta: float) -> void:
	if current_move == Move.STAFF:
		var p: float = minf(state_time / staff_time, 1.0)
		staff.rotation = lerpf(-2.2, 1.2, p)
		if state_time >= staff_time:
			_next_hit()
	else:
		staff.rotation = lerpf(staff.rotation, -0.6, 1.0 - exp(-10.0 * delta))
		if state_time >= cast_time:
			_next_hit()


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if can_move and _player_alive() and state == State.IDLE:
		var speed: float = move_speed * (1.2 if enraged else 1.0)
		desired = _idle_footwork(speed, speed, strafe_speed)
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()


# ================= REFLECTIONS =================
## An orb tells us the player deflected it (it's coming back now!).
func on_orb_reflected(_orb: Node) -> void:
	orbs_reflected += 1
	_add_posture(orb_deflect_posture)


func _on_staff_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	staff_hitbox.stop()
	if can_move:
		velocity = -Vector2.from_angle(aim_pivot.rotation) * 180.0
	_add_posture(staff_deflect_posture)
	if state == State.ATTACK and is_last_hit():
		_change_state(State.STAGGER)


func _on_enrage() -> void:
	Sfx.play("thunder", 2.0, 0.0)
	_strike_at(global_position + Vector2(-180, 60))
	_strike_at(global_position + Vector2(180, 60))


## Seconds until the next orb or bolt reaches the player.
func time_until_impact() -> float:
	if player == null:
		return INF
	var chest: Vector2 = player.global_position + Vector2(0, -30)
	var best: float = INF
	for orb in live_orbs:
		if is_instance_valid(orb) and not orb.reflected:
			best = minf(best, orb.time_to_reach(chest))
	best = minf(best, next_strike_time())
	if state == State.WINDUP:
		var left: float = current_windup - state_time
		match current_move:
			Move.ORB, Move.TWIN, Move.SEEKER:
				var speed: float = seeker_speed if current_move == Move.SEEKER else orb_speed
				best = minf(best, left + maxf(aim_pivot.global_position.distance_to(chest) - 58.0, 0.0) / speed)
			Move.LIGHTNING, Move.STORM:
				best = minf(best, left + strike_delay)
			Move.STAFF:
				best = minf(best, left)   # the staff hurts from the start of the swing
	return best


## BLINK: vanish in a flash and reappear about blink_distance away from the
## player, somewhere he can see you from (no walls in between).
func _blink() -> void:
	var from: Vector2 = global_position
	var target: Vector2 = from
	var space := get_world_2d().direct_space_state
	var center: Vector2 = player.global_position if player != null else from
	var start_angle: float = randf() * TAU
	for k in 12:
		var spot: Vector2 = center + Vector2.from_angle(start_angle + k * TAU / 12.0) * blink_distance
		var query := PhysicsRayQueryParameters2D.create(center, spot + (spot - center).normalized() * 40.0, 1)
		if space.intersect_ray(query).is_empty():
			target = spot
			break
	GameFeel.spark(get_parent(), from + Vector2(0, -body_center), Color(0.78, 0.84, 0.9), 60.0)
	global_position = _safe_spot(target)
	velocity = Vector2.ZERO
	visual.modulate.a = 1.0
	GameFeel.spark(get_parent(), target + Vector2(0, -body_center), Color(0.78, 0.84, 0.9), 60.0)
	Sfx.play("vanish", -2.0)
	blinks += 1
	_face_player()


## If he's interrupted mid-blink, don't leave him half-transparent.
func _on_state_changed(_new_state: State) -> void:
	visual.modulate.a = 1.0


## RALLY: a reflected orb is about to hit him. Maybe he bats it back.
func try_bat_orb(orb: Node) -> bool:
	if state in [State.STAGGER, State.BROKEN, State.EXECUTED, State.DEAD, State.ENRAGE]:
		return false
	if orb.returns >= max_returns or not _player_alive():
		return false
	if randf() >= return_chance + (0.2 if enraged else 0.0):
		return false
	returns += 1
	orb.bat_back(player)
	_face_player()
	staff.rotation = -2.2
	create_tween().tween_property(staff, "rotation", 1.0, 0.12)
	Sfx.play("deflect", 2.0)
	GameFeel.spark(get_parent(), orb.global_position, Color(0.8, 0.66, 0.86), 44.0)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -text_height() - 20), "RETURNED!", Color(0.8, 0.66, 0.86), 22)
	return true


# ================= SECOND PHASE =================
## Eye of the storm: he bats your orbs back more often (and longer rallies),
## and lightning falls on you by itself every few seconds.
func _on_second_phase() -> void:
	return_chance = 0.6
	max_returns = 3
	storm_timer = 2.0
