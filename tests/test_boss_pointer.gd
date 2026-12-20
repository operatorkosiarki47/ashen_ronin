extends SceneTree
## The BOSS POINTER: an arrow on the screen's edge pointing at the boss
## when he's off screen. Checks it shows (and points the right way) only
## when it should.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_boss_pointer.gd

const Pointer = preload("res://ui/boss_pointer.gd")
var failures := 0


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	create_timer(60.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame
	await process_frame


func run() -> void:
	var arena = load("res://levels/toller_arena.tscn").instantiate()
	root.add_child(arena)
	var boss = arena.get_tree().get_first_node_in_group("boss")
	var player = arena.get_node("Player")
	var pointer = arena.get_node("BossHUD/Pointer")
	player.respawn_on_death = true
	boss.idle_time = 99.0
	boss.can_move = false
	await physics_frame
	var screen: Vector2 = pointer.get_viewport_rect().size

	# Side by side: you can see him, no arrow.
	player.global_position = Vector2(-60, 0)
	boss.global_position = Vector2(60, 0)
	await wait(1.0)
	check("boss on screen -> no arrow", not pointer.shown)

	# Far to the right: the arrow sits on the right edge, pointing right.
	player.global_position = Vector2(-780, 0)
	boss.global_position = Vector2(780, 0)
	await wait(1.5)
	check("boss off screen to the right -> arrow shows", pointer.shown)
	check("...on the right edge (x %d of %d)" % [pointer.tip.x, screen.x], absf(pointer.tip.x - (screen.x - Pointer.MARGIN)) < 2.0)
	check("...pointing right (angle %.2f)" % pointer.angle, absf(pointer.angle) < 0.4)

	# Far to the left.
	player.global_position = Vector2(780, 0)
	boss.global_position = Vector2(-780, 0)
	await wait(1.5)
	check("boss off screen to the left -> arrow on the left edge (x %d)" % pointer.tip.x, pointer.shown and absf(pointer.tip.x - Pointer.MARGIN) < 2.0)

	# Far below: the arrow stays ABOVE the boss's health bar.
	player.global_position = Vector2(0, -400)
	boss.global_position = Vector2(0, 460)
	await wait(1.5)
	var below_ok: bool = not pointer.shown or pointer.tip.y <= screen.y - Pointer.BOTTOM_MARGIN + 1.0
	check("boss below -> the arrow stays above the health bar (y %d of %d)" % [pointer.tip.y, screen.y], below_ok)

	# He winds up off screen: the arrow warns you.
	player.global_position = Vector2(-780, 0)
	boss.global_position = Vector2(780, 0)
	await wait(1.0)
	boss._start_combo([[0, 1.0]])   # a SWING, with a long windup
	await wait(0.2)
	check("he winds up off screen -> the arrow flashes a warning", pointer.shown and pointer.is_warning())

	# Dead for good: no arrow.
	boss.health = 0.0
	await wait(0.2)
	check("boss dead -> no arrow", not pointer.shown)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
