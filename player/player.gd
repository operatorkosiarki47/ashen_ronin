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
## Later we'll add ATTACK, PARRY, HURT and STUNNED here.
enum State { MOVE, DODGE }

# ---------- Tuning (all of these show up in the Inspector) ----------
@export_group("Movement")
@export var speed: float = 260.0         # top walking speed, pixels per second
@export var acceleration: float = 2400.0 # how quickly you reach top speed (and stop)

@export_group("Dodge")
@export var dodge_speed: float = 700.0          # speed at the start of the dodge
@export var dodge_duration: float = 0.22        # seconds the dodge lasts
@export var dodge_invincible_time: float = 0.16 # seconds of invincibility ("i-frames") at the start
@export var dodge_cooldown: float = 0.3         # seconds after a dodge before you can dodge again
@export var dodge_buffer_time: float = 0.12     # pressing dodge slightly too early still counts

@export_group("Aiming")
@export var aim_height: float = 30.0 # we aim from the chest, not the feet (pixels above the feet)

# ---------- Nodes ----------
@onready var visual: Node2D = $Visual
@onready var eye: ColorRect = $Visual/Eye
@onready var aim_pivot: Node2D = $AimPivot

# ---------- Current situation ----------
var state: State = State.MOVE
var facing: Vector2 = Vector2.DOWN  # always points at the mouse; ALL attacks will go this way
var last_move_direction: Vector2 = Vector2.DOWN  # last way we walked; used by the dodge
var is_invincible: bool = false     # enemies' attacks will check this later

var dodge_direction: Vector2 = Vector2.ZERO
var dodge_timer: float = 0.0          # time left in the current dodge
var dodge_cooldown_timer: float = 0.0 # time left before we may dodge again
var dodge_buffer_timer: float = 0.0   # time left on a "remembered" dodge press


# Godot calls this function 60 times per second, in sync with physics.
# "delta" is the time since the last call (about 0.0167 seconds).
func _physics_process(delta: float) -> void:
	# Count down our timers (never below zero).
	dodge_cooldown_timer = maxf(dodge_cooldown_timer - delta, 0.0)
	dodge_buffer_timer = maxf(dodge_buffer_timer - delta, 0.0)

	# Input buffering: remember a dodge press for a short moment. If you press
	# a tiny bit before the cooldown ends, the dodge still happens as soon as
	# it can, instead of your button press being "eaten". Feels much fairer.
	if Input.is_action_just_pressed("dodge"):
		dodge_buffer_timer = dodge_buffer_time

	# Always look at the mouse, whatever state we're in.
	_update_aim()

	# Run the rules of whichever state we're in.
	match state:
		State.MOVE:
			_state_move(delta)
		State.DODGE:
			_state_dodge(delta)

	# Move! move_and_slide uses "velocity" and slides along walls and pillars.
	move_and_slide()


# ================= MOVE state: normal walking =================
func _state_move(delta: float) -> void:
	# get_vector combines 4 actions into one arrow, e.g. (1, 0) = right.
	# It's "normalized", so moving diagonally isn't faster.
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# Smoothly change velocity toward the target speed.
	velocity = velocity.move_toward(direction * speed, acceleration * delta)

	# Remember the last way we walked (the dodge uses it; facing does not).
	if direction != Vector2.ZERO:
		last_move_direction = direction

	# Start a dodge if one was pressed (recently) and we're off cooldown.
	if dodge_buffer_timer > 0.0 and dodge_cooldown_timer <= 0.0:
		_start_dodge(direction)


# ================= DODGE state: quick dash, can't steer =================
func _start_dodge(input_direction: Vector2) -> void:
	state = State.DODGE
	dodge_buffer_timer = 0.0
	dodge_timer = dodge_duration

	# Dodge where you're holding. Standing still? Dodge the way you last walked.
	# The mouse does NOT affect the dodge: you can dodge backward while
	# still looking at (and later attacking) your enemy.
	if input_direction != Vector2.ZERO:
		dodge_direction = input_direction.normalized()
	else:
		dodge_direction = last_move_direction.normalized()

	velocity = dodge_direction * dodge_speed
	is_invincible = true

	# Placeholder "animation": squash down and turn see-through while invincible.
	visual.scale.y = 0.75
	visual.modulate.a = 0.45


func _state_dodge(delta: float) -> void:
	dodge_timer -= delta
	var progress: float = 1.0 - dodge_timer / dodge_duration  # goes 0 -> 1 during the dodge

	# Start fast, ease down to walking speed (feels snappy, not robotic).
	velocity = dodge_direction * lerpf(dodge_speed, speed, progress * progress)

	# Invincibility only covers the start of the dodge. Dodging too early or
	# too late gets you hit: this is what makes dodging a skill.
	if is_invincible and progress * dodge_duration >= dodge_invincible_time:
		is_invincible = false
		visual.modulate.a = 1.0

	if dodge_timer <= 0.0:
		_end_dodge()


func _end_dodge() -> void:
	state = State.MOVE
	is_invincible = false
	dodge_cooldown_timer = dodge_cooldown
	visual.scale.y = 1.0
	visual.modulate.a = 1.0


# ================= AIMING: face the mouse cursor =================
func _update_aim() -> void:
	# An arrow from our chest to the mouse, in world coordinates.
	var chest: Vector2 = global_position + Vector2(0.0, -aim_height)
	var to_mouse: Vector2 = _get_aim_point() - chest

	# If the mouse is right on top of us, keep the old direction
	# (otherwise the direction would jitter wildly).
	if to_mouse.length() > 4.0:
		facing = to_mouse.normalized()

	# Rotate the pointer to show the aim. angle() turns an arrow into an angle.
	aim_pivot.rotation = facing.angle()
	_update_facing_look()


# WHERE are we aiming? Kept in its own small function on purpose:
# - tests can replace it with a fake mouse,
# - later we can add gamepad-stick aiming in just this one place.
func _get_aim_point() -> Vector2:
	return get_global_mouse_position()


# Placeholder "animation": move the eye so you can see where we're looking.
func _update_facing_look() -> void:
	if absf(facing.x) >= absf(facing.y):
		# Mostly sideways: flip the whole body left or right.
		visual.scale.x = signf(facing.x)
		eye.visible = true
		eye.position.x = 4.0
	elif facing.y > 0.0:
		# Facing down (toward the camera): eye in the middle.
		eye.visible = true
		eye.position.x = -4.0
	else:
		# Facing up (away from camera): we see the back, so no eye.
		eye.visible = false
