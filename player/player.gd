extends CharacterBody2D
## The player character, seen from above at an angle (top-down, "3/4 view").
## For now it can only walk. Later we will add states here:
## Dodge, Attack, Parry, Hurt, Stunned...
##
## How the angled view works:
## - The Player's origin (0, 0) is at its FEET.
## - The collision shape is only a small flat box around the feet,
##   because only your feet touch the ground; your body "sticks up" from it.
## - The level sorts everything by Y ("Y Sort"): whatever is lower on screen
##   is closer to the camera, so it gets drawn in front.

# "@export" makes a variable show up in Godot's Inspector panel,
# so you can tweak it there without touching code. Try it!
@export var speed: float = 260.0         # top walking speed, pixels per second
@export var acceleration: float = 2400.0 # how quickly you reach top speed (and stop)

# The visual part (body + eye). We flip it to face left/right.
@onready var visual: Node2D = $Visual
@onready var eye: ColorRect = $Visual/Eye

# Which way we're looking. Attacks and parries will aim this way later.
var facing: Vector2 = Vector2.DOWN


# Godot calls this function 60 times per second, in sync with physics.
# "delta" is the time since the last call (about 0.0167 seconds).
func _physics_process(delta: float) -> void:
	# 1. Read the keys. get_vector combines 4 actions into one arrow:
	#    (1, 0) = right, (0, -1) = up, and diagonals like (0.7, 0.7).
	#    It's "normalized", so moving diagonally isn't faster.
	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# 2. Smoothly change our velocity toward the target speed.
	#    move_toward never overshoots, so stopping is crisp too.
	velocity = velocity.move_toward(direction * speed, acceleration * delta)

	# 3. Remember and show which way we're facing.
	if direction != Vector2.ZERO:
		facing = direction
		_update_facing_look()

	# 4. Move! move_and_slide handles sliding along walls and pillars.
	move_and_slide()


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
