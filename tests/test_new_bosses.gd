extends SceneTree
## Tests the special trick of each of the four newer bosses:
##   BLOOD MONK   - meditating heals him; hitting him while he meditates staggers him
##   GRAVE REAPER - every reap is followed by its ghost echo, in the same place
##   FROST WIDOW  - ice armor soaks up damage; a deflect shatters it; ice ring and shards
##   BELL TOLLER  - the toll's ring hurts a player who stands still, not one who dodges through
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_new_bosses.gd

const HitboxScript = preload("res://combat/hitbox.gd")
var failures := 0
var arena: Node
var boss: Node
var player: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	create_timer(120.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func open(path: String, player_offset: Vector2) -> void:
	if arena != null:
		arena.queue_free()
		for n in get_nodes_in_group("arrow") + get_nodes_in_group("lightning") + get_nodes_in_group("shock_ring"):
			n.queue_free()
		await process_frame
	arena = load(path).instantiate()
	root.add_child(arena)
	boss = arena.get_tree().get_first_node_in_group("boss")
	player = arena.get_node("Player")
	player.respawn_on_death = true
	boss.idle_time = 99.0   # no combos of its own: we pick them
	await physics_frame
	player.global_position = boss.global_position + player_offset
	await physics_frame


func wait(seconds: float) -> void:
	for i in int(seconds * 60.0):
		await physics_frame


func sword(damage: float, posture: float) -> Node:
	var hb = HitboxScript.new()
	hb.damage = damage
	hb.posture_damage = posture
	hb.attacker = player
	return hb


func run() -> void:
	# ---------------- BLOOD MONK ----------------
	await open("res://levels/monk_arena.tscn", Vector2(0, 420))
	boss.can_move = false
	boss.health = 150.0
	boss._start_combo([[4, 0.1]])   # MEDITATE
	await wait(1.2)
	check("Monk: meditating (state %d)" % boss.state, boss.is_meditating())
	check("Monk: meditating heals him (%d -> %d)" % [150, boss.health], boss.health > 155.0)
	var posture_before: float = boss.posture
	var hb = sword(10.0, 10.0)
	boss.receive_hit(hb)
	hb.free()
	check("Monk: hit while meditating -> staggered (state %d)" % boss.state, boss.state == boss.State.STAGGER)
	check("Monk: ...and loses a lot of posture (%d -> %d)" % [posture_before, boss.posture], boss.posture - posture_before >= 40.0)

	# ---------------- GRAVE REAPER ----------------
	await open("res://levels/reaper_arena.tscn", Vector2(0, 120))
	boss.can_move = false
	boss._start_combo([[0, 0.3], [1, 0.4]])   # REAP, then ECHO
	var echo_spot: Vector2 = Vector2.INF
	var hits_taken := 0
	var last_health: float = player.health
	for i in 120:
		await physics_frame
		if boss.echo_hitbox.active and echo_spot == Vector2.INF:
			echo_spot = boss.echo_pivot.global_position
		if player.health < last_health:
			hits_taken += 1
		last_health = player.health
	check("Reaper: the echo swung (%d)" % boss.echoes_swung, boss.echoes_swung == 1)
	check("Reaper: the echo swings where the reap was", echo_spot.distance_to(boss.aim_pivot.global_position) < 5.0)
	check("Reaper: you deflect toward the ghost", boss.echo_hitbox.attacker == boss.echo_pivot)
	check("Reaper: a player who stands still is hit by the reap (hits: %d)" % hits_taken, hits_taken >= 1)
	boss._raise_souls()
	await physics_frame
	check("Reaper: souls march toward you (%d circles)" % boss.live_strikes.size(), boss.live_strikes.size() == boss.souls_count)

	# ---------------- FROST WIDOW ----------------
	await open("res://levels/widow_arena.tscn", Vector2(0, 300))
	boss.can_move = false
	boss._put_on_armor()
	var health_before: float = boss.health
	hb = sword(20.0, 10.0)
	boss.receive_hit(hb)
	check("Widow: armored, your 20 damage only does %d" % (health_before - boss.health), is_equal_approx(health_before - boss.health, 4.0))
	check("Widow: ...and your sword's damage stays 20 for the next swing", hb.damage == 20.0)
	hb.free()
	boss._on_hit_landed(player, "deflected")
	check("Widow: a deflect shatters the armor", not boss.armored and boss.shatters == 1)
	health_before = boss.health
	hb = sword(20.0, 10.0)
	boss.receive_hit(hb)
	hb.free()
	check("Widow: without armor, full damage (%d)" % (health_before - boss.health), is_equal_approx(health_before - boss.health, 20.0))
	boss.live_strikes.clear()
	boss._ice_ring()
	check("Widow: ice ring = 7 spikes around you + 1 in the middle (%d)" % boss.live_strikes.size(), boss.live_strikes.size() == 8)
	boss._throw_shards()
	await physics_frame
	check("Widow: throws a fan of 3 shards (%d)" % get_nodes_in_group("arrow").size(), get_nodes_in_group("arrow").size() == 3)
	boss._put_on_armor()
	boss.on_arrow_deflected(null)
	check("Widow: deflecting a shard shatters the armor too", not boss.armored)

	# ---------------- BELL TOLLER ----------------
	await open("res://levels/toller_arena.tscn", Vector2(0, 250))
	boss.can_move = false
	player.health = player.max_health
	boss._toll()
	await wait(1.2)
	check("Toller: the toll's ring hits a player who stands still (%d hp)" % player.health, player.health < player.max_health)
	player.health = player.max_health
	var ring = load("res://enemies/shock_ring.tscn").instantiate()
	arena.add_child(ring)
	ring.global_position = boss.global_position
	var reach: float = ring.time_to_reach(player.global_position)
	check("Toller: the ring knows when it reaches you (%.2f s)" % reach, reach > 0.5 and reach < 2.0)
	# Dodge just as it arrives: the dodge's invincibility lets it pass.
	await wait(maxf(reach - 0.05, 0.0))
	player.is_invincible = true
	await wait(0.25)
	player.is_invincible = false
	await wait(0.6)
	check("Toller: dodging through the ring = no damage (%d hp)" % player.health, player.health == player.max_health)
	check("Toller: tolls counted (%d)" % boss.tolls, boss.tolls == 1)

	# ---------------- A DEAD BOSS CAN'T KILL YOU ----------------
	await open("res://levels/widow_arena.tscn", Vector2(0, 300))
	boss._ice_ring()   # ice on its way...
	var strikes_before: int = get_nodes_in_group("ground_strike").size()
	boss.defeated.emit()   # ...when she falls
	await physics_frame
	await physics_frame
	check("Victory: her ice still on its way vanishes (%d -> %d)" % [strikes_before, get_nodes_in_group("ground_strike").size()], strikes_before > 0 and get_nodes_in_group("ground_strike").is_empty())
	player.died.emit()   # something killed you anyway, a moment later
	await wait(1.7)
	var title: Label = arena.get_node("EndScreen").title
	check("Victory: no YOU DIED flashes up after you won ('%s')" % title.text, title.text != "YOU DIED")
	await wait(0.9)
	check("Victory: the first ending counts ('%s')" % title.text, title.text == "VICTORY")
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
