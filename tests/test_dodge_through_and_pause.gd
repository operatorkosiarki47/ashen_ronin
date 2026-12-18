extends "res://tests/test_combat.gd"
## Checks dodging THROUGH enemies, and the pause menu.
## Reuses the setup and helpers from test_combat.gd.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_dodge_through_and_pause.gd

func press_pause_key() -> void:
	# Send a real input event (like a key press), so the menu's
	# _unhandled_input sees it exactly as it would in the game.
	var down := InputEventAction.new()
	down.action = "pause"
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventAction.new()
	up.action = "pause"
	up.pressed = false
	Input.parse_input_event(up)
	await frames(2)


func run() -> void:
	dummy.idle_time = 999.0  # the dummy stays calm: this test is about bodies, not attacks
	var pause_menu: CanvasLayer = dummy.get_parent().get_node("PauseMenu")
	await frames(2)

	# ---------- DODGE THROUGH ----------
	# 1) Walking into the dummy: blocked.
	reset_position()  # 100 px below it
	Input.action_press("move_up")
	await frames(60)
	Input.action_release("move_up")
	check("walking into the dummy: blocked below it (gap %d px)" % (player.position.y - dummy.position.y), player.position.y > dummy.position.y + 10.0)

	# 2) Dodging into it: pass straight through to the other side.
	reset_position()
	player.last_move_direction = Vector2.UP
	await frames(25)  # let the dodge cooldown run out
	await tap("dodge")
	await wait_until(func(): return player.state == 0)
	await frames(5)
	check("dodge: passed THROUGH to the other side (now %d px above it)" % (dummy.position.y - player.position.y), player.position.y < dummy.position.y - 10.0)
	check("...and solid again afterwards", not player.passing_through_enemies and player.get_collision_mask_value(5) and player.get_collision_layer_value(4))

	# 3) Dodge that ENDS inside the dummy: stays "ghosted" (no shoving)
	#    until it walks out, then becomes solid again.
	#    A standing dodge itself covers ~129 px, so start 135 px below:
	#    it ends ~6 px from the dummy's center, inside its body.
	player.position = dummy.position + Vector2(0, 135)
	player.velocity = Vector2.ZERO
	player.last_move_direction = Vector2.UP
	var dummy_pos: Vector2 = dummy.position
	await frames(25)
	await tap("dodge")
	await wait_until(func(): return player.state == 0)
	await frames(15)  # wait until the slide after the dodge has stopped
	var inside: bool = player._overlapping_enemy_body()
	check("dodge ended INSIDE the dummy (offset %d px): still ghosted" % (player.position.y - dummy.position.y), inside and player.passing_through_enemies)
	check("...and no shoving: dummy didn't budge (%.1f px)" % dummy.position.distance_to(dummy_pos), dummy.position.distance_to(dummy_pos) < 0.5)
	Input.action_press("move_down")
	await frames(30)
	Input.action_release("move_down")
	await frames(5)
	check("walked out -> solid again", not player.passing_through_enemies)
	Input.action_press("move_up")
	await frames(60)
	Input.action_release("move_up")
	check("...and blocked by the dummy again when walking into it", player.position.y > dummy.position.y + 10.0)

	# ---------- PAUSE ----------
	reset_position()
	await frames(5)
	await press_pause_key()
	check("P pauses the game", paused and pause_menu.visible)
	var pos_before: Vector2 = player.position
	var dummy_time_before: float = dummy.state_time
	Input.action_press("move_right")
	await frames(30)
	Input.action_release("move_right")
	check("while paused, nothing moves (player moved %.1f px)" % player.position.distance_to(pos_before), player.position == pos_before and dummy.state_time == dummy_time_before)
	await press_pause_key()
	check("P again resumes, menu hidden", not paused and not pause_menu.visible)
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	check("after resuming, the player moves again", player.position.x > pos_before.x + 20.0)

	# Resume button
	await press_pause_key()
	pause_menu.resume_button.pressed.emit()
	await frames(2)
	check("Resume button unpauses", not paused and not pause_menu.visible)

	# Restart button: reloads the level fresh.
	current_scene = dummy.get_parent()
	await press_pause_key()
	pause_menu.restart_button.pressed.emit()
	await frames(5)
	var fresh_player: Node2D = current_scene.get_node("Player")
	check("Restart reloads the level (player back at start %s)" % str(fresh_player.position), not paused and fresh_player.position == Vector2(0, 300))

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
