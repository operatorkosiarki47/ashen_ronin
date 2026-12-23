extends CharacterBody2D
## The player character, seen from above at an angle (top-down, "3/4 view").
##
## How the angled view works:
## - The Player's origin (0, 0) is at its FEET.
## - The collision shape is only a small flat box around the feet,
##   because only your feet touch the ground; your body "sticks up" from it.
## - The level sorts everything by Y ("Y Sort"): whatever is lower on screen
##   is closer to the camera, so it gets drawn in front.
##
## STATES: the player is always in exactly ONE state. Each state has its own
## rules (while dodging you can't steer; while walking you can).
## This is called a "state machine", the backbone of every fighting game.
enum State { MOVE, DODGE, ATTACK, DEFLECT, HURT, CRITICAL, DEAD, HEAL }

## Sent when health runs out (not in training mode). The level shows "YOU DIED".
signal died
## Sent whenever an attack reaches you: "hit", "deflected" or "dodged".
## (Bosses listen, to learn how you fight: see enemies/boss_mind.gd.)
signal attack_resolved(result: String, attack: Hitbox)
## Sent when you start an action: "attack", "deflect", "dodge" or "potion".
signal action_started(what: String)
## Sent whenever you lose health (any cause: hits, blasts, hazards).
signal damaged(amount: float)
## Sent when you MIKIRI-counter a red attack (dodge INTO it).
signal mikiri_countered
## A perfect last-moment dodge opened a COUNTER window.
signal perfect_dodged
## A counter strike (the swing in that window) landed.
signal counter_landed
## The parry streak paid out knives (how many).
signal streak_rewarded(knives_given: int)

# ---------- Tuning (all of these show up in the Inspector) ----------
@export_group("Movement")
@export var speed: float = 260.0         # top walking speed, pixels per second
@export var acceleration: float = 2400.0 # how quickly you reach top speed (and stop)

@export_group("Dodge")
@export var dodge_speed: float = 700.0          # speed at the start of the dodge
@export var dodge_duration: float = 0.22        # seconds the dodge lasts
@export var dodge_invincible_time: float = 0.19 # seconds of invincibility ("i-frames") at the start
@export var dodge_cooldown: float = 0.3         # seconds after a dodge before you can dodge again
@export var dodge_buffer_time: float = 0.12     # pressing dodge slightly too early still counts

@export_group("Aiming")
@export var aim_height: float = 30.0 # we aim from the chest, not the feet (pixels above the feet)

@export_group("Attack")
@export var attack_damage: float = 10.0
@export var attack_posture_damage: float = 8.0
@export var attack_windup: float = 0.07       # seconds raising the sword (no damage yet)
@export var attack_active: float = 0.10       # seconds the swing can hit ("active frames")
@export var attack_recovery: float = 0.20     # seconds recovering (you're open to hits!)
@export var attack_buffer_time: float = 0.15  # click a bit early to chain the next swing
@export var combo_length: int = 3             # swings in a full combo
@export var combo_cooldown: float = 0.6       # seconds you can't attack after the LAST hit of a full combo
@export var swing_angle: float = 1.3          # half the swing arc, in radians (1.3 = ~75 degrees)

@export_group("Deflect")
@export var deflect_window: float = 0.23        # seconds after clicking where a hit gets DEFLECTED
@export var deflect_recovery: float = 0.25      # seconds after the window where you're exposed
@export var deflect_move_speed: float = 0.35    # walking speed while deflecting (35% of normal)
@export var deflect_max_angle: float = 100.0    # attacks must come from within this many degrees of where you aim
@export var deflect_flash_time: float = 0.4     # how long the sword glows red after a successful deflect
## LATE DEFLECT: press deflect just AFTER getting hit (within this many
## seconds) and you get part of the damage back.
## SPAM PENALTY: pressing deflect again soon after a deflect that caught
## nothing shrinks the timing window each time (mashing stops working).
@export var deflect_spam_memory: float = 0.7    # a miss is "remembered" this long
@export var deflect_spam_shrink: float = 0.4    # each spammed press: window x this
@export var late_deflect_window: float = 0.12
@export var late_deflect_damage: float = 0.5     # fraction of the damage you still take (0.5 = half)

@export_group("Critical Hit")
@export var critical_range: float = 130.0     # how close a broken enemy must be
@export var critical_damage: float = 50.0
@export var critical_distance: float = 60.0   # where we stand during the blow (from enemy)
@export var critical_step_time: float = 0.12  # stepping in

@export_group("Health")
@export var max_health: float = 100.0
@export var hurt_duration: float = 0.3   # seconds stunned after getting hit
@export var hurt_knockback: float = 320.0
@export var parried_recoil: float = 220.0  # knocked back when an enemy parries our swing
@export var respawn_on_death: bool = false  # training mode: refill health instead of dying

@export_group("Healing Potion")
@export var max_potions: int = 1
@export var potion_heal: float = 60.0
@export var potion_drink_time: float = 0.9    # the whole drinking animation
@export var potion_heal_point: float = 0.6    # health arrives at this moment (hit before = heal minus damage)
@export var potion_move_speed: float = 0.35   # you can only shuffle while drinking
@export var parries_to_refill: int = 3        # successful deflects that refill an empty potion

@export_group("Throwing Knives")
@export var max_knives: int = 5
@export var knife_cooldown: float = 0.35     # seconds between throws
@export var knife_speed: float = 1150.0
@export var knife_damage: float = 6.0       # less than a sword cut...
@export var knife_posture: float = 12.0     # ...but it chips at their stance from afar

@export_group("Parry Streak")
## Deflects in a row without being hit: every `streak_step` of them gives a
## knife back (two once the streak reaches `streak_big`). Getting hit ends it.
@export var streak_step: int = 4
@export var streak_big: int = 12

@export_group("Dodge Counter")
## Dodge a blow at the LAST moment (it lands this soon after the dodge
## starts) and a COUNTER window opens: your next swing hits much harder.
@export var counter_perfect_time: float = 0.13
@export var counter_window: float = 1.0
@export var counter_damage_mult: float = 2.2
@export var counter_posture_mult: float = 2.5

@export_group("Mikiri Counter")
## Dodge TOWARD a red (unblockable) attack as it lands: you slip through it
## and stamp on the attacker, shattering its posture.
@export var mikiri_posture: float = 0.4     # fraction of the attacker's max posture
@export var mikiri_angle: float = 60.0      # dodge within this many degrees of the attacker
@export var mikiri_range: float = 320.0
@export var mikiri_guard: float = 0.35      # untouchable this long after a mikiri

const SWORD_DEFLECT_POSE: float = -1.35  # sword held across the body (radians)

# ---------- Nodes ----------
@onready var visual: Node2D = $Visual
@onready var eye: ColorRect = $Visual/Eye
@onready var aim_pivot: Node2D = $AimPivot
@onready var sword_pivot: Node2D = $AimPivot/SwordPivot
@onready var sword: Node2D = $AimPivot/SwordPivot/Sword
@onready var sword_glow: Polygon2D = $AimPivot/SwordPivot/Sword/DeflectGlow
@onready var hitbox: Hitbox = $AimPivot/SwordHitbox
@onready var health_bar: Bar = $HealthBar
@onready var camera: Camera2D = $Camera2D
@onready var feet_shape: CollisionShape2D = $CollisionShape2D
@onready var flask: Node2D = $Visual/Flask

# Collision layers (named in Project Settings > Layer Names > 2D Physics).
const PLAYER_BODY_LAYER: int = 4
const ENEMY_BODY_LAYER: int = 5
var passing_through_enemies: bool = false  # dodging through an enemy's body

# ---------- Current situation ----------
var state: State = State.MOVE
var state_time: float = 0.0          # seconds spent in the current state
var facing: Vector2 = Vector2.DOWN   # always points at the mouse; ALL attacks go this way
var last_move_direction: Vector2 = Vector2.DOWN  # last way we walked; used by the dodge
var is_invincible: bool = false
var health: float = 100.0
var potions: int = 1          # potions you can drink right now
var parry_charge: int = 0     # deflects collected toward refilling the potion
var potion_healed: bool = false  # has the current drink healed yet?
var late_deflect_timer: float = 0.0   # >0: a late deflect can still soften the last hit
var late_deflect_refund: float = 0.0  # health given back by a late deflect
var pull_velocity: Vector2 = Vector2.ZERO  # being dragged by a chain (see pull_toward)
var pull_timer: float = 0.0
## Hard mode: hits hurt this much more.
var damage_taken_scale: float = 1.0
var can_refill_potion: bool = true   # (the "No potions" modifier turns it off)
var knives: int = 5
var knife_timer: float = 0.0
var mikiri_timer: float = 0.0
var parry_streak: int = 0       # deflects in a row without taking a hit
var best_streak: int = 0
var counter_timer: float = 0.0  # >0: the counter window is open
var counter_swing: bool = false # the current swing is a counter strike
var _counter_spent: bool = false # (one counter per dodge)
var _counter_aura: Node2D

var dodge_direction: Vector2 = Vector2.ZERO
var dodge_cooldown_timer: float = 0.0 # time left before we may dodge again
var dodge_buffer_timer: float = 0.0   # time left on a "remembered" dodge press

var attack_direction: Vector2 = Vector2.RIGHT # locked when a swing starts
var attack_buffer_timer: float = 0.0
var swing_side: float = 1.0  # flips every swing, so combos swing back and forth
var combo_count: int = 0                # which hit of the combo we're on (1, 2, 3); 0 = not attacking
var combo_cooldown_timer: float = 0.0   # time left before we may attack again after a full combo

const SWORD_COOLDOWN_TINT := Color(0.5, 0.5, 0.55)  # sword looks dull while on cooldown
const HURT_TINT := Color(0.74, 0.32, 0.28)   # a dark, short flash when he is hit
const SWORD_DEFLECT_FLASH := Color(2.4, 0.56, 0.3)  # white-hot ember (values above 1 = extra bright)
var deflect_flash_timer: float = 0.0    # time left on the red "you deflected!" glow
var deflect_spam: int = 0               # deflects in a row that caught nothing
var deflect_spam_timer: float = 0.0     # >0: the last miss still counts
var current_deflect_window: float = 0.23 # this press's window (shrinks when mashing)

var critical_target: Node2D             # the broken enemy we're finishing
var critical_stand_position: Vector2    # where we step to for the blow
var critical_landed: bool = false       # has the blow hit yet? (only once!)
const Execution = preload("res://player/execution.gd")   # every weapon has its own
var execution: RefCounted = null

var shake_strength: float = 0.0         # screen shake (see shake())
var shake_time_left: float = 0.0
var shake_duration: float = 0.0

## THE LIVING CAMERA: it leans toward the boss (so you see more of the
## fight), pulls back a little when he's far, and JOLTS on big blows.
const CAMERA_HOME := Vector2(0, -30)
@export var camera_lead: float = 0.22        # how far it leans toward the boss (0 = never)
@export var camera_lead_max: float = 170.0
@export var camera_far_zoom: float = 0.9      # zoom when the boss is far away (1 = never pulls back)
## A CHAIN of quick deflects rings higher and hits harder each time.
const DEFLECT_CHAIN_TIME: float = 1.4
var deflect_chain: int = 0
var deflect_chain_timer: float = 0.0
## Dodging leaves fading ghosts of you behind.
const AFTERIMAGE_EVERY: float = 0.035
var afterimage_timer: float = 0.0

var camera_kick: Vector2 = Vector2.ZERO        # a jolt, springing back (see kick())
var zoom_punch: float = 0.0                    # a quick zoom-in, fading (see punch_zoom())
var camera_zoom: float = 1.0


func _ready() -> void:
	preload("res://effects/figure_skin.gd").wear(self, "hero")   # the painted body
	var progress: Node = get_node_or_null("/root/Progress")
	if progress != null and "charms" in progress:
		charms = progress.charms.duplicate()
	equip(str(progress.weapon) if progress != null and "weapon" in progress else Weapons.DEFAULT)
	health = max_health
	potions = max_potions
	knives = max_knives
	GameFeel.warm_up(self)   # build the effect shaders now, not mid-fight
	# The ring at your feet that shows WHEN to deflect.
	var cue := DeflectCue.new()
	cue.name = "DeflectCue"
	cue.player = self
	add_child(cue)
	# A pale soul-light around the wanderer: you can always see yourself in the dark.
	var soul := FlickerLight.make(Color(0.8, 0.84, 0.86), 330.0, 0.62, false)
	soul.name = "SoulLight"
	soul.position = Vector2(0, -30)
	add_child(soul)
	FlickerLight.light_up_glows(self)
	GameFeel.ink(visual, true)
	GameFeel.cast_shadow(self)
	preload("res://effects/motion.gd").attach(self)
	health_bar.set_ratio(1.0)
	hitbox.hit_landed.connect(_on_sword_hit_landed)


# Godot calls this function 60 times per second, in sync with physics.
# "delta" is the time since the last call (about 0.0167 seconds).
func _physics_process(delta: float) -> void:
	state_time += delta

	# Count down our timers (never below zero).
	dodge_cooldown_timer = maxf(dodge_cooldown_timer - delta, 0.0)
	dodge_buffer_timer = maxf(dodge_buffer_timer - delta, 0.0)
	attack_buffer_timer = maxf(attack_buffer_timer - delta, 0.0)
	combo_cooldown_timer = maxf(combo_cooldown_timer - delta, 0.0)
	deflect_flash_timer = maxf(deflect_flash_timer - delta, 0.0)
	late_deflect_timer = maxf(late_deflect_timer - delta, 0.0)
	deflect_spam_timer = maxf(deflect_spam_timer - delta, 0.0)
	deflect_chain_timer = maxf(deflect_chain_timer - delta, 0.0)
	knife_timer = maxf(knife_timer - delta, 0.0)
	mikiri_timer = maxf(mikiri_timer - delta, 0.0)
	counter_timer = maxf(counter_timer - delta, 0.0)
	_tick_weapon(delta)
	_tick_art(delta)
	if late_deflect_timer > 0.0 and Input.is_action_just_pressed("deflect"):
		_late_deflect()

	# Input buffering: remember a press for a short moment, so a press that
	# comes slightly too early still counts instead of being "eaten".
	if Input.is_action_just_pressed("dodge"):
		dodge_buffer_timer = dodge_buffer_time
	if Input.is_action_just_pressed("attack"):
		attack_buffer_timer = attack_buffer_time

	_update_aim()

	if Input.is_action_just_pressed("throw"):
		_try_throw_knife()
	if InputMap.has_action("skill") and Input.is_action_just_pressed("skill"):
		try_art()

	# Run the rules of whichever state we're in.
	match state:
		State.MOVE:
			_state_move(delta)
		State.DODGE:
			_state_dodge(delta)
		State.ATTACK:
			_state_attack(delta)
		State.DEFLECT:
			_state_deflect(delta)
		State.HURT:
			_state_hurt(delta)
		State.CRITICAL:
			_state_critical(delta)
		State.DEAD:
			velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
		State.HEAL:
			_state_heal(delta)

	# Show the combo cooldown: dull sword = can't attack yet.
	# (Deflect and critical control the sword's look themselves.)
	if state != State.DEFLECT and state != State.CRITICAL:
		sword.modulate = SWORD_COOLDOWN_TINT if combo_cooldown_timer > 0.0 else Color.WHITE

	# PARRY INDICATOR: after a successful deflect the sword flashes bright
	# red with a glow, fading out. This wins over every other sword look.
	if deflect_flash_timer > 0.0:
		var strength: float = deflect_flash_timer / deflect_flash_time  # 1 -> 0
		sword.modulate = Color.WHITE.lerp(SWORD_DEFLECT_FLASH, strength)
		sword_glow.visible = true
		sword_glow.modulate.a = strength
	elif counter_timer > 0.0:
		# COUNTER READY: the blade burns ice-blue (and blinks as the window closes).
		var blink: bool = counter_timer > 0.3 or fmod(counter_timer * 14.0, 1.0) < 0.5
		sword.modulate = Color(1.2, 1.9, 2.3) if blink else Color.WHITE
		sword_glow.visible = blink
		sword_glow.modulate = Color(0.4, 0.9, 1.0, 0.9)
	else:
		sword_glow.visible = false

	# After a dodge through an enemy, become solid again, but only once we've
	# fully stepped out of its body (otherwise the two bodies would shove).
	if passing_through_enemies and state != State.DODGE and not _overlapping_enemy_body():
		_set_pass_through_enemies(false)

	# Move! move_and_slide uses "velocity" and slides along walls and pillars.
	move_and_slide()


# _process runs every drawn frame (not tied to physics). Good for pure visuals.
func _process(delta: float) -> void:
	_animate_style(delta)
	_update_camera(delta)


## Shake the screen. strength = pixels, duration = seconds.
func shake(strength: float, duration: float) -> void:
	strength *= GameFeel.shake_scale
	if strength <= 0.01:
		return
	# A weaker shake never cuts a stronger one short.
	var current: float = shake_strength * (shake_time_left / shake_duration) if shake_time_left > 0.0 else 0.0
	if strength < current:
		return
	shake_strength = strength
	shake_duration = duration
	shake_time_left = duration


## JOLT the camera: it's knocked `amount` pixels along `direction`, then
## springs back. (Directional: you feel WHERE the blow came from.)
func kick(direction: Vector2, amount: float) -> void:
	amount *= GameFeel.shake_scale
	camera_kick += direction.normalized() * amount


## A quick zoom-in on a big moment (0.05 = 5% closer), easing back out.
func punch_zoom(amount: float) -> void:
	zoom_punch = maxf(zoom_punch, amount)


func _update_camera(delta: float) -> void:
	# Lean toward the boss, and pull back a bit when he's far away.
	var lead := Vector2.ZERO
	var target_zoom: float = 1.0
	var to_boss := Vector2.ZERO
	var seen: int = 0
	var frame := Rect2()       # everyone in the fight, seen from the hero
	for b in get_tree().get_nodes_in_group("boss"):   # (two at once: between them)
		if b.get("health") != null and b.health > 0.0:
			to_boss += b.global_position - global_position
			seen += 1
			frame = frame.expand(b.global_position - global_position)
	if seen > 0:
		to_boss /= seen
		lead = (to_boss * camera_lead).limit_length(camera_lead_max)
		target_zoom = lerpf(1.0, camera_far_zoom, clampf((to_boss.length() - 350.0) / 600.0, 0.0, 1.0))
	if seen > 1:   # keep both of them in the picture
		var room: Vector2 = get_viewport_rect().size
		lead = (frame.get_center() + Vector2(0, -40)).limit_length(260.0)
		target_zoom = clampf(minf(room.x / (frame.size.x + 340.0), room.y / (frame.size.y + 330.0)), 0.66, 0.95)
	# A very tall boss keeps his head on the screen.
	for b in get_tree().get_nodes_in_group("boss"):
		if "head_height" in b and b.head_height > 150.0 and b.visible:
			var top: float = b.global_position.y - b.head_height - 72.0 - global_position.y
			lead.y = clampf(top + 324.0 / camera_zoom - CAMERA_HOME.y, -215.0, lead.y)
	camera.position = camera.position.lerp(CAMERA_HOME + lead, 1.0 - exp(-3.0 * delta))
	camera_zoom = lerpf(camera_zoom, target_zoom, 1.0 - exp(-2.0 * delta))
	# Jolts spring back, zoom punches fade.
	camera_kick = camera_kick.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * delta))
	zoom_punch = move_toward(zoom_punch, 0.0, delta * 0.5)
	camera.zoom = Vector2.ONE * camera_zoom * (1.0 + zoom_punch)
	# SCREEN SHAKE: nudge the camera randomly, fading out over time.
	var wobble := Vector2.ZERO
	if shake_time_left > 0.0:
		shake_time_left = maxf(shake_time_left - delta, 0.0)
		var fade: float = shake_time_left / shake_duration
		wobble = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_strength * fade
	camera.offset = wobble + camera_kick


## Switch to another state. Cleans up whatever the old state left behind.
func _change_state(new_state: State) -> void:
	# Leaving the attack state (not just chaining into the next swing)?
	# Then the combo is over. Finished all 3 hits? Start the cooldown.
	if state == State.ATTACK and new_state != State.ATTACK:
		if combo_count >= combo_length:
			combo_cooldown_timer = combo_cooldown
		combo_count = 0

	hitbox.stop()
	_charging = false
	_active_extra = 0.0
	_lunge_speed = 0.0
	_cast = ""
	_cast_done = false
	_weapon_offset(0.0)
	is_invincible = false
	_art_iframes = 0.0
	if _art_sweep or _arc_override:
		_art_sweep = false
		_arc_override = false
		hitbox.set_arc(float(weapon.reach), float(weapon.arc))
	_whip = false
	visual.modulate = Color.WHITE
	visual.scale.y = 1.0
	sword.modulate = Color.WHITE
	flask.visible = false
	state = new_state
	state_time = 0.0


func _read_move_input() -> Vector2:
	# get_vector combines 4 actions into one arrow, e.g. (1, 0) = right.
	# It's "normalized", so moving diagonally isn't faster.
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


# ================= MOVE state: normal walking =================
func _state_move(delta: float) -> void:
	var direction: Vector2 = _read_move_input()
	velocity = velocity.move_toward(direction * speed, acceleration * delta)
	if direction != Vector2.ZERO:
		last_move_direction = direction

	# Sword relaxes back to pointing at the cursor.
	sword_pivot.rotation = move_toward(sword_pivot.rotation, 0.0, 12.0 * delta)

	# Which action starts? Deflect first: it's the most timing-critical.
	if Input.is_action_just_pressed("deflect"):
		_start_deflect()
	elif _wants_dodge():
		_start_dodge(direction)
	elif _try_start_critical():
		pass  # attack clicked next to a broken enemy -> critical hit instead
	elif _wants_attack():
		_start_attack()
	elif Input.is_action_just_pressed("heal"):
		_try_start_heal()


func _wants_dodge() -> bool:
	return dodge_buffer_timer > 0.0 and dodge_cooldown_timer <= 0.0 and dodges_left > 0


func _wants_attack() -> bool:
	return attack_buffer_timer > 0.0 and combo_cooldown_timer <= 0.0


# ================= DODGE state: quick dash, can't steer =================
func _start_dodge(input_direction: Vector2) -> void:
	action_started.emit("dodge")
	_end_charge()
	_change_state(State.DODGE)
	dodge_buffer_timer = 0.0
	dodges_left -= 1
	_dodge_refill = 0.0

	# Dodge where you're holding. Standing still? Dodge the way you last walked.
	# The mouse does NOT affect the dodge: you can dodge backward while
	# still looking at your enemy.
	if input_direction != Vector2.ZERO:
		dodge_direction = input_direction.normalized()
	else:
		dodge_direction = last_move_direction.normalized()

	velocity = dodge_direction * dodge_speed
	is_invincible = true
	_set_pass_through_enemies(true)  # slip through enemies (walls still stop us)

	Sfx.play("dodge", -2.0)
	_counter_spent = false
	afterimage_timer = 0.0
	# Placeholder "animation": squash down and turn see-through while invincible.
	visual.scale.y = 0.85   # (effects/motion.gd dives the rest)
	visual.modulate.a = 0.45


func _state_dodge(delta: float) -> void:
	var progress: float = state_time / dodge_duration  # goes 0 -> 1 during the dodge
	afterimage_timer -= delta
	if afterimage_timer <= 0.0 and progress < 0.8:
		afterimage_timer = AFTERIMAGE_EVERY
		_leave_afterimage()

	# Start fast, ease down to walking speed (feels snappy, not robotic).
	velocity = dodge_direction * lerpf(dodge_speed, speed, minf(progress * progress, 1.0))

	# Invincibility only covers the start. Dodging too early or too late
	# gets you hit: this is what makes dodging a skill.
	if is_invincible and state_time >= dodge_invincible_time:
		is_invincible = false
		visual.modulate.a = 1.0

	if state_time >= dodge_duration:
		_change_state(State.MOVE)
		# Dodges left in the chain (Twin Fangs): the next one comes at once.
		dodge_cooldown_timer = 0.04 if dodges_left > 0 else dodge_cooldown
		_dodge_refill = dodge_cooldown


## A ghost of the body, left behind where we were: pale blue, fading fast.
func _leave_afterimage() -> void:
	var motion: Node = get_node("Motion")
	GameFeel.leave_ghost(visual, get_parent(), motion.pose_now(), Color(0.5, 0.85, 1.0), 0.55, 0.26)


## Turn "ghost mode" against enemy bodies on or off. Both sides must ignore
## each other: we stop colliding with the enemy layer, and we leave the
## player-body layer so enemies stop colliding with us.
func _set_pass_through_enemies(on: bool) -> void:
	passing_through_enemies = on
	set_collision_mask_value(ENEMY_BODY_LAYER, not on)
	set_collision_layer_value(PLAYER_BODY_LAYER, not on)


## Are our feet currently inside an enemy's body? Asks the physics engine
## directly: "does this shape, right here, touch anything on the enemy layer?"
func _overlapping_enemy_body() -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = feet_shape.shape
	query.transform = feet_shape.global_transform
	query.collision_mask = 1 << (ENEMY_BODY_LAYER - 1)  # layer 5 = bit value 16
	return not get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


# ================= ATTACK state: swing the sword =================
# A swing has 3 phases, like in every fighting game:
#   WIND-UP  -> sword goes back. Can't hurt anyone yet.
#   ACTIVE   -> sword sweeps across. The hitbox is ON.
#   RECOVERY -> sword returns. You're vulnerable, but you can cancel
#               into a dodge or the next swing (combo).
#
# DEFLECT can interrupt ANY phase of ANY swing, even mid-swing. Defense
# always comes first: you're never "stuck" in an attack when the enemy
# strikes. (Deflecting out of the 3rd hit still starts the combo cooldown.)
#
# COMBO: click again during recovery to chain up to 3 swings. After the 3rd
# swing you can't attack for "combo_cooldown" seconds (the sword turns dull).
# Stop early (don't click, or deflect/dodge instead) and the combo simply
# resets, with no cooldown.
func _start_attack() -> void:
	action_started.emit("attack")
	var chaining: bool = state == State.ATTACK
	_change_state(State.ATTACK)
	attack_buffer_timer = 0.0
	combo_count = combo_count + 1 if chaining else 1
	attack_direction = facing          # the swing is locked to where you aimed when you clicked
	# Alternate: hit 1 and 3 swing one way, hit 2 swings back the other way.
	swing_side = 1.0 if combo_count % 2 == 1 else -1.0
	hitbox.damage = attack_damage
	hitbox.posture_damage = attack_posture_damage
	_end_charge()
	if _art_buff > 0.0 and weapon_id == "odachi":
		hitbox.posture_damage *= 1.4
	_lunge_speed = 0.0
	_cast = ""
	if has_flag("embers") and embers >= 1.0:
		_cast = "bolt"     # the talisman throws fire instead of stabbing
	if has_flag("arrows"):
		_cast = "arrow"    # the bow: every attack is an arrow
		_arrow_speed = 1.0
	if has_flag("momentum") and momentum > 0:
		hitbox.damage *= 1.0 + _weapon_number("momentum_step") * momentum
	hitbox.damage *= _skill_damage()
	if not has_flag("arrows"):
		Sfx.play(_weapon_sound("swing"), 0.0, 0.06)
	counter_swing = false
	if counter_timer > 0.0:
		_begin_counter_swing()


func _state_attack(delta: float) -> void:
	# Deflect cancels the swing at any moment (wind-up, active or recovery).
	if Input.is_action_just_pressed("deflect"):
		_start_deflect()
		return
	# NEW: a dodge cancels the wind-up (and a charge) too, not only the recovery.
	if state_time < attack_windup + 0.001 and _wants_dodge():
		_start_dodge(_read_move_input())
		return

	var t: float = state_time
	var start_angle: float = -swing_angle * swing_side
	var end_angle: float = swing_angle * swing_side
	var thrust: bool = weapon.get("style", "swing") == "thrust"
	if thrust:   # a stab: the point goes back, then straight out
		start_angle = 0.12 * swing_side
		end_angle = -0.04 * swing_side

	# CHARGE: still holding attack at the top of the first swing's wind-up?
	# The swing waits there, building up, until you let go (or it's full).
	if has_flag("charge") and combo_count == 1 and not counter_swing and t >= attack_windup \
			and (_charging or not _charge_done) and t < attack_windup + 0.05:
		if Input.is_action_pressed("attack") and _charge_hold < float(weapon.get("charge_max", 0.6)):
			if not _charging:
				_charging = true
				get_node("/root/Sfx").play("charge", -4.0, 0.0, 0.75 if weapon_id == "odachi" else (1.0 / float(weapon.get("charge_max", 0.6)) * 0.6))
			_charge_hold += delta
			state_time = attack_windup   # time stands still at the top of the swing
			velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
			_pose_charge(start_angle)
			return
		_release_charge()
		t = state_time

	if t < attack_windup:
		# WIND-UP
		sword_pivot.rotation = lerpf(0.0, start_angle, 1.0 - pow(1.0 - t / attack_windup, 3.0))   # snaps back
		if thrust:
			_weapon_offset(lerpf(0.0, -22.0, 1.0 - pow(1.0 - t / attack_windup, 3.0)))
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)

	elif t < attack_windup + attack_active + _active_extra:
		# ACTIVE
		var p: float = clampf((t - attack_windup) / (attack_active + _active_extra), 0.0, 1.0)
		if _cast != "":
			if not _cast_done:
				_cast_done = true
				_cast_spell()
		elif not hitbox.active:
			hitbox.start()
		sword_pivot.rotation = lerpf(start_angle, end_angle, 1.0 - pow(1.0 - p, 2.4))   # explodes out, then bites
		if _art_sweep:
			sword_pivot.rotation = start_angle + p * TAU * swing_side
		if thrust:
			_weapon_offset(lerpf(-22.0, 0.0, minf(p * 2.5, 1.0)))
		if _lunge_speed > 0.0:
			velocity = attack_direction * _lunge_speed * (1.0 - p * 0.6)
			if int(t * 60.0) % 2 == 0:
				_leave_afterimage()
		else:
			velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)

	elif t < attack_windup + attack_active + _active_extra + attack_recovery:
		# RECOVERY
		hitbox.stop()
		_lunge_speed = 0.0
		var p: float = (t - attack_windup - attack_active - _active_extra) / attack_recovery
		# The blade carries on past the cut, hangs there, then comes home.
		var carry: float = end_angle * (1.0 + 0.22 * sin(minf(p / 0.55, 1.0) * PI))
		sword_pivot.rotation = lerpf(carry, 0.0, smoothstep(0.35, 1.0, p))
		if thrust:
			_weapon_offset(lerpf(0.0, -6.0, p))
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)

		# Recovery can also be cancelled into a dodge or the next swing.
		if _wants_dodge():
			_start_dodge(_read_move_input())
		elif _try_start_critical():
			pass  # your swing broke its stance? click again to finish it
		elif attack_buffer_timer > 0.0 and combo_count < combo_length:
			_start_attack()  # next hit of the combo

	else:
		_change_state(State.MOVE)


func _on_sword_hit_landed(target: Node, result: String) -> void:
	if result == "hit":
		# The last blow of a combo lands deeper.
		var deep: float = 0.86 if combo_count >= 3 else 1.0
		Sfx.play("hit", (-3.0 if weapon_id != "katana" else 0.0) + (1.5 if deep < 1.0 else 0.0), 0.04, deep)
		if "hit_material" in target:   # what the blade bit into: armour, stone, ice, bone, flesh
			Sfx.play("mat_" + target.hit_material, -3.0, 0.06, deep)
		if weapon_id != "katana":
			Sfx.play(_weapon_sound("hit"), 0.0, 0.06)
		if counter_swing:
			_counter_hit(target)
		_weapon_hit(target)
		GameFeel.hitstop(self, 0.05)  # tiny freeze: makes hits feel solid
		# The blow lands: a flash and sparks where the blade bit, blood, and
		# the camera knocked along the swing.
		if target is Node2D:
			var center: float = target.get("body_center") if target.get("body_center") != null else 40.0
			var chest: Vector2 = target.global_position + Vector2(0, -center)
			var contact: Vector2 = chest - attack_direction * 14.0
			GameFeel.impact(get_parent(), contact, attack_direction, Color(1.0, 0.8, 0.55), 0.9)
			if not target.is_in_group("barrel"):
				GameFeel.blood(get_parent(), contact, target.global_position, attack_direction, 1.0)
		kick(attack_direction, 6.0)
		shake(3.0, 0.1)
		GameFeel.screen_pulse(self, 0.25)
	elif result == "deflected":
		_sword_parried()


## Some enemies (the Mirror Duelist) can deflect OUR swing: the sword is
## knocked aside and we stagger back, open for a split second.
func _sword_parried() -> void:
	hitbox.stop()
	Sfx.play("deflect", 0.0, 0.15)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -aim_height) + attack_direction * 50.0, Color(0.6, 0.85, 1.0))
	GameFeel.impact(get_parent(), global_position + Vector2(0, -aim_height) + attack_direction * 50.0, -attack_direction, Color(0.6, 0.85, 1.0), 1.0)
	kick(-attack_direction, 10.0)
	GameFeel.screen_pulse(self, 0.4)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "PARRIED!", Color(0.55, 0.8, 1.0), 20)
	_change_state(State.HURT)
	velocity = -attack_direction * parried_recoil
	sword_pivot.rotation = -swing_side * 2.2  # sword flung back
	visual.modulate = Color(0.6, 0.75, 1.0)


## Some attacks (the Hook Jailer's chain) DRAG us toward a point.
## We fly there in `duration` seconds, stopping `stop_distance` short of it.
## Walls still stop us (we keep sliding with move_and_slide).
func pull_toward(point: Vector2, stop_distance: float, duration: float) -> void:
	if state == State.DEAD:
		return
	var offset: Vector2 = point - global_position
	var travel: float = maxf(offset.length() - stop_distance, 0.0)
	pull_velocity = offset.normalized() * travel / duration
	pull_timer = duration
	_change_state(State.HURT)
	visual.modulate = HURT_TINT


# ================= DEFLECT state: the heart of the game =================
# Click deflect JUST before an attack lands. The first "deflect_window"
# seconds are the perfect-timing window. After that comes a recovery where
# you are exposed: so mashing the button doesn't work, timing does.
func _start_deflect() -> void:
	action_started.emit("deflect")
	# Pressed again right after a deflect that caught nothing? That is mashing:
	# the window shrinks (0.23 s -> 0.09 -> 0.04 ...). Calm down and it resets.
	deflect_spam = deflect_spam + 1 if deflect_spam_timer > 0.0 else 0
	current_deflect_window = deflect_window * pow(deflect_spam_shrink, deflect_spam)
	deflect_spam_timer = deflect_spam_memory
	_change_state(State.DEFLECT)
	# The sword glows while the window is open: dimmer when it was shrunk by mashing.
	sword.modulate = Color(1.55, 1.4, 1.15) if deflect_spam == 0 else Color(1.1, 0.85, 0.8)


func _state_deflect(delta: float) -> void:
	var direction: Vector2 = _read_move_input()
	velocity = velocity.move_toward(direction * speed * deflect_move_speed, acceleration * delta)
	if direction != Vector2.ZERO:
		last_move_direction = direction

	sword_pivot.rotation = move_toward(sword_pivot.rotation, SWORD_DEFLECT_POSE, 30.0 * delta)

	if not is_in_deflect_window():
		sword.modulate = Color.WHITE  # window closed

	if state_time >= current_deflect_window + deflect_recovery:
		_change_state(State.MOVE)


func is_in_deflect_window() -> bool:
	return state == State.DEFLECT and state_time < current_deflect_window


## Pressed this close to the blow (seconds), a deflect is called PERFECT.
const PERFECT_TIME: float = 0.09

func _on_deflect_success(attacker_direction: Vector2) -> void:
	eye_flare = 1.0   # the eye under the hat flares
	var spark_pos: Vector2 = global_position + Vector2(0.0, -aim_height) + attacker_direction * 40.0
	# A CHAIN of deflects (one after another, fast) builds up: every clang
	# rings a little higher and the blows hit the screen a little harder.
	deflect_chain = deflect_chain + 1 if deflect_chain_timer > 0.0 else 1
	deflect_chain_timer = DEFLECT_CHAIN_TIME
	var chain: float = minf(deflect_chain - 1, 5.0)
	GameFeel.spark(get_parent(), spark_pos, Color(1.0, 0.95, 0.6), 30.0 + chain * 4.0)
	GameFeel.impact(get_parent(), spark_pos, Vector2.ZERO, Color(1.0, 0.8, 0.35), 1.1 + chain * 0.12)
	# Pressed at the very last instant? A PERFECT one: whiter, louder.
	var perfect: bool = state == State.DEFLECT and state_time <= PERFECT_TIME
	var word: String = "PERFECT" if perfect else "DEFLECT"
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), word + ("!" if deflect_chain < 3 else " x%d!" % deflect_chain), Color(0.85, 1.0, 1.0) if perfect else Color(1.0, 0.88, 0.4), 22 + int(chain) * 2 + (4 if perfect else 0))
	GameFeel.clash(get_parent(), spark_pos, attacker_direction, Color(0.7, 0.95, 1.0) if perfect else Color(1.0, 0.78, 0.35), 1.0 + chain * 0.1 + (0.35 if perfect else 0.0))
	GameFeel.hitstop(self, 0.09)
	GameFeel.screen_pulse(self, 0.45 + chain * 0.08)
	kick(-attacker_direction, 9.0)
	punch_zoom(0.03 + chain * 0.008)
	shake(4.0, 0.12)
	deflect_flash_timer = deflect_flash_time  # sword glows bright red
	Sfx.play("deflect", 0.0, 0.03, 1.0 + chain * 0.012)
	if deflect_chain >= 2:
		Sfx.play_step("deflect_ring", deflect_chain - 2, -3.0)
	_add_to_streak()
	deflect_spam = 0          # a real deflect is never "mashing"
	deflect_spam_timer = 0.0
	_charge_potion()
	# Reward: a successful deflect ends the recovery immediately, so you can
	# deflect the NEXT hit of a combo, or counter-attack right away.
	_change_state(State.MOVE)
	sword_pivot.rotation = SWORD_DEFLECT_POSE


## LATE DEFLECT: the hit already landed, but you pressed deflect a split
## second later. Not a real deflect (the enemy isn't affected, no potion
## charge), but your sword caught part of it: you get half the damage back.
func _late_deflect() -> void:
	late_deflect_timer = 0.0
	health = minf(health + late_deflect_refund, max_health)
	health_bar.set_ratio(health / max_health)
	Sfx.play("late_deflect")
	GameFeel.spark(get_parent(), global_position + Vector2(0, -aim_height) + facing * 30.0, Color(1.0, 0.65, 0.3), 18.0)
	GameFeel.impact(get_parent(), global_position + Vector2(0, -aim_height) + facing * 30.0, facing, Color(1.0, 0.6, 0.3), 0.5)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -118), "LATE! +%d" % int(late_deflect_refund), Color(1.0, 0.65, 0.3), 18)


# ================= HEAL state: drinking the potion =================
# Press R. Drinking is a RISK: it takes almost a second, you can only
# shuffle slowly, you can't dodge or deflect, and the health only arrives
# at potion_heal_point. Get hit before that and the hit eats into the
# potion: you heal (heal - damage). If the hit is stronger than the potion,
# you take the difference as damage instead.
# Drink when the enemy isn't attacking (after staggering it, or from afar).
func _try_start_heal() -> void:
	if potions <= 0:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "no potion", Color(0.7, 0.7, 0.7), 14)
		return
	if health >= max_health:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "health full", Color(0.7, 0.7, 0.7), 14)
		return
	potions -= 1            # used up the moment you start drinking
	action_started.emit("potion")
	Sfx.play("potion")
	potion_healed = false
	_change_state(State.HEAL)
	flask.visible = true


func _state_heal(delta: float) -> void:
	var direction: Vector2 = _read_move_input()
	velocity = velocity.move_toward(direction * speed * potion_move_speed, acceleration * delta)
	# Placeholder animation: flask raised to the mouth, then tipped back.
	flask.rotation = lerpf(0.0, -2.2, minf(state_time / potion_heal_point, 1.0))
	if not potion_healed and state_time >= potion_heal_point:
		potion_healed = true
		var healed: float = minf(potion_heal, max_health - health)
		health += healed
		health_bar.set_ratio(health / max_health)
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "+" + str(int(healed)), Color(0.4, 1.0, 0.5), 22)
		GameFeel.spark(get_parent(), global_position + Vector2(0, -30), Color(0.4, 1.0, 0.5), 34.0)
		visual.modulate = Color(1.4, 2.0, 1.4)  # green flash, fades below
		Sfx.play("heal")
	if potion_healed:
		visual.modulate = visual.modulate.lerp(Color.WHITE, 8.0 * delta)
	if state_time >= potion_drink_time:
		_change_state(State.MOVE)


## Each successful deflect charges an EMPTY potion. Enough of them: refilled!
## Deflects fill your flasks again up to this many (the rest you start with).
const REFILL_UP_TO: int = 2

func potion_refills() -> bool:
	return can_refill_potion and potions < mini(REFILL_UP_TO, max_potions)


func _charge_potion() -> void:
	if not can_refill_potion:
		return
	if not potion_refills():
		return  # only the last flasks refill (several potions per fight: no endless healing)
	parry_charge += 1
	if parry_charge >= parries_to_refill:
		parry_charge = 0
		potions += 1
		Sfx.play("refill")
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -118), "POTION REFILLED!", Color(0.4, 1.0, 0.5), 20)


# ================= CRITICAL HIT: finish a broken enemy =================
# When an enemy's stance breaks (posture bar full), it staggers and shows a
# red marker. Click attack near it and, instead of a normal swing, a short
# finishing animation plays:
#   (each weapon has its own: player/execution.gd)
# You're invincible for the whole animation.
func _try_start_critical() -> bool:
	if attack_buffer_timer <= 0.0:
		return false
	var target: Node2D = _find_critical_target()
	if target == null:
		return false
	_start_critical(target)
	return true


## The closest enemy in range whose stance is broken (or null).
func _find_critical_target() -> Node2D:
	var best: Node2D = null
	var best_distance: float = critical_range
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_method("can_be_critically_hit") and enemy.can_be_critically_hit():
			var d: float = global_position.distance_to(enemy.global_position)
			if d <= best_distance:
				best = enemy
				best_distance = d
	return best


func _start_critical(target: Node2D) -> void:
	_change_state(State.CRITICAL)
	attack_buffer_timer = 0.0
	is_invincible = true
	critical_target = target
	critical_landed = false
	target.begin_critical()

	# Stand on OUR side of the enemy, at a fixed distance, facing it.
	var from_enemy: Vector2 = global_position - target.global_position
	if from_enemy.length() < 1.0:
		from_enemy = Vector2.DOWN
	# Big enemies can ask us to stand further back ("critical_stand_distance", 0 = our default).
	var stand_distance: float = critical_distance
	if "critical_stand_distance" in target and target.critical_stand_distance > 0.0:
		stand_distance = target.critical_stand_distance
	critical_stand_position = target.global_position + from_enemy.normalized() * stand_distance
	attack_direction = -from_enemy.normalized()
	facing = attack_direction
	_update_facing_look()
	swing_side = 1.0
	execution = Execution.new()
	execution.start(self, target, critical_stand_position)


## The weapon's own execution (player/execution.gd), step by step.
func _state_critical(delta: float) -> void:
	is_invincible = true
	if execution != null and not execution.tick(delta):
		return
	_end_execution()
	critical_target = null
	_change_state(State.MOVE)


func _end_execution() -> void:
	if execution == null:
		return
	execution.stop()
	execution = null
	visual.skew = 0.0
	sword_pivot.rotation = 0.0


## The blow that counts: the damage, the freeze, the blood.
func land_critical(target: Node2D, dir: Vector2, much: float = 1.0) -> void:
	if critical_landed or not is_instance_valid(target):
		return
	critical_landed = true
	target.receive_critical(critical_damage)
	if has_charm("reaper"):
		health = minf(health + 15.0, max_health)
		health_bar.set_ratio(health / max_health)
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -118), "+15", Color(0.5, 1.0, 0.6), 18)
	if has_flag("headsman"):
		health = minf(health + 20.0, max_health)
		health_bar.set_ratio(health / max_health)
		art_timer = 0.0
	Sfx.play("critical")
	var chest: Vector2 = target.global_position + Vector2(0, -40)
	GameFeel.impact(get_parent(), chest, dir, Color(1.0, 0.35, 0.2), 2.2 * much)
	GameFeel.blood(get_parent(), chest, target.global_position, dir, 2.5 * much)
	kick(dir, 16.0 * much)
	punch_zoom(0.12)
	GameFeel.screen_pulse(self, 1.0)
	_charge_potion()  # a critical hit counts as 1 potion charge, like a deflect
	GameFeel.hitstop(self, 0.2, 0.03)
	shake(9.0 * much, 0.35)


# ================= Getting hit =================
## Hitboxes call this. We decide what happens and answer with a word.
func receive_hit(attack: Hitbox) -> String:
	var result: String = _resolve_hit(attack)
	attack_resolved.emit(result, attack)
	return result


func _resolve_hit(attack: Hitbox) -> String:
	if state == State.CRITICAL or state == State.DEAD:
		return "dodged"  # untouchable during the finishing animation (or already down)
	if mikiri_timer > 0.0:
		return "dodged"   # just mikiri-countered: still slipping through
	if state == State.DODGE and is_invincible and attack.unblockable and _try_mikiri(attack):
		return "dodged"
	if is_invincible and state == State.DODGE and state_time <= counter_perfect_time and not _counter_spent and attack.attacker != null and attack.attacker.has_method("receive_hit"):
		_perfect_dodge(attack)
		return "dodged"
	if is_invincible:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "dodged", Color(0.7, 0.9, 1.0), 14)
		return "dodged"

	var to_attacker: Vector2 = (attack.attacker.global_position - global_position).normalized()
	var angle_off: float = rad_to_deg(absf(facing.angle_to(to_attacker)))

	# Deflect only works if you're AIMING at the attack. Facing away = hit.
	# UNBLOCKABLE attacks (red "!!" warning) can't be deflected at all: dodge them!
	if is_in_deflect_window() and angle_off <= deflect_max_angle and not attack.unblockable:
		_on_deflect_success(to_attacker)
		if "heavy_blows" in attack.attacker and attack.attacker.heavy_blows:
			Sfx.play("deflect_heavy", 0.0, 0.05)   # you turned aside a mountain
		_weapon_deflect(attack.attacker)
		return "deflected"

	var damage: float = attack.damage * damage_taken_scale
	if has_charm("fragile"):
		damage *= 1.1

	# Hit while DRINKING, before the potion kicked in? The potion and the hit
	# cancel out: heal - damage. Positive = you still heal that much.
	# Negative = the hit was stronger: you take only the difference.
	if state == State.HEAL and not potion_healed:
		potion_healed = true
		var net: float = potion_heal - damage
		if net >= 0.0:
			_heal_through_hit(net, -to_attacker)
			return "hit"
		damage = -net

	# How it hurts: cut, crushed or run through.
	var kind: String = attack.attacker.strike_kind if "strike_kind" in attack.attacker else ("pierce" if attack.attacker.is_in_group("arrow") else "blunt")
	Sfx.play("hurt_" + kind, 0.0 if damage >= 18.0 else -3.0, 0.06)
	var survives: bool = health - damage > 0.0
	_take_damage(damage, -to_attacker)
	# Just missed the deflect? Pressing it RIGHT after still softens the blow.
	# (Not for unblockable attacks, and not if the hit already took you down.)
	if survives and not attack.unblockable:
		late_deflect_timer = late_deflect_window
		late_deflect_refund = damage * (1.0 - late_deflect_damage)
	return "hit"


## Hit mid-drink, but the potion was stronger: no damage, a smaller heal,
## and the hit still knocks you back and ends the drink.
func _heal_through_hit(amount: float, knockback_direction: Vector2) -> void:
	_break_streak()
	health = minf(health + amount, max_health)
	health_bar.set_ratio(health / max_health)
	Sfx.play("hurt")
	Sfx.play("heal", -6.0)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "+%d" % int(amount), Color(0.4, 1.0, 0.5), 20)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -118), "potion absorbed the hit", Color(0.75, 1.0, 0.8), 13)
	GameFeel.hitstop(self, 0.06)
	_change_state(State.HURT)
	velocity = knockback_direction * hurt_knockback
	visual.modulate = HURT_TINT


func _take_damage(amount: float, knockback_direction: Vector2) -> void:
	momentum = momentum / 2 if has_flag("stubborn") else 0   # (Iron Fists: a hit breaks your rhythm)
	# UNSTOPPABLE (the Ōdachi): mid-swing, a hit hurts less and can't stagger.
	var armored: bool = _armored()
	if armored:
		amount *= _weapon_number("armor_cut")
	health -= amount
	_break_streak()
	damaged.emit(amount)
	Sfx.play("hurt")
	# You get hit: blood, a red flash at the edges, the camera knocked away.
	var chest: Vector2 = global_position + Vector2(0, -aim_height)
	GameFeel.impact(get_parent(), chest, knockback_direction, Color(1.0, 0.3, 0.25), 0.7)
	GameFeel.blood(get_parent(), chest, global_position, knockback_direction, 1.2)
	GameFeel.screen_pulse(self, 0.35, 0.7)
	kick(knockback_direction, 12.0)
	shake(7.0, 0.25)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "-" + str(int(amount)), Color(1.0, 0.35, 0.3))
	GameFeel.hitstop(self, 0.06)

	if health <= 0.0:
		if respawn_on_death:
			# Training mode: no game over, just refill health.
			health = max_health
			GameFeel.floating_text(get_parent(), global_position + Vector2(0, -115), "You fell! Health restored", Color.WHITE, 16)
		elif _refuse_death(knockback_direction):
			return
		else:
			_die(knockback_direction)
			return
	health_bar.set_ratio(health / max_health)
	if armored:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -118), "UNSTOPPABLE", Color(1.0, 0.75, 0.4), 15)
		visual.modulate = Color(1.0, 0.6, 0.45)
		return

	_change_state(State.HURT)
	velocity = knockback_direction * hurt_knockback
	visual.modulate = HURT_TINT


func _die(knockback_direction: Vector2) -> void:
	health = 0.0
	health_bar.set_ratio(0.0)
	_change_state(State.DEAD)
	velocity = knockback_direction * hurt_knockback
	# He hangs for a heartbeat, crashes down, bounces, lies still.
	var tween := create_tween().set_parallel(true)
	(get_node("Motion") as Node).fall(tween, 1.4 * signf(visual.scale.x), 0.45)
	tween.tween_property(visual, "modulate", Color(0.5, 0.5, 0.5, 0.8), 0.4)
	aim_pivot.visible = false
	died.emit()


# ================= HURT state: briefly stunned =================
func _state_hurt(delta: float) -> void:
	if pull_timer > 0.0:
		pull_timer -= delta
		velocity = pull_velocity  # being dragged: full speed, no slowing down
		if pull_timer <= 0.0:
			velocity = Vector2.ZERO  # arrived: stop dead (don't slide on into him)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * 0.6 * delta)
	visual.modulate = HURT_TINT.lerp(Color.WHITE, clampf(state_time / (hurt_duration * 0.6), 0.0, 1.0))
	if state_time >= hurt_duration:
		_change_state(State.MOVE)


# ================= AIMING: face the mouse cursor =================
func _update_aim() -> void:
	# During a swing, the sword stays locked to the direction you clicked.
	if state == State.DEAD:
		return
	if state == State.ATTACK or state == State.CRITICAL:
		aim_pivot.rotation = attack_direction.angle()
		return

	# An arrow from our chest to the mouse, in world coordinates.
	var chest: Vector2 = global_position + Vector2(0.0, -aim_height)
	var to_mouse: Vector2 = _get_aim_point() - chest

	# If the mouse is right on top of us, keep the old direction
	# (otherwise the direction would jitter wildly).
	if to_mouse.length() > 4.0:
		facing = to_mouse.normalized()

	# Rotate the sword holder to point at the mouse.
	aim_pivot.rotation = facing.angle()
	_update_facing_look()


# WHERE are we aiming? Kept in its own small function on purpose:
# - tests can replace it with a fake mouse,
# - later we can add gamepad-stick aiming in just this one place.
func _get_aim_point() -> Vector2:
	return get_global_mouse_position()


## Under the brim, a little toward where he looks.
const EYE_X: float = 6.6

func _update_facing_look() -> void:
	if absf(facing.x) >= absf(facing.y):
		# Mostly sideways: flip the whole body left or right.
		visual.scale.x = signf(facing.x)
		eye.visible = true
		eye.position.x = EYE_X
	elif facing.y > 0.0:
		# Facing down (toward the camera).
		eye.visible = true
		eye.position.x = EYE_X - 2.0
	else:
		# Facing up (away from camera): we see the back, so no eye.
		eye.visible = false

	# Aiming up = the sword is "behind" us, so draw it before (under) the body.
	var sword_behind: bool = facing.y < -0.35
	var is_behind: bool = aim_pivot.get_index() < visual.get_index()
	if sword_behind != is_behind:
		move_child(aim_pivot, visual.get_index())


# ================= STYLE: cloth, breath and the glowing eye =================
var style_time: float = 0.0
var eye_flare: float = 0.0   # 1 right after a perfect deflect, fades out

## The scarf, cloak, coat tails and hat cord flow behind the ronin: a gentle
## sway standing still, streaming out when running or dodging.
var _step_time: float = 0.0

func _animate_style(delta: float) -> void:
	style_time += delta
	# Footsteps while walking.
	if state == State.MOVE and velocity.length() > 40.0:
		_step_time += delta * velocity.length() / speed
		if _step_time >= 0.3:
			_step_time = 0.0
			Sfx.play("step", -17.0, 0.15)
	else:
		_step_time = 0.22   # the first step comes quickly
	var scarf: Node2D = visual.get_node_or_null("ScarfTail")
	if scarf == null:
		return
	var run: float = clampf(velocity.length() / speed, 0.0, 1.6)   # 0 standing, 1 running, more when dodging
	var t: float = 1.0 - exp(-10.0 * delta)
	scarf.rotation = lerpf(scarf.rotation, -0.3 * run + sin(style_time * (3.0 + 6.0 * run)) * (0.07 + 0.1 * run), t)
	scarf.scale.x = lerpf(scarf.scale.x, 1.0 + 0.3 * run, t)
	var cape: Node2D = visual.get_node_or_null("Tail")
	if cape != null:
		cape.rotation = lerpf(cape.rotation, 0.32 * run + sin(style_time * (1.8 + 5.0 * run)) * (0.04 + 0.06 * run), t)
	var coat: Node2D = visual.get_node_or_null("CoatTail")
	if coat != null:
		coat.rotation = lerpf(coat.rotation, 0.3 * run + sin(style_time * (2.5 + 5.0 * run) + 0.7) * (0.04 + 0.07 * run), t)
	var cord: Node2D = visual.get_node_or_null("Hat/Feather")
	if cord != null:
		cord.rotation = lerpf(cord.rotation, 0.4 * run + sin(style_time * 3.0 + 1.0) * 0.12, t)
	# Breathing: a slow, slight rise and fall while standing.
	visual.skew = lerpf(visual.skew, sin(style_time * 1.6) * 0.02 * (1.0 - minf(run, 1.0)), t)
	# A pale ember smoulders in the dark under the brim, and FLARES after a perfect deflect.
	eye_flare = maxf(eye_flare - delta * 2.5, 0.0)
	var halo: Node2D = eye.get_node_or_null("EyeHalo")
	if halo != null:
		var pulse: float = 0.85 + 0.15 * sin(style_time * 2.4)
		halo.scale = Vector2.ONE * (pulse + 1.6 * eye_flare)
		halo.modulate.a = 0.75 + 1.2 * eye_flare
		eye.modulate = Color.WHITE.lerp(Color(1.5, 1.5, 1.4), eye_flare)
	_update_arm()


## The sword arm: shoulder -> bent elbow -> hand on the grip, every frame,
## so the ronin really holds the sword through every swing.
const SHOULDER := Vector2(1.5, -65.0)   # in the Visual's drawing
const ARM_SEGMENT := 21.0               # upper arm = forearm length

func _update_arm() -> void:
	var shoulder: Vector2 = visual.to_global(SHOULDER)
	var hand: Vector2 = sword.to_global(Vector2(9.0, 0.0))
	var bare: bool = weapon_id == "fists" and weapon_art != null
	if bare:   # his own fist is the weapon
		hand = weapon_art.to_global(weapon_art.wrist())
	var reach: Vector2 = hand - shoulder
	var elbow: Vector2 = shoulder + reach * 0.5
	var half: float = reach.length() * 0.5
	if half < ARM_SEGMENT and half > 0.01:
		var bend: Vector2 = reach.orthogonal().normalized()
		# The elbow points down, and behind him when the arm hangs straight.
		if bend.dot(Vector2(-0.45 * visual.scale.x, 1.0)) < 0.0:
			bend = -bend
		elbow += bend * sqrt(ARM_SEGMENT * ARM_SEGMENT - half * half)
	var a: Vector2 = aim_pivot.to_local(shoulder)
	var b: Vector2 = aim_pivot.to_local(elbow)
	var c: Vector2 = aim_pivot.to_local(hand)
	var upper: Node2D = aim_pivot.get_node_or_null("ArmUpper")
	var fore: Node2D = aim_pivot.get_node_or_null("ArmFore")
	var hand_node: Node2D = aim_pivot.get_node_or_null("Hand")
	if upper != null and fore != null:   # the painted sleeve and forearm
		_lay_bone(upper, a, b)
		_lay_bone(fore, b, c)
	else:                                # (no paintings: plain lines)
		var pts := PackedVector2Array([a, b, c])
		for n in ["ArmOutline", "Arm"]:
			var line: Line2D = aim_pivot.get_node_or_null(n)
			if line != null:
				line.points = pts
				line.modulate = visual.modulate
	if hand_node != null:
		hand_node.visible = not bare
		hand_node.position = c
		hand_node.rotation = sword_pivot.rotation + sword.rotation
		hand_node.scale.y = visual.scale.x
		hand_node.modulate = visual.modulate


## One painted piece of the arm, stretched from joint to joint (they are drawn
## 20 long, along +x). Hurt flashes and dodge fading apply to it too.
func _lay_bone(piece: Node2D, from: Vector2, to: Vector2) -> void:
	var way: Vector2 = to - from
	piece.position = from
	piece.rotation = way.angle()
	piece.scale = Vector2(maxf(way.length(), 1.0) / 20.0, visual.scale.x)   # (mirrored with him: light stays on top)
	piece.modulate = visual.modulate


# ================= THROWING KNIVES (Ctrl) =================
# A knife flies straight at the cursor. It does less damage than the sword,
# but it chips at a boss's posture from afar, and it sets off barrels.
# Knives that miss (or get knocked aside) land on the floor: walk over one
# to pick it back up.
const KnifeScript = preload("res://player/knife.gd")

func _try_throw_knife() -> void:
	if state != State.MOVE and not (state == State.ATTACK and not hitbox.active and state_time > attack_windup):
		return
	if knife_timer > 0.0:
		return
	if knives <= 0:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "no knives", Color(0.7, 0.7, 0.7), 14)
		return
	if state == State.ATTACK:
		_change_state(State.MOVE)
	knives -= 1
	knife_timer = knife_cooldown
	action_started.emit("knife")
	var knife := KnifeScript.new()
	get_parent().add_child(knife)
	knife.launch(global_position + Vector2(0, -aim_height) + facing * 26.0, facing, knife_speed, knife_damage, knife_posture, self)
	Sfx.play("swing", -3.0, 0.08, 1.6)
	# A flick of the wrist: the sword jerks the other way for an instant.
	sword_pivot.rotation = -0.6
	kick(-facing, 2.0)


## A knife on the floor was walked over.
func pick_up_knife() -> bool:
	if knives >= max_knives or state == State.DEAD:
		return false
	knives += 1
	Sfx.play("glint", -10.0, 0.05, 1.3)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "+1 knife", Color(0.8, 0.85, 0.95), 13)
	return true


# ================= MIKIRI COUNTER =================
# A RED attack can't be deflected... but dodge straight INTO it, right as
# it lands, and you slip through it and stamp the attacker down: a huge
# hit to its posture, and its attack is broken off.
func _try_mikiri(attack: Hitbox) -> bool:
	var foe: Node = attack.attacker
	if foe == null or not is_instance_valid(foe) or not foe.has_method("receive_mikiri"):
		return false
	var to_foe: Vector2 = foe.global_position - global_position
	if to_foe.length() > mikiri_range or to_foe.length() < 1.0:
		return false
	if rad_to_deg(absf(dodge_direction.angle_to(to_foe))) > mikiri_angle:
		return false
	if not foe.receive_mikiri(mikiri_posture):
		return false
	mikiri_timer = mikiri_guard
	attack.stop()
	_change_state(State.MOVE)
	velocity = Vector2.ZERO
	sword_pivot.rotation = 1.9
	var dir: Vector2 = to_foe.normalized()
	var spot: Vector2 = global_position + Vector2(0, -aim_height) + dir * 40.0
	Sfx.play("critical", 0.0, 0.0, 1.15)
	Sfx.play("deflect", -2.0, 0.0, 0.7)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -110), "MIKIRI COUNTER!", Color(1.0, 0.45, 0.25), 28)
	GameFeel.impact(get_parent(), spot, dir, Color(1.0, 0.5, 0.25), 1.8)
	GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.5, 0.25, 0.9), 120.0)
	GameFeel.hitstop(self, 0.18, 0.05)
	GameFeel.screen_pulse(self, 0.8)
	kick(dir, 12.0)
	punch_zoom(0.08)
	shake(7.0, 0.3)
	eye_flare = 1.0
	_charge_potion()
	mikiri_countered.emit()
	return true


# ================= BLASTS AND HAZARDS =================
## Something that isn't a weapon hurts you: an exploding barrel, a lava
## vent, a falling rock. Dodging through it (i-frames) still saves you;
## deflecting doesn't. Returns true if it hurt.
func receive_blast(amount: float, from: Vector2) -> bool:
	if state == State.CRITICAL or state == State.DEAD or is_invincible or mikiri_timer > 0.0:
		return false
	var away: Vector2 = global_position - from
	if away.length() < 1.0:
		away = Vector2.DOWN
	if state == State.HEAL:
		potion_healed = true   # the drink is spilled
	_take_damage(amount, away.normalized())
	return true


# ================= PARRY STREAK =================
# Deflect after deflect without being hit: the streak grows, and every few
# deflects you get a throwing knife back (two, deep into a streak). Knives
# are weak, so this rewards great defence without making you a turret.
func _add_to_streak() -> void:
	parry_streak += 1
	best_streak = maxi(best_streak, parry_streak)
	if parry_streak % streak_step != 0:
		return
	var give: int = mini(2 if parry_streak >= streak_big else 1, max_knives - knives)
	knives += give
	var sfx: Node = get_node("/root/Sfx")
	sfx.play("streak", -2.0, 0.0, 1.0 + minf(parry_streak / float(streak_step), 6.0) * 0.08)
	var text: String = "STREAK x%d" % parry_streak
	if give > 0:
		text += "   +%d KNIFE%s" % [give, "S" if give > 1 else ""]
		sfx.play("glint", -6.0, 0.0, 1.4)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -140), text, Color(0.75, 0.9, 1.0), 20 + mini(parry_streak / streak_step, 4) * 2)
	streak_rewarded.emit(give)


func _break_streak() -> void:
	if parry_streak >= streak_step:
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -140), "streak broken (%d)" % parry_streak, Color(0.6, 0.6, 0.65), 14)
	parry_streak = 0


# ================= DODGE COUNTER =================
# Dodge a blow at the very LAST moment: time stutters, the hero flares
# ice-blue and the COUNTER window opens (the blade burns blue, a ring circles
# your feet). Swing inside it for a heavy counter strike.
func _perfect_dodge(attack: Hitbox) -> void:
	_counter_spent = true
	counter_timer = counter_window
	_charge_potion()   # NEW: a perfect dodge fills the potion like a parry does
	if has_flag("ghost_cuts") and attack.attacker is Node2D and attack.attacker.has_method("can_take_status"):
		_bleed(attack.attacker, 40.0)
		art_timer = maxf(art_timer - 2.0, 0.0)
	if has_flag("blink") and attack.attacker is Node2D:
		_shadow_step(attack.attacker)
	var sfx: Node = get_node("/root/Sfx")
	sfx.play("counter_ready", 2.0, 0.0)
	sfx.play("dodge", 0.0, 0.0, 0.7)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -110), "COUNTER!  [%s]" % get_node("/root/Settings").key_short("attack"), Color(0.5, 0.95, 1.0), 26)
	GameFeel.shockwave(get_parent(), global_position, Color(0.5, 0.95, 1.0, 0.9), 90.0)
	GameFeel.hitstop(self, 0.14, 0.15)
	GameFeel.screen_pulse(self, 0.35)
	punch_zoom(0.05)
	for k in 3:
		_leave_afterimage()
	if attack.attacker is Node2D:
		var foe: Node2D = attack.attacker
		GameFeel.spark(get_parent(), foe.global_position + Vector2(0, -60), Color(0.5, 0.95, 1.0), 30.0)
	_show_counter_aura()
	perfect_dodged.emit()


func _show_counter_aura() -> void:
	if _counter_aura == null or not is_instance_valid(_counter_aura):
		_counter_aura = Node2D.new()
		_counter_aura.name = "CounterAura"
		_counter_aura.z_index = -1
		_counter_aura.material = GameFeel.unshaded()
		add_child(_counter_aura)
		_counter_aura.draw.connect(func():
			if counter_timer <= 0.0:
				return
			var left: float = counter_timer / counter_window
			var t: float = Time.get_ticks_msec() / 1000.0
			var squash := Vector2(1.0, 0.5)
			var r: float = 46.0 + 4.0 * sin(t * 14.0)
			var col := Color(0.66, 0.78, 0.86, 0.3 + 0.45 * left)
			# A ring circling your feet that shrinks away as the window closes...
			var pts := PackedVector2Array()
			for i in 41:
				pts.append(Vector2.from_angle(i * TAU / 40.0) * r * squash)
			_counter_aura.draw_polyline(pts, col, 1.6)
			var arc := PackedVector2Array()
			for i in 25:
				arc.append(Vector2.from_angle(-PI * 0.5 + i * TAU * left / 24.0) * (r + 9.0) * squash)
			_counter_aura.draw_polyline(arc, Color(0.92, 0.95, 1.0, 0.9), 2.6)
			# ...and three cold sparks spinning around it.
			for k in 3:
				var a: float = t * 5.0 + k * TAU / 3.0
				_counter_aura.draw_circle(Vector2.from_angle(a) * r * squash, 2.6, col))
	set_process(true)
	var tw := create_tween()
	tw.tween_method(func(_v): if is_instance_valid(_counter_aura): _counter_aura.queue_redraw(), 0.0, 1.0, counter_window + 0.05)


func _begin_counter_swing() -> void:
	counter_swing = true
	counter_timer = 0.0
	hitbox.damage = maxf(attack_damage, hitbox.damage) * counter_damage_mult
	hitbox.posture_damage = attack_posture_damage * counter_posture_mult
	get_node("/root/Sfx").play("big_whoosh", -2.0, 0.05, 1.5)
	if _counter_aura != null and is_instance_valid(_counter_aura):
		_counter_aura.queue_redraw()


func _counter_hit(target: Node) -> void:
	counter_swing = false
	get_node("/root/Sfx").play("critical", -2.0, 0.0, 1.3)
	if target is Node2D:
		var center: float = target.get("body_center") if target.get("body_center") != null else 40.0
		var chest: Vector2 = target.global_position + Vector2(0, -center)
		GameFeel.impact(get_parent(), chest, attack_direction, Color(0.5, 0.95, 1.0), 2.0)
		GameFeel.floating_text(get_parent(), chest + Vector2(0, -70), "COUNTER STRIKE!", Color(0.5, 0.95, 1.0), 24)
	GameFeel.hitstop(self, 0.1, 0.05)
	punch_zoom(0.06)
	counter_landed.emit()


# ================= WEAPONS (player/weapons.gd) =================
# The weapon you carry replaces the sword's numbers and adds its own rules:
# a charged blow, an unstoppable swing, bleed, a second dodge, a shadow step,
# ash bolts... See player/weapons.gd for the list.
const Weapons = preload("res://player/weapons.gd")
const EmberBoltScript = preload("res://player/ember_bolt.gd")
const AfflictionsScript = preload("res://player/afflictions.gd")
const WeaponArtScript = preload("res://player/weapon_art.gd")
const Charms = preload("res://player/charms.gd")
const SkillTree = preload("res://player/skill_tree.gd")

## The weapon changed (the HUD listens).
signal weapon_changed

var weapon_id: String = Weapons.DEFAULT
var weapon: Dictionary = {}
var max_dodges: int = 1
var dodges_left: int = 1
var _dodge_refill: float = 0.0
var max_embers: int = 0
var embers: float = 0.0
var charge_level: float = 0.0     # how charged the current blow is (0..1)
var _charge_hold: float = 0.0
var _charging: bool = false
var _charge_done: bool = false
var _active_extra: float = 0.0    # a charged blow stays out a little longer
var _lunge_speed: float = 0.0     # the yari's lunge
var _cast: String = ""            # the talisman's spell this swing: "", "bolt", "fireball"
var _cast_done: bool = false
var _base_stats: Dictionary = {}  # the katana's numbers, to go back to
var weapon_art: Node2D
var charms: Array = []            # the charms worn (player/charms.gd)
var _kindle: int = 0


func equip(id: String) -> void:
	if _base_stats.is_empty():
		for w in Weapons.WEAPONS.values():
			for k in w.stats:
				if not _base_stats.has(k):
					_base_stats[k] = get(k)
		for c in Charms.CHARMS.values():
			for m in c.mods:
				if not _base_stats.has(m[0]):
					_base_stats[m[0]] = get(m[0])
		for tree in SkillTree.TREES.values():
			for branch in tree:
				for skill in branch[1]:
					for m in skill[3]:
						if not _base_stats.has(m[0]):
							_base_stats[m[0]] = get(m[0])
	weapon_id = id if Weapons.WEAPONS.has(id) else Weapons.DEFAULT
	weapon = Weapons.get_weapon(weapon_id).duplicate(true)   # (its own copy: the mastery tree changes it)
	for k in _base_stats:
		set(k, weapon.stats.get(k, _base_stats[k]))
	_apply_mastery()
	_apply_charms()
	max_dodges = int(weapon.get("dodges", 1))
	dodges_left = max_dodges
	max_embers = int(weapon.get("embers", 0))
	embers = float(max_embers)
	current_deflect_window = deflect_window
	if hitbox != null:
		hitbox.set_arc(float(weapon.reach), float(weapon.arc))
		hitbox.trail_color = weapon.get("trail", Color(0.7, 0.95, 1.0))
		if mastery_level >= 5:
			hitbox.trail_color = hitbox.trail_color.lerp(Color(1.0, 0.85, 0.4), 0.5)
		_mastery_aura()
	_build_weapon_art()
	weapon_changed.emit()


func has_flag(flag: String) -> bool:
	return flag in weapon.get("flags", [])


func _weapon_number(called: String) -> float:
	return float(weapon.get(called, SkillTree.BASE.get(called, 1.0)))


func momentum_max() -> int:
	return int(_weapon_number("momentum_max"))


func _build_weapon_art() -> void:
	if sword == null:
		return
	var katana: bool = weapon.get("look", {}).get("kind", "katana") == "katana"
	for child in sword.get_children():
		if child != sword_glow and child != weapon_art:
			child.visible = katana
	if weapon_art == null or not is_instance_valid(weapon_art):
		weapon_art = WeaponArtScript.new()
		weapon_art.name = "WeaponArt"
		sword.add_child(weapon_art)
	weapon_art.scale = Vector2(1.0 / sword.scale.x, 1.0 / sword.scale.y)
	weapon_art.kind = weapon.get("look", {}).get("kind", "katana")
	weapon_art.reach = float(weapon.reach)
	weapon_art.player = self
	weapon_art.visible = not katana
	weapon_art.queue_redraw()


func _tick_weapon(delta: float) -> void:
	if dodges_left < max_dodges and state != State.DODGE:
		_dodge_refill -= delta
		if _dodge_refill <= 0.0:
			dodges_left = max_dodges
	if max_embers > 0 and embers < max_embers:
		embers = minf(embers + delta / float(weapon.get("ember_regen", 3.0)), float(max_embers))
	if weapon_art != null and weapon_art.visible:
		weapon_art.queue_redraw()


func _end_charge() -> void:
	_charge_hold = 0.0
	_charging = false
	_charge_done = false
	charge_level = 0.0


## Holding at the top of the swing: the weapon trembles and glows hotter.
func _pose_charge(start_angle: float) -> void:
	var full: float = float(weapon.get("charge_max", 0.6))
	var level: float = clampf(_charge_hold / full, 0.0, 1.0)
	var lift: float = 1.3 if weapon.get("charge_kind") == "overhead" else 1.0
	sword_pivot.rotation = start_angle * lift + sin(state_time * 0.0 + _charge_hold * 60.0) * 0.03 * level
	if weapon.get("style") == "thrust":
		_weapon_offset(-22.0 - 14.0 * level)
	sword.modulate = Color(1.0 + level * 1.4, 1.0 + level * 0.7, 1.0 + level * 0.2)
	if level >= 1.0 and _charge_hold - get_physics_process_delta_time() < full:
		get_node("/root/Sfx").play("glint", -2.0, 0.0, 1.2)
		GameFeel.glint(get_parent(), global_position + Vector2(0, -aim_height) + attack_direction * 40.0, Color(1.0, 0.85, 0.5))


## Let go: a normal swing (a short tap), or the charged blow.
func _release_charge() -> void:
	_charge_done = true
	_charging = false
	var full: float = float(weapon.get("charge_max", 0.6))
	if _charge_hold < 0.14:
		charge_level = 0.0
		return
	charge_level = clampf(_charge_hold / full, 0.0, 1.0)
	var mult: float = lerpf(1.0, float(weapon.get("charge_mult", 2.0)), charge_level)
	hitbox.damage *= mult
	hitbox.posture_damage *= mult * 1.1
	var sfx: Node = get_node("/root/Sfx")
	match str(weapon.get("charge_kind", "")):
		"overhead":
			_active_extra = 0.05
			sfx.play("big_whoosh", 0.0, 0.0, 0.8)
		"lunge":
			_lunge_speed = 650.0 + 650.0 * charge_level
			_active_extra = 0.12
			sfx.play("big_whoosh", -2.0, 0.0, 1.3)
		"fireball":
			if embers >= _weapon_number("fireball_cost"):
				_cast = "fireball"
			else:
				GameFeel.floating_text(get_parent(), global_position + Vector2(0, -100), "not enough embers", Color(1.0, 0.6, 0.3), 14)
		"whip":   # KUSARIGAMA: the chain cracks out much farther
			_arc_override = true
			_whip = true
			hitbox.set_arc(float(weapon.reach) * (1.2 + 0.35 * charge_level), float(weapon.arc) * 0.55)
			_active_extra = 0.06
			sfx.play("chain", -2.0, 0.0, 1.2)
		"shot":   # BOW: a full draw flies faster
			_arrow_speed = 1.0 + 0.45 * charge_level
			sfx.play("bow_draw", -6.0, 0.0, 1.4)


## Slide the weapon along its own length (thrusts).
func _weapon_offset(x: float) -> void:
	if weapon_art != null and is_instance_valid(weapon_art):
		weapon_art.position.x = x / maxf(sword.scale.x, 0.01)


## The talisman's attack: an ash bolt (or a fireball) instead of a cut.
func _cast_spell() -> void:
	var scale_by: float = hitbox.damage / maxf(attack_damage, 0.01)   # counters and charges count
	if _cast == "arrow":
		var arrow = EmberBoltScript.new()
		arrow.arrow = true
		get_parent().add_child(arrow)
		arrow.launch(global_position + Vector2(0, -aim_height) + attack_direction * 30.0, attack_direction, 1250.0 * _arrow_speed, hitbox.damage, hitbox.posture_damage, self, false)
		if has_flag("twin_arrow"):
			var twin = EmberBoltScript.new()
			twin.arrow = true
			twin.second = true
			get_parent().add_child(twin)
			var way: Vector2 = attack_direction.rotated(0.07 * swing_side)
			twin.launch(global_position + Vector2(0, -aim_height) + way * 14.0, way, 1150.0 * _arrow_speed, hitbox.damage * 0.5, hitbox.posture_damage * 0.5, self, false)
		get_node("/root/Sfx").play(_weapon_sound("swing"), -2.0, 0.06, 1.0 / _arrow_speed)
		kick(-attack_direction, 2.0 + 4.0 * (_arrow_speed - 1.0))
		if counter_swing:
			counter_swing = false
			counter_landed.emit()
		return
	var bolt = EmberBoltScript.new()
	get_parent().add_child(bolt)
	var from: Vector2 = global_position + Vector2(0, -aim_height) + attack_direction * 34.0
	var dmg: float = float(weapon.get("bolt_damage", 9.0))
	var pos: float = float(weapon.get("bolt_posture", 6.0))
	var sfx: Node = get_node("/root/Sfx")
	if _cast == "fireball":
		embers -= _weapon_number("fireball_cost")
		bolt.launch(from, attack_direction, 720.0, dmg * 3.2 * maxf(scale_by, 1.0), pos * 3.0, self, true)
		sfx.play("orb", 0.0, 0.0, 0.7)
		kick(-attack_direction, 8.0)
	else:
		embers -= 1.0
		bolt.launch(from, attack_direction, 980.0, dmg * scale_by, pos * scale_by, self, false)
		sfx.play("orb", -4.0, 0.08, 1.3)
		kick(-attack_direction, 3.0)
	if counter_swing:
		counter_swing = false
		counter_landed.emit()


## A cut landed: the weapon's own extra (bleed, a crushing charged blow).
func _weapon_hit(target: Node) -> void:
	if has_flag("momentum"):
		momentum = mini(momentum + 1, momentum_max())
		_momentum_t = _weapon_number("momentum_time")
	if _whip and has_flag("reel") and target is Node2D:
		_whip = false
		_reel_to(target)
	if target is Node2D and weapon_id != "katana":
		# each weapon leaves its own mark: a spark in its trail colour
		var at: Vector2 = target.global_position.lerp(global_position, 0.35) + Vector2(0, -aim_height)
		GameFeel.spark(get_parent(), at, weapon.get("trail", Color.WHITE), 34.0 if weapon_id == "odachi" else 22.0)
	if has_charm("kindling") and target is Node2D and target.has_method("can_take_status"):
		_kindle += 1
		if _kindle % 4 == 0:
			burn(target, 4.0, 3.0)
	if has_flag("bleed") and target is Node2D:
		_bleed(target, _weapon_number("bleed_per_hit") * (2.0 if counter_swing else 1.0))
	skill_hit(target, hitbox.damage)
	if charge_level > 0.0 and weapon.get("charge_kind") == "overhead" and target is Node2D:
		shake(6.0 + 6.0 * charge_level, 0.25)
		GameFeel.shockwave(get_parent(), target.global_position, Color(1.0, 0.75, 0.4, 0.9), 110.0 + 60.0 * charge_level)
		GameFeel.hitstop(self, 0.08 + 0.06 * charge_level)
		punch_zoom(0.05 * charge_level)


## We deflected a blow: the weapon's own extra.
func _weapon_deflect(attacker: Node) -> void:
	if has_charm("leech") and health > 0.0:
		health = minf(health + 3.0, max_health)
		health_bar.set_ratio(health / max_health)
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -118), "+3", Color(0.5, 1.0, 0.6), 14)
	if has_flag("sip") and health > 0.0:
		health = minf(health + 2.0, max_health)
		health_bar.set_ratio(health / max_health)
	_riposte = 1.6
	if has_flag("art_deflect"):
		art_timer = maxf(art_timer - 1.0, 0.0)
	if max_embers > 0:
		embers = minf(embers + 1.0, float(max_embers))
	if attacker == null or not is_instance_valid(attacker):
		return
	if has_flag("ward") and attacker is Node2D:
		burn(attacker, 4.0, 3.0)
	if has_flag("guard_push"):
		_shove(attacker, 0.05)
	if has_flag("thorns") and attacker.has_method("take_status_damage"):
		attacker.take_status_damage(9.0)


## UNSTOPPABLE: mid-swing (or charging) with the Ōdachi.
func _armored() -> bool:
	return (_art_buff > 0.0 and weapon_id == "odachi") or has_flag("armor") and state == State.ATTACK and (_charging or state_time < attack_windup + attack_active + _active_extra)


## SHADOW STEP (Twin Fangs): a perfect dodge blinks you behind the attacker.
func _shadow_step(foe: Node2D) -> bool:
	var dir: Vector2 = foe.global_position - global_position
	if dir.length() < 1.0 or dir.length() > 420.0:
		return false
	var spot: Vector2 = foe.global_position + dir.normalized() * 78.0
	var ray := PhysicsRayQueryParameters2D.create(global_position, spot, 33)   # walls only (layer 1), not his body
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return false   # a wall behind him: stay put
	for k in 4:
		_leave_afterimage()
	global_position = spot
	_change_state(State.MOVE)
	velocity = Vector2.ZERO
	mikiri_timer = maxf(mikiri_timer, 0.25)
	get_node("/root/Sfx").play("vanish", -2.0, 0.0, 1.3)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -130), "SHADOW STEP", Color(0.75, 0.6, 1.0), 20)
	return true


# ================= CHARMS (player/charms.gd) =================
## Bend the weapon's numbers with the charms worn (after equip()).
func _apply_charms() -> void:
	for id in charms:
		var c: Dictionary = Charms.get_charm(str(id))
		for m in c.get("mods", []):
			var now = get(m[0])
			var value: float = float(now) * float(m[2]) if m[1] == "mul" else float(now) + float(m[2])
			set(m[0], int(round(value)) if typeof(now) == TYPE_INT else value)


## Wear these charms (and re-equip, so their numbers apply).
func wear_charms(ids: Array) -> void:
	charms = ids.duplicate()
	equip(weapon_id)


func has_charm(flag: String) -> bool:
	for id in charms:
		if flag in Charms.get_charm(str(id)).get("flags", []):
			return true
	return false


## This weapon's own sound ("swing" -> "swing_odachi"), or the shared one.
func _weapon_sound(kind: String) -> String:
	var own: String = "%s_%s" % [kind, weapon_id]
	return own if Sfx.sounds.has(own) else kind


# ================= WEAPON ARTS (Q, action "skill") =================
## Every weapon has one special move on a cooldown (weapons.gd "art").
signal art_used(id: String)
var art_timer: float = 0.0       # seconds until the art is ready again
var _art_buff: float = 0.0       # War Cry: seconds left
var _art_iframes: float = 0.0    # Iaijutsu: untouchable for this long
var _art_sweep: bool = false     # Moon Sweep: this swing spins all around
var _arc_override: bool = false  # this swing has its own reach (the lash)
var _whip: bool = false          # a charged kusarigama lash
var _arrow_speed: float = 1.0    # the bow's draw
var momentum: int = 0            # Iron Fists: landed hits in a row
var _momentum_t: float = 0.0
var _barrage: int = 0            # Thousand Fists: punches left
var _barrage_t: float = 0.0


func art_ready() -> bool:
	return art_timer <= 0.0


func _tick_art(delta: float) -> void:
	if _momentum_t > 0.0:
		_momentum_t -= delta
		if _momentum_t <= 0.0:
			momentum = 0
	if _barrage > 0:
		_barrage_t -= delta
		if _barrage_t <= 0.0:
			_barrage_t = 0.08
			_barrage -= 1
			_punch()
	art_timer = maxf(art_timer - delta, 0.0)
	_riposte = maxf(_riposte - delta, 0.0)
	if _art_buff > 0.0:
		_art_buff -= delta
		visual.modulate = Color(1.35, 0.85, 0.75) if fmod(_art_buff, 0.5) < 0.4 else Color.WHITE
		if _art_buff <= 0.0:
			visual.modulate = Color.WHITE
	if _art_iframes > 0.0:
		_art_iframes -= delta
		if _art_iframes <= 0.0 and state != State.DODGE:
			is_invincible = false


## Q pressed: use the weapon's art if it's ready and you're free to act.
func try_art() -> bool:
	var art: Dictionary = weapon.get("art", {})
	if art.is_empty() or state == State.DEAD:
		return false
	if not art_ready():
		GameFeel.floating_text(get_parent(), global_position + Vector2(0, -90), "%s: %ds" % [art.name, ceili(art_timer)], Color(0.7, 0.7, 0.7), 14)
		return false
	var free: bool = state == State.MOVE or (state == State.ATTACK and state_time > attack_windup + attack_active)
	if not free:
		return false
	var used: bool = true
	var sfx: Node = get_node("/root/Sfx")
	match weapon_id:
		"katana":   # IAIJUTSU: a dash-cut, untouchable
			_start_attack()
			state_time = attack_windup
			hitbox.damage *= 1.8 * _weapon_number("art_power")
			hitbox.posture_damage *= 1.5
			_lunge_speed = 1300.0
			_active_extra = 0.1
			is_invincible = true
			_art_iframes = 0.3
			sfx.play("big_whoosh", 0.0, 0.0, 1.5)
			GameFeel.glint(get_parent(), global_position + Vector2(0, -aim_height), Color(0.7, 0.95, 1.0))
		"odachi":   # WAR CRY
			_art_buff = _weapon_number("cry_time")
			sfx.play("critical", 0.0, 0.0, 0.6)
			sfx.play("big_whoosh", -2.0, 0.0, 0.5)
			GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.5, 0.3), 160.0)
			shake(8.0, 0.3)
		"daggers":  # SHADOW FANG
			var foe: Node2D = _nearest_foe(420.0)
			used = foe != null and _shadow_step(foe)
			if used:
				counter_timer = counter_window
		"yari":     # MOON SWEEP
			_start_attack()
			_art_sweep = true
			hitbox.set_arc(float(weapon.reach) * 0.75, 180.0)
			hitbox.damage *= 1.3 * _weapon_number("art_power")
			hitbox.posture_damage *= 1.6
			sfx.play("big_whoosh", 0.0, 0.0, 1.1)
		"talisman": # EMBER STORM
			embers = float(max_embers)
			var dmg: float = float(weapon.get("bolt_damage", 9.0)) * 1.2
			var many: int = int(_weapon_number("storm"))
			for k in many:
				var dir: Vector2 = facing.rotated((k - (many - 1) * 0.5) * 0.22)
				var bolt = EmberBoltScript.new()
				get_parent().add_child(bolt)
				bolt.launch(global_position + Vector2(0, -aim_height) + dir * 30.0, dir, 900.0, dmg, float(weapon.get("bolt_posture", 6.0)), self, false)
			sfx.play("orb", 0.0, 0.0, 0.6)
			kick(-facing, 6.0)
		"kusarigama":   # BINDING CHAIN
			var foe: Node2D = _nearest_foe(450.0)
			used = foe != null and _bind(foe)
		"fists":        # THOUSAND FISTS
			_barrage = int(_weapon_number("barrage"))
			_barrage_t = 0.0
			sfx.play("big_whoosh", -4.0, 0.0, 1.6)
		"bow":          # ARROW RAIN
			var foe: Node2D = _nearest_foe(900.0)
			used = foe != null
			if used:
				_arrow_rain(foe)
		_:
			used = false
	if not used:
		return false
	art_timer = float(art.get("cooldown", 10.0)) * art_cooldown_scale
	action_started.emit("art")
	art_used.emit(weapon_id)
	_skill_art()
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -150), str(art.name).to_upper(), weapon.get("trail", Color.WHITE), 22)
	return true


func _nearest_foe(within: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = within
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Node2D:
			var d: float = global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best


# ================= MASTERY (weapons.gd MASTERY) =================
var mastery_level: int = 0
var art_cooldown_scale: float = 1.0
var _aura: CPUParticles2D


func _apply_mastery() -> void:
	var progress: Node = get_node_or_null("/root/Progress")
	var xp: int = int(progress.mastery.get(weapon_id, 0)) if progress != null and "mastery" in progress else 0
	mastery_level = Weapons.mastery_level(xp)
	var known: Array = progress.known_skills(weapon_id) if progress != null and progress.has_method("known_skills") else []
	for id in known:
		var s: Array = SkillTree.skill(weapon_id, str(id))
		if s.is_empty():
			continue
		for m in s[3]:
			set(m[0], _bent(get(m[0]), m))
		for m in s[4]:
			weapon[m[0]] = _bent(weapon.get(m[0], SkillTree.BASE.get(m[0], 1.0)), m)
		for f in s[5]:
			if not f in weapon.flags:
				weapon.flags.append(f)
	art_cooldown_scale = _weapon_number("art_haste")


## A number after one skill ([what, "mul" / "add", by how much]).
static func _bent(now, m: Array):
	var value: float = float(now) * float(m[2]) if m[1] == "mul" else float(now) + float(m[2])
	return int(round(value)) if typeof(now) == TYPE_INT else value


# ---------- What the skills do (player/skill_tree.gd flags) ----------
var _riposte: float = 0.0        # >0: the next blow is a riposte
var _refused_death: bool = false # DEATH REFUSED was used in this fight
var _hot_bolts: int = 0

## How much harder a blow lands right now.
func _skill_damage() -> float:
	var much: float = 1.0
	if _riposte > 0.0 and has_flag("riposte"):
		much *= 1.4
		_riposte = 0.0
	if has_flag("last_stand") and health < max_health * 0.35:
		much *= 1.25
	var foe: Node2D = _nearest_foe(1400.0) if has_flag("execute") or has_flag("bound_hurt") else null
	if foe != null:
		if has_flag("execute") and "max_health" in foe and "health" in foe and foe.health < foe.max_health * 0.3:
			much *= 1.2
		if has_flag("bound_hurt") and foe.has_meta("bound"):
			much *= 1.2
	return much


## Fire on him, twice as hot with WILDFIRE.
func burn(foe: Node2D, dps: float, seconds: float) -> void:
	AfflictionsScript.of(foe).burn(dps * (2.0 if has_flag("wildfire") else 1.0), seconds)


func _bleed(foe: Node2D, amount: float) -> void:
	var wound: Node2D = AfflictionsScript.of(foe)
	var before: float = wound.bleed
	wound.add_bleed(amount, _weapon_number("bleed_burst"))
	if has_flag("rupture") and wound.bleed < before:
		_shove(foe, 0.15)


## Break this share of his stance.
func _shove(foe: Node, share: float) -> void:
	if foe != null and is_instance_valid(foe) and foe.has_method("_add_posture") and "max_posture" in foe:
		foe._add_posture(foe.max_posture * share)


## A second blow out of nowhere, a moment later (plain damage).
func _ghost_blow(foe: Node2D, amount: float, after: float) -> void:
	await get_tree().create_timer(after, false).timeout
	if not is_inside_tree() or not is_instance_valid(foe) or not foe.has_method("take_status_damage") or not foe.can_take_status():
		return
	foe.take_status_damage(amount)
	var chest: Vector2 = foe.global_position + Vector2(0, -(foe.body_center if "body_center" in foe else 40.0))
	GameFeel.impact(get_parent(), chest, attack_direction.orthogonal(), weapon.get("trail", Color.WHITE), 1.1)
	Sfx.play("hit", -3.0, 0.05, 1.35)


## A blow of any kind landed (a cut, an arrow, a bolt).
func skill_hit(target: Node, amount: float) -> void:
	if not target is Node2D or not target.has_method("can_take_status"):
		return
	if has_flag("art_hit"):
		art_timer = maxf(art_timer - (0.3 if weapon_id == "fists" else 0.5), 0.0)
	if charge_level > 0.0 and has_flag("lunge_bleed"):
		_bleed(target, 60.0)
	if charge_level >= 0.95 and has_flag("aftershock"):
		_ghost_blow(target, attack_damage * 0.6 * _weapon_number("charge_mult"), 0.18)
		_shove(target, 0.05)
		GameFeel.shockwave(get_parent(), target.global_position, Color(1.0, 0.7, 0.4, 0.9), 190.0)
	if state == State.ATTACK and combo_count >= combo_length:
		if has_flag("echo"):
			_ghost_blow(target, amount * 0.7, 0.16)
		if has_flag("palm"):
			_shove(target, 0.07)


## A bolt or an arrow landed (player/ember_bolt.gd).
func shot_landed(target: Node, arrow: bool, amount: float) -> void:
	skill_hit(target, amount)
	if not target is Node2D or not target.has_method("can_take_status"):
		return
	if arrow and has_flag("bleed"):
		_bleed(target, _weapon_number("bleed_per_hit"))
	if not arrow and has_flag("hot_bolts"):
		_hot_bolts += 1
		if _hot_bolts % 3 == 0:
			burn(target, 4.0, 3.0)


## The weapon art went off.
func _skill_art() -> void:
	if not has_flag("art_guard"):
		return
	mikiri_timer = maxf(mikiri_timer, 0.6)
	var foe: Node2D = _nearest_foe(320.0)
	if foe != null:
		_shove(foe, 0.15)


## DEATH REFUSED: true if this blow does not kill you after all.
func _refuse_death(blow_direction: Vector2) -> bool:
	if _refused_death or not has_flag("undying"):
		return false
	_refused_death = true
	health = 1.0
	health_bar.set_ratio(health / max_health)
	mikiri_timer = maxf(mikiri_timer, 1.4)
	Sfx.play("critical", 0.0, 0.0, 0.7)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -150), "DEATH REFUSED", Color(1.0, 0.86, 0.55), 30)
	GameFeel.shockwave(get_parent(), global_position, Color(1.0, 0.8, 0.45, 0.9), 200.0)
	GameFeel.hitstop(self, 0.25, 0.05)
	_change_state(State.MOVE)
	velocity = blow_direction * hurt_knockback
	return true


## MASTERED: little sparks of light rise off the blade.
func _mastery_aura() -> void:
	if _aura != null:
		_aura.queue_free()
		_aura = null
	if mastery_level < 5:
		return
	_aura = CPUParticles2D.new()
	_aura.name = "MasteryAura"
	_aura.amount = 14
	_aura.lifetime = 0.7
	_aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_aura.emission_rect_extents = Vector2(30, 3)
	_aura.position = Vector2(34, 0)
	_aura.direction = Vector2(0, -1)
	_aura.spread = 40.0
	_aura.gravity = Vector2(0, -30)
	_aura.initial_velocity_min = 10.0
	_aura.initial_velocity_max = 30.0
	_aura.scale_amount_min = 1.5
	_aura.scale_amount_max = 2.5
	var c: Color = weapon.get("trail", Color(1.0, 0.85, 0.4))
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(c, 0.9), Color(1.0, 0.9, 0.6, 0.0)])
	_aura.color_ramp = ramp
	_aura.material = GameFeel.unshaded()
	sword.add_child(_aura)


# ================= THE NEW ARMS: kusarigama, fists, bow =================
## REEL IN (kusarigama): a lash that lands hauls you right up to him.
func _reel_to(foe: Node2D) -> void:
	var to: Vector2 = foe.global_position - global_position
	if to.length() < 130.0:
		return
	var spot: Vector2 = foe.global_position - to.normalized() * 80.0
	var ray := PhysicsRayQueryParameters2D.create(global_position, spot, 33)
	if not get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return
	for k in 4:
		_leave_afterimage()
	_chain_line(foe)
	global_position = spot
	velocity = Vector2.ZERO
	get_node("/root/Sfx").play("chain", 0.0, 0.0, 0.9)
	GameFeel.floating_text(get_parent(), global_position + Vector2(0, -120), "REELED IN", Color(0.8, 0.85, 1.0), 18)


## A chain flashes from you to him, then fades.
func _chain_line(foe: Node2D) -> void:
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color(0.75, 0.78, 0.85)
	line.points = PackedVector2Array([global_position + Vector2(0, -aim_height), foe.global_position + Vector2(0, -aim_height)])
	line.z_index = 6
	get_parent().add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.4)
	tw.tween_callback(line.queue_free)


## BINDING CHAIN: he winds up and walks slower for 4 s.
func _bind(foe: Node2D) -> bool:
	if not ("windup_scale" in foe and "move_speed" in foe):
		return false
	if foe.has_meta("bound"):
		return false
	foe.set_meta("bound", true)
	foe.windup_scale *= 1.35
	foe.move_speed *= 0.7
	_chain_line(foe)
	get_node("/root/Sfx").play("chain", 2.0, 0.0, 0.7)
	GameFeel.floating_text(get_parent(), foe.global_position + Vector2(0, -160), "BOUND", Color(0.8, 0.85, 1.0), 24)
	if has_flag("hangman"):
		_shove(foe, 0.2)
	get_tree().create_timer(_weapon_number("bind_time"), false).timeout.connect(func():
		if is_instance_valid(foe) and foe.has_meta("bound"):
			foe.remove_meta("bound")
			foe.windup_scale /= 1.35
			foe.move_speed /= 0.7)
	return true


## One blow of THOUSAND FISTS: whoever is right in front of you.
func _punch() -> void:
	var foe: Node2D = _nearest_foe(float(weapon.reach) + 50.0)
	kick(facing, 2.0)
	sword_pivot.rotation = randf_range(-0.4, 0.4)
	if foe == null or not foe.has_method("receive_hit"):
		get_node("/root/Sfx").play(_weapon_sound("swing"), -6.0, 0.1)
		return
	hitbox.damage = attack_damage * 1.2 * (1.0 + _weapon_number("momentum_step") * momentum) * _skill_damage()
	hitbox.posture_damage = attack_posture_damage
	var result: String = foe.receive_hit(hitbox)
	if result == "hit":
		get_node("/root/Sfx").play(_weapon_sound("hit"), -2.0, 0.1)
		_weapon_hit(foe)


## ARROW RAIN: six arrows fall on him, one after another.
func _arrow_rain(foe: Node2D) -> void:
	for k in int(_weapon_number("rain")):
		await get_tree().create_timer(0.16, false).timeout
		if not is_instance_valid(foe) or not foe.has_method("receive_hit") or state == State.DEAD:
			return
		var spot: Vector2 = foe.global_position + Vector2(randf_range(-30, 30), randf_range(-20, 20))
		var line := Line2D.new()
		line.width = 2.0
		line.default_color = Color(0.95, 0.95, 0.85)
		line.points = PackedVector2Array([spot + Vector2(-20, -220), spot + Vector2(0, -30)])
		line.z_index = 7
		get_parent().add_child(line)
		var tw := line.create_tween()
		tw.tween_property(line, "modulate:a", 0.0, 0.25)
		tw.tween_callback(line.queue_free)
		hitbox.damage = attack_damage * 0.9 * _skill_damage()
		hitbox.posture_damage = attack_posture_damage
		if foe.receive_hit(hitbox) == "hit":
			get_node("/root/Sfx").play("hit", -6.0, 0.1, 1.3)
			GameFeel.spark(get_parent(), spot + Vector2(0, -30), Color(0.95, 0.95, 0.85), 20.0)
			shot_landed(foe, true, 0.0)
