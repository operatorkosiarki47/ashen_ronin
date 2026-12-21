extends SceneTree
## Checks that the player always faces the mouse, and that the dodge
## ignores the mouse and follows the movement keys instead.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_aim.gd

var frames := 0
var player: CharacterBody2D
var mark := Vector2.ZERO

var fake_mouse_offset := Vector2(0, 100)

# A "test double": the real player script, except the mouse is fake.
# (Godot reads the real cursor from Windows, so a test can't move it
# without hijacking your actual mouse.)
const FAKE_MOUSE_PLAYER := """
extends "res://player/player.gd"
var fake_mouse: Callable
func _get_aim_point() -> Vector2:
	return fake_mouse.call()
"""

func _initialize() -> void:
	var main = load("res://tests/fixtures/training_arena.tscn").instantiate()
	main.get_node("TrainingDummy").free()  # this test is about the player alone
	player = main.get_node("Player")
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	player.set_script(script)  # swap BEFORE the scene enters the game
	player.fake_mouse = func() -> Vector2: return player.global_position + Vector2(0, -30) + fake_mouse_offset
	root.add_child(main)

# Put the fake mouse somewhere relative to the player's chest.
# (A real mouse stays put on screen while the camera follows you,
# so "relative to the player" is a fair stand-in.)
func move_mouse_to_world(world_pos: Vector2) -> void:
	fake_mouse_offset = world_pos - (player.global_position + Vector2(0, -30))

func check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)

func _physics_process(_delta: float) -> bool:
	frames += 1
	Input.action_release("dodge")
	var chest: Vector2 = player.global_position + Vector2(0, -30)

	# --- Facing follows the mouse in every direction ---
	if frames == 30: move_mouse_to_world(chest + Vector2(200, 0))
	if frames == 32: check("mouse to the RIGHT -> facing right " + str(player.facing.round()), player.facing.x > 0.99)
	if frames == 33: move_mouse_to_world(chest + Vector2(-200, 0))
	if frames == 35: check("mouse to the LEFT -> facing left, body flipped", player.facing.x < -0.99 and player.get_node("Visual").scale.x < 0)
	if frames == 36: move_mouse_to_world(chest + Vector2(0, -200))
	if frames == 38: check("mouse ABOVE -> facing up, eye hidden", player.facing.y < -0.99 and not player.get_node("Visual/Eye").visible)
	if frames == 39: move_mouse_to_world(chest + Vector2(100, 100))
	if frames == 41: check("mouse DIAGONAL -> facing diagonal, pointer rotated 45 deg", absf(rad_to_deg(player.get_node("AimPivot").rotation) - 45.0) < 1.0)

	# --- Walking does NOT change facing ---
	if frames == 42:
		move_mouse_to_world(chest + Vector2(-200, 0))  # look left...
		Input.action_press("move_right")              # ...while walking right
	if frames == 70: check("walk RIGHT while mouse is LEFT -> still facing left", player.facing.x < -0.99)

	# --- Dodge follows keys, not mouse ---
	if frames == 71:
		mark = player.position
		Input.action_press("dodge")                   # still holding right, looking left
	if frames == 85:
		check("dodge while holding RIGHT, mouse LEFT -> dodged right (" + str(roundf(player.position.x - mark.x)) + " px)", player.position.x - mark.x > 100)
		check("...and still facing the mouse during the dodge", player.facing.x < -0.99)
		Input.action_release("move_right")

	# Standing still: dodge goes the way you last WALKED, not toward the mouse.
	if frames == 90: Input.action_press("move_up")
	if frames == 95: Input.action_release("move_up")
	if frames == 125:
		move_mouse_to_world(player.global_position + Vector2(0, 300))  # look down
	if frames == 127:
		mark = player.position
		Input.action_press("dodge")
	if frames == 145:
		check("standing dodge after walking UP, mouse DOWN -> dodged up (" + str(roundf(player.position.y - mark.y)) + " px)", player.position.y - mark.y < -100)
		return true
	return false
