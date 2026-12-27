extends SceneTree
## Tests the "more complex combat" additions, boss by boss, in each real arena:
##   - BREAK FREE (every boss): 3 quick hits while it's idle -> instant counter.
##   - Warden: GRAB, phase-2 ERUPTIONS      - Archer: arrow RAIN, LEAP SHOT
##   - Duelist: PIERCE (red, unblockable), STEP  - Shaman: SEEKER orb, BLINK
##   - Rhino: rock THROW, crash RUBBLE      - Fox: shadowless DECOY
##   - Jailer: CHAIN SLAM, phase-2 RE-HOOK
## The platypus just stands still (no input) unless a test moves it.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_new_moves.gd

var failures := 0
var arena: Node
var boss: Node
var player: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	create_timer(240.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func wait_until(condition: Callable, max_frames: int = 600) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frame
	return false


## Load an arena; boss at (0, -250), platypus `offset` from it. The boss
## never starts a combo on its own (the test starts them).
func open(path: String, offset: Vector2 = Vector2(0, 250)) -> void:
	if arena != null:
		arena.queue_free()
		for n in get_nodes_in_group("ground_strike") + get_nodes_in_group("arrow") + get_nodes_in_group("orb") + get_nodes_in_group("fox_decoy"):
			n.queue_free()
		await process_frame
	arena = load(path).instantiate()
	root.add_child(arena)
	boss = arena.get_tree().get_first_node_in_group("boss")
	player = arena.get_node("Player")
	player.respawn_on_death = true
	boss.idle_time = 999.0
	boss.can_move = false
	await frames(2)
	boss.global_position = Vector2(0, -250)
	player.global_position = boss.global_position + offset
	await frames(2)


## Start a combo right now and wait for it to finish (back to idle/recover).
func play(combo: Array, max_frames: int = 400) -> void:
	await wait_until(func(): return boss.state == 0, 300)
	boss._start_combo(combo)
	await wait_until(func(): return boss.state != 1 and boss.state != 2, max_frames)


func strikes(style: String) -> Array:
	return get_nodes_in_group("ground_strike").filter(func(s): return s.style == style and not s.is_queued_for_deletion())


func heal() -> void:
	player.health = player.max_health


func run() -> void:
	await test_break_free()
	await test_warden()
	await test_archer()
	await test_duelist()
	await test_shaman()
	await test_rhino()
	await test_fox()
	await test_jailer()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)


# ---------------------------------------------------------------- BREAK FREE
func poke() -> Hitbox:
	var hb := Hitbox.new()
	hb.damage = 1.0
	hb.posture_damage = 0.0
	return hb


func test_break_free() -> void:
	await open("res://levels/warden_arena.tscn")
	var hb := poke()
	boss.receive_hit(hb)
	boss.receive_hit(hb)
	check("break free: 2 hits while idle -> no counter yet", boss.break_frees == 0 and boss.state == 0)
	boss.receive_hit(hb)
	check("break free: the 3rd hit -> COUNTER (winding up its counter combo)", boss.break_frees == 1 and boss.state == 1 and boss.combo == boss.counter_combo)
	await wait_until(func(): return boss.state == 0 or boss.state == 3, 300)
	await wait_until(func(): return boss.state == 0, 300)
	# Slow hits (more than break_free_window apart) never add up.
	boss.receive_hit(hb)
	boss.receive_hit(hb)
	await frames(int(boss.break_free_window * 60.0) + 10)
	boss.receive_hit(hb)
	check("break free: hits spread out over time -> no counter", boss.break_frees == 1 and boss.state == 0)
	# Staggered: that opening is yours, hit away.
	boss._change_state(4)
	for i in 4:
		boss.receive_hit(hb)
	check("break free: hits while STAGGERED never trigger it", boss.break_frees == 1)
	hb.free()
	# Every boss has a counter.
	var missing := []
	for path in ["res://levels/warden_arena.tscn", "res://levels/archer_arena.tscn", "res://levels/duelist_arena.tscn", "res://levels/shaman_arena.tscn", "res://levels/rhino_arena.tscn", "res://levels/fox_arena.tscn", "res://levels/jailer_arena.tscn"]:
		var scene = load(path).instantiate()
		for n in scene.get_children():
			if n.is_in_group("boss") and n.counter_combo.is_empty():
				missing.append(n.name)
		scene.free()
	check("break free: all 7 bosses have a counter combo (missing: %s)" % str(missing), missing.is_empty())


# ---------------------------------------------------------------- WARDEN
func test_warden() -> void:
	await open("res://levels/warden_arena.tscn", Vector2(0, 140))
	boss.can_move = true   # the grab is a lunge: it has to move
	var start: Vector2 = player.global_position
	heal()
	await play([[3, 0.5]])   # GRAB
	check("warden GRAB is unblockable", boss.grab_hitbox.unblockable)
	check("warden GRAB seizes the platypus: -%d health (expect %d)" % [player.max_health - player.health, boss.grab_damage], player.max_health - player.health >= boss.grab_damage - 0.5)
	check("...and HURLS it away (%d px)" % player.global_position.distance_to(start), player.global_position.distance_to(start) > 100.0)

	# Phase 2 slam -> eruptions rolling toward you.
	await open("res://levels/warden_arena.tscn", Vector2(0, 420))
	heal()
	boss.enraged = true
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_combo([[1, 0.5]])   # SLAM
	await wait_until(func(): return strikes("eruption").size() > 0, 200)
	var line: Array = strikes("eruption")
	check("warden phase 2: the slam makes the ground ERUPT (%d circles)" % line.size(), line.size() >= 2)
	var nearer := true
	for i in range(1, line.size()):
		nearer = nearer and line[i].global_position.distance_to(player.global_position) < line[i - 1].global_position.distance_to(player.global_position)
	check("...in a line marching TOWARD the platypus", nearer)
	await wait_until(func(): return player.health < player.max_health, 120)
	check("...and the last one reaches it: -%d health" % (player.max_health - player.health), player.health < player.max_health)
	boss.enraged = false
	await open("res://levels/warden_arena.tscn", Vector2(0, 420))
	await play([[1, 0.5]])
	check("warden phase 1, you keep away: the floor erupts all the way to you (%d circles)" % strikes("eruption").size(), strikes("eruption").size() >= 3)
	await open("res://levels/warden_arena.tscn", Vector2(0, 420))
	player.global_position = boss.global_position + Vector2(0, 150)
	await play([[1, 0.5]])
	check("warden phase 1, up close: no eruptions", strikes("eruption").is_empty())
	# KEEPING AWAY: nobody just walks after you.
	await open("res://levels/duelist_arena.tscn", Vector2(0, 420))
	boss.can_move = true
	boss.idle_time = 1.0
	boss.chase_speed = 0.0      # (walking, so that only the rush can bring him here in time)
	boss.global_position = player.global_position + Vector2(0, -560)
	await wait_until(func(): return boss.is_rushing(), 240)
	check("duelist, you stay far away: he RUSHES you", boss.is_rushing())
	check("...and a rush is not a blow (no parry sign)", not boss._cue_was_on)
	await wait_until(func(): return not boss.is_rushing(), 180)
	check("...right up to you (%d px)" % boss.global_position.distance_to(player.global_position), boss.global_position.distance_to(player.global_position) < 200.0)


# ---------------------------------------------------------------- ARCHER
func test_archer() -> void:
	await open("res://levels/archer_arena.tscn", Vector2(0, 350))
	boss.leap_cooldown = 999.0
	heal()
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_combo([[4, 0.5]])   # RAIN
	await wait_until(func(): return strikes("arrows").size() > 0, 200)
	var rain: Array = strikes("arrows")
	check("archer RAIN: %d circles (expect %d)" % [rain.size(), boss.rain_count], rain.size() == boss.rain_count)
	check("...one right where the platypus stands", rain.any(func(s): return s.global_position.distance_to(player.global_position) < 5.0))
	check("...time_until_impact counts down to it (%.2f s)" % boss.time_until_impact(), boss.time_until_impact() < boss.rain_delay + 0.1)
	await wait_until(func(): return player.health < player.max_health, 120)
	check("...the arrows land on it: -%d health" % (player.max_health - player.health), player.health < player.max_health)

	await open("res://levels/archer_arena.tscn", Vector2(0, 350))
	var fired: int = boss.arrows_fired
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_leap()
	await wait_until(func(): return boss.state != 9, 120)
	check("archer LEAP SHOT: fires one arrow mid-leap (%d)" % (boss.arrows_fired - fired), boss.arrows_fired - fired == 1)


# ---------------------------------------------------------------- DUELIST
func test_duelist() -> void:
	await open("res://levels/duelist_arena.tscn", Vector2(0, 170))
	boss.can_move = true
	boss.idle_time = 999.0
	heal()
	var seen := {"red": false}   # (a lambda can't change a plain local variable, but it can change a dictionary)
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_combo([[4, 0.5]])   # PIERCE
	await wait_until(func():
		if boss.state == 1 and boss.state_time > 0.4 and boss.blade.modulate.g < 0.6:
			seen.red = true
		return boss.state == 2, 200)
	check("duelist PIERCE: the blade glows RED during the windup", seen.red)
	await frames(2)
	check("...and it's unblockable", boss.lunge_hitbox.unblockable)
	await wait_until(func(): return boss.state != 2, 200)
	check("...lands: -%d health (expect %d)" % [player.max_health - player.health, boss.pierce_damage], absf(player.max_health - player.health - boss.pierce_damage) < 0.5)
	await play([[1, 0.5]])
	check("a normal LUNGE after it is deflectable again", not boss.lunge_hitbox.unblockable)

	await open("res://levels/duelist_arena.tscn", Vector2(0, 200))
	var before: Vector2 = boss.global_position
	var d_before: float = before.distance_to(player.global_position)
	await play([[5, 0.2]])   # STEP
	var d_after: float = boss.global_position.distance_to(player.global_position)
	check("duelist STEP: sidesteps %d px" % before.distance_to(boss.global_position), before.distance_to(boss.global_position) > 70.0)
	check("...AROUND the platypus (distance %d -> %d)" % [d_before, d_after], absf(d_after - d_before) < 60.0)


# ---------------------------------------------------------------- SHAMAN
func test_shaman() -> void:
	await open("res://levels/shaman_arena.tscn", Vector2(0, 380))
	heal()
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_combo([[5, 0.4]])   # SEEKER
	await wait_until(func(): return get_nodes_in_group("orb").size() > 0, 200)
	var orb = get_nodes_in_group("orb")[0]
	check("shaman SEEKER: the orb follows the platypus", orb.homing_target == player)
	player.global_position += Vector2(200, 0)   # step aside
	await frames(40)
	var to_player: Vector2 = player.global_position + Vector2(0, -30) - orb.global_position
	check("...it CURVES toward where the platypus went (%.2f rad off)" % absf(orb.velocity.angle_to(to_player)), absf(orb.velocity.angle_to(to_player)) < 0.6)

	await open("res://levels/shaman_arena.tscn", Vector2(0, 80))
	boss.blink_chance = 1.0
	boss.idle_time = 0.1
	await wait_until(func(): return boss.blinks > 0, 200)
	boss.idle_time = 999.0
	await frames(2)
	var d: float = boss.global_position.distance_to(player.global_position)
	check("shaman BLINK: crowded, he teleports away (now %d px)" % d, boss.blinks == 1 and d > 300.0)
	check("...and is fully visible again", boss.visual.modulate.a > 0.99)
	var orbs_before: int = boss.orbs_cast
	await wait_until(func(): return boss.state == 3 or boss.state == 0, 200)
	check("...then fires an orb right away", boss.orbs_cast > orbs_before)


# ---------------------------------------------------------------- RHINO
func test_rhino() -> void:
	await open("res://levels/rhino_arena.tscn", Vector2(0, 400))
	heal()
	await play([[3, 0.5]])   # THROW
	check("rhino THROW: hurls a rock", boss.rocks_thrown == 1)
	await wait_until(func(): return player.health < player.max_health, 120)
	check("...it hits: -%d health (expect %d)" % [player.max_health - player.health, boss.rock_damage], absf(player.max_health - player.health - boss.rock_damage) < 0.5)

	await open("res://levels/rhino_arena.tscn", Vector2(0, 400))
	boss.charge_direction = Vector2.RIGHT
	boss._crash()
	var rubble: Array = strikes("rubble")
	check("rhino crash: RUBBLE falls around it (%d circles)" % rubble.size(), rubble.size() == boss.rubble_count)
	check("...all around the rhino", rubble.all(func(s): return s.global_position.distance_to(boss.global_position) > 100.0 and s.global_position.distance_to(boss.global_position) < 200.0))


# ---------------------------------------------------------------- FOX
func test_fox() -> void:
	await open("res://levels/fox_arena.tscn", Vector2(0, 300))
	boss.decoy_chance = 1.0
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_combo([[1, 0.3], [0, 0.4]])   # VANISH, SLASH
	await wait_until(func(): return boss.combo_index == 1 and boss.state == 1, 200)
	var decoys: Array = get_nodes_in_group("fox_decoy")
	check("fox DECOY: a smoke double appears with him", decoys.size() == 1)
	if decoys.size() == 1:
		var decoy: Node2D = decoys[0]
		check("...the real fox casts a shadow", boss.shadow.visible)
		check("...the decoy has NO shadow", decoy.find_child("Shadow", true, false) == null)
		check("...they're in different spots (%d px apart)" % decoy.global_position.distance_to(boss.global_position), decoy.global_position.distance_to(boss.global_position) > 80.0)
		check("...both close to the platypus", decoy.global_position.distance_to(player.global_position) < 160.0 and boss.global_position.distance_to(player.global_position) < 160.0)
	await wait_until(func(): return boss.state == 2, 200)
	await frames(2)
	check("...when the real one strikes, the decoy puffs away", get_nodes_in_group("fox_decoy").filter(func(n): return not n.is_queued_for_deletion()).is_empty())

	await open("res://levels/fox_arena.tscn", Vector2(0, 300))
	boss.decoy_chance = 0.0
	await play([[1, 0.3], [0, 0.4]])
	check("fox: decoy_chance 0 -> no decoy", boss.decoys == 0)


# ---------------------------------------------------------------- JAILER
func test_jailer() -> void:
	await open("res://levels/jailer_arena.tscn", Vector2(0, 400))
	heal()
	await wait_until(func(): return boss.state == 0, 60)
	boss._start_combo([[4, 0.5]])   # CHAIN SLAM
	await wait_until(func(): return strikes("chain").size() > 0, 200)
	var line: Array = strikes("chain")
	check("jailer CHAIN SLAM: a line of %d circles" % line.size(), line.size() >= 3)
	check("...heading straight at the platypus", line.all(func(s): return absf(s.global_position.x - player.global_position.x) < 10.0))
	await wait_until(func(): return player.health < player.max_health, 120)
	check("...and it gets hit: -%d health" % (player.max_health - player.health), player.health < player.max_health)

	# Out of hook range: the hook misses. Phase 1: once. Phase 2: AGAIN.
	await open("res://levels/jailer_arena.tscn", Vector2(0, 700))
	await play([[0, 0.4], [3, 0.3]])
	check("jailer phase 1: a missed hook is thrown once (%d)" % boss.hooks_thrown, boss.hooks_thrown == 1)
	await open("res://levels/jailer_arena.tscn", Vector2(0, 700))
	boss.enraged = true
	await play([[0, 0.4], [3, 0.3]], 600)
	check("jailer phase 2: missed -> RE-HOOK (%d hooks)" % boss.hooks_thrown, boss.hooks_thrown == 2)
	check("...only once per combo, and the combo list itself is unchanged", boss.last_combo.size() == 2)
