extends BossBase
## THE VEILED FOX: an assassin with twin daggers who fights from the shadows.
##
## VANISH: a puff of smoke and he's GONE (untouchable). A moment later he
##   reappears BEHIND you (opposite to where you're looking) with another
##   puff, and stabs. TURN AROUND (move the mouse onto him) and deflect,
##   or dodge away. Deflecting only works toward where you aim!
## SLASH: quick dagger cuts, often several in a fast flurry. Deflect them.
## KNIVES: three throwing knives in a fan. Deflect or dodge them.
## DECOY: sometimes TWO foxes appear (behind you and at your side), both
##   winding up. One is smoke. ONLY THE REAL ONE CASTS A SHADOW: look at
##   their feet, turn to the real one, deflect. The decoy puffs away.
## SPLIT: he spins in his cloak and SHADOW CLONES step out of the smoke
##   around you. They fight on their own (no shadow!). One hit or one
##   deflect pops a clone; deflecting one also costs HIM a little posture.
## SWAP: while any clone is alive, hit the real fox and he swaps places
##   with a clone (the clone takes the blow). Clear the clones first!
##
## Fragile, but slippery: he circles you quickly.
## Phase 2: "Shadow dance", vanish, stab, vanish, stab, vanish, stab.
##   More clones, and TWO decoys when he reappears.
enum Move { SLASH, VANISH, KNIVES, SPLIT }

const KNIFE_SCENE: PackedScene = preload("res://enemies/arrow.tscn")

@export_group("Fox attacks")
@export var attack_range: float = 170.0
@export var throw_range: float = 650.0
@export var slash_time: float = 0.12
@export var slash_damage: float = 16.0
@export var vanish_time: float = 0.55        # invisible this long
@export var appear_distance: float = 78.0    # reappears this far behind you (within his blade's reach)
@export var decoy_chance: float = 0.55       # reappearing: chance of a smoke decoy too
@export var enraged_decoy_chance: float = 0.8
@export var knife_speed: float = 700.0
@export var knife_damage: float = 12.0
@export var throw_time: float = 0.25
@export var ambush_chance: float = 0.5        # far away: chance to vanish instead of throwing knives
@export var slash_deflect_posture: float = 13.0
@export var knife_deflect_posture: float = 7.0
@export var shade_count: int = 2             # clones per SPLIT
@export var enraged_shade_count: int = 3
@export var shade_damage: float = 12.0
@export var shade_deflect_posture: float = 10.0
@export var shade_swap: bool = true          # hit him while clones live: he swaps with one

const COLOR_WINDUP := Color(1.7, 1.25, 0.9)
const PULL_ANGLE: float = 1.4
const END_ANGLE: float = 1.2
const HIT_ARC: float = 0.5

@onready var weapon_pivot: Node2D = $AimPivot/WeaponPivot
@onready var slash_hitbox: Hitbox = $AimPivot/SlashHitbox
@onready var shadow: Node2D = $Shadow

var throw_combo: Array = [[Move.KNIVES, 0.55]]
var ambush_combo: Array = [[Move.VANISH, 0.4], [Move.SLASH, 0.4]]
var swing_side: float = 1.0
var swing_hit_started: bool = false
var deflected_this_swing: bool = false
var vanished: bool = false   # invisible and untouchable
var vanishes: int = 0
var live_knives: Array = []
var decoy: Node2D = null     # the smoke double, while it's out
var extra_decoy: Node2D = null   # phase 2: a second smoke double
var shades_made: int = 0
var swaps: int = 0
var decoys: int = 0


func _init() -> void:
	signature_move = Move.SPLIT   # its own sound before it (BossBase._signature_tell)
	signature_sound = "tell_fox"
	hit_material = "flesh"
	strike_kind = "blade"
	heavy_blows = false
	roar_pitch = 1.9
	signature_color = Color(0.66, 0.66, 0.74)
	display_name = "THE VEILED FOX"
	player_potions = 3
	short_name = "FOX"
	death_hint = "When he vanishes, he comes from BEHIND. Turn and deflect."
	color_normal = Color(0.14, 0.14, 0.18)
	aura_color = Color(0.76, 0.76, 0.78)
	color_enraged = Color(1.0, 0.7, 0.64)   # (these tint the painting)
	color_stagger = Color(0.72, 0.76, 0.86)
	color_broken = Color(0.5, 0.52, 0.6)
	enrage_text_color = Color(1.0, 0.35, 0.4)
	head_height = 105.0
	body_center = 36.0
	spark_size = 46.0
	broken_squash = 0.85
	broken_wobble_speed = 10.0
	broken_wobble = 0.09
	death_fall_time = 0.45
	walk_bob_speed = 16.0
	walk_bob_height = 3.0
	combos = [
		[[Move.SLASH, 0.5], [Move.SLASH, 0.2], [Move.SLASH, 0.2], [Move.SLASH, 0.2]],  # "Flurry"
		[[Move.VANISH, 0.4], [Move.SLASH, 0.4]],                                        # "Ambush"
		[[Move.KNIVES, 0.5], [Move.VANISH, 0.3], [Move.SLASH, 0.4]],                    # "Knives, then gone"
		[[Move.SLASH, 0.45], [Move.SLASH, 0.25], [Move.VANISH, 0.3], [Move.SLASH, 0.38]],
		[[Move.SPLIT, 0.5], [Move.KNIVES, 0.55]],                                     # "Shadow pack": clones, then knives
		[[Move.SPLIT, 0.45], [Move.VANISH, 0.35], [Move.SLASH, 0.38]],                 # "Lost in the crowd"
	]
	enraged_combos = [
		[[Move.VANISH, 0.3], [Move.SLASH, 0.36], [Move.VANISH, 0.25], [Move.SLASH, 0.34], [Move.VANISH, 0.25], [Move.SLASH, 0.32]],  # "Shadow dance"
		[[Move.SPLIT, 0.35], [Move.SLASH, 0.3], [Move.SLASH, 0.2], [Move.VANISH, 0.25], [Move.SLASH, 0.3]],  # "Legion"
	]
	chase_speed = 280.0
	far_combos = [
		[[Move.KNIVES, 0.5], [Move.VANISH, 0.35], [Move.SLASH, 0.4]],
		[[Move.VANISH, 0.4], [Move.SLASH, 0.42], [Move.SLASH, 0.22]],
		[[Move.SPLIT, 0.5], [Move.KNIVES, 0.5]],
	]
	counter_combo = [[Move.VANISH, 0.15], [Move.SLASH, 0.35]]   # breaking free: gone in a puff... then behind you
	# ---- SECOND PHASE: "Thousand faces" ----
	second_phase_name = "THE VEILED FOX, THOUSAND FACES"
	second_phase_color = Color(0.7, 0.7, 0.82)
	second_phase_aura = Color(0.62, 0.64, 0.78)
	second_phase_combos = [
		[[Move.SPLIT, 0.3], [Move.VANISH, 0.25], [Move.SLASH, 0.3], [Move.VANISH, 0.25], [Move.SLASH, 0.28]],  # "Masquerade"
		[[Move.KNIVES, 0.4], [Move.SPLIT, 0.3], [Move.KNIVES, 0.4]],   # "Smoke and steel"
	]


func _setup() -> void:
	slash_hitbox.damage = slash_damage
	slash_hitbox.hit_landed.connect(_on_hit_landed)
	hitboxes = [slash_hitbox]


func _tick(_delta: float) -> void:
	# The decoy glows exactly like him while winding up: only the SHADOW tells them apart.
	if decoy != null and is_instance_valid(decoy):
		decoy.get_child(0).get_node("Body").color = body.color
	if extra_decoy != null and is_instance_valid(extra_decoy):
		extra_decoy.get_child(0).get_node("Body").color = body.color
	live_knives = live_knives.filter(func(k): return is_instance_valid(k))


func _animate(delta: float) -> void:
	var t: float = 1.0 - exp(-12.0 * delta)
	match state:
		State.IDLE, State.RECOVER:
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, 0.6, t)   # daggers held low
		State.STAGGER, State.BROKEN:
			weapon_pivot.rotation = lerpf(weapon_pivot.rotation, 2.4, t)


func _decide() -> void:
	var wait: float = _idle_wait()
	if state_time < wait or not _player_alive():
		return
	var d: float = global_position.distance_to(player.global_position)
	if d <= attack_range:
		_start_combo(_pick_combo())
	elif d > throw_range:
		_start_combo(ambush_combo)      # nowhere is far enough
	elif not (randf() < 0.5 and live_shades().is_empty() and _far_answer()):
		# Far away: throw knives, or vanish and come from behind.
		_start_combo(ambush_combo if randf() < ambush_chance else throw_combo)


# ================= WINDUP =================
func _process_windup(_delta: float) -> void:
	var p: float = minf(state_time / current_windup, 1.0)
	var eased: float = 1.0 - (1.0 - p) * (1.0 - p)
	match current_move:
		Move.SLASH:
			weapon_pivot.rotation = lerpf(0.6, -swing_side * PULL_ANGLE, eased)
			body.color = base_color.lerp(COLOR_WINDUP, p)
		Move.VANISH:
			# Crouches, wrapping himself in his cloak... and fades.
			visual.scale.y = lerpf(1.0, 0.85, p)
			visual.modulate.a = lerpf(1.0, 0.4, p)
		Move.SPLIT:
			# Spinning in his cloak, smoke gathering.
			visual.scale.x = (1.0 if visual.scale.x >= 0.0 else -1.0) * maxf(absf(cos(state_time * 18.0)), 0.3)
			body.color = base_color.lerp(Color(0.45, 0.46, 0.56), p)
		Move.KNIVES:
			if current_windup - state_time > 0.15:
				_face_player()
			weapon_pivot.rotation = lerpf(0.6, -2.4, eased)  # arm cocked back
			body.color = base_color.lerp(COLOR_WINDUP, p)
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		swing_hit_started = false
		deflected_this_swing = false
		match current_move:
			Move.SLASH:
				Sfx.play("enemy_swing", 0.0, 0.15)
			Move.VANISH:
				_vanish()
			Move.KNIVES:
				_throw()
			Move.SPLIT:
				_split()


# ================= ATTACK =================
func _process_attack(_delta: float) -> void:
	match current_move:
		Move.SLASH:
			if not deflected_this_swing:
				var p: float = state_time / slash_time
				weapon_pivot.rotation = lerpf(-swing_side * PULL_ANGLE, swing_side * END_ANGLE, p)
				var crossing: bool = absf(weapon_pivot.rotation) <= HIT_ARC
				if crossing and not swing_hit_started:
					swing_hit_started = true
					slash_hitbox.start()
				elif not crossing and swing_hit_started:
					slash_hitbox.stop()
			if state_time >= slash_time:
				if not deflected_this_swing:
					swing_side = -swing_side
				_next_hit()
		Move.VANISH:
			if state_time >= vanish_time:
				_reappear()
				_next_hit()
		Move.KNIVES:
			if state_time >= throw_time:
				_next_hit()
		Move.SPLIT:
			if state_time >= 0.3:
				_next_hit()


func _vanish() -> void:
	vanishes += 1
	vanished = true
	Sfx.play("vanish")
	GameFeel.spark(get_parent(), global_position + Vector2(0, -40), Color(0.35, 0.35, 0.4), 50.0)
	visual.modulate.a = 0.0
	aim_pivot.visible = false
	shadow.visible = false
	$CollisionShape2D.set_deferred("disabled", true)   # so he can't be bumped while gone


func _reappear() -> void:
	vanished = false
	var spot: Vector2 = _spot_behind_player()
	var chance: float = enraged_decoy_chance if enraged else decoy_chance
	if player != null and randf() < chance:
		# Two spots: behind you and at your side. The real fox takes one, at random.
		var other: Vector2 = _spot_beside_player()
		if randf() < 0.5:
			var swap: Vector2 = spot
			spot = other
			other = swap
		_make_decoy(other)
		if enraged:
			# Phase 2: a THIRD fox, on your other side. Still only one shadow.
			_make_decoy(player.global_position * 2.0 - other, true)
	global_position = _safe_spot(spot)
	velocity = Vector2.ZERO
	visual.modulate.a = 1.0
	visual.scale.y = 1.0
	aim_pivot.visible = true
	shadow.visible = true
	$CollisionShape2D.set_deferred("disabled", false)
	_face_player()
	Sfx.play("vanish", 2.0)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -40), Color(0.35, 0.35, 0.4), 50.0)


## Where to reappear: behind the player (opposite to where they LOOK).
## If a wall or pillar is there, try the sides, then in front.
func _spot_behind_player() -> Vector2:
	if player == null:
		return global_position
	var behind: Vector2 = -player.facing if "facing" in player else Vector2.UP
	var space := get_world_2d().direct_space_state
	for angle in [0.0, 0.6, -0.6, 1.5, -1.5, PI]:
		var spot: Vector2 = player.global_position + behind.rotated(angle) * appear_distance
		var ray := PhysicsRayQueryParameters2D.create(player.global_position, spot + behind.rotated(angle) * 25.0, 1)
		if space.intersect_ray(ray).is_empty():
			return spot
	return player.global_position + behind * 60.0


func _throw() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	for k in [-1, 0, 1]:
		var knife = KNIFE_SCENE.instantiate()
		knife.skin = "bone_knife"
		get_parent().add_child(knife)
		knife.launch(aim_pivot.global_position + aim * 20.0, aim.rotated(k * 0.2), knife_speed, knife_damage, self)
		knife.visual.modulate = Color(1.0, 1.0, 1.0)   # steel knives, not arrows
		knife.visual.scale = Vector2(0.7, 0.9)
		live_knives.append(knife)
	Sfx.play("swing", 0.0, 0.2)


func _move(delta: float) -> void:
	var desired: Vector2 = Vector2.ZERO
	if can_move and _player_alive() and not vanished:
		var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
		var speed: float = move_speed * (1.2 if enraged else 1.0)
		match state:
			State.IDLE:
				desired = _idle_footwork(speed, speed, strafe_speed)
			State.ATTACK:
				if current_move == Move.SLASH and not deflected_this_swing:
					desired = aim * 220.0
	velocity = velocity.move_toward(desired, acceleration * delta)
	move_and_slide()
	if state == State.IDLE and get_slide_collision_count() > 0 and velocity.length() < 30.0:
		strafe_direction = -strafe_direction
	_walk_bob(delta)


# ================= HOOKS =================
func _is_invulnerable() -> bool:
	return vanished


func _on_combo_start() -> void:
	swing_side = 1.0


func _on_state_changed(new_state: State) -> void:
	if new_state != State.WINDUP:
		_dismiss_decoy()   # the real one struck (or was interrupted): the smoke clears
	if vanished and new_state != State.ATTACK:
		_reappear()   # interrupted while gone (shouldn't happen, but never stay invisible)
	elif not vanished:
		visual.modulate.a = 1.0


func _on_enrage() -> void:
	Sfx.play("vanish", 3.0, 0.0)


## A knife tells us it was deflected (knives are arrows, so they call this).
func on_arrow_deflected(_knife: Node) -> void:
	_add_posture(knife_deflect_posture)


func time_until_impact() -> float:
	if player == null:
		return INF
	var best: float = INF
	var chest: Vector2 = player.global_position + Vector2(0, -30)
	for knife in live_knives:
		if is_instance_valid(knife):
			best = minf(best, knife.time_to_reach(chest))
	var offset: float = slash_time * (PULL_ANGLE - HIT_ARC) / (PULL_ANGLE + END_ANGLE)
	if current_move == Move.SLASH:
		match state:
			State.WINDUP:
				best = minf(best, current_windup - state_time + offset)
			State.ATTACK:
				if state_time <= offset:
					best = minf(best, offset - state_time)
	elif current_move == Move.KNIVES and state == State.WINDUP:
		best = minf(best, current_windup - state_time + maxf(aim_pivot.global_position.distance_to(chest) - 50.0, 0.0) / knife_speed)
	return best


func _on_hit_landed(_target: Node, result: String) -> void:
	if result != "deflected":
		return
	deflected_this_swing = true
	slash_hitbox.stop()
	if can_move:
		velocity = -Vector2.from_angle(aim_pivot.rotation) * 200.0
	var was_last_hit: bool = is_last_hit()
	_add_posture(slash_deflect_posture)
	if state == State.ATTACK and was_last_hit:
		_change_state(State.STAGGER)


# ================= THE DECOY =================
## A spot at the player's side (90 degrees from where they look), clear of walls.
func _spot_beside_player() -> Vector2:
	var look: Vector2 = player.facing if "facing" in player else Vector2.RIGHT
	var space := get_world_2d().direct_space_state
	for side in [look.orthogonal(), -look.orthogonal(), look]:
		var spot: Vector2 = player.global_position + side * appear_distance
		var ray := PhysicsRayQueryParameters2D.create(player.global_position, spot + side * 25.0, 1)
		if space.intersect_ray(ray).is_empty():
			return spot
	return player.global_position + look * appear_distance


## A smoke double: looks just like him (body and dagger)... but NO SHADOW,
## no hitbox, and it can't be hurt.
func _make_decoy(where: Vector2, second: bool = false) -> void:
	if not second:
		_dismiss_decoy()
	decoys += 1
	var double := Node2D.new()
	if second:
		extra_decoy = double
	else:
		decoy = double
	double.add_to_group("fox_decoy")
	get_parent().add_child(double)
	double.global_position = _safe_spot(where)
	var look := visual.duplicate()
	look.modulate.a = 1.0
	look.scale = Vector2.ONE
	double.add_child(look)
	var arm := Node2D.new()
	arm.position = aim_pivot.position
	arm.rotation = (player.global_position + Vector2(0, -30) - (where + aim_pivot.position)).angle()
	var blade := weapon_pivot.duplicate()
	arm.add_child(blade)
	double.add_child(arm)
	# It "winds up" too, pulling its dagger back just like the real one.
	create_tween().tween_property(blade, "rotation", -PULL_ANGLE, 0.35)
	GameFeel.spark(get_parent(), where + Vector2(0, -40), Color(0.35, 0.35, 0.4), 50.0)


func _dismiss_decoy() -> void:
	if extra_decoy != null and is_instance_valid(extra_decoy):
		GameFeel.spark(get_parent(), extra_decoy.global_position + Vector2(0, -40), Color(0.5, 0.5, 0.55), 55.0)
		extra_decoy.queue_free()
	extra_decoy = null
	if decoy != null and is_instance_valid(decoy):
		GameFeel.spark(get_parent(), decoy.global_position + Vector2(0, -40), Color(0.5, 0.5, 0.55), 55.0)
		Sfx.play("vanish", -4.0)
		decoy.queue_free()
	decoy = null


# ================= SHADOW CLONES =================
## SPLIT: clones step out of the smoke around the player.
func _split() -> void:
	_face_player()
	Sfx.play("vanish", 2.0)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -40), Color(0.42, 0.42, 0.48), 70.0)
	if player == null:
		return
	var count: int = enraged_shade_count if enraged else shade_count
	var start: float = randf() * TAU
	for k in count:
		var dir: Vector2 = Vector2.from_angle(start + k * TAU / count)
		var spot: Vector2 = player.global_position + dir * 170.0
		# Not inside a wall or pillar: pull it in until the line is clear.
		var ray := PhysicsRayQueryParameters2D.create(player.global_position, spot + dir * 30.0, 1)
		var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			spot = player.global_position + dir * maxf(player.global_position.distance_to(hit.position) - 40.0, 40.0)
		FoxShade.create(self, spot, 0.35 + k * 0.45)
		shades_made += 1


func live_shades() -> Array:
	return get_tree().get_nodes_in_group("fox_shade")


## A clone was deflected: that costs the real fox a little posture.
func on_shade_deflected(_shade: Node) -> void:
	_add_posture(shade_deflect_posture)


## Clones still out? Don't split again: pick something else.
func _pick_combo() -> Array:
	var choice: Array = super()
	for i in 10:
		if live_shades().is_empty() or choice[0][0] != Move.SPLIT:
			break
		choice = super()
	return choice


## SWAP: hit him while a clone lives... and it was the clone all along.
## (Staggered or broken, he can't: those openings are yours.)
func receive_hit(attack: Hitbox) -> String:
	if shade_swap and state in [State.IDLE, State.RECOVER, State.WINDUP] and not vanished:
		var shades: Array = live_shades()
		if not shades.is_empty():
			var shade: Node2D = shades.pick_random()
			var here: Vector2 = global_position
			global_position = shade.global_position
			shade.global_position = here
			shade.pop(true)
			swaps += 1
			_face_player()
			return "dodged"
	return super(attack)


# ================= SECOND PHASE =================
## Thousand faces: more clones, and he rises with a pack of them around you.
func _on_second_phase() -> void:
	shade_count = 3
	enraged_shade_count = 4
	_split()
