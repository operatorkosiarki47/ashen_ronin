extends BossBase
## THE BLACK SUN (the last fight): what is left of the light, wearing the robe
## of the saint who tried to put it out. Three lives.
##
## I. THE BLACK SUN - a slow, tall swordsman with a needle of a blade.
##   CUT    - a wide sweep, one side then the other.           Deflect it!
##   RAY    - a dash behind the point.                         Deflect it!
##   GRASP  - the same dash, in RED.          Dodge INTO it (mikiri) or away.
##   SPEARS - a line of light falls from him to you and past.  Step aside.
##   BURST  - a ring rolls out from him.                 Dodge THROUGH it.
##   SINK   - it sets behind the floor and rises beside you.
## II. ITS EYE OPENS - everything above, faster, and
##   ORBS   - small dead suns. Deflect one and it flies back to its maker.
## III. THE LAST LIGHT - it burns what it has left:
##   NIGHT  - it takes the light out of the world for a while, and hunts you in
##            the dark. Every warning still shines: trust those.
##   ...and a spear of light looks for you every few seconds.
enum Move { CUT, RAY, GRASP, SPEARS, BURST, SINK, ORBS, NIGHT }

const RING_SCENE: PackedScene = preload("res://enemies/shock_ring.tscn")
const ORB_SCENE: PackedScene = preload("res://enemies/orb.tscn")
const COLOR_WINDUP := Color(1.65, 1.3, 1.0)
const COLOR_PERIL := Color(2.6, 0.45, 0.35)
const COLOR_LIGHT := Color(1.9, 1.2, 0.7)
const PULL: float = 1.9           # how far back the blade goes, and how far through
const END: float = 1.35
const HIT_ARC: float = 0.95
const HOVER: float = 12.0

@export_group("Black Sun attacks")
@export var attack_range: float = 300.0
@export var cut_time: float = 0.17
@export var cut_damage: float = 20.0
@export var ray_time: float = 0.2
@export var ray_speed: float = 880.0
@export var ray_damage: float = 24.0
@export var grasp_damage: float = 32.0
@export var spear_damage: float = 22.0
@export var spear_delay: float = 0.72
@export var burst_speed: float = 400.0
@export var burst_damage: float = 20.0
@export var orb_speed: float = 370.0
@export var orb_damage: float = 17.0
@export var cut_deflect_posture: float = 15.0
@export var ray_deflect_posture: float = 19.0
@export var seek_every: float = 4.6     # third life: a spear at you this often
@export var night_length: float = 6.5

@onready var weapon_pivot: Node2D = $AimPivot/WeaponPivot
@onready var cut_hitbox: Hitbox = $AimPivot/CutHitbox
@onready var ray_hitbox: Hitbox = $AimPivot/RayHitbox

var side: float = 1.0
var hit_started: bool = false
var turned_aside: bool = false      # this blow was deflected
var live_orbs: Array = []
var sinks: int = 0                  # (tests)
var nights: int = 0
var orbs_reflected: int = 0
var _t: float = 0.0
var _seek: float = 3.0
var _dark: float = 0.0              # seconds of night left
var _light_was: Color = Color.WHITE
var _eye: Node2D
var _fires: Array = []


func _init() -> void:
	signature_move = Move.BURST
	signature_sound = "tell_black_sun"
	hit_material = "stone"
	strike_kind = "blade"
	heavy_blows = true
	roar_pitch = 0.62
	signature_color = Color(0.95, 0.55, 0.3)
	step_sound = "none"
	display_name = "THE BLACK SUN"
	short_name = "BLACK SUN"
	death_hint = "White: deflect. Red: dodge into it. The ring: dodge through it. In the dark, trust only the light on his blade."
	player_potions = 4
	color_normal = Color(0.5, 0.48, 0.46)
	color_stagger = Color(0.78, 0.74, 0.76)
	color_broken = Color(0.52, 0.5, 0.54)
	color_enraged = Color(1.08, 0.86, 0.8)
	enrage_text_color = Color(1.0, 0.45, 0.25)
	aura_color = Color(0.86, 0.68, 0.54)
	head_height = 172.0
	body_center = 66.0
	spark_size = 62.0
	broken_squash = 0.9
	death_fall_time = 1.1
	walk_bob_height = 0.0
	combos = [
		[[Move.CUT, 0.7], [Move.CUT, 0.36]],                          # dusk
		[[Move.RAY, 0.65], [Move.CUT, 0.34]],                         # "First light"
		[[Move.SPEARS, 0.6], [Move.RAY, 0.55]],
		[[Move.CUT, 0.62], [Move.CUT, 0.32], [Move.GRASP, 0.68]],     # two white, one red
		[[Move.BURST, 0.75], [Move.CUT, 0.55]],
		[[Move.RAY, 0.6], [Move.RAY, 0.45]],
		[[Move.SINK, 0.25], [Move.CUT, 0.52], [Move.CUT, 0.32]],
	]
	enraged_combos = [
		[[Move.SINK, 0.2], [Move.CUT, 0.45], [Move.CUT, 0.3], [Move.RAY, 0.4]],
		[[Move.SPEARS, 0.45], [Move.GRASP, 0.62]],
	]
	chase_speed = 220.0
	rush_speed = 860.0
	far_patience = 1.2
	far_combos = [
		[[Move.SINK, 0.25], [Move.CUT, 0.5]],
		[[Move.SPEARS, 0.55]],
		[[Move.SPEARS, 0.5], [Move.SINK, 0.25], [Move.CUT, 0.52]],
		[[Move.BURST, 0.7]],
		[[RUSH, 0.4], [Move.RAY, 0.5], [Move.CUT, 0.36]],
		[[RUSH, 0.4], [Move.GRASP, 0.68]],
	]
	counter_combo = [[Move.SINK, 0.12], [Move.CUT, 0.45]]
	# ---- SECOND LIFE ----
	second_phase_name = "THE BLACK SUN, ITS EYE OPEN"
	second_phase_color = Color(1.06, 0.84, 0.78)
	second_phase_aura = Color(1.0, 0.36, 0.18)
	second_phase_combos = [
		[[Move.ORBS, 0.7], [Move.RAY, 0.6]],
		[[Move.SINK, 0.2], [Move.CUT, 0.42], [Move.SINK, 0.2], [Move.GRASP, 0.66]],
		[[Move.BURST, 0.6], [Move.BURST, 0.6], [Move.CUT, 0.5]],
		[[Move.CUT, 0.5], [Move.CUT, 0.3], [Move.CUT, 0.3], [Move.RAY, 0.42]],
	]
	# ---- THIRD LIFE ----
	third_phase_name = "THE LAST LIGHT"
	third_phase_color = Color(1.22, 0.8, 0.66)
	third_phase_combos = [
		[[Move.NIGHT, 0.7], [Move.SINK, 0.25], [Move.CUT, 0.52], [Move.SINK, 0.22], [Move.CUT, 0.48], [Move.SINK, 0.22], [Move.GRASP, 0.72]],
		[[Move.SPEARS, 0.5], [Move.SPEARS, 0.45], [Move.BURST, 0.55]],
		[[Move.ORBS, 0.55], [Move.CUT, 0.55], [Move.CUT, 0.32], [Move.CUT, 0.32], [Move.RAY, 0.42]],
		[[Move.RAY, 0.5], [Move.RAY, 0.4], [Move.RAY, 0.4], [Move.GRASP, 0.7]],
	]


func _setup() -> void:
	cut_hitbox.damage = cut_damage
	ray_hitbox.damage = ray_damage
	hitboxes = [cut_hitbox, ray_hitbox]
	for hb in hitboxes:
		hb.hit_landed.connect(_on_hit_landed)
	_eye = visual.get_node_or_null("EyeSun")
	if _eye != null:
		_eye.scale = Vector2(1.0, 0.0)
	for called in ["GlowCorona", "GlowHeart", "EyeSun"]:
		var part: Node = visual.get_node_or_null(called)
		if part != null:
			part.material = GameFeel.unshaded()
			_fires.append(part)


## It never touches the floor. The rays turn; what burns in it breathes.
func _tick(delta: float) -> void:
	_t += delta
	live_orbs = live_orbs.filter(func(o): return is_instance_valid(o))
	if not state in [State.BROKEN, State.EXECUTED, State.DEAD, State.REBORN]:
		visual.position.y = -HOVER - sin(_t * 1.7) * 4.0
	var rays: Node2D = visual.get_node_or_null("CrownRays")
	if rays != null:
		rays.rotation = sin(_t * 0.31) * 0.5
	var heat: float = [0.8, 1.1, 1.5][clampi(phase - 1, 0, 2)]
	for i in _fires.size():
		var beat: float = heat + 0.2 * sin(_t * 2.3 + i * 1.9)
		_fires[i].self_modulate = Color(beat, beat, beat)
	if _dark > 0.0:
		_dark -= delta
		if _dark <= 0.0 or state == State.DEAD or state == State.REBORN or not _player_alive():
			_end_night()
	# Third life: the light looks for you by itself.
	if phase > 2 and _player_alive() and not state in [State.REBORN, State.DEAD, State.BROKEN, State.EXECUTED, State.ENRAGE]:
		_seek -= delta
		if _seek <= 0.0:
			_seek = seek_every
			_spear(player.global_position + player.velocity * 0.3, spear_delay + 0.15)


func _animate(delta: float) -> void:
	match state:
		State.IDLE: _ease_blade(-0.5, 0.0, delta)
		State.RECOVER: _ease_blade(1.35, -4.0, delta, 6.0)
		State.STAGGER, State.BROKEN: _ease_blade(2.2, -8.0, delta)
		State.ENRAGE: _ease_blade(-1.5, 0.0, delta)


func _decide() -> void:
	if state_time < _idle_wait() or not _player_alive():
		return
	var d: float = global_position.distance_to(player.global_position)
	if d <= attack_range:
		_start_combo(_pick_combo())
	else:      # you keep away: it comes to you, or its light does
		_far_answer([[[Move.ORBS, 0.65]]] if phase > 1 and live_orbs.is_empty() else [])


# ================= WINDUP =================
func _process_windup(delta: float) -> void:
	var p: float = minf(state_time / maxf(current_windup, 0.01), 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	var glow: Color = COLOR_WINDUP
	match current_move:
		Move.CUT:
			_ease_blade(-side * PULL * eased, 0.0, delta, 20.0)
		Move.RAY, Move.GRASP:
			if current_windup - state_time > 0.18:
				_face_player()
			_ease_blade(0.0, -34.0 * eased, delta, 20.0)
			if current_move == Move.GRASP:
				glow = COLOR_PERIL
		Move.SPEARS, Move.ORBS, Move.NIGHT:
			_face_player()
			_ease_blade(-1.5, 0.0, delta, 12.0)      # raised to where the sun was
			glow = COLOR_LIGHT
		Move.BURST:
			_ease_blade(1.6, -10.0, delta, 12.0)     # driven into the floor
			visual.scale.y = lerpf(1.0, 0.93, p)
			glow = COLOR_LIGHT
		Move.SINK:
			visual.scale.y = lerpf(1.0, 0.06, p * p)  # it sets
			visual.modulate.a = 1.0 - 0.5 * p
			aim_pivot.modulate.a = 1.0 - p
	body.color = base_color.lerp(glow, p)
	if state_time < current_windup:
		return
	_change_state(State.ATTACK)
	hit_started = false
	turned_aside = false
	match current_move:
		Move.CUT: Sfx.play("heavy_swing", -1.0)
		Move.RAY, Move.GRASP: Sfx.play("thrust", 1.0, 0.04, 0.85)
		Move.SPEARS: _cast_spears()
		Move.BURST: _cast_burst()
		Move.ORBS: _cast_orbs()
		Move.SINK: _sink()
		Move.NIGHT: _begin_night()


# ================= ATTACK =================
func _process_attack(delta: float) -> void:
	var lasts: float = 0.3
	match current_move:
		Move.CUT:
			lasts = cut_time
			if turned_aside:
				_ease_blade(-side * PULL * 0.6, 0.0, delta, 15.0)
			else:
				weapon_pivot.rotation = lerpf(-side * PULL, side * END, state_time / cut_time)
				var crossing: bool = absf(weapon_pivot.rotation) <= HIT_ARC
				if crossing and not hit_started:
					hit_started = true
					cut_hitbox.start()
				elif not crossing and hit_started:
					cut_hitbox.stop()
		Move.RAY, Move.GRASP:
			lasts = ray_time + 0.14
			_ease_blade(0.0, 24.0, delta, 30.0)
			if not hit_started:
				hit_started = true
				ray_hitbox.damage = grasp_damage if current_move == Move.GRASP else ray_damage
				ray_hitbox.unblockable = current_move == Move.GRASP
				ray_hitbox.start()
			elif state_time >= ray_time:
				ray_hitbox.stop()
		Move.SINK:
			lasts = 0.16
			var up: float = minf(state_time / 0.14, 1.0)
			visual.scale.y = lerpf(0.06, 1.0, 1.0 - (1.0 - up) * (1.0 - up))
			visual.modulate.a = 0.5 + 0.5 * up
			aim_pivot.modulate.a = up
		Move.NIGHT:
			lasts = 0.5
		_:
			_ease_blade(-0.4, 0.0, delta, 8.0)
	if state_time >= lasts:
		if current_move == Move.CUT and not turned_aside:
			side = -side
		_next_hit()


func _move(delta: float) -> void:
	var want: Vector2 = Vector2.ZERO
	if can_move and _player_alive():
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		if state == State.IDLE:
			var speed: float = move_speed * (1.15 if enraged else 1.0)
			want = _idle_footwork(speed, speed * 0.7, strafe_speed)
		elif state == State.ATTACK and not turned_aside:
			if current_move in [Move.RAY, Move.GRASP] and state_time < ray_time:
				velocity = aim * ray_speed
				move_and_slide()
				return
			if current_move == Move.CUT:
				want = aim * 190.0
		elif state == State.WINDUP and current_move == Move.CUT and global_position.distance_to(player.global_position) > 130.0:
			want = aim * 130.0      # it glides in behind the raised blade
	velocity = velocity.move_toward(want, acceleration * delta)
	move_and_slide()


# ================= LIGHT =================
func _spear(where: Vector2, delay: float) -> void:
	var place: Node = _place()
	if place == null or place.is_floor(where, 4.0):
		ground_strike(where, delay, spear_damage, "sun", 62.0)


## A line of them: from its feet to yours, and past you.
func _cast_spears() -> void:
	Sfx.play("orb", 0.0, 0.05, 0.6)
	var way: Vector2 = player.global_position - global_position if player != null else Vector2.DOWN
	# (One lands on you, however far you are: never a gap wider than a stride.)
	var to_you: int = clampi(ceili(way.length() / 150.0), 3, 9)
	var many: int = to_you + (2 if phase < 3 else 4)
	var step: float = maxf(way.length() / to_you, 105.0)
	for k in many:
		_spear(global_position + way.normalized() * step * (k + 1), spear_delay + k * 0.09)


func _cast_burst() -> void:
	Sfx.play("slam", 0.0, 0.03, 0.8)
	Sfx.play("gong", -8.0, 0.0, 0.7)
	var ring = RING_SCENE.instantiate()
	ring.speed = burst_speed * (1.1 if phase > 2 else 1.0)
	ring.damage = burst_damage
	ring.caster = self
	get_parent().add_child(ring)
	ring.global_position = global_position
	if player != null and player.has_method("shake"):
		player.shake(5.0, 0.3)


func _cast_orbs() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	for k in [-1, 0, 1]:
		var orb = ORB_SCENE.instantiate()
		get_parent().add_child(orb)
		var way: Vector2 = aim.rotated(k * 0.42)
		orb.launch(aim_pivot.global_position + way * 40.0, way, orb_speed, orb_damage, self)
		orb.homing_target = player
		orb.homing_rate = 1.1
		orb.life = 5.0
		orb.visual.modulate = Color(1.5, 0.62, 0.3)
		live_orbs.append(orb)
	Sfx.play("orb", 0.0, 0.03, 0.7)


func on_orb_reflected(_orb: Node) -> void:
	orbs_reflected += 1
	_add_posture(5.0)


## It sets, and rises again beside you (never behind a wall or over a pit).
func _sink() -> void:
	sinks += 1
	Sfx.play("vanish", 0.0, 0.03, 0.62)
	GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.5, 0.25, 0.7), 80.0)
	if player != null:
		var away: Vector2 = (global_position - player.global_position).normalized()
		if away == Vector2.ZERO:
			away = Vector2.UP
		var turn: float = [2.3, -2.3, 1.6, -1.6].pick_random()
		global_position = _safe_spot(player.global_position + away.rotated(turn) * Vector2(135.0, 105.0))
	velocity = Vector2.ZERO
	_way = Vector2.ZERO
	side = 1.0
	_face_player()
	GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.5, 0.25, 0.9), 110.0)


## NIGHT: only what glows can be seen (the deflect signs, the red ones, its eye).
func _begin_night() -> void:
	nights += 1
	Sfx.play("toll", 0.0, 0.0, 0.6)
	var place: Node = _place()
	if place == null or not place.has_method("set_ambient"):
		return
	if _dark <= 0.0:
		_light_was = place.ambient_now
	_dark = night_length
	create_tween().tween_method(place.set_ambient, place.ambient_now, Color(_light_was.r * 0.3, _light_was.g * 0.26, _light_was.b * 0.3), 0.6)


func _end_night() -> void:
	_dark = 0.0
	var place: Node = _place()
	if place != null and place.has_method("set_ambient"):
		create_tween().tween_method(place.set_ambient, place.ambient_now, _light_was, 0.9)


# ================= HOOKS =================
func _on_combo_start() -> void:
	side = 1.0


## Interrupted while it sets: nothing of it may stay half in the floor.
func _on_state_changed(new_state: State) -> void:
	if new_state != State.ATTACK or current_move != Move.SINK:
		visual.modulate.a = 1.0
		if new_state != State.REBORN and new_state != State.DEAD:
			aim_pivot.modulate.a = 1.0
	if new_state == State.REBORN or new_state == State.DEAD:
		for orb in live_orbs:
			if is_instance_valid(orb):
				orb.queue_free()
		for ring in get_tree().get_nodes_in_group("shock_ring"):
			ring.queue_free()
		if _dark > 0.0:
			_end_night()


func _is_invulnerable() -> bool:   # (gone below the horizon)
	return current_move == Move.SINK and (state == State.ATTACK or (state == State.WINDUP and state_time > current_windup * 0.6))


func _on_enrage() -> void:
	_cast_burst()


## The eye opens.
func _on_second_phase() -> void:
	if _eye != null:
		create_tween().tween_property(_eye, "scale:y", 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_third_phase() -> void:
	_seek = 3.0
	if _eye != null:
		create_tween().tween_property(_eye, "scale", Vector2(1.18, 1.25), 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_unblockable_move() -> bool:
	return current_move == Move.GRASP


func time_until_impact() -> float:
	var best: float = INF
	if player != null:
		var chest: Vector2 = player.global_position + Vector2(0, -30)
		for orb in live_orbs:
			if is_instance_valid(orb) and not orb.reflected:
				best = minf(best, orb.time_to_reach(chest))
	var offset: float = 0.0
	match current_move:
		Move.CUT:
			offset = cut_time * (PULL - HIT_ARC) / (PULL + END)
		Move.RAY, Move.GRASP:
			offset = 0.0
		_:
			return best
	if state == State.WINDUP:
		return minf(best, current_windup - state_time + offset)
	if state == State.ATTACK and not hit_started:
		return minf(best, offset - state_time)
	return best


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	turned_aside = true
	cut_hitbox.stop()
	ray_hitbox.stop()
	if can_move:
		velocity = -Vector2.from_angle(aim_pivot.rotation) * 150.0
	var was_last: bool = is_last_hit()
	_add_posture(cut_deflect_posture if current_move == Move.CUT else ray_deflect_posture)
	if state == State.ATTACK and was_last:
		_change_state(State.STAGGER)


func _ease_blade(rot: float, offset: float, delta: float, speed: float = 12.0) -> void:
	var t: float = 1.0 - exp(-speed * delta)
	weapon_pivot.rotation = lerpf(weapon_pivot.rotation, rot, t)
	weapon_pivot.position.x = lerpf(weapon_pivot.position.x, offset, t)
