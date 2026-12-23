extends "res://tests/test_new_moves.gd"
## Tests the "harder bosses" update, in the real arenas:
##   - Esc pauses (as well as P)
##   - MASHING deflect shrinks the window; a real deflect resets it
##   - the deflect CUE: weapon outlines flash white (red if unblockable)
##   - Duelist: varied answers when he parries you
##   - Archer: knife fighting up close, then springing away
##   - Shaman: static NOVA, batting orbs back (a rally), harder numbers
##   - Rhino: the charge steers, QUAKE lines, pillars crack and shatter
##   - Fox: SPLIT clones (no shadow), they pop, he SWAPS with them
##   - EVERY boss: falls, RISES AGAIN in a second phase, then dies for good
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_phase2.gd

const FAKE_MOUSE_PLAYER := """
extends "res://player/player.gd"
var fake_mouse: Callable
func _get_aim_point() -> Vector2:
	return fake_mouse.call()
"""

const ARENAS := {
	"warden": "res://levels/warden_arena.tscn",
	"archer": "res://levels/archer_arena.tscn",
	"duelist": "res://levels/duelist_arena.tscn",
	"shaman": "res://levels/shaman_arena.tscn",
	"rhino": "res://levels/rhino_arena.tscn",
	"fox": "res://levels/fox_arena.tscn",
	"jailer": "res://levels/jailer_arena.tscn",
}


var aim_target: Node2D = null   # the fake mouse points at this (null: at the boss)


## Like test_new_moves' open(), but the platypus aims with a FAKE MOUSE.
func open(path: String, offset: Vector2 = Vector2(0, 250)) -> void:
	if arena != null:
		arena.queue_free()
		for n in get_nodes_in_group("ground_strike") + get_nodes_in_group("arrow") + get_nodes_in_group("orb") + get_nodes_in_group("fox_decoy") + get_nodes_in_group("fox_shade"):
			n.queue_free()
		await process_frame
	arena = load(path).instantiate()
	player = arena.get_node("Player")
	var script := GDScript.new()
	script.source_code = FAKE_MOUSE_PLAYER
	script.reload()
	player.set_script(script)
	player.fake_mouse = func(): return (aim_target if is_instance_valid(aim_target) else boss).global_position + Vector2(0, -30)
	root.add_child(arena)
	boss = arena.get_tree().get_first_node_in_group("boss")
	aim_target = null
	player.respawn_on_death = true
	boss.idle_time = 999.0
	boss.can_move = false
	await frames(2)
	boss.global_position = Vector2(0, -250)
	player.global_position = boss.global_position + offset
	await frames(2)


func run() -> void:
	# ---------- Esc pauses ----------
	var keys: Array = InputMap.action_get_events("pause").map(func(e): return e.physical_keycode)
	check("pause: P and Esc (%s)" % str(keys), keys.has(KEY_P) and keys.has(KEY_ESCAPE))

	# ---------- Mashing deflect ----------
	await open(ARENAS.warden)
	player._start_deflect()
	check("first deflect press: the full window (%.2f s)" % player.current_deflect_window, is_equal_approx(player.current_deflect_window, player.deflect_window))
	await wait_until(func(): return player.state == 0)
	player._start_deflect()
	check("pressed again right after a miss: the window SHRINKS (%.2f s)" % player.current_deflect_window, player.current_deflect_window < player.deflect_window * 0.5)
	await wait_until(func(): return player.state == 0)
	player._start_deflect()
	check("...and shrinks again (%.3f s)" % player.current_deflect_window, player.current_deflect_window < player.deflect_window * 0.2)
	await wait_until(func(): return player.state == 0)
	await frames(50)   # calm down
	player._start_deflect()
	check("wait a moment and it's back to full (%.2f s)" % player.current_deflect_window, is_equal_approx(player.current_deflect_window, player.deflect_window))
	player._on_deflect_success(Vector2.UP)
	check("a real deflect clears the mashing count", player.deflect_spam == 0 and player.deflect_spam_timer == 0.0)
	await wait_until(func(): return player.state == 0)

	# ---------- The deflect cue ----------
	check("warden's weapon has pale outlines (%d)" % boss.weapon_outlines.size(), boss.weapon_outlines.size() >= 3)
	boss._start_combo([[0, 0.6]])   # a slash (deflectable)
	await wait_until(func(): return boss.time_until_impact() <= 0.15)
	check("just before the slash lands: the outline flashes WHITE", boss.weapon_outlines[0].default_color == boss.CUE_COLOR and boss.weapon_outlines[0].width > 2.5)
	await wait_until(func(): return boss.state == 3 or boss.state == 0)
	await wait_until(func(): return boss.state == 0, 200)
	heal()
	boss._start_combo([[2, 0.6]])   # THRUST (unblockable)
	await wait_until(func(): return boss.time_until_impact() <= 0.15)
	check("before an UNBLOCKABLE thrust: it flashes RED", boss.weapon_outlines[0].default_color == boss.CUE_COLOR_UNBLOCKABLE)
	await wait_until(func(): return boss.state == 3 or boss.state == 0)
	var arrow = load("res://enemies/arrow.tscn").instantiate()
	arena.add_child(arrow)
	await frames(1)
	check("arrows: drawn bright (unshaded) with an outline", arrow.visual.material != null and arrow.visual.find_child("Outline", true, false) != null)
	arrow.queue_free()

	# ---------- Point blank: slams reach you right in front of them ----------
	for key in ["warden", "jailer"]:
		for offset in [Vector2(0, 24), Vector2(34, 0), Vector2(-26, 18), Vector2(0, -22)]:
			await open(ARENAS[key], offset)
			boss.player = player
			boss._face_player()
			boss.slam_hitbox.start()
			await frames(2)
			check("%s SLAM hits you hugging it at %s" % [key, str(offset)], boss.slam_hitbox._already_hit.has(player))
			boss.slam_hitbox.stop()

	# ---------- Duelist: varied answers ----------
	await open(ARENAS.duelist)
	var firsts := {}
	var windups := {}
	for i in 80:
		var answer: Array = boss._pick_riposte()
		firsts[answer[0][0]] = true
		if answer[0][0] == 3:
			windups[snappedf(answer[0][1], 0.05)] = true
	check("parried: he answers with a riposte, a feint or a red pierce (%s)" % str(firsts.keys()), firsts.has(3) and firsts.has(2) and firsts.has(4))
	check("...and the riposte's timing varies (%d different)" % windups.size(), windups.size() >= 4)

	# ---------- Archer: the knife ----------
	await open(ARENAS.archer, Vector2(0, 110))
	boss.can_leap = false
	boss.idle_time = 0.5
	await wait_until(func(): return boss.state == 1, 200)
	check("up close he fights with his KNIFE (move %d)" % boss.current_move, boss.current_move == 5 or boss.current_move == 3)
	check("...and every knife combo ends by springing away", boss.combo[-1][0] == 6)
	boss.idle_time = 999.0
	heal()
	await wait_until(func(): return boss.state == 0, 400)
	boss.can_move = true
	boss.can_leap = true
	boss._start_combo([[5, 0.4], [6, 0.1]])
	await wait_until(func(): return boss.state == 9, 200)
	check("DISENGAGE: after the cut he leaps away", boss.state == 9)
	await wait_until(func(): return boss.state != 9)
	check("...making space (%d px)" % boss.global_position.distance_to(player.global_position), boss.global_position.distance_to(player.global_position) > 250.0)

	# ---------- Shaman ----------
	await open(ARENAS.shaman, Vector2(0, 100))
	boss._start_combo(boss.nova_combo)
	await wait_until(func(): return strikes("lightning").size() > 0, 120)
	var nova: Array = strikes("lightning")
	check("NOVA: a red ring around HIM", nova.size() == 1 and nova[0].global_position.distance_to(boss.global_position) < 5.0 and nova[0].radius > 150.0)
	await wait_until(func(): return strikes("lightning").is_empty(), 200)
	await wait_until(func(): return boss.state == 0, 300)
	heal()
	player.global_position = boss.global_position + Vector2(0, 300)
	boss.return_chance = 1.0
	boss._start_combo([[0, 0.5]])
	var orb: Node = null
	await wait_until(func(): return get_nodes_in_group("orb").size() > 0)
	orb = get_nodes_in_group("orb")[0]
	await wait_until(func(): return not is_instance_valid(orb) or orb.time_to_reach(player.global_position + Vector2(0, -30)) <= 0.07)
	player._start_deflect()
	await wait_until(func(): return not is_instance_valid(orb) or orb.returns > 0, 200)
	check("RALLY: he bats your reflected orb back at you", is_instance_valid(orb) and orb.returns == 1 and not orb.reflected and boss.returns == 1)
	check("...harder: %.0f damage now" % (orb.hitbox.damage if is_instance_valid(orb) else 0.0), is_instance_valid(orb) and orb.hitbox.damage > 20.0)
	await wait_until(func(): return get_nodes_in_group("orb").is_empty(), 300)

	# ---------- Rhino ----------
	await open(ARENAS.rhino, Vector2(0, 400))
	heal()
	boss.can_move = true
	boss._start_combo([[0, 0.4]])   # CHARGE
	await wait_until(func(): return boss.state == 2)
	var start_dir: Vector2 = boss.charge_direction
	player.global_position += Vector2(120, 0)   # sidestep early...
	await frames(10)
	check("the CHARGE steers after you (turned %.0f deg)" % rad_to_deg(absf(start_dir.angle_to(boss.charge_direction))), absf(start_dir.angle_to(boss.charge_direction)) > 0.05)
	await wait_until(func(): return boss.state != 2, 300)
	boss.can_move = false
	await wait_until(func(): return boss.state == 0, 400)
	heal()
	player.global_position = boss.global_position + Vector2(0, 250)
	boss._start_combo([[4, 0.5]])   # QUAKE
	await wait_until(func(): return strikes("rubble").size() > 0, 120)
	check("QUAKE: lines of rubble burst toward you (%d circles)" % strikes("rubble").size(), strikes("rubble").size() == boss.quake_lines * boss.quake_length)
	check("...unblockable (red cue)", boss.is_unblockable_move())
	var pillar: Node = arena.find_child("Pillar2", true, false)
	check("a pillar cracks on the first crash...", pillar.crack() == false and pillar.cracks == 1)
	check("...and SHATTERS on the second", pillar.crack() == true)
	await frames(30)
	check("...it's gone: no cover left there", not is_instance_valid(pillar))

	# ---------- Fox: clones ----------
	await open(ARENAS.fox, Vector2(0, 200))
	heal()
	boss._start_combo([[3, 0.3]])   # SPLIT
	await wait_until(func(): return get_nodes_in_group("fox_shade").size() > 0, 120)
	await frames(1)
	var shades: Array = get_nodes_in_group("fox_shade")
	check("SPLIT: %d shadow clones around you" % shades.size(), shades.size() == boss.shade_count)
	check("...clones cast NO shadow", shades.all(func(s): return s.find_child("Shadow", true, false) == null))
	await wait_until(func(): return boss.state == 0, 200)
	var hp: float = boss.health
	var result: String = boss.receive_hit(player.hitbox)
	check("hit him while clones live: he SWAPS with one (%s, health %d)" % [result, boss.health], result == "dodged" and boss.health == hp and boss.swaps == 1)
	await frames(20)
	var left: Array = get_nodes_in_group("fox_shade")
	check("...that clone took the blow (%d left)" % left.size(), left.size() == boss.shade_count - 1)
	var posture_before: float = boss.posture
	var shade: Node = left[0]
	shade.receive_hit(player.hitbox)
	await frames(20)
	check("one sword hit pops a clone", get_nodes_in_group("fox_shade").size() == boss.shade_count - 2)
	# A clone attacks: deflect it.
	heal()
	load("res://enemies/fox_shade.gd").create(boss, player.global_position + Vector2(60, 0), 0.0)
	var attacker: Node = get_nodes_in_group("fox_shade")[-1]
	await wait_until(func(): return attacker.time_until_impact() <= 0.07, 300)
	aim_target = attacker
	await frames(1)
	player._start_deflect()
	await frames(20)
	check("deflect a clone's slash: it bursts (and the fox loses posture: %.0f -> %.0f)" % [posture_before, boss.posture], not is_instance_valid(attacker) or attacker.popped)
	check("...you're unhurt (health %d)" % player.health, player.health == player.max_health)
	for n in get_nodes_in_group("fox_shade"):
		n.pop(false)

	# ---------- Every boss rises again ----------
	for key in ARENAS:
		await open(ARENAS[key])
		var won := {"count": 0}
		boss.defeated.connect(func(): won.count += 1)
		var first_name: String = boss.display_name
		var first_max: float = boss.max_health
		check("%s: the platypus starts with %d potions here" % [key, player.potions], player.potions == boss.player_potions and player.max_potions == boss.player_potions and boss.player_potions >= 2)
		var hud: Node = arena.find_child("BossHUD", true, false)
		boss.health = 5.0
		boss._take_damage(10.0)
		check("%s: beaten once, it FALLS (state %d) - no victory yet" % [key, boss.state], boss.state == 10 and won.count == 0)
		check("...untouchable while down", boss.receive_hit(player.hitbox) == "dodged")
		await wait_until(func(): return boss.state != 10, 400)
		check("...and RISES AGAIN: full health (%d/%d)" % [boss.health, boss.max_health], boss.health == boss.max_health and boss.second_phase)
		check("...with 70%% of its first health (%d of %d)" % [boss.max_health, first_max], is_equal_approx(boss.max_health, first_max * 0.7))
		check("...with a new name: '%s'" % boss.display_name, boss.display_name != first_name and boss.display_name.begins_with(first_name))
		check("...shown on the boss bar ('%s', '%s')" % [hud.name_label.text, hud.phase_label.text], hud.visible and hud.name_label.text == boss.display_name and hud.phase_label.text == "SECOND PHASE")
		check("...and new moves (%d combos)" % boss.combos.size(), boss.combos.size() >= boss.second_phase_combos.size() + 1 and boss.second_phase_combos.size() >= 2)
		boss.health = 5.0
		boss._take_damage(10.0)
		await frames(2)
		check("...beaten AGAIN: dead for good -> victory", boss.state == 8 and won.count == 1)
		for n in get_nodes_in_group("fox_shade"):
			n.pop(false)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
