extends SceneTree
## The new things: throwing knives, the mikiri counter, exploding barrels,
## hazards, hard mode, boss rush, ranks and records, the boss intro.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_arsenal.gd

const FAKE_MOUSE_PLAYER := """
extends "res://player/player.gd"
var fake_mouse: Callable
func _get_aim_point() -> Vector2:
	return fake_mouse.call()
"""
var failures := 0
var run: Node
var progress: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()
	root.get_node("Progress").save_path = "user://test_progress_%d.cfg" % OS.get_process_id()
	create_timer(120.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	go.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


## Waits in GAME time (physics frames), so a busy machine can't make it run ahead.
func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


## An arena whose hero aims at `aim` (a world point). The boss stands still.
func open(scene: String, aim: Vector2) -> Node:
	var arena: Node = load(scene).instantiate()
	var p: Node = arena.get_node("Player")
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	p.set_script(script)
	p.fake_mouse = func(): return aim
	root.add_child(arena)
	current_scene = arena
	await frames(3)
	return arena


func close(arena: Node) -> void:
	paused = false
	arena.queue_free()
	await frames(2)


func go() -> void:
	run = root.get_node("Run")
	progress = root.get_node("Progress")
	progress.reset()
	check("tests start without intros, hazards or barrels", not run.intros_enabled and not run.hazards_enabled)

	# ---------------- KNIVES ----------------
	var arena: Node = await open("res://levels/warden_arena.tscn", Vector2(0, -80))
	var player: Node = arena.get_node("Player")
	var boss: Node = arena.boss
	boss.set_physics_process(false)   # he just stands there
	player.global_position = Vector2(0, 250)
	await frames(2)
	check("the hero starts with 5 knives", player.knives == 5 and player.max_knives == 5)
	var hp: float = boss.health
	var posture: float = boss.posture
	player._try_throw_knife()
	check("a throw uses one knife", player.knives == 4)
	player._try_throw_knife()
	check("...and can't be spammed (cooldown)", player.knives == 4)
	await wait(0.5)
	check("the knife flies at the cursor and hits the boss: -%d health" % int(hp - boss.health), hp - boss.health == player.knife_damage)
	check("...and chips at his posture (+%d)" % int(boss.posture - posture), boss.posture - posture >= player.knife_posture * boss.hit_posture_factor - 0.1)
	check("...less damage than a sword cut", player.knife_damage < player.attack_damage)
	# A miss lands on the floor and can be picked up again.
	player.fake_mouse = func(): return player.global_position + Vector2(600, 0)
	await frames(2)
	player._try_throw_knife()
	await wait(1.4)
	var on_floor: Array = get_nodes_in_group("knife_on_floor")
	check("a knife that misses drops to the floor", on_floor.size() == 1 and player.knives == 3)
	if on_floor.size() == 1:
		player.global_position = on_floor[0].global_position
		await frames(3)
	check("...walk over it: picked back up", player.knives == 4 and get_nodes_in_group("knife_on_floor").is_empty())
	check("the crosshair is there", arena.get_node_or_null("Crosshair") != null)
	await close(arena)

	# ---------------- BARRELS ----------------
	arena = await open("res://levels/warden_arena.tscn", Vector2(0, -80))
	player = arena.get_node("Player")
	boss = arena.boss
	boss.set_physics_process(false)
	var barrel = preload("res://levels/barrel.gd").new()
	arena.get_node("Decor").add_child(barrel)
	barrel.global_position = boss.global_position + Vector2(130, 30)
	var barrel2 = preload("res://levels/barrel.gd").new()
	arena.get_node("Decor").add_child(barrel2)
	barrel2.global_position = barrel.global_position + Vector2(110, 0)
	player.global_position = Vector2(0, 300)
	var barrel_aim: Vector2 = barrel.global_position + Vector2(0, -30)
	player.fake_mouse = func(): return barrel_aim
	await frames(2)
	hp = boss.health
	posture = boss.posture
	player._try_throw_knife()
	await wait(0.45)
	check("a knife lights the barrel's fuse", barrel.lit or not is_instance_valid(barrel))
	await wait(0.9)
	check("...BOOM: the boss in the blast takes damage (%d) and posture (+%d)" % [int(hp - boss.health), int(boss.posture - posture)], hp - boss.health >= 29.0 and boss.posture - posture >= 40.0)
	check("...the hero, far away, is fine", player.health == player.max_health)
	await wait(0.4)
	check("...and the barrel next to it went off too (chain reaction)", not is_instance_valid(barrel2))
	var b3 = preload("res://levels/barrel.gd").new()
	arena.get_node("Decor").add_child(b3)
	b3.global_position = player.global_position + Vector2(40, 0)
	b3.light(0.0)
	await frames(3)
	check("a barrel at your feet hurts you (-%d)" % int(player.max_health - player.health), player.max_health - player.health >= 21.0)
	await close(arena)

	# ---------------- HAZARDS ----------------
	arena = await open("res://levels/warden_arena.tscn", Vector2(0, -80))
	player = arena.get_node("Player")
	boss = arena.boss
	boss.set_physics_process(false)
	var vent = preload("res://levels/hazard.gd").new()
	vent.kind = "vent"
	arena.get_node("Decor").add_child(vent)
	vent.global_position = boss.global_position
	vent._timer = 0.0
	hp = boss.health
	await wait(1.6)
	check("a lava vent erupts under the boss: -%d health" % int(hp - boss.health), hp - boss.health >= 21.0)
	await close(arena)

	# ---------------- MIKIRI ----------------
	arena = await open("res://levels/warden_arena.tscn", Vector2(0, -80))
	player = arena.get_node("Player")
	boss = arena.boss
	boss.set_physics_process(false)
	player.global_position = boss.global_position + Vector2(0, 150)
	await frames(2)
	var red := Hitbox.new()
	red.unblockable = true
	red.damage = 30.0
	boss.add_child(red)
	red.attacker = boss
	boss.state = 1   # WINDUP
	player._start_dodge(Vector2.UP)   # INTO the attack
	await frames(1)
	var result: String = player.receive_hit(red)
	check("dodging INTO a red attack: MIKIRI (no damage, boss staggered: state %d)" % boss.state, result == "dodged" and player.health == player.max_health and boss.state == 4)
	check("...a big blow to his posture (%d)" % int(boss.posture), boss.posture >= boss.max_posture * 0.39)
	boss.state = 1
	boss.posture = 0.0
	player.mikiri_timer = 0.0
	await frames(30)
	player._start_dodge(Vector2.DOWN)   # away from it: just a dodge
	await frames(1)
	player.receive_hit(red)
	check("dodging AWAY from it: no mikiri", boss.posture == 0.0 and boss.state == 1)
	await close(arena)

	# ---------------- HARD MODE ----------------
	run.pick_fight(true)
	run.intro_pending = false
	arena = await open("res://levels/warden_arena.tscn", Vector2(0, -80))
	player = arena.get_node("Player")
	boss = arena.boss
	check("hard: faster windups, tougher boss, harder hits, one potion less",
		boss.windup_scale < 1.0 and boss.max_health > 400.0 and player.damage_taken_scale > 1.0 and player.potions == boss.player_potions - 1)
	arena.stats.time = 90.0
	boss.defeated.emit()
	await wait(2.3)
	check("a hard win: VICTORY (HARD) with a rank", arena.end_screen.title.text.contains("HARD") and arena.end_screen.rank_label.visible)
	check("...saved as a hard record", progress.is_defeated_hard("res://levels/warden_arena.tscn"))
	await close(arena)

	# ---------------- RANKS AND RECORDS ----------------
	var ArenaScript = load("res://levels/boss_arena.gd")
	check("a flawless quick fight is rank S", ArenaScript.rank_for({"time": 60.0, "hits": 0, "potions": 0, "deflects": 10, "mikiri": 0}, 95.0) == "S")
	check("a messy slow one is rank D", ArenaScript.rank_for({"time": 400.0, "hits": 8, "potions": 3, "deflects": 2, "mikiri": 0}, 95.0) == "D")
	progress.submit_record("res://levels/jailer_arena.tscn", false, 120.0, "B")
	var r: Dictionary = progress.submit_record("res://levels/jailer_arena.tscn", false, 140.0, "A")
	var best: Dictionary = progress.record("res://levels/jailer_arena.tscn")
	check("records keep the best time and the best rank (%s, %s)" % [progress.format_time(best.time), best.rank], best.time == 120.0 and best.rank == "A" and r.rank and not r.time)

	# ---------------- BOSS RUSH ----------------
	var first: String = run.start_rush()
	check("the rush starts at the first boss with %d potions" % run.rush_potions, first == "res://levels/warden_arena.tscn" and run.rush_potions == run.RUSH_START_POTIONS)
	run.intro_pending = false
	arena = await open(first, Vector2(0, -80))
	player = arena.get_node("Player")
	player.potions = 1
	arena.boss.defeated.emit()
	await wait(2.3)
	check("a rush win: on to the next boss, potions carried (+1)", arena.end_screen.next_button.visible and not arena.end_screen.restart_button.visible and run.rush_index == 1 and run.rush_potions == 2)
	await close(arena)
	run.mode = "normal"

	# ---------------- THE INTRO ----------------
	run.intros_enabled = true
	run.pick_fight(false)
	arena = await open("res://levels/jailer_arena.tscn", Vector2(0, -80))
	var intro: Node = arena.get_node_or_null("BossIntro")
	check("picking a boss: his intro plays, the fight waits", intro != null and paused)
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	intro._input(esc)
	await frames(2)
	check("[Esc] skips it: the fight begins", not paused and not is_instance_valid(intro))
	await close(arena)
	arena = await open("res://levels/jailer_arena.tscn", Vector2(0, -80))
	check("fighting him again: no intro", arena.get_node_or_null("BossIntro") == null and not paused)
	await close(arena)
	run.intros_enabled = false

	progress.reset()
	print("\n%s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(failures)
