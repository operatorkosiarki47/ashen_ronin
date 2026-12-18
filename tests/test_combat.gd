extends SceneTree
## Plays real fights against the training dummy and checks the results:
## attacking, perfect deflects, mistimed deflects, deflecting while looking
## the wrong way, dodging through an attack, and breaking posture.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_combat.gd

const PLAYER := 0  # just for readability below
const FAKE_MOUSE_PLAYER := """
extends "res://player/player.gd"
var fake_mouse: Callable
func _get_aim_point() -> Vector2:
	return fake_mouse.call()
"""

var player: CharacterBody2D
var dummy: CharacterBody2D
var aim_at_dummy := true
var failures := 0


func _initialize() -> void:
	GameFeel.hitstop_enabled = false  # slow-motion would distort test timing
	var main = load("res://levels/main.tscn").instantiate()
	player = main.get_node("Player")
	dummy = main.get_node("TrainingDummy")
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	player.set_script(script)
	player.fake_mouse = func() -> Vector2:
		var dummy_chest: Vector2 = dummy.global_position + Vector2(0, -32)
		if aim_at_dummy:
			return dummy_chest
		return player.global_position + Vector2(0, 300)  # look away (down)
	root.add_child(main)
	run.call_deferred()


# ---------- helpers ----------
func frames(n: int) -> void:
	for i in n:
		await physics_frame

func wait_until(condition: Callable, max_frames: int = 600) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frame
	return false

func tap(action: String) -> void:
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)

func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)

## Put the player right below the dummy, within its reach, standing still.
func reset_position() -> void:
	player.position = dummy.position + Vector2(0, 100)
	player.velocity = Vector2.ZERO

## Start each fight scenario from a clean state: dummy idle (no leftover
## swing in progress), player recovered and in position.
func prepare_fight() -> void:
	await wait_until(func(): return dummy.state == 0 and player.state == 0)
	reset_position()

## Wait until the dummy's attack is about to land in `seconds_before` seconds.
func wait_for_dummy_swing(seconds_before: float) -> void:
	await wait_until(func(): return dummy.state == 0)  # IDLE first, so we catch a fresh windup
	await wait_until(func(): return dummy.state == 1 and dummy.state_time >= dummy.windup_time - seconds_before)

func wait_for_swing_to_end() -> void:
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	await frames(2)


# ---------- the actual tests ----------
func run() -> void:
	reset_position()
	await frames(5)

	# 1) ATTACK hits the dummy.
	var hp: float = dummy.health
	var start_pos: Vector2 = player.position
	await tap("attack")
	await wait_until(func(): return player.state == 0)  # swing fully finished (else the next click would chain)
	await frames(2)
	check("attack hits dummy: health %d -> %d (expect -10)" % [hp, dummy.health], dummy.health == hp - 10)
	check("attack does not move the player forward (moved %.1f px)" % player.position.distance_to(start_pos), player.position.distance_to(start_pos) < 1.0)
	check("attack adds a little posture: %d (expect 8)" % dummy.posture, is_equal_approx(dummy.posture, 8.0))
	check("single swing: no combo cooldown after it", player.combo_cooldown_timer == 0.0)

	# 1b) 3-HIT COMBO, then cooldown. (Dummy told to hold its attacks meanwhile.)
	dummy.idle_time = 999.0
	reset_position()
	hp = dummy.health
	var in_recovery := func(): return player.state == 2 and player.state_time >= player.attack_windup + player.attack_active
	await tap("attack")                       # hit 1
	await wait_until(in_recovery)
	await tap("attack")                       # hit 2
	await wait_until(func(): return player.combo_count == 2)
	await wait_until(in_recovery)
	await tap("attack")                       # hit 3
	await wait_until(func(): return player.combo_count == 3)
	await wait_until(in_recovery)
	await tap("attack")                       # 4th click: should do nothing
	await wait_until(func(): return player.state == 0)
	await frames(10)
	check("3-hit combo: dummy took %d damage (expect 30)" % [hp - dummy.health], hp - dummy.health == 30)
	check("4th click did not start a 4th swing", player.state == 0 and player.combo_count == 0)
	check("cooldown running after full combo (%.2f s left)" % player.combo_cooldown_timer, player.combo_cooldown_timer > 0.0)
	hp = dummy.health
	await tap("attack")                       # during cooldown: ignored
	await frames(20)
	check("attack during cooldown does nothing", dummy.health == hp)
	await wait_until(func(): return player.combo_cooldown_timer == 0.0)
	await tap("attack")                       # cooldown over: works again
	await frames(20)
	check("attack works again after cooldown (damage %d)" % [hp - dummy.health], hp - dummy.health == 10)

	# 1c) DEFLECT CANCELS any phase of any combo hit.
	var back_to_idle := func(): return player.state == 0 and player.combo_cooldown_timer == 0.0
	# Phase 1: wind-up of hit 1
	await wait_until(back_to_idle)
	await tap("attack")
	await wait_until(func(): return player.state == 2)
	var phase_ok: bool = player.state_time < player.attack_windup
	await tap("deflect")
	check("deflect during WIND-UP of hit 1 -> deflecting", phase_ok and player.state == 3)
	# Phase 2: mid-swing (active) of hit 2
	await wait_until(back_to_idle)
	await tap("attack")
	await wait_until(in_recovery)
	await tap("attack")
	await wait_until(func(): return player.combo_count == 2 and player.state_time >= player.attack_windup + 0.02)
	phase_ok = player.hitbox.active
	await tap("deflect")
	check("deflect MID-SWING of hit 2 -> deflecting, sword hitbox off", phase_ok and player.state == 3 and not player.hitbox.active)
	check("...combo reset, no cooldown (combo stopped early)", player.combo_count == 0 and player.combo_cooldown_timer == 0.0)
	# Phase 3: recovery of hit 3 -> cooldown still applies
	await wait_until(back_to_idle)
	await tap("attack")
	await wait_until(in_recovery)
	await tap("attack")
	await wait_until(func(): return player.combo_count == 2)
	await wait_until(in_recovery)
	await tap("attack")
	await wait_until(func(): return player.combo_count == 3)
	await wait_until(in_recovery)
	await tap("deflect")
	check("deflect during RECOVERY of hit 3 -> deflecting", player.state == 3)
	check("...full combo used, so cooldown started", player.combo_cooldown_timer > 0.0)

	# 1d) REAL FIGHT: caught mid-swing by the dummy's attack, deflect anyway.
	await wait_until(back_to_idle)
	dummy.idle_time = 1.2
	await frames(130)  # let posture drain so the next check is clean
	await prepare_fight()
	var my_hp0: float = player.health
	# Start swinging 0.25 s before impact: the swing's own wind-up (0.07 s)
	# eats into that, leaving a fair ~0.1 s to deflect from mid-swing.
	await wait_for_dummy_swing(0.25)
	await tap("attack")
	await wait_until(func(): return player.state == 2 and player.hitbox.active)  # we're mid-swing...
	await tap("deflect")                                                     # ...dummy about to hit
	await wait_for_swing_to_end()
	check("deflect out of a mid-swing attack works in a real fight (health %d -> %d)" % [my_hp0, player.health], player.health == my_hp0 and dummy.state == 4)

	# 2) PERFECT DEFLECT: click ~0.07 s before the swing lands.
	await frames(130)  # let the 8 posture from the attack drain away first
	await prepare_fight()
	var my_hp: float = player.health
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("perfect deflect: no damage taken (health %d)" % player.health, player.health == my_hp)
	check("perfect deflect: dummy staggered", dummy.state == 4)
	check("perfect deflect: dummy posture +30 (now %d)" % dummy.posture, dummy.posture >= 29.0)

	# 3) TOO EARLY: click at the very start of the windup (0.55 s early).
	await prepare_fight()
	my_hp = player.health
	await wait_for_dummy_swing(dummy.windup_time)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("deflect too early: got hit (health %d -> %d)" % [my_hp, player.health], player.health == my_hp - 20)

	# 4) PERFECT TIMING BUT LOOKING AWAY: deflect must fail.
	await frames(30)
	await prepare_fight()
	my_hp = player.health
	aim_at_dummy = false
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	aim_at_dummy = true
	check("deflect while aiming away: got hit (health %d -> %d)" % [my_hp, player.health], player.health == my_hp - 20)

	# 5) DODGE through the swing (i-frames).
	await frames(30)
	await prepare_fight()
	my_hp = player.health
	player.last_move_direction = Vector2.UP  # dodge INTO the dummy: only i-frames can save us
	# 0.10 s before impact. (Pressing on the very frame the hit lands is too
	# late: the dummy acts before the player within a frame, so the hit wins.)
	await wait_for_dummy_swing(0.10)
	await tap("dodge")
	await wait_for_swing_to_end()
	check("dodge with good timing: no damage (health %d)" % player.health, player.health == my_hp)

	# 6) POSTURE BREAK: keep deflecting until it breaks, then hit for triple damage.
	var deflects := 0
	while dummy.state != 5 and deflects < 6:
		await frames(30)
		await prepare_fight()
		await wait_for_dummy_swing(0.07)
		await tap("deflect")
		await wait_for_swing_to_end()
		deflects += 1
	check("posture broken after %d deflects" % deflects, dummy.state == 5)
	hp = dummy.health
	await tap("attack")
	await frames(20)
	check("hit on broken dummy: %d damage (expect 30)" % [hp - dummy.health], hp - dummy.health == 30)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
