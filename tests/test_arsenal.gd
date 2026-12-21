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
	create_timer(200.0, true, false, true).timeout.connect(func():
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
		boss.windup_scale < 1.0 and boss.max_health > 400.0 and player.damage_taken_scale > 1.0 and player.potions == boss.player_potions)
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
	check("a rush win: on to the next boss", arena.end_screen.next_button.visible and not arena.end_screen.restart_button.visible and run.rush_index == 1)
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

	await reckoning_checks()

	progress.reset()
	print("\n%s" % ("ALL PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(failures)


# ---------------- THE RECKONING ----------------
func reckoning_checks() -> void:
	var Qte = load("res://ui/qte.gd")
	check("a trial waits (GET READY) before it starts: %.1f s" % Qte.ready_time, Qte.ready_time >= 0.5)
	Qte.ready_time = 0.25   # (the checks below press right away)
	var arena: Node = await open("res://levels/warden_arena.tscn", Vector2(0, -80))
	var boss: Node = arena.boss
	var player: Node = arena.get_node("Player")
	boss.set_physics_process(false)
	var fired: Array = [0]
	boss.combo_mastered.connect(func(): fired[0] += 1)
	var fake := Hitbox.new()
	boss.add_child(fake)
	fake.attacker = boss
	# Any phase: the LAST parry of a fully parried combo earns it, at once.
	boss._start_combo([[0, 0.5], [0, 0.5], [0, 0.5]])
	for i in 3:
		boss.combo_index = i
		boss._on_player_resolved("deflected", fake)
	check("first phase: every hit parried -> RECKONING on the last parry", fired[0] == 1)
	boss._reckon_timer = 0.0
	boss._start_combo([[0, 0.5], [0, 0.5], [0, 0.5]])
	boss._on_player_resolved("deflected", fake)
	boss._on_player_resolved("dodged", fake)
	boss.combo_index = 2
	boss._on_player_resolved("deflected", fake)
	check("dodging a blockable hit instead of parrying it earns nothing", fired[0] == 1)
	fired[0] = 0
	boss.second_phase = true
	boss._start_combo([[0, 0.5], [0, 0.5], [0, 0.5]])
	boss._on_player_resolved("deflected", fake)
	boss._on_player_resolved("hit", fake)
	boss._on_player_resolved("deflected", fake)
	boss._change_state(3)
	check("second phase: a combo that hit you once earns nothing", fired[0] == 0)
	boss._start_combo([[0, 0.5], [0, 0.5], [0, 0.5]])
	for i in 3:
		boss._on_player_resolved("deflected", fake)
	boss._change_state(3)
	check("second phase: every hit deflected -> RECKONING", fired[0] == 1)
	boss._start_combo([[0, 0.5], [0, 0.5], [0, 0.5]])
	for i in 3:
		boss._on_player_resolved("deflected", fake)
	boss._change_state(3)
	check("...but not again right away (cooldown)", fired[0] == 1)

	# The whole flow in the arena: slow-mo, a trial, the blow.
	run.reckonings_enabled = true
	boss.state = 3
	boss.posture = 0.0
	var hp: float = boss.health
	arena._on_combo_mastered()
	var qte: Node = null
	for i in 300:   # the beat to get ready, then the slow-down
		await process_frame
		qte = arena.get_node_or_null("Reckoning")
		if qte != null:
			break
	await frames(3)
	check("time stands still: a trial appears", qte != null and paused)
	if qte != null:
		qte._phase = "play"
		qte._end(1.0, true)
		await frames(140)
	var crit: float = player.critical_damage * boss.critical_multiplier * 1.25
	check("a PERFECT trial: a CRITICAL HIT through him (-%d of %d), and he reels" % [int(hp - boss.health), int(crit)], absf((hp - boss.health) - crit) < 1.0 and boss.state == 4 and arena.stats.reckonings == 1)
	check("...and time runs normally again", not paused and Engine.time_scale == 1.0 and not arena.reckoning_active)
	run.reckonings_enabled = false
	await close(arena)

	# Every boss has two trials, and every one of them runs and ends.
	var keys := ["warden", "jailer", "rhino", "archer", "duelist", "monk", "widow", "shaman", "reaper", "fox", "toller"]
	var all_two := true
	for k in keys:
		all_two = all_two and Qte.SETS.has(k) and Qte.SETS[k].size() == 2
	check("every boss has two trials of his own", all_two)
	var kinds := {}
	for k in keys:
		for entry in Qte.SETS[k]:
			kinds[entry[0] + "/" + entry[1]] = entry
	var ended := 0
	for name in kinds:
		var q = Qte.new()
		q.setup(kinds[name])
		var got: Array = []
		q.finished.connect(func(r): got.append(r))
		root.add_child(q)
		var t0: int = Time.get_ticks_msec()
		while got.is_empty() and Time.get_ticks_msec() - t0 < 9000:
			await process_frame
		if got.is_empty():
			print("      %s never ended" % name)
			q.queue_free()
		else:
			ended += 1
	check("all %d kinds of trial run and end on their own (%d)" % [kinds.size(), ended], ended == kinds.size())

	# The bouncing needle: strike on the mark each time -> passed.
	var sk = Qte.new()
	sk.setup(["skill", "", "T", "t"])
	var res: Array = []
	sk.finished.connect(func(r): res.append(r))
	root.add_child(sk)
	await frames(30)
	var dirs: Array = []
	for i in 3:
		dirs.append(sk._sk_dir)
		sk._sk_angle = sk._sk_zone
		sk.test_strike = true
		await process_frame
		await process_frame
	await frames(60)
	check("skill check: three strikes on the mark -> passed, perfect", not res.is_empty() and res[0].score == 1.0 and res[0].perfect)
	check("...the needle bounced the other way each time", dirs.size() == 3 and dirs[0] != dirs[1] and dirs[1] != dirs[2])

	# The clash: strike as each blow lands -> passed; never striking -> failed.
	for strike in [true, false]:
		var cl = Qte.new()
		cl.setup(["clash", "", "T", "t"])
		var out: Array = []
		cl.finished.connect(func(r): out.append(r))
		root.add_child(cl)
		var t1: int = Time.get_ticks_msec()
		while out.is_empty() and Time.get_ticks_msec() - t1 < 6000:
			if strike and cl._phase == "play":
				for b in cl._cl:
					if b.state == 0 and absf(b.t - cl._cl_clock) < 0.03:
						cl.test_strike = true
			await process_frame
		if strike:
			check("clash: every blow met on time -> passed", not out.is_empty() and out[0].score >= Qte.PASS)
		else:
			check("clash: no guard at all -> failed", not out.is_empty() and out[0].score < Qte.PASS)
