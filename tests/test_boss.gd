extends "res://tests/test_combat.gd"
## Fights the IRON WARDEN in the real boss arena and checks each mechanic.
## Reuses the setup and helpers from test_combat.gd ("dummy" = the boss here).
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_boss.gd

const SLASH := 0
const SLAM := 1
const THRUST := 2
var boss_home: Vector2


func level_path() -> String:
	return "res://levels/warden_arena.tscn"

func enemy_node_name() -> String:
	return "IronWarden"

func prepare_enemy() -> void:
	dummy.can_move = false     # exact timings; movement is checked separately
	dummy.thrust_range = 0.0   # no ranged lunges unless a scenario turns them on
	use_combo([[SLASH, 0.6]])

func prepare_player() -> void:
	pass  # real boss fight: no respawning


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.last_combo = []


## Put everyone back and wait for a calm moment.
func reset_fight() -> void:
	player.position = dummy.position + Vector2(0, 600)  # wait out of reach
	await wait_until(func(): return player.state == 0)
	player.position = dummy.position + Vector2(0, 600)
	await wait_until(func(): return dummy.state == 0)
	dummy.position = boss_home
	dummy.velocity = Vector2.ZERO
	player.health = player.max_health
	reset_position()


func run() -> void:
	boss_home = dummy.position
	var hud: CanvasLayer = dummy.get_parent().get_node("BossHUD")
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	var results := []
	for hb in [dummy.slash_hitbox, dummy.slam_hitbox, dummy.thrust_hitbox]:
		hb.hit_landed.connect(func(_t, r): results.append(r))
	reset_position()
	await frames(5)

	# ---------- 1) TANKY ----------
	check("boss: 600 health, 200 posture (dummy had 100/100)", dummy.max_health == 600.0 and dummy.max_posture == 200.0)
	check("boss HUD on screen", hud.visible)
	var hp: float = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 0)
	await frames(2)
	check("your hit: -10 health, only +4 posture (half of normal 8) -> %d / %.0f" % [hp - dummy.health, dummy.posture], hp - dummy.health == 10.0 and is_equal_approx(dummy.posture, 4.0))
	dummy.posture = 0.0

	# ---------- 2) SLASH: deflectable ----------
	await reset_fight()
	results.clear()
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("SLASH deflected: %s, no damage (health %d)" % [str(results), player.health], results == ["deflected"] and player.health == player.max_health)
	check("...boss posture +14 (%.0f), last hit deflected -> staggered" % dummy.posture, is_equal_approx(dummy.posture, 14.0) and dummy.state == 4)

	await reset_fight()
	results.clear()
	await wait_for_dummy_swing(0.0)
	await wait_for_swing_to_end()
	check("SLASH not deflected: -25 health (%d)" % player.health, results == ["hit"] and player.health == player.max_health - 25.0)

	# ---------- 3) SLAM: deflectable, heavier ----------
	use_combo([[SLAM, 0.6]])
	await reset_fight()
	dummy.posture = 0.0
	results.clear()
	var raised := false
	await wait_until(func(): return dummy.state == 1)
	await wait_until(func(): return dummy.state_time > 0.4)
	raised = dummy.weapon_pivot.scale.x < 0.5 and dummy.visual.scale.y > 1.05
	check("SLAM windup: weapon raised overhead, boss rears up", raised)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("SLAM deflected: %s, posture +22 (%.0f)" % [str(results), dummy.posture], results == ["deflected"] and is_equal_approx(dummy.posture, 22.0))

	await reset_fight()
	results.clear()
	await wait_for_dummy_swing(0.0)
	await wait_for_swing_to_end()
	check("SLAM not deflected: -35 health (%d)" % player.health, results == ["hit"] and player.health == player.max_health - 35.0)

	# ---------- 4) THRUST: unblockable, must dodge ----------
	use_combo([[THRUST, 0.6]])
	await reset_fight()
	results.clear()
	await wait_until(func(): return dummy.state == 1 and dummy.state_time > 0.45)
	check("THRUST windup: red warning, blade drawn back", dummy.body.color.r > 1.2 and dummy.body.color.r > dummy.body.color.g * 1.8 and dummy.weapon_pivot.position.x < -5.0)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("THRUST can NOT be deflected: %s, -40 health (%d)" % [str(results), player.health], results == ["hit"] and player.health == player.max_health - 40.0)

	await reset_fight()
	results.clear()
	player.last_move_direction = Vector2.RIGHT
	await wait_for_dummy_swing(0.08)
	await tap("dodge")
	await wait_for_swing_to_end()
	# Dodging sideways either slips THROUGH the blade (invincible: "dodged") or
	# fully out of its narrow path (it misses: no result). Either way: unhurt.
	check("THRUST dodged: %s, no damage (health %d)" % [str(results), player.health], (results == ["dodged"] or results.is_empty()) and player.health == player.max_health)

	dummy.can_move = true
	await reset_fight()
	player.position = dummy.position + Vector2(300, 0)  # out of the way, to its right
	var start_x: float = dummy.position.x
	await wait_until(func(): return dummy.state == 2 and dummy.current_move == THRUST)
	await wait_until(func(): return dummy.state != 2)
	check("THRUST dashes across the arena (moved %d px)" % (dummy.position.x - start_x), dummy.position.x - start_x > 150.0)
	dummy.can_move = false

	# ---------- 5) Far away -> lunging thrust ----------
	dummy.thrust_range = 460.0
	dummy.ranged_combos = [[[THRUST, 0.8], [SLASH, 0.35]]]
	await reset_fight()
	player.position = dummy.position + Vector2(0, 350)  # beyond melee range (190)
	await wait_until(func(): return dummy.state == 1)
	check("player far away -> boss opens with a THRUST (move %d)" % dummy.current_move, dummy.current_move == THRUST)
	dummy.thrust_range = 0.0
	player.position = dummy.position + Vector2(0, 600)
	await wait_until(func(): return dummy.state == 0)

	# ---------- 6) A real combo: "Cleave" = slash, slash, SLAM ----------
	use_combo([[SLASH, 0.7], [SLASH, 0.3], [SLAM, 0.65]])
	await reset_fight()
	var moves := []
	var swings := []
	await wait_until(func(): return dummy.state == 1)
	while dummy.state == 1 or dummy.state == 2:
		if dummy.state == 1 and (moves.size() == 0 or dummy.combo_index != moves.size() - 1):
			moves.append(dummy.current_move)
			swings.append(Engine.get_physics_frames())
		player.health = player.max_health  # just watching: keep the platypus alive
		await physics_frame
	check("Cleave combo plays slash, slash, slam: %s" % str(moves), moves == [SLASH, SLASH, SLAM])
	var g: Array = gaps(swings)
	# windup starts are (prev windup + prev strike) apart: 0.7+0.22=0.92 s (55 f), 0.3+0.22=0.52 s (31 f)
	check("...with its rhythm: windup gaps %s frames (expect ~[55, 31])" % str(g), g.size() == 2 and absi(g[0] - 55) <= 2 and absi(g[1] - 31) <= 2)

	# ---------- 7) Stance break + critical = 2.5x damage ----------
	use_combo([[SLASH, 0.6]])
	await reset_fight()
	dummy.posture = 190.0
	dummy.posture_regen_timer = 99.0  # no draining while we wait
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 5, 30)
	check("deflect fills the last posture -> STANCE BROKEN", dummy.state == 5)
	await wait_until(func(): return player.state == 0)
	hp = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d health (expect 50 x 2.5 = 125)" % (hp - dummy.health), hp - dummy.health == 125.0)

	# ---------- 8) Phase 2: ENRAGED at half health ----------
	await reset_fight()
	dummy.health = 205.0
	await tap("attack")
	await wait_until(func(): return dummy.state == 7, 120)
	check("below half health -> ENRAGE roar (state %d)" % dummy.state, dummy.state == 7 and dummy.enraged)
	await wait_until(func(): return dummy.state == 1)
	check("enraged: windups x0.78 (%.3f s = 0.6 or 0.5 x 0.78)" % dummy.current_windup, is_equal_approx(dummy.current_windup, 0.6 * 0.78) or is_equal_approx(dummy.current_windup, 0.5 * 0.78))
	check("enraged: Fury combo unlocked (%d hits)" % dummy.enraged_combos[0].size(), dummy.enraged_combos[0].size() == 5)
	dummy.enraged_combos = []
	player.position = dummy.position + Vector2(0, 600)  # step out of reach of the rest of this combo
	await wait_for_swing_to_end()

	# ---------- 9) Victory ----------
	await reset_fight()
	dummy.health = 5.0
	await tap("attack")
	await wait_until(func(): return dummy.state == 8, 60)
	check("boss health 0 -> DEFEATED", dummy.state == 8 and not dummy.is_in_group("enemy"))
	await wait_until(func(): return end_screen.visible, 240)
	check("VICTORY screen shows (\"%s\"), game paused" % end_screen.title.text, end_screen.visible and end_screen.title.text == "VICTORY" and paused)
	check("boss HUD hidden", not hud.visible)
	paused = false
	end_screen.visible = false

	# ---------- 10) Death ----------
	# (Same arena, so first tell it a NEW fight starts: after a victory,
	# dying no longer shows YOU DIED - the first ending counts.)
	dummy.get_parent().fight_over = false
	player._take_damage(500.0, Vector2.DOWN)
	check("player health 0 -> DEAD (no more respawning)", player.state == 6 and player.health == 0.0)
	await wait_until(func(): return end_screen.visible, 240)
	check("YOU DIED screen shows (\"%s\")" % end_screen.title.text, end_screen.visible and end_screen.title.text == "YOU DIED")
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
