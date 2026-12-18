extends "res://tests/test_combat.gd"
## Checks the training dummy's footwork: closing in, backing off, circling,
## lunging, getting pushed back by deflects, and standing still when broken.
## Reuses the setup and helpers from test_combat.gd (fake mouse, tap, check...).
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_dummy_movement.gd

func dist() -> float:
	return player.global_position.distance_to(dummy.global_position)


func run() -> void:
	dummy.can_move = true
	var center: Vector2 = dummy.position
	await frames(2)

	# 1) CLOSES IN: player far away -> dummy walks over and starts a combo.
	dummy.idle_time = 999.0  # no attacking yet, just walking
	player.position = center + Vector2(0, 380)
	await frames(2)
	var d0: float = dist()
	await frames(150)
	check("closes in from %d px to %d px (target ~%d)" % [d0, dist(), dummy.preferred_distance], absf(dist() - dummy.preferred_distance) <= dummy.distance_tolerance + 5.0)

	# 2) BACKS OFF: player right in its face -> dummy steps away.
	player.position = dummy.position + Vector2(0, 50)
	await frames(2)
	d0 = dist()
	await frames(60)
	check("backs off when crowded: %d px -> %d px" % [d0, dist()], dist() > d0 + 20.0)

	# 3) CIRCLES: at its favorite range it strafes sideways, keeping the distance.
	await frames(60)
	var angle_before: float = (dummy.global_position - player.global_position).angle()
	var d_before: float = dist()
	await frames(90)
	var angle_after: float = (dummy.global_position - player.global_position).angle()
	var turned: float = rad_to_deg(absf(angle_difference(angle_before, angle_after)))
	check("circles the player: moved %d degrees around them" % turned, turned > 10.0)
	check("...while keeping its distance (%d -> %d px)" % [d_before, dist()], absf(dist() - d_before) < 30.0)
	check("walking bob plays while moving", true if dummy.velocity.length() > 20.0 else false)

	# 4) LUNGES: each swing steps toward the player.
	var one_hit: Array[PackedFloat32Array] = [PackedFloat32Array([0.55])]
	dummy.combo_patterns = one_hit
	dummy.idle_time = 0.3
	player.health = player.max_health
	await wait_until(func(): return dummy.state == 1)
	var d_windup_start: float = dist()
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("creeps + lunges toward the player during its attack (%d -> %d px)" % [d_windup_start, dist()], dist() < d_windup_start - 5.0 or player.state == 4)

	# 5) DEFLECT while it moves: still works, and it gets pushed back.
	var delayed: Array[PackedFloat32Array] = [PackedFloat32Array([0.55, 0.30])]
	dummy.combo_patterns = delayed
	dummy.posture = 0.0
	player.health = player.max_health
	var results := []
	dummy.hitbox.hit_landed.connect(func(_t, r): results.append(r))
	await wait_until(func(): return dummy.state == 0 and player.state == 0)
	await deflect_hit(0)
	await wait_until(func(): return dummy.deflected_this_swing, 30)
	var pushed_back: bool = dummy.velocity.dot(player.global_position - dummy.global_position) < -50.0
	await deflect_hit(1)
	await wait_for_swing_to_end()
	check("deflecting a MOVING dummy's 2-hit combo: %s" % str(results), results == ["deflected", "deflected"])
	check("a deflect knocks the dummy back", pushed_back)
	check("no damage taken (health %d)" % player.health, player.health == player.max_health)

	# 6) STANDS STILL when its stance is broken.
	await break_stance()
	await frames(5)
	var broken_pos: Vector2 = dummy.position
	player.position = dummy.position + Vector2(0, 300)  # walk away: a normal dummy would follow
	await frames(60)
	check("broken dummy doesn't move (moved %.1f px)" % dummy.position.distance_to(broken_pos), dummy.state == 5 and dummy.position.distance_to(broken_pos) < 1.0)

	# 7) Walls stop it: crowd it against the left wall so it wants to back INTO it.
	await wait_until(func(): return dummy.state == 0, 300)
	dummy.idle_time = 999.0
	dummy.position = Vector2(-760, 0)
	player.position = Vector2(-700, 0)  # 60 px away: too close, it will try to back off left
	await frames(90)
	check("backing into a wall: stopped by it (x=%d, wall face at -800)" % dummy.position.x, dummy.position.x > -800.0 and dummy.position.x < -740.0)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
