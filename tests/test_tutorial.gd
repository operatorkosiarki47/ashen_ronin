extends SceneTree
## A small bot plays the whole TUTORIAL (levels/tutorial.gd) with real key
## presses. (SHOT_DIR set and not headless: also saves a picture per lesson.)
##   Godot_console.exe --headless --path . -s res://tests/test_tutorial.gd

const FAKE_MOUSE_PLAYER := """
extends "res://player/player.gd"
var fake_mouse: Callable
func _get_aim_point() -> Vector2:
	return fake_mouse.call()
"""
var failures := 0
var t: Node
var player: Node
var boss: Node
var arena: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()
	root.get_node("Progress").save_path = "user://test_progress_%d.cfg" % OS.get_process_id()
	create_timer(120.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)


func shot(n: String) -> void:
	var dir: String = OS.get_environment("SHOT_DIR")
	if dir != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/tut_%s_x.png" % [dir, n])


## Do `act` every frame until lesson `i` is over.
func play(i: int, act: Callable, limit: int = 1500) -> bool:
	for k in limit:
		if t.lesson > i or t._wait > 0.0:
			break
		if k == 60:
			await shot(str(i))
		await act.call()
		await physics_frame
	var done: bool = t._wait > 0.0
	for k in 200:
		if t.lesson > i:
			break
		await process_frame
	return done


func run() -> void:
	var progress: Node = root.get_node("Progress")
	var runn: Node = root.get_node("Run")
	progress.reset()
	progress.weapon = "bow"
	var menu_script = load("res://ui/main_menu.gd")
	check("a new player is offered it first", menu_script.is_new_here())
	runn.pick_tutorial()
	runn.reckonings_enabled = true
	arena = load("res://levels/warden_arena.tscn").instantiate()
	player = arena.get_node("Player")
	boss = arena.get_node("IronWarden")
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	player.set_script(script)
	player.fake_mouse = func() -> Vector2: return boss.get_node("AimPivot").global_position
	root.add_child(arena)
	current_scene = arena
	await frames(5)
	t = arena.get_node("Tutorial")
	check("taught with the katana, your own weapon is kept", player.weapon_id == "katana" and progress.weapon == "bow")
	for l in t.LESSONS:
		check("words use your keys: %s" % t.words(l[2]), not "{" in t.words(l[2]))
	check("the last words too", not "{" in t.words(t.LAST_WORDS))

	Input.action_press("move_up")
	check("1 walk", await play(0, func(): pass))
	Input.action_release("move_up")
	var step_in := func():      # stay beside him
		if player.global_position.distance_to(boss.global_position) > 120.0:
			player.global_position = boss.global_position + Vector2(0, 100)
	check("2 attack: three cuts, and he never hits back", await play(1, func():
		step_in.call()
		await tap("attack")
		await frames(14)) and boss.break_frees == 0)
	var parry := func():
		step_in.call()
		if boss.state == 1 and boss.current_windup - boss.state_time < 0.1:
			await tap("deflect")
	check("3 parry three", await play(2, parry))
	check("4 dodge two red ones", await play(3, func():
		if boss.current_move == 2 and boss.state == 1 and boss.current_windup - boss.state_time < 0.05:
			Input.action_press("move_left")
			await tap("dodge")
			Input.action_release("move_left"), 2500))
	check("5 break him, and the critical blow", await play(4, func():
		step_in.call()
		await tap("attack")
		await frames(14)))
	var saw := [false]
	var checks := func():
		for i in 4000:
			await process_frame
			for n in ["Reckoning", "ReckoningChain"]:
				var q = arena.get_node_or_null(n)
				if q != null and q._phase == "play":
					if not saw[0]:
						saw[0] = true
						await shot("qte")
					if is_instance_valid(q):
						q._end(1.0, true)
	checks.call()
	check("6 three parries and the skill check", await play(5, parry, 4000) and saw[0])
	Engine.time_scale = 1.0
	await frames(5)
	check("7 you are hurt, with a potion", player.health < player.max_health * 0.5 and player.potions > 0)
	await frames(30)
	check("...drink it", await play(6, func():
		await tap("heal")
		await frames(5)))
	check("finished, and remembered", t.finished and progress.tutorial_done and not menu_script.is_new_here())
	await frames(10)
	await shot("end")
	check("nobody died, nothing counted", player.health > 0.0 and boss.health == boss.max_health and progress.defeated.is_empty() and progress.mastery.is_empty() and progress.unlocked.is_empty())

	# Skipping with Enter goes through all of it too.
	t.finished = false
	progress.tutorial_done = false
	t._begin(0)
	for i in t.LESSONS.size():
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ENTER
		e.pressed = true
		t._unhandled_input(e)
	check("Enter skips the lessons", t.finished and progress.tutorial_done)
	runn.mode = "normal"
	runn.reckonings_enabled = false
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
