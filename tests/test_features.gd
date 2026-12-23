extends "res://tests/test_combat.gd"
## The secret boss and the newer systems: THE HOLLOW RONIN, the PERIL sign,
## signature tells, the parry streak (knives), the dodge counter, modifiers,
## achievements, the secret card and the full fatality.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_features.gd

const PIERCE := 4
const KNIVES := 6
var home: Vector2
var run_node: Node


func level_path() -> String:
	return "res://levels/ronin_arena.tscn"

func enemy_node_name() -> String:
	return "HollowRonin"

func prepare_enemy() -> void:
	dummy.can_move = false
	dummy.idle_time = 999.0
	run_node = root.get_node("Run")

func prepare_player() -> void:
	pass


func far_away() -> void:
	player.position = home + Vector2(0, 600)
	player.velocity = Vector2.ZERO


func run() -> void:
	home = dummy.position
	var arena: Node = dummy.get_parent()
	var progress: Node = root.get_node("Progress")
	var menu_script: GDScript = load("res://ui/main_menu.gd")
	far_away()
	await frames(5)

	# ---------- 1) The Hollow Ronin ----------
	check("the secret boss is THE HOLLOW RONIN", dummy.display_name == "THE HOLLOW RONIN")
	check("he has his own theme", load("res://effects/music_composer.gd").THEMES.has("ronin"))
	check("he's kept off the ladder (11 bosses)", menu_script.boss_count() == 11)
	check("his Reckoning trials exist", load("res://ui/qte.gd").SETS.has("ronin"))
	check("not beaten everything on hard yet", not menu_script.secret_unlocked())

	# ---------- 2) The PERIL sign on an unblockable move ----------
	var perils: int = dummy.perils_shown
	dummy._start_combo([[PIERCE, 0.6]])
	await frames(3)
	check("red pierce: the PERIL sign appears", dummy.perils_shown == perils + 1)
	var sign_found := false
	for c in dummy.get_children():
		if c.get_script() == load("res://effects/peril_sign.gd"):
			sign_found = true
	check("...drawn over his head", sign_found)
	await wait_until(func(): return dummy.state == 0, 300)

	# ---------- 3) His signature tell and his knives ----------
	var tells: int = dummy.signatures_shown
	var before: int = arena.get_child_count()
	dummy._start_combo([[KNIVES, 0.4]])
	await frames(3)
	check("knives: his signature tell plays", dummy.signatures_shown == tells + 1)
	await wait_until(func(): return dummy.state != 1, 120)
	await frames(2)
	check("...and a fan of 3 knives flies (%d new nodes)" % (arena.get_child_count() - before), arena.get_child_count() - before >= 3)
	await wait_until(func(): return dummy.state == 0, 300)

	# ---------- 4) Parry streak: knives back ----------
	player.knives = 0
	player.parry_streak = 0
	for i in 4:
		player._add_to_streak()
	check("4 deflects in a row: +1 knife", player.knives == 1)
	for i in 4:
		player._add_to_streak()
	check("8 in a row: another knife", player.knives == 2)
	player.parry_streak = 11
	player._add_to_streak()
	check("12 in a row: +2 knives", player.knives == 4)
	player.knives = player.max_knives
	player.parry_streak = 15
	player._add_to_streak()
	check("never more than the sheath holds", player.knives == player.max_knives)
	player._break_streak()
	check("a hit breaks the streak", player.parry_streak == 0)

	# ---------- 5) The dodge counter ----------
	player._perfect_dodge(dummy.cut_hitbox)
	check("perfect dodge: the counter window opens", player.counter_timer > 0.0)
	check("...with its ring at your feet", player._counter_aura != null)
	player._begin_counter_swing()
	check("a swing in the window is a heavy counter", player.counter_swing and player.hitbox.damage > player.attack_damage * 2.0)
	player.counter_swing = false
	player.hitbox.damage = player.attack_damage
	player.hitbox.posture_damage = player.attack_posture_damage

	# ---------- 6) Modifiers ----------
	run_node.modifiers = []
	run_node.toggle_mod("no_potions", true)
	run_node.toggle_mod("one_hit", true)
	check("two modifiers: their rank bonus adds up", run_node.mod_bonus() == 30)
	check("...and not ASHEN DEATH", not run_node.is_ultimate())
	run_node.set_ultimate(true)
	check("ASHEN DEATH turns every modifier on", run_node.is_ultimate() and run_node.modifiers.size() == run_node.MODIFIERS.size())
	check("...with its own extra bonus (%d)" % run_node.mod_bonus(), run_node.mod_bonus() > 30)
	var hp_scale: float = player.damage_taken_scale
	var posture: float = dummy.max_posture
	arena._apply_modifiers()
	check("modifiers skip a boss you haven't slain yet", player.damage_taken_scale < 1000.0)
	progress.mark_defeated(arena.scene_file_path)
	arena._apply_modifiers()
	progress.defeated.erase(arena.scene_file_path)
	check("one-hit death: any hit kills", player.damage_taken_scale >= 1000.0)
	check("no potions, empty sheath", player.potions == 0 and player.knives == 0)
	check("iron stance: twice the posture", is_equal_approx(dummy.max_posture, posture * 2.0))
	# undo
	run_node.set_ultimate(false)
	run_node.modifiers = []
	player.damage_taken_scale = hp_scale
	dummy.max_posture = posture
	dummy.windup_scale = 1.0
	player.max_knives = 5
	player.knives = 5
	player.max_potions = 3
	player.potions = 3

	# ---------- 7) Achievements ----------
	var list: Array = load("res://effects/achievements.gd").LIST
	check("38 achievements", list.size() == 38)
	check("a new one unlocks", progress.unlock("first_blood"))
	check("...only once", not progress.unlock("first_blood"))
	for a in list:
		if a[0] != "legend":
			progress.unlock(a[0])
	check("all of them: ASHEN LEGEND unlocks itself", progress.has_achievement("legend"))
	await frames(3)
	progress.unlocked.clear()

	# ---------- 8) The fatality ----------
	# (finishers are off in tests: switch them on the way the arena does)
	run_node.finishers_enabled = true
	dummy.awaits_fatality = true
	dummy.finish_him.connect(arena._on_finish_him)
	var fell_for_good := [false]
	dummy.defeated.connect(func(): fell_for_good[0] = true)
	dummy.health = 0.0
	dummy._die()
	await frames(3)
	check("beaten: he kneels (no death yet)", dummy.dazed and not fell_for_good[0])
	check("FINISH HIM is waiting", arena.fatality_pending and arena._finisher != null)
	player.position = dummy.position + Vector2(0, 120)
	arena._start_fatality()
	await wait_until(func(): return fell_for_good[0], 2400)
	check("the fatality plays out and ends the fight", fell_for_good[0])
	check("he's gone from the fight", not dummy.is_in_group("enemy"))
	await frames(60)
	check("time runs normally again", is_equal_approx(Engine.time_scale, 1.0))
	check("the hero can be hit again after", player.mikiri_timer < 1.0)

	# ---------- 9) The mind: style reading, footwork, memory ----------
	var BossMindScript = load("res://enemies/boss_mind.gd")
	var m = BossMindScript.new(dummy)
	m.blows_seen = 10
	m.deflects = 0.9
	var red_combo: Array = [[PIERCE, 0.5]]
	var plain_combo: Array = [[0, 0.5]]
	check("a deflector faces more red moves (%.2f vs %.2f)" % [m._style_bias(red_combo), m._style_bias(plain_combo)], m._style_bias(red_combo) > m._style_bias(plain_combo) * 1.5)
	m.deflects = 0.0
	m.dodges = 0.8
	var long_combo: Array = [[0, 0.5], [0, 0.25], [0, 0.25], [0, 0.25]]
	check("a dodger faces longer, faster strings", m._style_bias(long_combo) > m._style_bias(plain_combo))
	m.player = player
	m.tactics["lead"] = true
	player.velocity = Vector2(200, 0)
	check("reads footwork: aims ahead of a moving player", m.aim_lead().x > 20.0)
	player.velocity = Vector2.ZERO
	var m2 = BossMindScript.new(dummy)
	m2.restore(m.to_state())
	check("what it learned survives between fights", m2.has("lead") and is_equal_approx(m2.dodges, 0.8) and m2.blows_seen == 10 and m2.familiarity() >= 1)

	print("DONE  %d failure(s)" % failures)
	quit(failures)
