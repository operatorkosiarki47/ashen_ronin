extends CharacterBody2D
## The player character. For now it can only run and jump.
## Later we will add states here: Attack, Parry, Hurt, Stunned...

# "@export" makes a variable show up in Godot's Inspector panel,
# so you can tweak it there without touching code. Try it!
@export var speed: float = 300.0          # pixels per second when running
@export var jump_velocity: float = -650.0 # negative = up (in Godot, Y grows downward)
@export var gravity: float = 1800.0       # how fast you fall (pixels per second, per second)

# The visual part (rectangle + eye). We flip it to face left/right.
@onready var visual: Node2D = $Visual

# 1 = facing right, -1 = facing left. Attacks and parries will use this later.
var facing: int = 1


# Godot calls this function 60 times per second, in sync with physics.
# "delta" is the time since the last call (about 0.0167 seconds).
func _physics_process(delta: float) -> void:
	# 1. Gravity: if we're in the air, speed up downward.
	if not is_on_floor():
		velocity.y += gravity * delta

	# 2. Jump: only allowed while standing on the floor.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Short hop: releasing jump early cuts the jump short (feels much better).
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.5

	# 3. Run: get_axis gives -1 (left), 0 (nothing) or 1 (right).
	var direction: float = Input.get_axis("move_left", "move_right")
	velocity.x = direction * speed

	# 4. Face the direction we're moving.
	if direction != 0.0:
		facing = int(sign(direction))
		visual.scale.x = facing

	# 5. Move! move_and_slide uses "velocity" and handles collisions with floors and walls.
	move_and_slide()
