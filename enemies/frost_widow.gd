extends BossBase
## THE FROST WIDOW: a veiled queen with an ice spear, on a frozen lake.
##
## HER TRICK - ICE ARMOR: now and then she encases herself in ice (she shines
## pale blue). While armored, your sword barely scratches her (a fifth of the
## damage). DEFLECT one of her attacks to SHATTER the ice - then punish her.
##
## HER MOVES:
##   THRUST  - a quick spear thrust.                                 Deflect it!
##   SWEEP   - a wide spear sweep.                                   Deflect it!
##   SHARDS  - throws a fan of ice shards.                           Deflect them back!
##   RING    - ice spikes burst in a RING around you, with ONE gap.  UNBLOCKABLE: walk out through the gap!
##   ARMOR   - she coats herself in ice (see above).
##   NOVA    - (enraged) the ice around HER explodes (glows red).    UNBLOCKABLE: get away or dodge!
##
## Phase 2 "WINTER'S HEART": two rings at once, and the armor comes back faster.
enum Move { THRUST, SWEEP, SHARDS, RING, ARMOR, NOVA }

const ARROW_SCENE: PackedScene = preload("res://enemies/arrow.tscn")

@export_group("Widow attacks")
@export var attack_range: float = 200.0
@export var thrust_time: float = 0.14
@export var thrust_damage: float = 18.0
@export var thrust_lunge: float = 520.0
@export var sweep_time: float = 0.16
@export var sweep_damage: float = 20.0
@export var shard_damage: float = 12.0
@export var shard_speed: float = 560.0
@export var shard_count: int = 3
@export var shard_posture: float = 14.0      # posture she loses for each shard you deflect
@export var ring_damage: float = 20.0
@export var ring_radius: float = 150.0
@export var nova_damage: float = 24.0
@export var deflect_posture: float = 16.0
@export var armor_damage_factor: float = 0.2

const COLOR_WINDUP := Color(0.72, 0.84, 0.92)
const TINT_PERIL := Color(2.2, 0.4, 0.35)     # (tints on the painted gown)
const TINT_WINDUP := Color(1.7, 1.85, 1.95)
const COLOR_PERIL := Color(1.0, 0.1, 0.08)
const ARMOR_TINT := Color(1.3, 1.6, 2.0)

@onready var spear_pivot: Node2D = $AimPivot/SpearPivot
@onready var thrust_hitbox: Hitbox = $AimPivot/ThrustHitbox
@onready var sweep_hitbox: Hitbox = $AimPivot/SweepHitbox
@onready var nova_hitbox: Hitbox = $NovaHitbox
@onready var ice_shell: Node2D = $Visual/IceShell

var armored: bool = false
var armor_cooldown: float = 6.0
var shatters: int = 0           # how many times you broke her armor (tests, stats)
var shards_thrown: int = 0
var hit_started: bool = false
var deflected_this_hit: bool = false
var swing_side: float = 1.0


func _init() -> void:
	signature_move = Move.SHARDS   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_widow"
	hit_material = "ice"
	strike_kind = "pierce"
	heavy_blows = false
	roar_pitch = 1.6
	signature_color = Color(0.6, 0.9, 1.0)
	display_name = "THE FROST WIDOW"
	short_name = "WIDOW"
	player_potions = 3
	death_hint = "Her ice armor shatters when you deflect. Then strike."
	color_normal = Color(0.62, 0.7, 0.8)
	color_enraged = Color(0.82, 0.92, 1.05)
	enrage_text_color = Color(0.6, 0.85, 1.0)
	aura_color = Color(0.7, 0.77, 0.83)
	head_height = 112.0
	body_center = 44.0
	spark_size = 48.0
	walk_bob_speed = 6.0
	walk_bob_height = 2.0
	combos = [
		[[Move.THRUST, 0.55], [Move.THRUST, 0.25], [Move.SWEEP, 0.4]],          # "Icicle"
		[[Move.SHARDS, 0.6], [Move.THRUST, 0.4]],                               # "Hail, then the spear"
		[[Move.SWEEP, 0.55], [Move.SWEEP, 0.3], [Move.THRUST, 0.3]],            # "Snowdrift"
		[[Move.RING, 0.5], [Move.SHARDS, 0.55]],                                # "Frozen cage"
		[[Move.THRUST, 0.5], [Move.SHARDS, 0.35], [Move.THRUST, 0.35]],
	]
	enraged_combos = [
		[[Move.NOVA, 0.6], [Move.SHARDS, 0.4], [Move.THRUST, 0.3]],
		[[Move.RING, 0.4], [Move.THRUST, 0.4], [Move.SWEEP, 0.25], [Move.NOVA, 0.45]],
	]
	chase_speed = 200.0
	rush_speed = 760.0
	rush_cooldown = 3.5
	far_combos = [
		[[Move.SHARDS, 0.55]],
		[[Move.RING, 0.5]],
		[[Move.RING, 0.5], [Move.SHARDS, 0.6]],
		[[Move.SHARDS, 0.5], [RUSH, 0.35], [Move.THRUST, 0.5], [Move.SWEEP, 0.4]],   # she slides in behind her shards
		[[RUSH, 0.45], [Move.SWEEP, 0.5], [Move.THRUST, 0.35]],
	]
	counter_combo = [[Move.NOVA, 0.45]]
	second_phase_name = "THE FROST WIDOW, WINTER'S HEART"
	second_phase_color = Color(0.72, 0.86, 1.08)
	second_phase_aura = Color(0.55, 0.7, 0.84)
	second_phase_combos = [
		[[Move.SHARDS, 0.4], [Move.SHARDS, 0.35], [Move.RING, 0.35], [Move.THRUST, 0.35]],   # "Blizzard"
		[[Move.THRUST, 0.4], [Move.THRUST, 0.2], [Move.THRUST, 0.2], [Move.SWEEP, 0.3], [Move.NOVA, 0.4]],
	]


func _setup() -> void:
	thrust_hitbox.damage = thrust_damage
	sweep_hitbox.damage = sweep_damage
	nova_hitbox.damage = nova_damage
	nova_hitbox.unblockable = true
	hitboxes = [thrust_hitbox, sweep_hitbox, nova_hitbox]
	for hb in hitboxes:
		hb.hit_landed.connect(_on_hit_landed)
	ice_shell.visible = false
	preload("res://enemies/calm_outline.gd").calm(weapon_outlines, 6.0)


func _tick(delta: float) -> void:
	if not armored:
		armor_cooldown -= delta
	if armored:
		ice_shell.modulate.a = 0.55 + 0.25 * sin(state_time * 4.0)


func _animate(delta: float) -> void:
	match state:
		State.IDLE, State.RECOVER:
			_ease_spear(0.25, 0.0, delta)
		State.STAGGER, State.BROKEN:
			_ease_spear(1.8, -8.0, delta)


func _decide() -> void:
	if not _player_alive():
		return
	var wait: float = _idle_wait()
	if state_time < wait:
		return
	if not armored and armor_cooldown <= 0.0:
		_start_combo([[Move.ARMOR, 0.6]])
		return
	var d: float = global_position.distance_to(player.global_position)
	if d <= attack_range:
		_start_combo(_pick_combo())
	else:
		# Out of reach: she throws, and now and then slides in after it.
		_far_answer()


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	if current_move in [Move.THRUST, Move.SWEEP, Move.SHARDS] and current_windup - state_time > 0.15:
		_face_player()
	match current_move:
		Move.THRUST:
			_ease_spear(0.0, -24.0 * eased, delta, 20.0)
		Move.SWEEP:
			_ease_spear(-swing_side * 1.5 * eased, 0.0, delta, 18.0)
		Move.SHARDS:
			_ease_spear(-0.9, -6.0, delta, 12.0)
		Move.RING, Move.ARMOR:
			_ease_spear(-1.4, 0.0, delta, 10.0)   # spear raised to the sky
		Move.NOVA:
			_ease_spear(1.5, 0.0, delta, 10.0)    # spear driven into the ice
	if current_move == Move.NOVA:
		body.color = base_color.lerp(TINT_PERIL, p)
	else:
		body.color = base_color.lerp(TINT_WINDUP, p * 0.6)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		hit_started = false
		deflected_this_hit = false
		match current_move:
			Move.THRUST: Sfx.play("thrust")
			Move.SWEEP: Sfx.play("enemy_swing")
			Move.SHARDS: _throw_shards()
			Move.RING: _ice_ring()
			Move.ARMOR: _put_on_armor()
			Move.NOVA:
				Sfx.play("slam", 0.0)
				GameFeel.shockwave(get_parent(), global_position, Color(0.7, 0.9, 1.0, 0.9), nova_hitbox.ground_radii.x)


# ================= ATTACK =================
func _process_attack(delta: float) -> void:
	var duration: float = 0.3
	match current_move:
		Move.THRUST:
			duration = thrust_time + 0.12
			_ease_spear(0.0, 26.0 if not deflected_this_hit else 0.0, delta, 30.0)
			if not hit_started:
				hit_started = true
				thrust_hitbox.start()
			elif state_time >= thrust_time:
				thrust_hitbox.stop()
		Move.SWEEP:
			duration = sweep_time + 0.12
			if not deflected_this_hit:
				spear_pivot.rotation = lerpf(-swing_side * 1.5, swing_side * 1.2, 1.0 - pow(1.0 - minf(state_time / sweep_time, 1.0), 2.0))
			if not hit_started:
				hit_started = true
				sweep_hitbox.start()
			elif state_time >= sweep_time:
				sweep_hitbox.stop()
		Move.NOVA:
			duration = 0.35
			if not hit_started:
				hit_started = true
				nova_hitbox.start()
			elif state_time >= 0.18:
				nova_hitbox.stop()
	if state_time >= duration:
		if current_move == Move.SWEEP and not deflected_this_hit:
			swing_side = -swing_side
		_next_hit()


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	var instant: bool = false
	if can_move and _player_alive():
		match state:
			State.IDLE:
				desired = _idle_footwork(move_speed * (1.2 if enraged else 1.0), move_speed, strafe_speed)
			State.ATTACK:
				if current_move == Move.THRUST and state_time < thrust_time and not deflected_this_hit:
					desired = Vector2.from_angle(aim_pivot.rotation) * thrust_lunge
					instant = true
	if instant:
		velocity = desired
	else:
		velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


# ================= ICE =================
func _throw_shards() -> void:
	Sfx.play("bow_release", -2.0)
	if player == null:
		return
	var dir: Vector2 = (player.global_position + Vector2(0, -30) - aim_pivot.global_position).normalized()
	var n: int = shard_count + (2 if second_phase else 0)
	for i in n:
		var spread: float = (i - (n - 1) * 0.5) * 0.22
		var shard = ARROW_SCENE.instantiate()
		shard.skin = "ice_shard"
		get_parent().add_child(shard)
		shard.launch(aim_pivot.global_position + dir * 24.0, dir.rotated(spread), shard_speed, shard_damage, self)
		shard.visual.modulate = Color(1.15, 1.25, 1.35)   # pale, dead ice
		shards_thrown += 1


## Called by a shard when you deflect it.
func on_arrow_deflected(_shard: Node) -> void:
	_add_posture(shard_posture)
	_shatter_armor()


## A ring of ice around you, with one gap to escape through.
func _ice_ring() -> void:
	Sfx.play("ice_form", 0.0, 0.05)
	if player == null:
		return
	var rings: Array = [ring_radius]
	if second_phase:
		rings = [ring_radius * 0.7, ring_radius * 1.4]
	var center: Vector2 = player.global_position
	for r in rings:
		var count: int = 8 if r <= ring_radius else 12
		var gap: int = randi() % count
		for i in count:
			if i == gap:
				continue
			var a: float = TAU * i / count
			ground_strike(center + Vector2(cos(a) * r, sin(a) * r * 0.55), 0.95, ring_damage, "ice", 48.0)
	# The middle is NOT safe either: stay and you're skewered.
	ground_strike(center, 1.05, ring_damage, "ice", 58.0)


func _put_on_armor() -> void:
	armored = true
	ice_shell.visible = true
	Sfx.play("ice_form", 2.0, 0.05, 0.8)


func _shatter_armor() -> void:
	if not armored:
		return
	armored = false
	shatters += 1
	armor_cooldown = 5.0 if second_phase else 8.0
	ice_shell.visible = false
	Sfx.play("ice_break", 2.0, 0.03)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -body_center), COLOR_WINDUP, 70.0)


# ================= GETTING HIT =================
func receive_hit(attack: Hitbox) -> String:
	if armored and state != State.DEAD and state != State.REBORN:
		# The ice takes most of it.
		var real: float = attack.damage
		attack.damage = real * armor_damage_factor
		var result: String = super(attack)
		attack.damage = real
		GameFeel.spark(get_parent(), global_position + Vector2(0, -body_center), COLOR_WINDUP, 26.0)
		return result
	return super(attack)


# ================= HOOKS =================
func _on_combo_start() -> void:
	swing_side = 1.0


func _on_windup_start() -> void:
	if current_move == Move.NOVA:
		pass   # (the PERIL warning comes from BossBase)


func _on_state_changed(new_state: State) -> void:
	if new_state == State.BROKEN or new_state == State.REBORN:
		_shatter_armor()


func time_until_impact() -> float:
	if current_move in [Move.SHARDS, Move.RING, Move.ARMOR]:
		return INF
	match state:
		State.WINDUP:
			return current_windup - state_time
		State.ATTACK:
			return 0.0 if not hit_started else INF
	return INF


func is_unblockable_move() -> bool:
	return current_move == Move.NOVA


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_hit = true
	thrust_hitbox.stop()
	sweep_hitbox.stop()
	_shatter_armor()
	var was_last: bool = is_last_hit()
	_add_posture(deflect_posture)
	if state == State.ATTACK and was_last:
		_change_state(State.STAGGER)


func _ease_spear(rot: float, offset: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	spear_pivot.rotation = lerpf(spear_pivot.rotation, rot, t)
	spear_pivot.position.x = lerpf(spear_pivot.position.x, offset, t)


func _on_second_phase() -> void:
	shard_speed *= 1.1
	armor_cooldown = 2.0
