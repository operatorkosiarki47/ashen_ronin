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


# ---------- setup hooks (other test files override these) ----------
func level_path() -> String:
	return "res://tests/fixtures/training_arena.tscn"

func enemy_node_name() -> String:
	return "TrainingDummy"

func prepare_enemy() -> void:
	# Most scenarios are about ONE swing; the combo section switches patterns itself.
	var one_hit: Array[PackedFloat32Array] = [PackedFloat32Array([0.55])]
	dummy.combo_patterns = one_hit
	# These scenarios measure exact distances and timings: keep the dummy in place.
	# (tests/test_dummy_movement.gd covers its footwork.)
	dummy.can_move = false

func prepare_player() -> void:
	player.respawn_on_death = true  # training mode: falling refills health


func _initialize() -> void:
	GameFeel.hitstop_enabled = false  # slow-motion would distort test timing
	var main = load(level_path()).instantiate()
	player = main.get_node("Player")
	dummy = main.get_node(enemy_node_name())
	if "rises_again" in dummy:
		dummy.rises_again = false   # beaten = beaten (the second phase is tested in test_phase2)
	prepare_enemy()
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	player.set_script(script)  # (resets the player's settings, so prepare_player comes after)
	prepare_player()
	player.fake_mouse = func() -> Vector2:
		var dummy_chest: Vector2 = dummy.get_node("AimPivot").global_position
		if aim_at_dummy:
			return dummy_chest
		return player.global_position + Vector2(0, 300)  # look away (down)
	root.add_child(main)
	# WATCHDOG: if something goes wrong and the test gets stuck, fail instead of hanging forever.
	create_timer(180.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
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

## Wait until the dummy's blade will REACH the player in `seconds_before` seconds.
func wait_for_dummy_swing(seconds_before: float) -> void:
	await wait_until(func(): return dummy.state == 0)  # IDLE first, so we catch a fresh windup
	await wait_until(func(): return (dummy.state == 1 or dummy.state == 2) and dummy.time_until_impact() <= seconds_before)

## Deflect the dummy's attacks until its stance breaks.
func break_stance() -> void:
	var deflects := 0
	while dummy.state != 5 and deflects < 12:
		await frames(30)
		await prepare_fight()
		await wait_for_dummy_swing(0.07)
		await tap("deflect")
		await wait_for_swing_to_end()
		deflects += 1

## Deflect hit number k (0 = first) of the current combo, `before` seconds before it lands.
func deflect_hit(k: int, before: float = 0.07) -> void:
	await wait_until(func(): return dummy.combo_index == k and (dummy.state == 1 or dummy.state == 2) and dummy.time_until_impact() <= before)
	await tap("deflect")

## Physics-frame numbers at which each swing of one combo became dangerous.
func record_combo_rhythm() -> Array:
	var starts := []
	var was_active := false
	await wait_until(func(): return dummy.state == 0)
	await wait_until(func(): return dummy.state == 1)
	while dummy.state == 1 or dummy.state == 2:
		if dummy.hitbox.active and not was_active:
			starts.append(Engine.get_physics_frames())
		was_active = dummy.hitbox.active
		await physics_frame
	return starts

func gaps(frames_list: Array) -> Array:
	var result := []
	for i in range(1, frames_list.size()):
		result.append(frames_list[i] - frames_list[i - 1])
	return result


func run_combo_tests() -> void:
	# A fixed pattern so the test is predictable: "one - two ... THREE" (delayed last hit).
	var delayed: Array[PackedFloat32Array] = [PackedFloat32Array([0.55, 0.25, 0.70])]
	dummy.combo_patterns = delayed
	dummy.posture = 0.0
	player.health = player.max_health
	var results := []
	dummy.hitbox.hit_landed.connect(func(_t, r): results.append(r))

	# a) The rhythm: gaps between hits = swing (0.2 s) + next windup.
	#    0.2 + 0.25 = 0.45 s = 27 frames, then 0.2 + 0.70 = 0.9 s = 54 frames.
	await wait_until(func(): return player.state == 0)
	player.position = dummy.position + Vector2(0, 150)  # in range to provoke it, out of the blade's reach
	var rhythm_whiffs: Array = await record_combo_rhythm()
	var g1: Array = gaps(rhythm_whiffs)
	check("combo has 3 hits (%d)" % rhythm_whiffs.size(), rhythm_whiffs.size() == 3)
	check("rhythm: gaps %s frames (expect ~[27, 54])" % str(g1), g1.size() == 2 and absi(g1[0] - 27) <= 2 and absi(g1[1] - 54) <= 2)

	# b) Deflect EVERY hit: no damage, the string continues after each deflect,
	#    and the LAST deflect staggers the dummy.
	await prepare_fight()
	results.clear()
	var my_hp: float = player.health
	await deflect_hit(0)
	await frames(4)
	check("after deflecting hit 1, the combo continues (not staggered)", dummy.state == 1 or dummy.state == 2)
	check("PARRY INDICATOR: sword flashes bright red after a deflect", player.sword.modulate.r > 1.0 and player.sword.modulate.r > player.sword.modulate.g * 2.0 and player.sword_glow.visible)
	await deflect_hit(1)
	await deflect_hit(2)
	await wait_for_swing_to_end()
	check("deflected all 3 hits: %s" % str(results), results == ["deflected", "deflected", "deflected"])
	check("no damage taken through the whole combo (health %d)" % player.health, player.health == my_hp)
	check("deflecting the LAST hit staggers the dummy", dummy.state == 4)
	await frames(40)
	check("red glow fades out afterwards", not player.sword_glow.visible and player.sword.modulate.g > 0.9)

	# c) Deflecting doesn't change the rhythm (the bounce takes the same time as a sweep).
	#    (Compared with the whiffed combo in (a).)
	await prepare_fight()
	dummy.posture = 0.0
	var deflect_starts := []
	var on_deflect := func(_t, r):
		if r == "deflected": deflect_starts.append(Engine.get_physics_frames())
	dummy.hitbox.hit_landed.connect(on_deflect)
	await deflect_hit(0)
	await deflect_hit(1)
	await deflect_hit(2)
	await wait_for_swing_to_end()
	dummy.hitbox.hit_landed.disconnect(on_deflect)
	var g2: Array = gaps(deflect_starts)
	check("rhythm while deflecting: gaps %s (same as %s)" % [str(g2), str(g1)], g2.size() == 2 and absi(g2[0] - g1[0]) <= 2 and absi(g2[1] - g1[1]) <= 2)

	# d) The DELAYED-HIT TRAP: deflect the 3rd hit on the "steady" beat
	#    (0.45 s after hit 2, like hit 2 came after hit 1) -> too early, you get hit.
	await prepare_fight()
	dummy.posture = 0.0
	player.health = player.max_health
	results.clear()
	await deflect_hit(0)
	await deflect_hit(1)
	await wait_until(func(): return dummy.combo_index == 2)
	await frames(27 - 7)   # hit 2 landed ~7 frames before the windup of hit 3 started
	await tap("deflect")   # "on the beat"... but this hit is delayed!
	await wait_for_swing_to_end()
	check("delayed 3rd hit: deflecting on the steady beat is too early -> hit (%s)" % str(results), results.size() == 3 and results[2] == "hit")
	check("...and the dummy is NOT staggered", dummy.state != 4)

	# e) The default dummy really has varied strings (2, 3 and 4 hits; different rhythms).
	var fresh: Node = load("res://tests/fixtures/training_dummy.tscn").instantiate()
	var lengths := {}
	for p in fresh.combo_patterns:
		lengths[p.size()] = true
	check("default patterns: %d strings with %s hits" % [fresh.combo_patterns.size(), str(lengths.keys())], fresh.combo_patterns.size() >= 4 and lengths.has(2) and lengths.has(3) and lengths.has(4))
	fresh.free()


## Wait until the dummy's whole attack string is over.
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
	check("perfect deflect: dummy posture +%d (now %d)" % [dummy.deflected_posture_damage, dummy.posture], dummy.posture >= dummy.deflected_posture_damage - 1.0)

	# 3) TOO EARLY: click at the very start of the windup (0.55 s early).
	await prepare_fight()
	my_hp = player.health
	await wait_for_dummy_swing(0.5)  # right at the start of the windup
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

	# 7) DEFLECT TIMING MATCHES THE VISIBLE SWING.
	# Record where the dummy's blade points at the moment its hit connects.
	var blade_angle_at_hit := [INF]
	dummy.hitbox.hit_landed.connect(func(_t, _r): blade_angle_at_hit[0] = dummy.weapon_pivot.rotation)

	# (Refill health so a hit can't trigger the "you fell, health restored" refill.)
	player.health = player.max_health

	# a) Too early: weapon still being pulled back (moving AWAY from you).
	dummy.posture = 0.0
	await frames(30)
	await prepare_fight()
	my_hp = player.health
	await wait_for_dummy_swing(0.35)
	var phase_a: int = dummy.state
	await tap("deflect")
	await wait_for_swing_to_end()
	check("deflect while sword is pulled back AWAY (windup) -> too early, hit", phase_a == 1 and player.health == my_hp - 20)
	check("the hit connected when the blade pointed AT the player (angle %.2f rad)" % blade_angle_at_hit[0], absf(blade_angle_at_hit[0]) <= dummy.hit_arc + 0.05)

	# b) A little moment before the sweep (end of windup): deflected.
	dummy.posture = 0.0
	await frames(30)
	await prepare_fight()
	my_hp = player.health
	await wait_for_dummy_swing(0.12)
	var phase_b: int = dummy.state
	await tap("deflect")
	await wait_for_swing_to_end()
	check("deflect just BEFORE the sweep -> deflected", phase_b == 1 and player.health == my_hp and dummy.state == 4)

	# c) Sword already sweeping TOWARD you: deflected.
	dummy.posture = 0.0
	await frames(30)
	await prepare_fight()
	my_hp = player.health
	await wait_until(func(): return dummy.state == 0)
	await wait_until(func(): return dummy.state == 2 and dummy.time_until_impact() <= 0.06)
	var swinging_toward: bool = dummy.state == 2 and dummy.weapon_pivot.rotation < -dummy.hit_arc
	await tap("deflect")
	await wait_for_swing_to_end()
	check("deflect while sword swings TOWARD you -> deflected", swinging_toward and player.health == my_hp and dummy.state == 4)

	# d) The window's longer END: clicking 0.21 s before impact now deflects
	#    (it was too early with the old 0.18 s window).
	dummy.posture = 0.0
	await frames(30)
	await prepare_fight()
	my_hp = player.health
	await wait_for_dummy_swing(0.21)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("deflect 0.21 s before impact -> deflected (window %.2f s)" % player.deflect_window, player.health == my_hp and dummy.state == 4)

	# 6) STANCE BREAK -> stagger -> CRITICAL HIT.
	dummy.posture = 0.0
	dummy.health = dummy.max_health  # so the critical can't "defeat" it and reset its health
	await break_stance()
	check("stance broken after deflects -> dummy staggered (BROKEN)", dummy.state == 5)
	check("critical marker shown", dummy.critical_mark.visible)

	# Too far away: a click is just a normal swing, no critical.
	player.position = dummy.position + Vector2(0, 250)
	player.velocity = Vector2.ZERO
	await frames(2)
	await tap("attack")
	await frames(3)
	check("click while FAR from broken dummy -> normal swing (state %d)" % player.state, player.state == 2)
	await wait_until(func(): return player.state == 0)

	# In range: the critical-hit animation plays.
	reset_position()
	hp = dummy.health
	var came_from: Vector2 = (player.global_position - dummy.global_position).normalized()
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	check("click NEAR broken dummy -> critical animation starts", player.state == 5)
	check("...dummy holds still for it (EXECUTED)", dummy.state == 6)
	var was_invincible := true
	var frames_taken := 0
	while player.state == 5 and frames_taken < 120:
		was_invincible = was_invincible and player.is_invincible
		frames_taken += 1
		await physics_frame
	check("critical lasts %.2f s (katana execution: ~1.12 s)" % (frames_taken / 60.0), frames_taken > 60 and frames_taken < 75)
	check("player invincible during the whole animation", was_invincible)
	check("critical damage: %d (expect 50)" % [hp - dummy.health], hp - dummy.health == 50)
	check("dummy posture reset to 0 after critical", dummy.posture == 0.0)
	check("dummy no longer broken, marker gone", dummy.state != 5 and not dummy.critical_mark.visible)
	var ended: Vector2 = player.global_position - dummy.global_position
	check("he cut THROUGH: ends behind the enemy (distance %d, expect ~94)" % ended.length(), absf(ended.length() - 94.0) < 8.0 and ended.normalized().dot(came_from) < -0.9)

	# Wait too long and the chance is gone.
	await break_stance()
	player.position = dummy.position + Vector2(0, 250)  # stand out of range and wait
	await wait_until(func(): return dummy.state != 5, 300)
	check("broken stance recovers if you don't strike in time (posture %d)" % dummy.posture, dummy.state == 0 and dummy.posture == 0.0)

	# 8) COMBO STRINGS: rhythm, deflecting every hit, the delayed-hit trap.
	await run_combo_tests()

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
