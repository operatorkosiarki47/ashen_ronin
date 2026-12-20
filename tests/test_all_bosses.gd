extends SceneTree
## SMOKE TEST for every boss in the main menu: loads each arena, lets the
## boss fight a platypus who just stands there for 12 seconds, and checks
## that the boss really attacks and the arena works. Catches crashes and
## broken scenes fast. (Each boss has its own detailed test file too.)
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_all_bosses.gd

const MainMenu = preload("res://ui/main_menu.gd")
var failures := 0


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	create_timer(170.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func run() -> void:
	for fight in MainMenu.FIGHTS:
		var path: String = fight[2]
		if path == MainMenu.TRAINING:
			continue
		var arena = load(path).instantiate()
		root.add_child(arena)
		var boss = arena.get_tree().get_first_node_in_group("boss")
		var player = arena.get_node("Player")
		player.respawn_on_death = true   # we only watch; never game over
		var seen_states := {}
		var player_hurt := false
		for i in 720:   # 12 seconds
			await physics_frame
			seen_states[boss.state] = true
			if player.health < player.max_health:
				player_hurt = true
				player.health = player.max_health
		check("%s: name matches the menu" % fight[0], boss.display_name == fight[0])
		check("%s: winds up and attacks (states seen %s)" % [fight[0], str(seen_states.keys())], seen_states.has(1) and seen_states.has(2))
		check("%s: lands a hit on a platypus who stands still" % fight[0], player_hurt)
		check("%s: health %d, posture %d" % [fight[0], boss.max_health, boss.max_posture], boss.health > 0.0 and boss.max_posture > 0.0)
		arena.queue_free()
		for n in get_nodes_in_group("arrow") + get_nodes_in_group("orb") + get_nodes_in_group("lightning"):
			n.queue_free()
		await process_frame
		await process_frame

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
