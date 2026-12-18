extends SceneTree

var frames := 0
var player: CharacterBody2D
var mark := Vector2.ZERO
var max_speed := 0.0

func _initialize() -> void:
	var main = load("res://levels/main.tscn").instantiate()
	root.add_child(main)
	player = main.get_node("Player")

func step(f: int, actions: Array) -> void:
	if frames == f:
		for a in ["move_left", "move_right", "move_up", "move_down"]:
			Input.action_release(a)
		for a in actions:
			Input.action_press(a)
		mark = player.position
		max_speed = 0.0

func _physics_process(_delta: float) -> bool:
	frames += 1
	max_speed = maxf(max_speed, player.velocity.length())
	step(10, ["move_right"])
	if frames == 70: print("RIGHT 1s: moved ", player.position - mark, " max speed ", snappedf(max_speed, 0.1))
	step(70, ["move_left"])
	if frames == 130: print("LEFT 1s: moved ", player.position - mark, " eye visible ", player.get_node("Visual/Eye").visible, " scale ", player.get_node("Visual").scale.x)
	step(130, ["move_down", "move_right"])
	if frames == 190: print("DIAGONAL 1s: max speed ", snappedf(max_speed, 0.1), " (should be ~260, not ~368)")
	step(190, [])
	if frames == 200: player.position = Vector2(320, 300)
	step(201, ["move_up"])
	if frames == 320: print("UP into pillar at y=170: stopped at y=", snappedf(player.position.y, 0.1), " eye visible ", player.get_node("Visual/Eye").visible)
	step(320, [])
	if frames == 321: player.position = Vector2(0, 0)
	step(322, ["move_up"])
	if frames == 500: print("UP into top wall at y=-450: stopped at y=", snappedf(player.position.y, 0.1))
	step(500, ["move_left"])
	if frames == 800:
		print("LEFT into left wall at x=-800: stopped at x=", snappedf(player.position.x, 0.1))
		return true
	return false
