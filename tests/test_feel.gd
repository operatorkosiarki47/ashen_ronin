extends SceneTree
## GAME FEEL: the sounds, impact effects and living camera.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_feel.gd

var failures := 0


func _initialize() -> void:
	create_timer(90.0, true, false, true).timeout.connect(func():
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
	GameFeel.hitstop_enabled = false
	var sfx = root.get_node("Sfx")

	# ---------------- SOUNDS ----------------
	for sound in ["swing", "hit", "hurt", "deflect", "late_deflect", "dodge", "slam", "critical", "stance_break", "thunder", "chain"]:
		if not sfx.sounds.has(sound):
			check("sound '%s' exists" % sound, false)
	check("all the combat sounds exist (%d sounds)" % sfx.sounds.size(), sfx.sounds.size() >= 24)
	check("hits, deflects and swings come in 3 variations each", sfx.variants.hit.size() == 3 and sfx.variants.deflect.size() == 3 and sfx.variants.swing.size() == 3)
	check("the deflect rings out (reverb tail: %.2f s long)" % sfx.sounds.deflect.get_length(), sfx.sounds.deflect.get_length() > 0.9)
	check("sounds are saved, so the next start loads them instead of rebuilding", sfx._load_cache())
	sfx.play("deflect", 0.0, 0.0, 1.3)
	check("a sound can be played higher (pitch 1.3)", sfx.history.back() == "deflect")

	# ---------------- THE ARENA ----------------
	var arena = load("res://levels/warden_arena.tscn").instantiate()
	root.add_child(arena)
	var boss = arena.get_tree().get_first_node_in_group("boss")
	var player = arena.get_node("Player")
	player.respawn_on_death = true
	boss.idle_time = 99.0
	boss.can_move = false
	await physics_frame
	boss.global_position = Vector2(500, 0)
	player.global_position = Vector2(-200, 0)
	await wait(2.0)
	check("the camera leans toward the boss (x %+d)" % player.camera.position.x, player.camera.position.x > 60.0)
	check("...and pulls back when he's far away (zoom %.2f)" % player.camera.zoom.x, player.camera.zoom.x < 0.97)
	boss.global_position = Vector2(-100, 0)
	await wait(2.0)
	check("he comes close: the camera zooms back in (zoom %.2f)" % player.camera.zoom.x, player.camera.zoom.x > 0.98)

	# A jolt springs back.
	player.kick(Vector2.RIGHT, 20.0)
	await process_frame
	check("a blow jolts the camera (offset %+d)" % player.camera.offset.x, player.camera.offset.x > 5.0)
	await wait(0.6)
	check("...and it springs back (offset %+.1f)" % player.camera.offset.x, absf(player.camera.offset.x) < 1.0)

	# Impact effects really appear.
	var before: int = arena.get_child_count()
	GameFeel.impact(arena, Vector2.ZERO, Vector2.RIGHT, Color.WHITE, 1.0)
	var particles := 0
	for child in arena.get_children():
		if child is CPUParticles2D:
			particles += 1
	check("an impact = flash + streaks + sparks (%d new pieces)" % (arena.get_child_count() - before), arena.get_child_count() - before >= 7 and particles >= 1)
	GameFeel.screen_pulse(player, 0.8, 0.5)
	await process_frame
	await process_frame
	check("the screen pulses on a big blow", float(GameFeel.screen_material.get_shader_parameter("impact")) > 0.3)
	await wait(0.8)
	check("...and settles again", float(GameFeel.screen_material.get_shader_parameter("impact")) < 0.01 and float(GameFeel.screen_material.get_shader_parameter("hurt")) < 0.01)

	# A chain of deflects.
	player._on_deflect_success(Vector2.RIGHT)
	await wait(0.3)
	player._on_deflect_success(Vector2.RIGHT)
	await wait(0.3)
	player._on_deflect_success(Vector2.RIGHT)
	check("three quick deflects = a chain of 3", player.deflect_chain == 3)
	await wait(1.6)
	player._on_deflect_success(Vector2.RIGHT)
	check("a pause breaks the chain (back to 1)", player.deflect_chain == 1)

	# The dodge leaves ghosts.
	await wait(0.5)
	var children_before: int = arena.get_child_count()
	player._start_dodge(Vector2.LEFT)
	await wait(0.12)
	check("dodging leaves ghosts behind (%d)" % (arena.get_child_count() - children_before), arena.get_child_count() - children_before >= 2)
	check("dodging makes a sound", sfx.history.has("dodge"))

	# The boss flinches when hit.
	await wait(0.5)
	boss._take_damage(5.0)
	check("a hit boss flinches (skew %.2f)" % boss.visual.skew, absf(boss.visual.skew) > 0.1)
	await wait(0.4)
	check("...and straightens up again", absf(boss.visual.skew) < 0.01)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
