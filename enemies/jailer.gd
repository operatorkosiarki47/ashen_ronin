extends BossBase
## THE HOOK JAILER: a huge jailer with a hooked chain. Distance won't save you.
##
## HOOK: a red "!!", then he flings the hook straight at you, far across
##   the arena. UNBLOCKABLE: dodge it (or sidestep). If it catches you,
##   he YANKS you right up to him... and follows with a SLAM. Deflect that!
##   If the hook MISSES, he has to reel it back in: he's open. Punish him!
## LASH: the chain cracks out like a whip, long reach.   Deflect it!
## SWEEP: he whirls the chain overhead, then sweeps it all around him.
##   Hits everywhere in a big circle: deflect it (face him!) or get away.
## SLAM: a heavy two-handed blow up close.               Deflect it!
## CHAIN SLAM: he raises the chain high and smashes it down in a LINE
##   toward you: red circles, one after another. UNBLOCKABLE: sidestep!
## Phase 2: RE-HOOK, if you dodge the hook, he throws it AGAIN at once.
##
## Phase 2: "Chain gang", hook, slam, sweep, hook, slam.
enum Move { HOOK, LASH, SWEEP, SLAM, CHAIN_SLAM }

@export_group("Jailer attacks")
@export var attack_range: float = 320.0      # lash reach: close enough for chain combos
@export var hook_range: float = 560.0
@export var hook_out_time: float = 0.3
@export var hook_back_time: float = 0.35
@export var hook_damage: float = 12.0
@export var pull_time: float = 0.22
@export var pull_stop_distance: float = 105.0
@export var lash_reach: float = 300.0
@export var lash_time: float = 0.14
@export var lash_damage: float = 20.0
@export var sweep_radius: float = 230.0
@export var sweep_damage: float = 26.0
@export var slam_drop: float = 0.09
@export var slam_time: float = 0.45
@export var slam_damage: float = 32.0
@export var lash_deflect_posture: float = 16.0
@export var sweep_deflect_posture: float = 20.0
@export var slam_deflect_posture: float = 24.0
@export var chain_slam_count: int = 4        # circles in the line
@export var chain_slam_spacing: float = 140.0   # the most space between circles
@export var chain_slam_delay: float = 0.35    # until the first circle strikes
@export var chain_slam_damage: float = 24.0
@export var rehook_windup: float = 0.35       # phase 2: the second hook comes this fast

const COLOR_WINDUP := Color(1.7, 1.25, 0.9)   # (tints multiply the dark painting)
const COLOR_DREAD := Color(0.86, 0.16, 0.12)   # (words)
const COLOR_PERIL := Color(2.6, 0.4, 0.3)
const CHAIN_BASE: float = 24.0   # where the chain leaves his hand

@onready var chain: Line2D = $AimPivot/Chain
@onready var hook_tip: Node2D = $AimPivot/HookTip
@onready var spin: Node2D = $Spin
@onready var hook_hitbox: Hitbox = $AimPivot/HookHitbox
@onready var lash_hitbox: Hitbox = $AimPivot/LashHitbox
@onready var slam_hitbox: Hitbox = $AimPivot/SlamHitbox
@onready var sweep_hitbox: Hitbox = $SweepHitbox
@onready var fist: Node2D = $AimPivot/Fist

var ranged_combos: Array = [
	[[Move.HOOK, 0.75], [Move.SLAM, 0.3]],
	[[Move.CHAIN_SLAM, 0.7]],
]
var rehooked: bool = false         # this combo already got its second hook
var chain_slams: int = 0
var tip: float = CHAIN_BASE        # how far out the chain currently reaches
var hook_reach: float = 0.0        # this throw's max distance (stops at walls)
var caught: bool = false           # did the hook catch the player?
var hooks_thrown: int = 0
var catches: int = 0
var swing_hit_started: bool = false
var deflected_this_swing: bool = false


func _init() -> void:
	signature_move = Move.CHAIN_SLAM   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_jailer"
	hit_material = "flesh"
	strike_kind = "pierce"
	heavy_blows = true
	roar_pitch = 0.95
	signature_color = Color(0.8, 0.62, 0.46)
	display_name = "THE HOOK JAILER"
	player_potions = 3
	short_name = "JAILER"
	death_hint = "Dodge the hook, then punish him while he reels it in."
	color_normal = Color(0.3, 0.24, 0.2)
	aura_color = Color(0.9, 0.7, 0.54)
	color_enraged = Color(1.05, 0.78, 0.7)   # (these tint the painting)
	enrage_text_color = COLOR_DREAD
	head_height = 150.0
	body_center = 64.0
	spark_size = 64.0
	walk_bob_speed = 8.0
	walk_bob_height = 4.0
	combos = [
		[[Move.LASH, 0.6], [Move.LASH, 0.35], [Move.SWEEP, 0.75]],  # "Whip and whirl"
		[[Move.HOOK, 0.75], [Move.SLAM, 0.3]],                      # "Drag"
		[[Move.SWEEP, 0.85], [Move.LASH, 0.4]],                     # "Whirl and whip"
		[[Move.LASH, 0.55], [Move.HOOK, 0.6], [Move.SLAM, 0.3]],    # "Crack and drag"
		[[Move.CHAIN_SLAM, 0.7], [Move.LASH, 0.4]],                 # "Smash and crack"
	]
	enraged_combos = [
		[[Move.HOOK, 0.6], [Move.SLAM, 0.25], [Move.SWEEP, 0.5], [Move.HOOK, 0.5], [Move.SLAM, 0.25]],  # "Chain gang"
	]
	chase_speed = 190.0
	rush_speed = 640.0
	far_combos = [
		[[Move.CHAIN_SLAM, 0.7]],
		[[Move.CHAIN_SLAM, 0.65], [Move.CHAIN_SLAM, 0.5]],
		[[RUSH, 0.5], [Move.LASH, 0.5], [Move.LASH, 0.35]],
		[[RUSH, 0.45], [Move.HOOK, 0.65], [Move.SLAM, 0.3]],
	]
	counter_combo = [[Move.SLAM, 0.3]]   # breaking free: a quick slam
	# ---- SECOND PHASE: "Warden of the pit" ----
	second_phase_name = "THE HOOK JAILER, WARDEN OF THE PIT"
	second_phase_color = Color(0.98, 0.7, 0.62)
	second_phase_aura = Color(0.95, 0.42, 0.22)
	second_phase_combos = [
		[[Move.HOOK, 0.5], [Move.SWEEP, 0.3], [Move.CHAIN_SLAM, 0.4]],          # "Into the pit"
		[[Move.CHAIN_SLAM, 0.45], [Move.CHAIN_SLAM, 0.35], [Move.HOOK, 0.4], [Move.SLAM, 0.25]],  # "Breaking chains"
	]


func _setup() -> void:
	hook_hitbox.damage = hook_damage
	hook_hitbox.unblockable = true
	lash_hitbox.damage = lash_damage
	sweep_hitbox.damage = sweep_damage
	slam_hitbox.damage = slam_damage
	(sweep_hitbox.get_node("CollisionShape2D").shape as CircleShape2D).radius = sweep_radius
	hitboxes = [hook_hitbox, lash_hitbox, sweep_hitbox, slam_hitbox]
	hook_hitbox.hit_landed.connect(_on_hook_landed)
	for hb in [lash_hitbox, sweep_hitbox, slam_hitbox]:
		hb.hit_landed.connect(_on_hit_landed)
	spin.visible = false
	for line in [chain, spin.get_node("ChainArm")]:   # real links, not a stripe
		line.texture = _links()
		line.texture_mode = Line2D.LINE_TEXTURE_TILE
		line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		line.default_color = Color.WHITE
		line.width = 9.0 if line == chain else 6.0
	_set_tip(CHAIN_BASE)


static var _link_picture: Texture2D = null

## Two links of rusted chain (one seen from the front, one from the side).
static func _links() -> Texture2D:
	if _link_picture != null:
		return _link_picture
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in 64:
		for y in 32:
			var p := Vector2(x + 0.5, y + 0.5)
			var best: float = 99.0
			var flat: Vector2 = p - Vector2(clampf(p.x, 14.0, 28.0), 16.0)
			best = absf(flat.length() - 9.0) - 3.6                                  # the ring
			var thin: float = INF
			for shift in [0.0, -64.0]:                                             # the one between two rings (over the seam too)
				thin = minf(thin, (p - Vector2(clampf(p.x, 38.0 + shift, 68.0 + shift), 16.0)).length() - 4.6)
			var d: float = minf(best, thin)
			if d > 0.8:
				continue
			var grain: float = fposmod(sin(floorf(x * 0.5) * 12.9 + floorf(y * 0.5) * 78.2) * 437.5, 1.0)
			var light: float = clampf(0.5 - (p.y - 16.0) * 0.022 + (grain - 0.5) * 0.22, 0.0, 1.0) * (1.0 if d < -1.4 else 0.35)
			var c: Color = Color("2a211d").lerp(Color("a3978a"), light).lerp(Color("5a3826"), 0.3 * grain)
			img.set_pixel(x, y, Color(c, clampf(0.8 - d, 0.0, 1.0)))
	img.generate_mipmaps()
	_link_picture = ImageTexture.create_from_image(img)
	return _link_picture


func _animate(delta: float) -> void:
	var t: float = 1.0 - exp(-10.0 * delta)
	if state != State.ATTACK:
		_set_tip(lerpf(tip, CHAIN_BASE, t))   # chain coiled back in hand
	match state:
		State.IDLE, State.RECOVER:
			fist.position.x = lerpf(fist.position.x, 0.0, t)
			fist.scale = fist.scale.lerp(Vector2.ONE, t)


func _decide() -> void:
	var wait: float = _idle_wait()
	if state_time >= wait and _player_alive():
		var d: float = global_position.distance_to(player.global_position)
		if d <= attack_range:
			_start_combo(_pick_combo())
		elif not _far_answer(ranged_combos if d <= hook_range else []) and d <= hook_range:
			_start_combo(_choose(ranged_combos))


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var t: float = 1.0 - exp(-14.0 * delta)
	match current_move:
		Move.HOOK:
			if current_windup - state_time > 0.2:
				_face_player()
			hook_tip.rotation += 18.0 * delta         # twirling the hook
			_set_tip(lerpf(tip, CHAIN_BASE - 14.0, t))
			body.color = base_color.lerp(COLOR_PERIL, p)
		Move.LASH:
			_set_tip(lerpf(tip, CHAIN_BASE - 10.0, t))
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.SWEEP:
			# The chain whirls overhead, faster and faster.
			spin.visible = true
			spin.rotation += lerpf(6.0, 20.0, p) * delta
			spin.scale = Vector2.ONE * lerpf(0.4, 1.0, p)
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.SLAM:
			fist.position.x = lerpf(fist.position.x, -14.0, t)
			fist.scale = fist.scale.lerp(Vector2(1.3, 1.3), t)
			visual.scale.y = lerpf(1.0, 1.08, p)
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.CHAIN_SLAM:
			# The chain hauled up high (pointing at the sky), rearing back.
			if current_windup - state_time > 0.15:
				_face_player()
			_set_tip(lerpf(tip, 90.0, t))
			chain.rotation = lerpf(chain.rotation, -1.3, t)
			hook_tip.rotation += 10.0 * delta
			visual.scale.y = lerpf(1.0, 1.1, p)
			body.color = base_color.lerp(COLOR_PERIL, p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		swing_hit_started = false
		deflected_this_swing = false
		match current_move:
			Move.HOOK:
				_throw_hook()
			Move.LASH:
				Sfx.play("chain", 0.0, 0.1)
				Sfx.play("enemy_swing")
			Move.SWEEP:
				Sfx.play("heavy_swing")
			Move.SLAM:
				Sfx.play("heavy_swing")
			Move.CHAIN_SLAM:
				_chain_slam()


func _throw_hook() -> void:
	hooks_thrown += 1
	caught = false
	# The hook stops at the first wall or pillar on its way.
	var dir: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + dir * hook_range, 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	hook_reach = hook_range if hit.is_empty() else global_position.distance_to(hit.position)
	hook_hitbox.start()
	Sfx.play("chain", 2.0)


# ================= ATTACK =================
func _process_attack(delta: float) -> void:
	match current_move:
		Move.HOOK:
			if caught:
				# Reel the player in: the chain shortens as they fly toward us.
				_set_tip(maxf(global_position.distance_to(player.global_position) - 20.0, CHAIN_BASE))
				if state_time >= pull_time:
					_next_hit()   # ...SLAM!
			elif state_time <= hook_out_time:
				_set_tip(lerpf(CHAIN_BASE, hook_reach, state_time / hook_out_time))
			else:
				hook_hitbox.stop()
				var back: float = (state_time - hook_out_time) / hook_back_time
				_set_tip(lerpf(hook_reach, CHAIN_BASE, minf(back, 1.0)))
				if back >= 1.0:
					if enraged and not rehooked and _player_alive():
						# PHASE 2: RE-HOOK. Throw it again, right away.
						rehooked = true
						combo = combo.duplicate()   # (a copy: don't change the combo list itself)
						combo.insert(combo_index + 1, [Move.HOOK, rehook_windup])
						_next_hit()
						return
					# MISSED: the rest of the combo is off. He's open!
					combo_index = combo.size() - 1
					_next_hit()
		Move.LASH:
			var p: float = state_time / lash_time
			if not deflected_this_swing and p <= 1.0:
				_set_tip(lerpf(CHAIN_BASE, lash_reach, p))
				if p >= 0.5 and not swing_hit_started:
					swing_hit_started = true
					lash_hitbox.start()
			else:
				lash_hitbox.stop()
				_set_tip(lerpf(tip, CHAIN_BASE, 1.0 - exp(-12.0 * delta)))
			if state_time >= lash_time + 0.2:
				_next_hit()
		Move.SWEEP:
			spin.rotation += 24.0 * delta
			if not swing_hit_started:
				swing_hit_started = true
				sweep_hitbox.start()
				spin.scale = Vector2.ONE * (sweep_radius / 100.0)   # the chain flies out wide
				spin.position = sweep_hitbox.position   # ...down to where it HITS (waist height)
				GameFeel.shockwave(get_parent(), global_position, Color(0.75, 0.7, 0.65, 0.8), sweep_radius)
			elif state_time >= 0.12:
				sweep_hitbox.stop()
				spin.scale = spin.scale.lerp(Vector2(0.4, 0.4), 1.0 - exp(-10.0 * delta))
			if state_time >= 0.4:
				spin.visible = false
				_next_hit()
		Move.SLAM:
			var p: float = minf(state_time / slam_drop, 1.0)
			if not deflected_this_swing:
				fist.position.x = lerpf(-14.0, 34.0, p * p)
			if state_time >= slam_drop and not swing_hit_started:
				swing_hit_started = true
				slam_hitbox.start()
				Sfx.play("slam")
				var floor_point: Vector2 = slam_hitbox.ground_center()   # exactly where the ring lands
				GameFeel.shockwave(get_parent(), floor_point, Color(1.0, 0.75, 0.4, 0.9), slam_hitbox.ground_radii.x, slam_hitbox.ground_radii.y / slam_hitbox.ground_radii.x)   # exactly the area that hurts
				if player != null:
					player.shake(9.0, 0.25)
			elif swing_hit_started and state_time >= slam_drop + 0.1:
				slam_hitbox.stop()
			if state_time >= slam_time:
				_next_hit()
		Move.CHAIN_SLAM:
			# Chain whips down to the floor, then he hauls it back.
			chain.rotation = lerpf(chain.rotation, 0.0, 1.0 - exp(-25.0 * delta))
			_set_tip(lerpf(tip, 150.0 if state_time < 0.2 else CHAIN_BASE, 1.0 - exp(-12.0 * delta)))
			if state_time >= 0.5:
				_next_hit()


## Place the end of the chain (and the hook's hitbox) `distance` px out.
func _set_tip(distance: float) -> void:
	tip = distance
	chain.points = PackedVector2Array([Vector2(CHAIN_BASE - 14.0, 0), Vector2(distance, 0)])
	hook_tip.position = Vector2(distance, 0).rotated(chain.rotation)   # (the chain is raised for a chain slam)
	hook_hitbox.position.x = distance


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if can_move and _player_alive():
		var speed: float = move_speed * (1.25 if enraged else 1.0)
		if state == State.IDLE:
			desired = _idle_footwork(speed, speed * 0.6, strafe_speed)
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	_walk_bob(delta)


# ================= HOOKS =================
func _on_hook_landed(target: Node, result: String) -> void:
	if result != "hit" or not target.has_method("pull_toward"):
		return
	caught = true
	catches += 1
	hook_hitbox.stop()
	state_time = 0.0   # the pull starts now
	target.pull_toward(global_position, pull_stop_distance, pull_time)
	Sfx.play("chain", 3.0, 0.0)


func _on_state_changed(_new_state: State) -> void:
	spin.visible = false
	spin.position = Vector2(0, -150)   # back overhead for the next whirl
	if _new_state != State.WINDUP:
		chain.rotation = 0.0


func _on_windup_start() -> void:
	caught = false   # a fresh attack: forget the last hook


func _on_combo_start() -> void:
	rehooked = false


func _on_enrage() -> void:
	Sfx.play("chain", 4.0, 0.0)
	Sfx.play("slam", 2.0, 0.0)
	if player != null:
		player.shake(8.0, enrage_time * 0.7)


func time_until_impact() -> float:
	if player == null:
		return INF
	var d: float = global_position.distance_to(player.global_position)
	var offset: float = 0.0
	match current_move:
		Move.HOOK:
			offset = hook_out_time * clampf(d / maxf(hook_range, 1.0), 0.0, 1.0)
		Move.LASH:
			offset = lash_time * 0.5
		Move.SWEEP:
			offset = 0.0
		Move.SLAM:
			offset = slam_drop
		Move.CHAIN_SLAM:
			offset = chain_slam_delay
	match state:
		State.WINDUP:
			return current_windup - state_time + offset
		State.ATTACK:
			if current_move == Move.HOOK and caught:
				return INF   # the hook already got you
			return offset - state_time
	return INF


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_swing = true
	lash_hitbox.stop()
	sweep_hitbox.stop()
	slam_hitbox.stop()
	var was_last_hit: bool = is_last_hit()
	match current_move:
		Move.LASH: _add_posture(lash_deflect_posture)
		Move.SWEEP: _add_posture(sweep_deflect_posture)
		_: _add_posture(slam_deflect_posture)
	if state == State.ATTACK and was_last_hit:
		_change_state(State.STAGGER)


## CHAIN SLAM: a line of red circles from him toward you, striking one after
## another like a chain crashing down link by link.
func _chain_slam() -> void:
	chain_slams += 1
	Sfx.play("chain", 2.0)
	Sfx.play("heavy_swing")
	var dir: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var space := get_world_2d().direct_space_state
	# Spaced so the LAST link lands right where you stand (no safe gaps).
	var spacing: float = chain_slam_spacing
	var links: int = chain_slam_count
	if player != null:
		var d: float = global_position.distance_to(player.global_position)
		links = clampi(ceili(d / chain_slam_spacing), chain_slam_count, 8)      # (long enough to reach you)
		spacing = clampf(d / links, 70.0, chain_slam_spacing)
	for k in links:
		var spot: Vector2 = global_position + dir * spacing * (k + 1)
		var ray := PhysicsRayQueryParameters2D.create(global_position, spot, 1)
		if not space.intersect_ray(ray).is_empty():
			break   # the line stops at walls and pillars
		ground_strike(spot, chain_slam_delay + 0.12 * k, chain_slam_damage, "chain", 62.0)


func is_unblockable_move() -> bool:
	return current_move in [Move.HOOK]


# ================= SECOND PHASE =================
## Warden of the pit: heavier, faster, and the chain never rests.
func _on_second_phase() -> void:
	move_speed *= 1.15
