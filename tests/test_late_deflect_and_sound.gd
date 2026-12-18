extends "res://tests/test_combat.gd"
## Checks LATE deflects (half damage), the SOUND effects, and the on-screen
## HEALTH bar. Reuses the setup and helpers from test_combat.gd.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_late_deflect_and_sound.gd

var sfx: Node


func heard(sound_name: String) -> bool:
	return sfx.history.has(sound_name)


func run() -> void:
	sfx = root.get_node("Sfx")
	var hud: CanvasLayer = dummy.get_parent().get_node("PlayerHUD")
	reset_position()
	await frames(5)

	# ---------- Late deflect ----------
	# a) Pressed just AFTER the hit: half the damage comes back.
	await prepare_fight()
	player.health = 100.0
	sfx.history.clear()
	await wait_until(func(): return player.health < 100.0)  # the blade just hit us
	check("hit by the dummy: -20 (health %d)" % player.health, player.health == 80.0)
	await tap("deflect")
	await frames(2)
	check("LATE deflect right after the hit: half back -> health %d (expect 90)" % player.health, player.health == 90.0)
	check("...plays the dull 'late deflect' sound", heard("late_deflect"))
	await wait_for_swing_to_end()

	# b) Pressed WAY too late: nothing.
	await prepare_fight()
	player.health = 100.0
	await wait_until(func(): return player.health < 100.0)
	await frames(15)  # 0.25 s later
	await tap("deflect")
	await frames(2)
	check("deflect pressed 0.25 s after the hit: no refund (health %d)" % player.health, player.health == 80.0)

	# c) A late deflect is NOT a real deflect: no posture damage to the enemy.
	await prepare_fight()
	player.health = 100.0
	dummy.posture = 0.0
	await wait_until(func(): return player.health < 100.0)
	await tap("deflect")
	await frames(2)
	check("late deflect doesn't hurt the enemy's posture (%.0f)" % dummy.posture, dummy.posture == 0.0)

	# d) On time: still a full deflect, with the clang.
	await prepare_fight()
	player.health = 100.0
	sfx.history.clear()
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("on-time deflect: no damage at all (health %d)" % player.health, player.health == 100.0)
	check("...plays the DEFLECT clang", heard("deflect"))
	check("...and the dummy's swing whoosh", heard("enemy_swing"))

	# ---------- Sounds ----------
	await prepare_fight()
	sfx.history.clear()
	await tap("attack")
	await wait_until(func(): return player.state == 0)
	check("attacking plays 'swing' and 'hit': %s" % str(sfx.history), heard("swing") and heard("hit"))
	await prepare_fight()
	sfx.history.clear()
	await wait_until(func(): return player.health < 100.0)
	check("getting hit plays 'hurt'", heard("hurt"))
	check("all %d sounds were generated" % sfx.sounds.size(), sfx.sounds.size() >= 15)

	# ---------- Health bar on screen ----------
	player.position = dummy.position + Vector2(0, 400)
	player.health = 37.0
	await frames(2)
	check("screen health bar reads '%s'" % hud.health_text.text, hud.health_text.text == "37 / 100")
	check("...and its fill is 37%% (%.0f px of %.0f)" % [hud.health_bar._fill.size.x, hud.health_bar.size.x], is_equal_approx(hud.health_bar._fill.size.x, hud.health_bar.size.x * 0.37))
	check("...it's a screen overlay (CanvasLayer), so the camera can't move it off screen", hud is CanvasLayer and hud.visible)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
