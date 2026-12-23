extends SceneTree
## BOSSES THAT LEARN YOU, the difficulty, and the big mastery trees.
##   Godot_console.exe --headless --path . -s res://tests/test_study.gd

var failures := 0
var prog: Node
var runn: Node


func _initialize() -> void:
	GameFeel.hitstop_enabled = false
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()
	root.get_node("Progress").save_path = "user://test_progress_%d.cfg" % OS.get_process_id()
	create_timer(120.0, true, false, true).timeout.connect(func():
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


func open(who: String) -> Node:
	change_scene_to_file("res://levels/%s_arena.tscn" % who)
	await frames(5)
	return current_scene


func run() -> void:
	prog = root.get_node("Progress")
	runn = root.get_node("Run")
	prog.reset()
	var Mind = load("res://enemies/boss_mind.gd")
	var arena: Node = await open("warden")
	var boss: Node = arena.boss
	var player: Node = arena.get_node("Player")
	boss.set_physics_process(false)

	# ---------------- LEARNING ----------------
	var m = Mind.new(boss)
	m.player = player
	boss.combo = [[0, 0.5]]
	boss.combo_index = 0
	boss.last_combo = [[0, 0.5]]
	boss.state = 2
	var red := Hitbox.new()
	red.unblockable = true
	red.attacker = boss
	var plain := Hitbox.new()
	plain.attacker = boss
	for i in 12:
		m._clock += 2.0
		m._on_attack_resolved("hit", red)
		m._clock += 2.0
		m._on_attack_resolved("deflected", plain)
	check("it learns you are weak to RED attacks (%.2f)" % m.weak.red, m.weak.red > 0.7)
	var deadly: Array = []
	for c in boss.combos:
		if m._shape(c).unblockable:
			deadly = c
	if not deadly.is_empty():
		var now: float = m._style_bias(deadly)
		m.weak.red = 0.0
		check("...so combos with one come up more (x%.2f, solved: x%.2f)" % [now, m._style_bias(deadly)], now > m._style_bias(deadly) * 1.3)
		m.weak.red = 0.9

	for i in 6:      # always three cuts
		for k in 3:
			m._clock += 0.3
			m._on_action("attack")
		m._clock += 2.0
	m._think()
	check("it COUNTS YOUR CUTS (%.1f)" % m.cut_length, m.has("count") and roundi(m.cut_length) == 3)
	m.rush_time = 0.0
	for k in 2:
		m._clock += 0.3
		m._on_action("attack")
	var before: float = m.rush_time
	m._clock += 0.3
	m._on_action("attack")
	check("...and strikes after the third (rush %.2f -> %.2f)" % [before, m.rush_time], before == 0.0 and m.rush_time > 0.0)

	for i in 8:      # dodging far too soon
		m._clock += 3.0
		m._on_action("dodge")
		m._clock += 0.4
		m._on_attack_resolved("hit", plain)
	check("it sees you dodge too early: WAITS OUT YOUR DODGE", m.has("wait"))
	boss.state = 1
	var waited := 0
	var late_ok := true
	for i in 200:
		m.windup_factor(0.6)
		boss.current_windup = 0.8
		boss.state_time = 0.4
		m._wait_out(0.65)
		m._wait_out(1.0)
		waited += 1 if boss.current_windup > 0.8 else 0
		late_ok = late_ok and boss.current_windup < 1.05
		m._stretched = false
		boss.current_windup = 0.8
		boss.state_time = 0.62      # the white flash is on: too late to change
		m._wait_out(1.0)
		late_ok = late_ok and boss.current_windup == 0.8
	check("...it holds the blow (%d of 200), once, and NEVER after the white flash" % waited, waited > 60 and late_ok)
	var row := 0
	var worst := 0
	for i in 3000:
		row = row + 1 if m.windup_factor(0.6) > 1.0 else 0
		worst = maxi(worst, row)
	check("never more than two held strikes in a row (%d)" % worst, worst == 2)
	check("its rest after a combo has a floor (x%.2f)" % m.rest_factor(), m.rest_factor() >= 0.65)

	# ---------------- MEMORY AND CHALLENGES ----------------
	var again = Mind.new(boss)
	again.restore(m.to_state())
	check("it remembers all of it next time", is_equal_approx(again.weak.held, m.weak.held) and again.has("wait") and again.fights == 1)
	var stranger = Mind.new(boss)
	stranger.hear([m.to_state()])
	check("a boss you never met has only heard of it: suspicious, nothing on yet", stranger.familiarity() == 0 and stranger.weak.red > 0.5)
	var hunter = Mind.new(boss)
	hunter.weapon_kind = "daggers"
	hunter.study([m.to_state()])
	check("in a CHALLENGE he has studied you: %s" % hunter.summary(), hunter.familiarity() >= 3 and hunter.has("arms") and hunter.plan != "")
	var blank = Mind.new(boss)
	blank.study([])
	check("...with nothing to study he is a stranger", blank.familiarity() == 0)
	boss.state = 0

	prog.minds = {"fox": m.to_state()}
	for how in [["normal", false], ["hard", true], ["rush", true]]:
		runn.mode = how[0]
		arena = await open("warden")
		arena._wake_mind(arena.boss)
		check("%s: %s" % [how[0], "adapted from the start" if how[1] else "he only heard of you"], (arena.boss.mind.familiarity() >= 2) == how[1])
	runn.mode = "normal"
	arena = await open("duo_gaolers")
	arena._restore_mind()
	for b in arena.bosses:
		arena._wake_mind(b)
	check("two at once: BOTH have studied you", arena.bosses.all(func(b): return b.mind.familiarity() >= 2))

	# ---------------- DIFFICULTY ----------------
	for who in ["warden", "fox"]:
		runn.mode = "normal"
		arena = await open(who)
		var plain_health: float = arena.boss.max_health
		check("%s, normal: his plain numbers (health %d)" % [who, plain_health],
			is_equal_approx(arena.get_node("Player").damage_taken_scale, 1.0) and arena.boss.windup_scale == 1.0 and arena.boss.mind.rest_factor() == 1.0)
		runn.mode = "hard"
		arena = await open(who)
		check("%s, hard: health %d, you take x%.2f, windups x%.2f" % [who, arena.boss.max_health, arena.get_node("Player").damage_taken_scale, arena.boss.windup_scale],
			arena.boss.max_health > plain_health * 1.1 and arena.get_node("Player").damage_taken_scale >= 1.25 and arena.boss.windup_scale < 1.0 and arena.boss.windup_scale >= 0.9 and arena.boss.mind.fierce)
	runn.mode = "normal"

	# ---------------- THE RECKONING ----------------
	for who in ["warden", "ronin"]:
		arena = await open(who)
		boss = arena.boss
		var full: float = boss.health
		boss.receive_reckoning(1.0, true, arena.CHAIN_PERFECT)
		var share: float = (full - boss.health) / boss.max_health
		check("%s: the best skill check of all takes %.0f%% of his health" % [who, share * 100.0], share > 0.08 and share < 0.16)

	# ---------------- THE TREES ----------------
	var T = load("res://player/skill_tree.gd")
	var W = load("res://player/weapons.gd")
	for weapon in T.TREES:
		var names := {}
		var total := 0
		for p in T.places():
			names[T.key(weapon, p[0], p[1])] = true
			total += T.cost(p[0], p[1])
		check("%s: 21 skills, all different, %d points of them and %d to spend" % [weapon, total, W.MASTERY_MAX], names.size() == 21 and total > W.MASTERY_MAX)
	prog.mastery = {"katana": 99999}
	prog.skills = {}
	check("the heart is closed at first", not prog.can_learn("katana", 3, 2))
	for p in [[0, 0], [0, 2], [3, 0]]:
		prog.learn("katana", p[0], p[1])
	check("a BRIDGE opens the next branch without its root", prog.can_learn("katana", 1, 1) and not prog.can_learn("katana", 1, 2))
	for p in [[0, 5], [0, 3], [1, 1], [1, 4], [1, 3]]:
		prog.learn("katana", p[0], p[1])
	check("two great skills open the HEART", prog.learn("katana", 3, 2))
	check("...%d points left" % prog.free_points("katana"), prog.free_points("katana") == 16 - 13)

	# Every skill of every weapon at once, through every hook, without an error.
	for weapon in T.TREES:
		var all := []
		for p in T.places():
			all.append(T.key(weapon, p[0], p[1]))
		prog.weapon = weapon
		prog.mastery = {weapon: 99999}
		prog.skills = {weapon: all}
		arena = await open("warden")
		player = arena.get_node("Player")
		boss = arena.boss
		boss.idle_time = 100.0
		boss.max_health = 90000.0
		boss.health = 90000.0
		boss.max_posture = 90000.0
		boss.posture = 60000.0
		player.global_position = boss.global_position + Vector2(0, 60)
		await frames(200)
		for i in 3:
			player._skill_perfect()
		player._weapon_deflect(boss)
		player.facing = Vector2.UP
		player._drunk = 6.0
		player.damage_taken_scale = 0.0
		var much: float = player._skill_damage()
		player.charge_level = 1.0
		for i in 11:
			player.momentum = player.momentum_max()
			player.shot_landed(boss, weapon == "bow", 10.0)
		player.charge_level = 0.0
		player.facing = Vector2.UP
		player.try_art()
		await frames(60)
		player.health = 30.0
		player.is_invincible = false
		player._change_state(player.State.MOVE)
		player._take_damage(5.0, Vector2.DOWN)
		player.land_critical(boss, Vector2.UP)
		await frames(60)
		check("%s: all 21 skills together run (x%.2f, he lost %d)" % [weapon, much, 90000 - boss.health], much > 1.0 and boss.health < 90000.0 and player.health > 0.0)
	prog.reset()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
