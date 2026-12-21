extends "res://enemies/duelist.gd"
## THE HOLLOW RONIN (the secret fight): a dark version of YOU.
## He fights the way you do:
##   - he DEFLECTS: swing into his guard and your blade is knocked aside
##     (then he answers at once, like the Mirror Duelist)
##   - he THROWS KNIVES, a fan of them (more in his second phase)
##   - he DODGES: strike him while his guard is down and, now and then, he
##     slips away in a streak of ghosts, a knife already in his hand
##   - his red PIERCE can be mikiri'd, like any thrust: dodge INTO it
## Open only once every boss has fallen on HARD (ui/main_menu.gd).

const KNIVES: int = 6       # (after the duelist's moves, 0..5)
const SLIP: int = 7         # a dodge backward, with afterimages
const KNIFE_SCENE: PackedScene = preload("res://enemies/arrow.tscn")

@export_group("Ronin")
@export var knife_speed: float = 780.0
@export var knife_damage: float = 12.0
@export var slip_speed: float = 720.0
@export var slip_time: float = 0.22
@export var slip_chance: float = 0.3   # hit while his guard is down: chance he slips away instead

var knife_fan: int = 3
var slips: int = 0           # (tests)
var _slip_dir: Vector2 = Vector2.ZERO
var _ghost_timer: float = 0.0


func _init() -> void:
	signature_move = KNIVES   # a blade drawn an inch from its sheath: knives are coming
	signature_sound = "tell_ronin"
	signature_color = Color(0.9, 0.3, 0.25)
	display_name = "THE HOLLOW RONIN"
	short_name = "RONIN"
	death_hint = "He is you. Never swing into his guard: strike right after his combos, and dodge INTO his red pierce."
	player_potions = 3
	color_normal = Color(0.16, 0.15, 0.17)
	color_enraged = Color(0.28, 0.08, 0.08)
	aura_color = Color(1.0, 0.45, 0.35)
	enrage_text_color = Color(1.0, 0.3, 0.25)
	head_height = 105.0
	body_center = 38.0
	combos = [
		[[Move.CUT, 0.5], [Move.CUT, 0.22], [Move.CUT, 0.24]],                 # your own three-hit combo
		[[KNIVES, 0.45], [Move.LUNGE, 0.4]],                                    # knives, then the blade behind them
		[[Move.FEINT, 0.45], [Move.CUT, 0.28], [Move.PIERCE, 0.55]],            # a feint, a cut, a red pierce
		[[Move.LUNGE, 0.5], [Move.CUT, 0.22], [SLIP, 0.05], [KNIVES, 0.3]],     # hit and slip away throwing
		[[Move.CUT, 0.45], [Move.FEINT, 0.28], [Move.CUT, 0.2], [Move.CUT, 0.2]],
	]
	enraged_combos = [
		[[KNIVES, 0.4], [KNIVES, 0.3], [Move.PIERCE, 0.45]],
		[[Move.STEP, 0.1], [Move.CUT, 0.25], [Move.STEP, 0.1], [Move.CUT, 0.22], [Move.LUNGE, 0.3]],
	]
	counter_combo = [[SLIP, 0.02], [KNIVES, 0.25]]
	second_phase_name = "THE HOLLOW RONIN, ASH AND FURY"
	second_phase_color = Color(0.3, 0.06, 0.06)
	second_phase_aura = Color(1.0, 0.25, 0.12)
	second_phase_combos = [
		[[Move.CUT, 0.35], [Move.CUT, 0.2], [Move.CUT, 0.2], [SLIP, 0.05], [KNIVES, 0.25], [Move.PIERCE, 0.4]],   # "Ash storm"
		[[Move.FEINT, 0.3], [Move.STEP, 0.1], [Move.FEINT, 0.22], [Move.CUT, 0.2], [KNIVES, 0.25], [Move.LUNGE, 0.3]],  # "Shadow play"
	]


func _setup() -> void:
	super()
	# He looks like you, burnt to ash: grey cloth, a red glare under the hat.
	for part in visual.find_children("*", "", true, false):
		if part is Polygon2D and part != body:
			part.color = Color(part.color.lerp(Color(0.32, 0.3, 0.32), 0.45), part.color.a)
		elif part is Line2D:
			part.default_color = Color(part.default_color.lerp(Color(0.3, 0.28, 0.3), 0.45), part.default_color.a)
	var flask: Node = visual.get_node_or_null("Flask")
	if flask != null:
		flask.visible = false
	var eye: Node = visual.get_node_or_null("Eye")
	if eye != null:
		eye.color = Color(1.0, 0.15, 0.1)
	blade.color = Color(0.55, 0.12, 0.1)


# ================= DODGING LIKE YOU =================
func receive_hit(attack: Hitbox) -> String:
	# Guard down (after a combo), and sometimes he just isn't there any more.
	if state == State.RECOVER and not is_guarding() and health > 0.0 and randf() < slip_chance:
		slips += 1
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -head_height - 20), "dodged", Color(1.0, 0.5, 0.45), 16)
		_start_combo([[SLIP, 0.02], [KNIVES, 0.3]])
		return "dodged"
	return super(attack)


func _process_windup(delta: float) -> void:
	if current_move == KNIVES or current_move == SLIP:
		var p: float = minf(state_time / maxf(current_windup, 0.01), 1.0)
		if current_move == KNIVES:
			_face_player()
			_ease_weapon(-2.0, -6.0, delta, 16.0)   # a hand drawn back to throw
			body.color = base_color.lerp(Color(1.0, 0.5, 0.3), p)
		else:
			visual.scale.y = lerpf(1.0, 0.85, p)
		if state_time >= current_windup:
			_change_state(State.ATTACK)
			swing_hit_started = false
			deflected_this_swing = false
			if current_move == KNIVES:
				_throw_knives()
			else:
				_start_slip()
		return
	super(delta)


func _process_attack(delta: float) -> void:
	if current_move == KNIVES:
		_ease_weapon(0.4, 0.0, delta, 14.0)
		if state_time >= 0.22:
			_next_hit()
		return
	if current_move == SLIP:
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_leave_ghost()
		if state_time >= slip_time:
			_next_hit()
		return
	super(delta)


func _move(delta: float) -> void:
	if state == State.ATTACK and current_move == SLIP:
		velocity = _slip_dir * slip_speed * (1.0 - 0.6 * state_time / slip_time)
		move_and_slide()
		return
	super(delta)


func time_until_impact() -> float:
	if current_move == KNIVES or current_move == SLIP:
		return INF   # (the knives are deflected like arrows: their own cue)
	return super()


## A fan of knives at you: three, five in his second phase.
func _throw_knives() -> void:
	var aim: Vector2 = Vector2.from_angle(aim_pivot.rotation)
	var n: int = knife_fan
	for i in n:
		var k: float = i - (n - 1) * 0.5
		var knife = KNIFE_SCENE.instantiate()
		get_parent().add_child(knife)
		knife.launch(aim_pivot.global_position + aim * 20.0, aim.rotated(k * 0.17), knife_speed, knife_damage, self)
		knife.visual.modulate = Color(0.9, 0.55, 0.5)
		knife.visual.scale = Vector2(0.7, 0.9)
	get_node("/root/Sfx").play("swing", 0.0, 0.1, 1.5)


## The way YOU dodge: away from the blade, a streak of ghosts behind.
func _start_slip() -> void:
	get_node("/root/Sfx").play("dodge", 0.0, 0.05, 0.85)
	var away: Vector2 = (global_position - player.global_position).normalized() if player != null else Vector2.UP
	if away.length() < 0.5:
		away = Vector2.UP
	_slip_dir = away.rotated(randf_range(-0.6, 0.6))
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + _slip_dir * slip_speed * slip_time, 1)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		_slip_dir = _slip_dir.orthogonal()
	_ghost_timer = 0.0
	visual.scale.y = 1.0


func _leave_ghost() -> void:
	var ghost: Node2D = visual.duplicate(0)
	ghost.modulate = Color(0.9, 0.25, 0.2, 0.45)
	for child in ghost.find_children("*", "Light2D", true, false):
		child.queue_free()
	ghost.z_index = -1
	get_parent().add_child(ghost)
	ghost.global_position = visual.global_position
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.25)
	tween.tween_callback(ghost.queue_free)


func _on_second_phase() -> void:
	super()
	knife_fan = 5
	slip_chance = 0.4
