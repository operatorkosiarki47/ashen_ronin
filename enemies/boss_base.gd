class_name BossBase
extends CharacterBody2D
## The shared "skeleton" of every boss. A boss script starts with
## `extends BossBase` and gets all of this for free:
##
##   - health and POSTURE (fills when you deflect, slowly drains back)
##   - STANCE BREAK -> CRITICAL HIT, with the red mark over its head
##   - ENRAGE (phase 2) at half health
##   - dying, the "defeated" signal the arena listens for
##   - RISING AGAIN: the first time its health hits zero it falls... then
##     RISES in a harder SECOND PHASE (full health, new name, new moves).
##     Only beating the second phase wins the fight.
##   - COMBOS: picking one at random (never the same twice in a row),
##     stepping through its hits, each with its own windup (the rhythm)
##   - facing the player, walking around them, getting hit
##
## What a boss writes itself is only what makes it UNIQUE: its moves.
## It does that by filling in the "HOOKS" at the bottom of this file:
## empty functions that this script calls at the right moment, and that
## the boss script replaces with its own version (that's called OVERRIDING).
##
## The numbers (health, speed...) are set per boss in its scene file,
## so they still show up in the Inspector.

## Every boss shares these states. Tests refer to them by number (IDLE = 0...).
## LEAP is for bosses with an evasive move (the archer); others never use it.
enum State { IDLE, WINDUP, ATTACK, RECOVER, STAGGER, BROKEN, EXECUTED, ENRAGE, DEAD, LEAP, REBORN }

## Sent once, when its health reaches zero for good. The arena shows the victory screen.
signal defeated
## Sent when its first health bar runs out and it falls (before rising again).
signal fell
## Sent when it rises again for its second phase.
signal risen
## The player parried `reckoning_parries` of our blows in a row. The arena
## starts a RECKONING skill check (ui/qte.gd).
signal combo_mastered
## FATALITY (arena sets `awaits_fatality`): its last health is gone, but it
## doesn't fall: it kneels, beaten, waiting for the final blow (FINISH HIM).
signal finish_him

const GROUND_STRIKE: PackedScene = preload("res://enemies/lightning_strike.tscn")
## The weapon outline flashes this long before a hit lands: deflect NOW.
## (Matches the player's deflect window, so pressing on the flash works.)
const DEFLECT_CUE: float = 0.23
const CUE_COLOR := Color(1.0, 1.0, 1.0)
## RUSH: a move every boss can use in a combo. It crouches, then dashes up to
## you, around pits and pillars. No hit by itself: the next move of the combo
## has its own windup and its own cue.
const RUSH: int = 100
const RUSH_TIME: float = 0.85           # it gives up after this long
const CUE_COLOR_UNBLOCKABLE := Color(1.0, 0.18, 0.1)

@export_group("Attacks")
@export var idle_time: float = 1.0        # pause between combos
@export var recover_time: float = 0.7     # catching its breath after a combo
@export var enraged_speedup: float = 0.8  # phase 2: windups are this much shorter

@export_group("Movement")
@export var can_move: bool = true
@export var move_speed: float = 100.0
@export var preferred_distance: float = 150.0  # it tries to stay this far from you
@export var distance_tolerance: float = 30.0
@export var strafe_speed: float = 40.0         # circling you when the distance is right
@export var acceleration: float = 700.0

@export_group("Health and Posture")
@export var max_health: float = 450.0
@export var max_posture: float = 150.0
@export var hit_posture_factor: float = 1.0      # how much posture your sword does to it
@export var stagger_time: float = 0.7
@export var broken_time: float = 3.0
@export var posture_regen_delay: float = 3.0
@export var posture_regen_rate: float = 8.0
@export var critical_multiplier: float = 1.0     # critical hits deal this much more damage
@export var critical_stand_distance: float = 0.0 # where the player stands for the finisher (0 = player's default)
@export var enrage_time: float = 1.0

@export_group("Second phase")
## Beaten once, it rises again (turn off for tests that need it to just die).
@export var rises_again: bool = true
@export var reborn_time: float = 3.2          # down, then rising: untouchable meanwhile
@export var second_phase_speedup: float = 0.85  # its windups get this much shorter (again)
@export var second_phase_tempo: float = 0.75    # ...and its pauses between combos
@export var second_phase_health: float = 0.7    # it rises with this much of its health (a new, shorter bar)
## Health bars in all (2 = the usual second phase; the Black Sun has 3).
@export var phases: int = 2

@export_group("Break free")
## Hit it this many times in a row while it's idle or recovering and it
## shrugs off the blows and COUNTERS at once (no mashing!). Staggered = safe.
@export var break_free_hits: int = 3
@export var break_free_window: float = 1.5   # the hits must come this close together

# ---- Set by each boss in its _init() (not tuning numbers, so not in the Inspector) ----
## KEEPING AWAY FROM IT: what it does when you stay out of its reach. It picks
## up its pace (chase_speed), and answers with one of its far_combos.
var far_combos: Array = []
var chase_speed: float = 0.0            # it runs this fast after you (0 = it never runs)
var far_patience: float = 0.9           # it puts up with it for this long
var rush_speed: float = 820.0
var rush_cooldown: float = 3.0
var _far_time: float = 0.0              # you have been out of reach this long
var _rush_rest: float = 0.0
var _walk_was: float = 100.0            # its walking speed at the start (slowed or roused, its run follows)
var display_name: String = "THE BOSS"   # the boss bar and victory screen
var short_name: String = "BOSS"         # "BOSS DEFEATED", "THE BOSS IS ENRAGED!"
var death_hint: String = ""             # tip on the defeat screen
var color_normal: Color = Color.GRAY
var color_enraged: Color = Color.DARK_RED
var color_stagger: Color = Color(0.55, 0.55, 0.7)
var color_broken: Color = Color(0.3, 0.3, 0.4)
var enrage_text_color: Color = Color(1.0, 0.08, 0.08)
var head_height: float = 150.0      # floating texts appear around this height
var _painted_top: float = 0.0        # how high the painted figure really reaches
var body_center: float = 64.0       # where sparks appear
var spark_size: float = 64.0
var broken_squash: float = 0.88     # squashed down while stance-broken
var broken_wobble_speed: float = 7.0
var broken_wobble: float = 0.06
var enrage_tremble: float = 2.5
var death_fall_time: float = 0.6
var walk_bob_speed: float = 9.0
var walk_bob_height: float = 4.0
## How it SOUNDS: what your blade lands on (metal, stone, ice, bone, flesh), how
## its own blows hurt (blade, blunt, pierce), whether they are huge, and its roar.
var hit_material: String = "flesh"
var strike_kind: String = "blade"
var heavy_blows: bool = false
var roar_pitch: float = 1.0
var aura_color: Color = Color(1.0, 0.8, 0.65)   # the faint light around it
var player_potions: int = 3   # potions the player starts this fight with (set per boss)
## Hard mode: windups take this fraction of their usual time (1 = normal).
var windup_scale: float = 1.0
var mikiris_taken: int = 0   # (stats, tests)
## SIGNATURE MOVE: one move per boss has its own sound before it (react by ear).
var signature_move: int = -1
var signature_sound: String = ""
var signature_color: Color = Color(1.0, 0.9, 0.6)
var perils_shown: int = 0   # (tests)
var signatures_shown: int = 0   # (tests)
var step_sound: String = ""   # "" = by size (step / step_heavy), "none" = it floats
var awaits_fatality: bool = false   # set by the arena when finishers are on
var dazed: bool = false             # kneeling, waiting for the fatality
## THE RECKONING: at most once every this many seconds.
var reckoning_cooldown: float = 9.0
## Parries IN A ROW (this boss's attacks) that earn a Reckoning skill check.
## Getting hit, or dodging an attack you could have parried, starts it over.
@export var reckoning_parries: int = 3
var parry_chain: int = 0
var _reckon_timer: float = 0.0
var _watching_player: Node = null
## The second phase: set by each boss in _init().
var second_phase_name: String = ""      # e.g. "THE IRON WARDEN, UNCHAINED"
var second_phase_color: Color = Color(0.5, 0.08, 0.08)
var second_phase_aura: Color = Color(1.0, 0.25, 0.15)
var second_phase_combos: Array = []     # new combos, added to everything it already had
var second_phase: bool = false
var phase: int = 1                     # 1, 2 (second_phase), 3...
var third_phase_name: String = ""
var third_phase_color: Color = Color(0.9, 0.5, 0.45)
var third_phase_combos: Array = []
var _risen: bool = false               # (this fall: already back on its feet)
## TWO AT ONCE (levels/duo_arena.gd): the other one. They take turns, so one
## blow comes at a time; when one falls, the other GRIEVES (grieve()).
var partner: BossBase = null
var grieving: bool = false
var _turn_wait: float = 0.0
var _last_blow: float = 0.0            # when my last combo began (my clock)
var _clock: float = 0.0
var first_display_name: String = ""

## The boss's moves are its own enum; the base only stores the number.
var current_move: int = 0
## Its hitboxes: every one is switched off whenever the state changes.
var hitboxes: Array[Hitbox] = []

## COMBOS: each combo is a list of hits: [move, windup seconds before it].
var combos: Array = []
var enraged_combos: Array = []   # added to the pool in phase 2
## Its instant counter-attack when it breaks free (empty = never breaks free).
var counter_combo: Array = []

@onready var visual: Node2D = $Visual
@onready var body: Polygon2D = $Visual/Body
@onready var aim_pivot: Node2D = $AimPivot
@onready var critical_mark: Node2D = $CriticalMark

var state: State = State.IDLE
var state_time: float = 0.0
var health: float = 300.0
var posture: float = 0.0
var posture_regen_timer: float = 0.0
var enraged: bool = false
var enrage_pending: bool = false
var player: Node2D
var base_color: Color

var combo: Array = []
var last_combo: Array = []
var combo_index: int = 0
var current_windup: float = 0.5
var stagger_length: float = 0.7   # how long the current stagger lasts (some are longer, like a crash)
var hit_streak: int = 0           # hits taken in a row while idle/recovering
var hit_streak_timer: float = 0.0
var break_frees: int = 0          # how many times it broke free (stats, tests)
var live_strikes: Array = []      # its red circles still waiting to strike
var weapon_outlines: Array[Line2D] = []   # pale outlines of its weapon (they flash)
var _cue_was_on: bool = false              # (the glint fires once, as the window opens)

## Its MIND: learns how you fight and adapts (see enemies/boss_mind.gd).
var mind: BossMind
var floor_aim: Vector2 = Vector2.DOWN   # toward the player along the FLOOR (feet to feet)
var strafe_direction: float = 1.0
var walk_cycle: float = 0.0


func _ready() -> void:
	if preload("res://effects/figure_skin.gd").wear(self, scene_file_path.get_file().get_basename()):
		color_normal = Color.WHITE   # the painting has its own colours; tints multiply it
	health = max_health
	_walk_was = maxf(move_speed, 1.0)
	base_color = color_normal
	critical_mark.visible = false
	# A faint light around the boss in its own color, so it stands out in the dark.
	var aura := FlickerLight.make(aura_color, 260.0 + head_height, 0.55, false)
	aura.name = "Aura"
	aura.position = Vector2(0, -body_center)
	add_child(aura)
	FlickerLight.light_up_glows(self)
	GameFeel.ink(visual)
	GameFeel.cast_shadow(self)
	preload("res://effects/motion.gd").attach(self)
	preload("res://enemies/ruin.gd").attach(self, scene_file_path.get_file().get_basename())
	weapon_outlines = WeaponLook.make_vivid(aim_pivot)
	preload("res://enemies/calm_outline.gd").calm(weapon_outlines, 4.0)
	mind = BossMind.new(self)
	mind.adapted.connect(_on_adapted)
	_setup()


## How broken he looks over this health bar (enemies/ruin.gd): from .. to.
func wear_range() -> Vector2:
	if not rises_again and phase == 1:
		return Vector2(0.0, 1.0)
	if phases > 2:
		return Vector2(float(phase - 1), float(phase)) / phases
	return Vector2(0.55, 1.0) if second_phase else Vector2(0.0, 0.55)


## Where words and warnings appear: just over the painted head.
func text_height() -> float:
	if _painted_top == 0.0:
		_painted_top = head_height
		for part in visual.get_children():
			if part is Polygon2D and part.visible and part.name != "Halo":
				for p in part.polygon:
					_painted_top = maxf(_painted_top, -(part.position.y + p.y))
	return minf(_painted_top, head_height * 1.35)


func _physics_process(delta: float) -> void:
	state_time += delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")
	if player != null and mind.player != player:
		mind.watch(player)
	if player != null and _watching_player != player and player.has_signal("attack_resolved"):
		_watching_player = player
		player.attack_resolved.connect(_on_player_resolved)
	_reckon_timer = maxf(_reckon_timer - delta, 0.0)
	mind.tick(delta)
	live_strikes = live_strikes.filter(func(s): return is_instance_valid(s))
	hit_streak_timer -= delta
	if hit_streak_timer <= 0.0:
		hit_streak = 0
	_clock += delta
	_watch_distance(delta)
	if partner != null:
		_watch_partner(delta)
	_tick(delta)
	_update_weapon_cue()

	if state == State.DEAD:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
		move_and_slide()
		return

	if state != State.BROKEN and state != State.EXECUTED:
		posture_regen_timer -= delta
		if posture_regen_timer <= 0.0:
			posture = maxf(posture - posture_regen_rate * delta, 0.0)

	_animate(delta)
	match state:
		State.IDLE:
			_face_player()
			if enrage_pending:
				_start_enrage()
			elif not is_waiting():
				_decide()
		State.WINDUP:
			if current_move == RUSH:
				_rush_windup()
			else:
				_process_windup(delta)
		State.ATTACK:
			if current_move == RUSH:
				_rush()
			else:
				_process_attack(delta)
		State.RECOVER:
			if state_time >= recover_time * mind.rest_factor():
				_change_state(State.IDLE)
		State.STAGGER:
			if state_time >= stagger_length:
				_change_state(State.IDLE)
		State.BROKEN:
			visual.rotation = sin(state_time * broken_wobble_speed) * broken_wobble
			critical_mark.scale = Vector2.ONE * (1.0 + 0.2 * sin(state_time * 12.0))
			if state_time >= broken_time:
				posture = 0.0
				_change_state(State.IDLE)
		State.EXECUTED:
			if state_time >= 2.0:  # safety net
				_change_state(State.IDLE)
		State.ENRAGE:
			visual.position.x = sin(state_time * 60.0) * enrage_tremble
			if state_time >= enrage_time:
				visual.position.x = 0.0
				_change_state(State.IDLE)
		State.REBORN:
			_process_reborn(delta)
		_:
			_process_other_state(delta)

	if is_rushing() and state == State.ATTACK:
		move_and_slide()
	elif _is_pressing():
		velocity = velocity.move_toward((player.global_position - global_position).normalized() * chase_speed * 0.8, acceleration * 2.0 * delta)
		move_and_slide()
	else:
		_move(delta)


# ================= WHEN YOU KEEP AWAY =================
func _watch_distance(delta: float) -> void:
	_rush_rest = maxf(_rush_rest - delta, 0.0)
	if not _player_alive() or is_waiting():
		_far_time = 0.0
	elif global_position.distance_to(player.global_position) > preferred_distance + distance_tolerance + 25.0:
		_far_time += delta
	else:
		_far_time = 0.0


## You are out of reach. If it has had enough of that: one of its far answers
## (and any of `more`). Returns true if it started one.
func _far_answer(more: Array = []) -> bool:
	if _far_time < far_patience * (0.6 if mind.has("hunt") else 1.0) or state_time < _idle_wait():
		return false
	var pool: Array = more.duplicate()
	for c in far_combos:
		if (_rush_rest <= 0.0 and can_move) or not c.any(func(hit): return hit[0] == RUSH):
			pool.append(c)
	if pool.is_empty():
		return false
	_start_combo(_choose(pool))
	return true


## Just rushed up to you, winding up the first blow: it stays on your heels
## (you can still sidestep, dodge or parry: it plants its feet before the blow).
func _is_pressing() -> bool:
	return state == State.WINDUP and combo_index > 0 and combo[combo_index - 1][0] == RUSH and current_windup - state_time > 0.12 \
		and can_move and _player_alive() and global_position.distance_to(player.global_position) > preferred_distance * 0.7


func is_rushing() -> bool:
	return current_move == RUSH and (state == State.WINDUP or state == State.ATTACK)


func _rush_windup() -> void:
	var p: float = minf(state_time / maxf(current_windup, 0.01), 1.0)
	visual.scale.y = lerpf(1.0, 0.86, p)      # low, like a drawn bow
	if state_time >= current_windup:
		_change_state(State.ATTACK)
		_rush_rest = rush_cooldown
		_way = Vector2.ZERO
		Sfx.play("leap", -1.0, 0.05, roar_pitch)


func _rush() -> void:
	_face_player()
	var d: float = global_position.distance_to(player.global_position) if player != null else 0.0
	var stop: float = preferred_distance * 0.85
	if d > stop and state_time < RUSH_TIME and _player_alive():
		var way: Vector2 = (player.global_position - global_position).normalized() if _place() == null else _way_to(player.global_position)
		velocity = way * rush_speed
		return
	velocity *= 0.25
	if d > stop + 150.0:
		_change_state(State.IDLE)      # you got away: it does not swing at the air
	else:
		_next_hit()


# ================= TWO AT ONCE =================
## Still swinging (or about to)? Then the other one holds back.
func is_striking() -> bool:
	return state == State.WINDUP or state == State.ATTACK or state == State.LEAP


func _watch_partner(delta: float) -> void:
	if not is_instance_valid(partner) or partner.health <= 0.0:
		_turn_wait = 0.0
		return
	if partner.is_striking():
		_turn_wait = 0.4          # ...and a breath after he is done
	elif partner.state == State.EXECUTED or partner.state == State.ENRAGE:
		_turn_wait = 0.6          # your execution is not interrupted
	else:
		_turn_wait = maxf(_turn_wait - delta, 0.0)
	# They keep out of each other's way.
	var apart: Vector2 = global_position - partner.global_position
	if apart.length() < 120.0 and (state == State.IDLE or state == State.RECOVER) and can_move:
		var side: Vector2 = apart.normalized() if apart.length() > 1.0 else Vector2.RIGHT * strafe_direction
		velocity += _open_way(side) * acceleration * 0.9 * delta * (1.0 - apart.length() / 120.0)


## Not my turn: the other is striking, or he has waited longer than I have.
func is_waiting() -> bool:
	if partner == null or not is_instance_valid(partner) or partner.health <= 0.0:
		return false
	if _turn_wait > 0.0:
		return true
	return partner.state == State.IDLE and _last_blow > partner._last_blow and state_time < 1.6


## The other one is dead. What is left of me fights like a second phase, at once.
func grieve() -> void:
	if grieving or health <= 0.0 or state == State.DEAD:
		return
	grieving = true
	enrage_pending = false
	posture = 0.0
	var left: float = health
	var full: float = max_health
	second_phase_health = 1.0
	_become_next_phase("%s IS ALONE NOW" % short_name)
	max_health = full
	health = minf(left + full * 0.3, full)
	_change_state(State.ENRAGE)


# ================= COMBOS =================
func _pick_combo() -> Array:
	var pool: Array = combos.duplicate()
	if enraged:
		pool.append_array(enraged_combos)
	# The mind picks: combos that hurt you come up more often (and it
	# avoids repeating the last one).
	return mind.choose(pool, last_combo)


## Pick from any list of combos the same way (for bosses with extra lists,
## like ranged or melee combos).
func _choose(pool: Array) -> Array:
	return mind.choose(pool, last_combo)


## How long to wait between combos: shorter when enraged, and the mind may
## shorten it more (it presses greedy players, rushes you while you drink).
func _idle_wait() -> float:
	return idle_time * (0.6 if enraged else 1.0) * mind.tempo()


func _start_combo(chosen: Array) -> void:
	combo = chosen
	last_combo = chosen
	combo_index = 0
	_last_blow = _clock
	_on_combo_start()
	_start_windup()


func _start_windup() -> void:
	_change_state(State.WINDUP)
	current_move = combo[combo_index][0]
	current_windup = combo[combo_index][1] * (enraged_speedup if enraged else 1.0)
	if second_phase:
		current_windup *= second_phase_speedup
	# READS YOUR TIMING: some strikes are held longer (the cue still flashes right before the hit).
	if current_move != RUSH:
		current_windup *= mind.windup_factor(current_windup)
	current_windup *= windup_scale
	_on_windup_start()
	_face_player()
	# Can't be deflected? The big red PERIL warning. His signature? Its sound.
	if is_unblockable_move():
		_peril_warning()
	elif current_move == signature_move and signature_sound != "":
		_signature_tell()


## Call when a hit of the combo is finished: next hit, or catch its breath.
func _next_hit() -> void:
	combo_index += 1
	if combo_index < combo.size():
		_start_windup()
	else:
		_change_state(State.RECOVER)


func is_last_hit() -> bool:
	return combo_index >= combo.size() - 1


# ================= STATES =================
func _change_state(new_state: State) -> void:
	for hb in hitboxes:
		hb.stop()
	state = new_state
	state_time = 0.0
	visual.rotation = 0.0
	visual.scale.y = 1.0
	critical_mark.visible = false
	match new_state:
		State.STAGGER:
			body.color = color_stagger
			stagger_length = stagger_time
		State.BROKEN, State.EXECUTED:
			body.color = color_broken
			visual.scale.y = broken_squash
			critical_mark.visible = new_state == State.BROKEN
		State.WINDUP, State.ATTACK, State.DEAD:
			pass
		State.IDLE:
			body.color = base_color
			strafe_direction = mind.circle_direction() if mind != null else 1.0
		_:
			body.color = base_color
	_on_state_changed(new_state)


func _start_enrage() -> void:
	enrage_pending = false
	enraged = true
	base_color = color_enraged
	_change_state(State.ENRAGE)
	Sfx.play("roar", 0.0, 0.03, roar_pitch)
	_on_enrage()


# ================= MOVING AROUND =================
func _face_player() -> void:
	if player == null:
		return
	# Aim at the player's body (chest height), from our weapon's height.
	var target: Vector2 = player.global_position + Vector2(0, -30)
	if state == State.WINDUP and mind != null:
		target += mind.aim_lead()   # READS YOUR FOOTWORK: aims where you're going
	aim_pivot.rotation = (target - aim_pivot.global_position).angle()
	var dx: float = player.global_position.x - global_position.x
	var flat: Vector2 = player.global_position - global_position
	if flat.length() > 1.0:
		floor_aim = flat.normalized()   # (slams land along the floor, not toward your chest)
	if absf(dx) > 1.0:
		visual.scale.x = signf(dx)


func _player_alive() -> bool:
	return player != null and player.health > 0.0


## The usual footwork between attacks: walk closer if too far, back off if
## too close, circle around you if the distance is right. He knows the place:
## he goes AROUND pits and pillars, and never backs into them.
func _idle_footwork(speed: float, backpedal_speed: float, circle_speed: float) -> Vector2:
	var to_player: Vector2 = player.global_position - global_position
	var toward: Vector2 = to_player.normalized()
	var d: float = to_player.length()
	var place: Node = _place()
	# A melee fighter with a pit between you comes around it.
	var cut_off: bool = place != null and preferred_distance < 250.0 and d > 110.0 and not place.clear_walk(global_position, player.global_position)
	# (Not his turn: he gives the other one room.)
	var want: float = preferred_distance + (80.0 if is_waiting() and preferred_distance < 250.0 else 0.0)
	if d > want + distance_tolerance or cut_off:
		var goal: Vector2 = player.global_position
		# You keep running? So does it, to where you are GOING. It slows down again near you.
		var hurry: float = clampf((_far_time - 0.4) / 0.8, 0.0, 1.0) * clampf((d - want) / 180.0, 0.0, 1.0)
		if hurry > 0.0 and chase_speed > 0.0:
			speed = lerpf(speed, maxf(speed, chase_speed * move_speed / _walk_was), hurry)
			if "velocity" in player:
				var ahead: Vector2 = goal + player.velocity * clampf(d / 900.0, 0.0, 0.6)
				if place != null and place.is_floor(ahead, 30.0):
					goal = ahead
		return (toward if place == null else _way_to(goal)) * speed
	if d < want - distance_tolerance:
		return _open_way(-toward) * backpedal_speed
	var around: Vector2 = toward.orthogonal() * strafe_direction
	if place != null and not place.is_floor(global_position + around * 75.0, 20.0) and place.is_floor(global_position - around * 75.0, 20.0):
		strafe_direction = -strafe_direction
		around = -around
	return around * circle_speed


## The arena (levels/arena_decor.gd), or null.
func _place() -> Node:
	return get_tree().get_first_node_in_group("arena_decor")


var _way: Vector2 = Vector2.ZERO
var _way_until: float = 0.0

## The way to walk to a spot, thought over a few times a second.
func _way_to(spot: Vector2) -> Vector2:
	var now: float = Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)   # (game time: right in fast tests too)
	if now >= _way_until or _way == Vector2.ZERO:
		var caught: bool = _way != Vector2.ZERO and now < _way_until + 0.2 and get_real_velocity().length() < 15.0   # snagged on a corner
		_way_until = now + (0.3 if caught else 0.12)
		_way = _place().way(global_position, spot, caught)
	return _way


## `dir`, or the closest direction to it that isn't blocked just ahead.
func _open_way(dir: Vector2) -> Vector2:
	var place: Node = _place()
	if place == null:
		return dir
	for turn in [0.0, 0.7 * strafe_direction, -0.7 * strafe_direction, 1.4 * strafe_direction, -1.4 * strafe_direction]:
		if place.is_floor(global_position + dir.rotated(turn) * 70.0, 20.0):
			return dir.rotated(turn)
	return dir


## A spot to appear on that isn't inside a wall or a pit.
func _safe_spot(spot: Vector2) -> Vector2:
	var place: Node = _place()
	return spot if place == null else place.safe_spot(spot)


## The little hop of a walk cycle. Call after move_and_slide().
func _walk_bob(delta: float) -> void:
	if state == State.IDLE and velocity.length() > 20.0:
		var before: int = int(walk_cycle / PI)
		walk_cycle += delta * walk_bob_speed * clampf(velocity.length() / maxf(move_speed, 1.0), 1.0, 1.7)
		if int(walk_cycle / PI) != before:   # a foot comes down
			var heavy: bool = head_height >= 130.0 if step_sound == "" else step_sound == "step_heavy"
			if step_sound != "none":
				Sfx.play("step_heavy" if heavy else "step", -9.0 if heavy else -15.0, 0.12)
		visual.position.y = -absf(sin(walk_cycle)) * walk_bob_height
	else:
		visual.position.y = 0.0


# ================= GETTING HIT =================
## The player's sword hits us. Super armor: it never interrupts our attacks.
func receive_hit(attack: Hitbox) -> String:
	if state == State.DEAD or state == State.REBORN or _is_invulnerable():
		return "dodged"
	# It learned your knives: waiting or resting, it swats them out of the air.
	if mind.has("knives") and (state == State.IDLE or state == State.RECOVER) and attack.get_parent() != null \
			and attack.get_parent().is_in_group("knife") and randf() < 0.65:
		Sfx.play("deflect", -4.0, 0.1, 1.4)
		GameFeel.spark(get_parent(), attack.global_position, Color(1.0, 0.85, 0.6), 26.0)
		return "deflected"
	if state != State.BROKEN:
		_add_posture(attack.posture_damage * hit_posture_factor)
	mind.on_boss_hit(state == State.IDLE or state == State.RECOVER)
	_take_damage(attack.damage)
	_count_hit()
	return "hit"


## BREAK FREE: count hits taken while idle or recovering. Too many in a
## row and it counter-attacks right away. (Staggered or broken: no counting,
## those openings are yours.)
func _count_hit() -> void:
	if state != State.IDLE and state != State.RECOVER:
		return
	if counter_combo.is_empty() or health <= 0.0:
		return
	hit_streak += 1
	hit_streak_timer = break_free_window
	if hit_streak >= maxi(break_free_hits - mind.break_free_bonus(), 2):
		_break_free()


func _break_free() -> void:
	hit_streak = 0
	break_frees += 1
	Sfx.play("heavy_swing", 2.0)
	_start_combo(counter_combo)


func can_be_critically_hit() -> bool:
	return state == State.BROKEN


func begin_critical() -> void:
	_change_state(State.EXECUTED)


func receive_critical(damage: float) -> void:
	GameFeel.spark(get_parent(), global_position + Vector2(0, -body_center), Color(1.0, 0.3, 0.25), spark_size)
	posture = 0.0
	_take_damage(damage * critical_multiplier)
	if state == State.EXECUTED:
		_change_state(State.STAGGER)


func _take_damage(damage: float) -> void:
	health -= damage
	visual.modulate = Color(2.5, 2.5, 2.5)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.15)
	# FLINCH: the body jerks (leans) for an instant, then snaps back.
	visual.skew = randf_range(0.12, 0.2) * (1.0 if randf() < 0.5 else -1.0)
	create_tween().tween_property(visual, "skew", 0.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if health <= 0.0:
		_die()
	elif not enraged and health <= max_health * 0.5:
		enrage_pending = true  # roars as soon as its current action finishes


func _add_posture(amount: float) -> void:
	posture_regen_timer = posture_regen_delay
	if state == State.BROKEN or state == State.EXECUTED or state == State.DEAD:
		return
	posture += amount
	if posture >= max_posture:
		posture = max_posture
		_change_state(State.BROKEN)
		Sfx.play("stance_break")
		GameFeel.hitstop(self, 0.15)
		# The big moment: a burst of sparks, the screen flares, the camera leans in.
		GameFeel.impact(get_parent(), global_position + Vector2(0, -body_center), Vector2.ZERO, Color(1.0, 0.6, 0.2), 1.8)
		GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.6, 0.25, 0.9), 150.0)
		GameFeel.screen_pulse(self, 0.8)
		if player != null and player.has_method("punch_zoom"):
			player.punch_zoom(0.08)
			player.shake(6.0, 0.25)


func _die() -> void:
	health = 0.0
	if rises_again and phase < phases:
		_fall_for_rebirth()
		return
	if awaits_fatality:
		_kneel_for_fatality()
		return
	_change_state(State.DEAD)
	body.color = color_broken
	remove_from_group("enemy")
	$CollisionShape2D.set_deferred("disabled", true)  # you can walk over it
	GameFeel.hitstop(self, 0.35, 0.1)
	Sfx.play("stance_break", 2.0, 0.0)
	var tween := create_tween().set_parallel(true)
	(get_node("Motion") as Node).fall(tween, -1.45 * visual.scale.x, death_fall_time)
	tween.tween_property(visual, "modulate", Color(0.6, 0.6, 0.6, 1.0), death_fall_time)
	tween.tween_property(aim_pivot, "modulate:a", 0.0, 0.4)
	defeated.emit()


# ================= THE DEFLECT CUE =================
## The weapon's outline flashes WHITE in the last moment before a hit lands
## (deflect now!), or RED if the hit can't be deflected (dodge!).
func _update_weapon_cue() -> void:
	var color: Color = WeaponLook.OUTLINE_COLOR
	var width: float = WeaponLook.OUTLINE_WIDTH
	var cue: bool = false
	if (state == State.WINDUP or state == State.ATTACK) and not is_rushing() and not (Run.has_mod("no_tells") and not is_unblockable_move()):
		var t: float = time_until_impact()
		if t >= 0.0 and t <= DEFLECT_CUE:
			color = Settings.peril_color() if is_unblockable_move() else Settings.cue_color()
			width = 3.0
			cue = true
		elif t > DEFLECT_CUE and t <= DEFLECT_CUE + 0.42:
			# The blade HEATS UP as the blow gets near, so the flash is no surprise.
			var near: float = 1.0 - (t - DEFLECT_CUE) / 0.42
			color = color.lerp(Settings.peril_color() if is_unblockable_move() else Color(1.0, 0.62, 0.18), near * 0.85)
			width = lerpf(WeaponLook.OUTLINE_WIDTH, 2.8, near)
	# The moment the window OPENS: a star of light glints on the blade.
	if cue and not _cue_was_on:
		GameFeel.glint(get_parent(), _blade_tip(), Settings.peril_color() if is_unblockable_move() else (Color(1.0, 0.95, 0.75) if not Settings.colorblind else Settings.cue_color()))
	_cue_was_on = cue
	for line in weapon_outlines:
		line.default_color = color
		line.width = width


## Where the glint shines: the point of the weapon farthest from the boss's
## hand (its outline's tip). No weapon outline: at its hand.
func _blade_tip() -> Vector2:
	var best: Vector2 = aim_pivot.global_position
	var best_d: float = -1.0
	for line in weapon_outlines:
		if not is_instance_valid(line) or not line.is_visible_in_tree():
			continue
		for p in line.points:
			var g: Vector2 = line.to_global(p)
			var d: float = g.distance_to(aim_pivot.global_position)
			if d > best_d:
				best_d = d
				best = g
	return best


# ================= RISING AGAIN: the second phase =================
## Health hit zero for the first time: it FALLS... but it isn't over.
func _fall_for_rebirth() -> void:
	_risen = false
	_change_state(State.REBORN)
	fell.emit()
	body.color = color_broken
	posture = 0.0
	enrage_pending = false
	for strike in live_strikes:
		if is_instance_valid(strike):
			strike.queue_free()   # its pending attacks fizzle out
	GameFeel.hitstop(self, 0.3, 0.1)
	Sfx.play("stance_break", 2.0, 0.0)
	var tween := create_tween().set_parallel(true)
	(get_node("Motion") as Node).fall(tween, -1.45 * visual.scale.x, death_fall_time)
	tween.tween_property(aim_pivot, "modulate:a", 0.0, 0.4)


## Lying still... then rising, health pouring back in.
func _process_reborn(_delta: float) -> void:
	var rise_start: float = reborn_time * 0.45
	if state_time < rise_start:
		visual.rotation = -1.45 * visual.scale.x
		return
	var p: float = minf((state_time - rise_start) / (reborn_time - rise_start), 1.0)
	if not _risen:
		_risen = true
		_become_next_phase()
	# Rising: back on its feet, trembling with power, the bar refilling.
	visual.rotation = lerpf(-1.45 * visual.scale.x, 0.0, smoothstep(0.0, 0.55, p))   # dragged upright, like a puppet
	visual.position.x = sin(state_time * 50.0) * enrage_tremble * (1.0 - p)
	body.color = color_broken.lerp(base_color, p)
	health = max_health * p
	aim_pivot.modulate.a = p
	if p >= 1.0:
		health = max_health
		visual.position.x = 0.0
		_change_state(State.IDLE)


func _become_next_phase(words: String = "...AND RISES AGAIN") -> void:
	phase += 1
	second_phase = true
	enraged = true          # phase 2 keeps everything the enraged boss had...
	if first_display_name == "":
		first_display_name = display_name
	var called: String = third_phase_name if phase > 2 else second_phase_name
	if called != "" and not grieving:
		display_name = called
	base_color = third_phase_color if phase > 2 else second_phase_color
	max_health *= second_phase_health
	combos = combos + (third_phase_combos if phase > 2 else second_phase_combos)   # ...plus new moves
	idle_time *= second_phase_tempo
	recover_time *= second_phase_tempo
	var aura: PointLight2D = get_node_or_null("Aura")
	if aura != null:
		aura.color = second_phase_aura
		aura.energy = 0.9
	GameFeel.shockwave(get_parent(), global_position, second_phase_aura, 200.0)
	GameFeel.screen_pulse(self, 0.9)
	GameFeel.impact(get_parent(), global_position + Vector2(0, -body_center), Vector2.ZERO, second_phase_aura, 1.6)
	Sfx.play("slam", 2.0, 0.0)
	Sfx.play("roar", 2.0, 0.0, roar_pitch * 0.88)
	if player != null and player.has_method("shake"):
		player.shake(10.0, 0.6)
	if phase > 2:
		_on_third_phase()
	else:
		_on_second_phase()
	risen.emit()


# ================= GROUND STRIKES =================
## Mark a red circle on the floor at `where`; after `delay` seconds
## something (see lightning_strike.gd's styles) crashes down on it.
func ground_strike(where: Vector2, delay: float, damage: float, style: String, radius: float = 70.0) -> Node:
	var strike = GROUND_STRIKE.instantiate()
	strike.delay = delay
	strike.damage = damage
	strike.style = style
	strike.radius = radius
	strike.caster = self
	get_parent().add_child(strike)
	strike.global_position = where
	live_strikes.append(strike)
	return strike


## Seconds until the next of our circles strikes (INF if none).
func next_strike_time() -> float:
	var best: float = INF
	for strike in live_strikes:
		if is_instance_valid(strike):
			best = minf(best, strike.time_until_strike())
	return best


# ================= HOOKS: each boss fills these in =================
## Once, when the boss enters the level (connect hitboxes, set damage...).
func _setup() -> void:
	pass

## Every frame, before anything else (timers...).
func _tick(_delta: float) -> void:
	pass

## Every frame, before the state logic: pose the weapon for the current state.
func _animate(_delta: float) -> void:
	pass

## IDLE: decide whether (and which) combo to start.
func _decide() -> void:
	pass

## WINDUP: the telegraph. Call _change_state(State.ATTACK) when it's over.
func _process_windup(_delta: float) -> void:
	pass

## ATTACK: the strike. Call _next_hit() when it's over.
func _process_attack(_delta: float) -> void:
	pass

## A state the base doesn't know (like the archer's LEAP).
func _process_other_state(_delta: float) -> void:
	pass

## Walking, dashing, lunging. Must call move_and_slide().
func _move(_delta: float) -> void:
	move_and_slide()

## Seconds until the current attack can hit (for tests, AI, sounds...).
func time_until_impact() -> float:
	return INF

func _on_combo_start() -> void:
	pass

func _on_windup_start() -> void:
	pass

func _on_state_changed(_new_state: State) -> void:
	pass

## Extra roar effects (sound, screen shake).
func _on_enrage() -> void:
	pass

## Its second phase begins: new tricks (each boss adds its own).
func _on_second_phase() -> void:
	pass

## Its third (only the Black Sun has one).
func _on_third_phase() -> void:
	pass

## True while it can't be hit (mid-leap...).
func _is_invulnerable() -> bool:
	return false

## Can bleed and burning hurt us right now? (player/afflictions.gd)
func can_take_status() -> bool:
	return health > 0.0 and state != State.DEAD and state != State.REBORN and state != State.EXECUTED and not _is_invulnerable()


## Hurt by bleed or fire: damage only (no posture, no learning).
func take_status_damage(amount: float) -> void:
	if can_take_status():
		_take_damage(amount)

## True if the current move can't be deflected (its cue flashes red).
func is_unblockable_move() -> bool:
	return false


## Would `move` be unblockable? (For the mind, reading a combo's shape.)
func move_unblockable(move: int) -> bool:
	var was: int = current_move
	current_move = move
	var red: bool = is_unblockable_move()
	current_move = was
	return red


# ================= ADAPTING =================
## The mind switched on a new tactic: tell the player (once per tactic).
func _on_adapted(_tactic: String, text: String) -> void:
	if health <= 0.0:
		return
	Sfx.play("vanish", -6.0, 0.05, 0.7)
	# Its eyes flare for a moment: it has seen through you.
	visual.modulate = Color(1.6, 1.3, 2.2)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.5)


# ================= MIKIRI, BLASTS =================
## The player dodged INTO our red attack (player.gd, _try_mikiri): the
## attack is broken off and our posture takes a huge blow. Only works while
## we're actually attacking. Returns true if it counted.
func receive_mikiri(posture_fraction: float) -> bool:
	if state != State.WINDUP and state != State.ATTACK:
		return false
	mikiris_taken += 1
	mind.on_mikiri()
	for hb in hitboxes:
		hb.stop()
	_add_posture(max_posture * posture_fraction)
	if state != State.BROKEN:
		_change_state(State.STAGGER)
		stagger_length = stagger_time + 0.5
	return true


## An explosion or a hazard caught us (levels/barrel.gd, levels/hazard.gd).
## Returns true if it hurt.
func receive_blast(damage: float, posture_damage: float) -> bool:
	if state == State.DEAD or state == State.REBORN or state == State.EXECUTED or _is_invulnerable() or health <= 0.0:
		return false
	_take_damage(damage)
	if health > 0.0 and state != State.REBORN:
		_add_posture(posture_damage)
	return true


# ================= THE RECKONING =================
## Every attack of ours that reaches the player: was it deflected?
func _on_player_resolved(result: String, attack: Hitbox) -> void:
	if attack == null or attack.attacker != self:
		return
	if result == "deflected":
		parry_chain += 1
		_check_combo_mastered()
	elif result == "dodged" and attack.unblockable:
		pass   # dodging a red attack is the right answer: the chain holds
	else:
		parry_chain = 0   # hit, or dodged instead of parried


## Enough parries in a row (any deflect counts): the player has earned a
## Reckoning, right on that parry.
func _check_combo_mastered() -> void:
	if health <= 0.0 or _reckon_timer > 0.0 or parry_chain < parries_needed():
		return
	parry_chain = 0
	_reckon_timer = reckoning_cooldown
	combo_mastered.emit()


## (One fewer with the katana's "Early Judgement", player/skill_tree.gd.)
func parries_needed() -> int:
	var early: bool = player != null and player.has_method("has_flag") and player.has_flag("reckon_early")
	return maxi(reckoning_parries - 1, 2) if early else reckoning_parries


## The player passed a Reckoning: a heavy cut (RECKONING_SHARE of his health,
## `score` 0..1 from the skill check). A PERFECT one cuts a quarter deeper and
## leaves us reeling longer.
func receive_reckoning(score: float, perfect_run: bool, chain: float = 1.0) -> void:
	if state == State.DEAD or state == State.REBORN or health <= 0.0:
		return
	# A share of his life, a little more if you are built for criticals.
	var power: float = clampf((player.critical_damage if player != null and "critical_damage" in player else 50.0) / 50.0, 0.8, 1.4)
	var damage: float = max_health * RECKONING_SHARE * power * (0.85 + 0.15 * clampf(score, 0.0, 1.0)) * (RECKONING_PERFECT if perfect_run else 1.0) * chain
	receive_critical(damage / maxf(critical_multiplier, 0.1))   # (his own multiplier is for real criticals)
	if health <= 0.0 or state == State.DEAD or state == State.REBORN:
		return
	posture = max_posture * 0.25   # (the critical wiped it: he comes back a little shaken)
	_change_state(State.STAGGER)
	stagger_length = stagger_time + (0.7 if perfect_run else 0.3)

const RECKONING_SHARE: float = 0.07      # of his full health
const RECKONING_PERFECT: float = 1.25


# ================= PERIL AND SIGNATURE TELLS =================
const PerilSign = preload("res://effects/peril_sign.gd")

## An attack that can't be deflected is coming: the red 危 over its head,
## a war drum, red at the edges of the screen.
func _peril_warning() -> void:
	perils_shown += 1
	var sign := PerilSign.new()
	sign.color = Settings.peril_color()
	sign.position = Vector2(0, -text_height() - 40)
	add_child(sign)
	var sfx: Node = get_node("/root/Sfx")
	sfx.play("peril", 2.0, 0.0)
	sfx.play("peril_drum", 0.0, 0.03)
	GameFeel.screen_pulse(self, 0.15, 0.45)
	if player != null and player.has_method("shake"):
		player.shake(3.0, 0.15)


## Its signature move: a sound all its own, and its body shimmers.
func _signature_tell() -> void:
	signatures_shown += 1
	get_node("/root/Sfx").play(signature_sound, 1.0, 0.03)
	visual.modulate = Color(1.0 + signature_color.r, 1.0 + signature_color.g, 1.0 + signature_color.b)
	create_tween().tween_property(visual, "modulate", Color.WHITE, 0.35)
	GameFeel.shockwave(get_parent(), global_position, Color(signature_color, 0.6), 70.0 + head_height * 0.3)


# ================= FATALITY =================
## Beaten for good, with finishers on: it sinks to one knee, its weapon
## drooping, and waits. The arena plays the fatality, then calls
## complete_fatality().
func _kneel_for_fatality() -> void:
	dazed = true
	_change_state(State.DEAD)
	body.color = color_broken
	for hb in hitboxes:
		hb.stop()
	for strike in live_strikes:
		if is_instance_valid(strike):
			strike.queue_free()
	critical_mark.visible = true
	GameFeel.hitstop(self, 0.3, 0.06)
	get_node("/root/Sfx").play("stance_break", 2.0, 0.0, 0.8)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(visual, "scale:y", 0.8, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_property(visual, "rotation", 0.14 * visual.scale.x, 0.4)
	tween.tween_property(aim_pivot, "rotation", PI * 0.5, 0.5)
	finish_him.emit()


## The fatality is over (the arena's finisher): it's gone. The victory follows.
func complete_fatality() -> void:
	dazed = false
	critical_mark.visible = false
	remove_from_group("enemy")
	$CollisionShape2D.set_deferred("disabled", true)
	defeated.emit()
