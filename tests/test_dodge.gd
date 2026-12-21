extends SceneTree

var frames := 0
var player: CharacterBody2D
var mark := Vector2.ZERO
var iframes := 0
var dodge_frames := 0

func _initialize() -> void:
	var main = load("res://tests/fixtures/training_arena.tscn").instantiate()
	main.get_node("TrainingDummy").free()  # this test is about the player alone
	root.add_child(main)
	player = main.get_node("Player")

func tap(action: String) -> void:
	Input.action_press(action)

func _physics_process(_delta: float) -> bool:
	frames += 1
	if frames > 1: Input.action_release("dodge")
	if player.is_invincible: iframes += 1
	if player.state == 1: dodge_frames += 1

	# 1) Dodge from standing still, facing down (the default).
	if frames == 10:
		mark = player.position; iframes = 0; dodge_frames = 0
		tap("dodge")
	if frames == 40:
		print("STANDING DODGE: moved ", (player.position - mark).round(), " dodge frames ", dodge_frames, " i-frames ", iframes, " state back to MOVE: ", player.state == 0)

	# 2) Dodge while holding right, then spam dodge during cooldown.
	if frames == 50:
		Input.action_press("move_right")
	if frames == 60:
		mark = player.position; dodge_frames = 0
		tap("dodge")
	if frames == 76:   # dodge just ended (~14 frames), cooldown running
		print("RIGHT DODGE: moved x ", roundf(player.position.x - mark.x), " facing ", player.facing)
		tap("dodge")  # too early: should NOT dodge (cooldown 0.3s = 18 frames)
	if frames == 80:
		print("SPAM during cooldown -> dodging? ", player.state == 1, " (should be false)")

	# 3) Buffered press: press 0.1s before cooldown ends -> dodge should still happen.
	if frames == 100:
		Input.action_release("move_right")
	if frames == 110:
		tap("dodge")  # dodge #3 starts now
	if frames == 140:  # ended ~124, cooldown until ~142; press now (buffer 0.12s ~7 frames)
		tap("dodge")
	if frames == 141:
		print("BUFFERED press during cooldown -> dodging yet? ", player.state == 1, " (should be false)")
	if frames == 146:
		print("...a few frames later -> dodging? ", player.state == 1, " (should be true)")

	# 4) Dodge into the left wall: should stop at the wall, not pass through.
	if frames == 170:
		player.position = Vector2(-760, 0)
		Input.action_press("move_left")
	if frames == 172:
		tap("dodge")
	if frames == 200:
		print("DODGE INTO WALL: x=", roundf(player.position.x), " (wall stops at -784)")
		return true
	return false
