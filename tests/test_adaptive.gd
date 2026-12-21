extends SceneTree
## ADAPTIVE BOSSES: the boss's mind watches how you fight and counters it.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_adaptive.gd

var failures := 0
var arena: Node
var boss: Node
var player: Node
var adaptations: Array = []


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	create_timer(150.0, true, false, true).timeout.connect(func():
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


## A fresh Warden fight. `still` = the boss never attacks on his own.
func open(still: bool = true) -> void:
	if arena != null:
		arena.queue_free()
		await process_frame
	arena = load("res://levels/warden_arena.tscn").instantiate()
	root.add_child(arena)
	boss = arena.boss
	player = arena.get_node("Player")
	player.respawn_on_death = true
	if still:
		boss.idle_time = 999.0
		boss.can_move = false
	adaptations.clear()
	await physics_frame
	await physics_frame
	boss.mind.adapted.connect(func(t, _text): adaptations.append(t))


## Pretend `n` of the boss's blows reached the player with this result.
func blows(n: int, result: String) -> void:
	for i in n:
		player.attack_resolved.emit(result, null)


func run() -> void:
	await open()
	var mind = boss.mind
	check("every boss has a mind, watching the player", mind != null and mind.player == player)
	check("at first: no tactics, normal pace", mind.summary() == "" and mind.tempo() == 1.0)
	blows(3, "deflected")
	check("3 deflects are not enough to be sure", not mind.has("timing"))

	# ---------------- THE DEFLECTOR ----------------
	blows(6, "deflected")
	check("a player who deflects everything: it READS YOUR TIMING", mind.has("timing") and "timing" in adaptations)
	var held := 0
	for i in 400:
		if mind.windup_factor() > 1.25:
			held += 1
	check("...and holds about 4 in 10 strikes longer (%d / 400)" % held, held > 110 and held < 210)
	# The real windups get longer too.
	boss.enraged = false
	var longest := 0.0
	for i in 40:
		boss._start_combo(boss.combos[0])
		longest = maxf(longest, boss.current_windup / boss.combos[0][0][1])
		boss._change_state(0)
	check("...its real windups stretch (up to x%.2f)" % longest, longest > 1.25)
	for i in 3:
		await process_frame
	check("...the boss bar tells you: '%s'" % arena.get_node("BossHUD").mind_label.text, arena.get_node("BossHUD").mind_label.text.contains("READS YOUR TIMING"))
	blows(10, "hit")
	check("change your style (stop deflecting): it lets that tactic go", not mind.has("timing"))

	# ---------------- THE DODGER ----------------
	blows(10, "dodged")
	check("a player who dodges everything: it PUNISHES YOUR DODGES", mind.has("dodge"))
	player.action_started.emit("dodge")
	await wait(0.05)
	check("...right after a dodge it rushes in (no waiting: x%.2f)" % mind.tempo(), mind.tempo() < 0.1)
	await wait(1.0)
	check("...and then calms down", mind.rush_time == 0.0)

	# ---------------- HEALING ----------------
	await open()
	mind = boss.mind
	var speed: float = boss.move_speed
	player.action_started.emit("potion")
	check("the first potion: it learns you heal (SHOWS NO MERCY)", mind.has("mercy") and mind.rush_time == 0.0)
	player.action_started.emit("potion")
	await wait(0.05)
	check("the next potion: it rushes you while you drink", mind.rush_time > 1.0 and mind.tempo() < 0.1)
	check("...faster on its feet (x%.2f)" % (boss.move_speed / speed), boss.move_speed > speed * 1.4)
	await wait(2.0)
	check("...back to normal speed after", is_equal_approx(boss.move_speed, speed))

	# ---------------- THE GREEDY PLAYER ----------------
	await wait(5.0)
	for i in 6:
		mind.on_boss_hit(true)
	check("hitting it while it recovers, again and again: it WON'T TRADE BLOWS", mind.has("greed"))
	check("...it rests less between combos (x%.2f)" % mind.tempo(), mind.tempo() < 0.8)
	check("...and breaks free of your combo sooner (after %d hits)" % maxi(boss.break_free_hits - mind.break_free_bonus(), 2), boss.break_free_hits - mind.break_free_bonus() < boss.break_free_hits)

	# ---------------- THE RUNNER ----------------
	await open()
	mind = boss.mind
	speed = boss.move_speed
	player.global_position = boss.global_position + Vector2(-700, 300)
	player.set_physics_process(false)   # stands far away, never attacks
	await wait(12.0)
	check("a player who keeps far away: it HUNTS YOU DOWN (distance %.2f)" % mind.distance, mind.has("hunt"))
	check("...walking faster (x%.2f)" % (boss.move_speed / speed), boss.move_speed > speed * 1.25)
	player.set_physics_process(true)

	# ---------------- REMEMBERING WHAT HURTS ----------------
	var pool: Array = boss.combos
	var favorite: Array = pool[1]
	boss.last_combo = favorite
	blows(5, "hit")
	boss.last_combo = pool[0]
	blows(5, "deflected")
	var picks := {}
	for i in 600:
		var c: Array = mind.choose(pool)
		picks[str(c)] = picks.get(str(c), 0) + 1
	var fav: int = picks.get(str(favorite), 0)
	var bad: int = picks.get(str(pool[0]), 0)
	check("the combo that hit you comes up most (%d of 600, the deflected one %d)" % [fav, bad], fav > 600.0 / pool.size() * 1.5 and fav > bad * 2)
	check("...but every combo still shows up", picks.size() == pool.size())
	check("...and it tells you it REMEMBERS WHAT HURTS YOU", "combo" in adaptations)
	check("never the same combo twice in a row", str(mind.choose(pool, favorite)) != str(favorite) or pool.size() == 1)

	# ---------------- THE DEATH SCREEN ----------------
	mind.tactics["timing"] = true
	check("YOU DIED explains what it learned", arena._death_text().contains("HOLDS"))

	# ---------------- A REAL FIGHT ----------------
	await open(false)
	mind = boss.mind
	player.global_position = boss.global_position + Vector2(0, 90)
	await wait(8.0)
	check("in a real fight the mind counts the blows (%d seen)" % mind.blows_seen, mind.blows_seen >= 2)
	check("...a player who just stands there gets no deflect credit", mind.deflects < 0.2)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
