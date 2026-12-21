extends "res://tests/test_combat.gd"
## Fights THE WIND ARCHER in his arena and checks each mechanic.
## Reuses the setup and helpers from test_combat.gd ("dummy" = the archer here).
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_archer.gd

const SHOT := 0
const SPREAD := 1
const POWER := 2
const KICK := 3
const LEAP := 9
var normal_idle: float = 0.8  # the archer's pause between attacks during a scenario


func level_path() -> String:
	return "res://levels/archer_arena.tscn"

func enemy_node_name() -> String:
	return "WindArcher"

func prepare_enemy() -> void:
	dummy.can_move = false   # exact distances; footwork is checked separately
	dummy.can_leap = false
	use_combo([[SHOT, 0.6]])

func prepare_player() -> void:
	pass  # real boss fight


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.last_combo = []

## The archer fights from range: stand 300 px below him.
func reset_position() -> void:
	player.position = dummy.position + Vector2(0, 300)
	player.velocity = Vector2.ZERO

func arrows() -> Array:
	return get_nodes_in_group("arrow")

## Wait for the archer's next shot to be `before` seconds from reaching us.
func wait_for_arrow(before: float) -> void:
	await wait_until(func(): return dummy.state == 1)
	await wait_until(func(): return dummy.time_until_impact() <= before)

## Wait until every arrow has landed somewhere and the archer is done.
func wait_for_swing_to_end() -> void:
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2 and arrows().is_empty())
	await frames(2)

## Between scenarios: tell him to HOLD FIRE until everything is calm,
## otherwise he'd keep shooting (he barely ever stops!).
func reset_fight() -> void:
	dummy.idle_time = 999.0
	await wait_for_swing_to_end()
	await wait_until(func(): return player.state == 0 and (dummy.state == 0 or dummy.state == 3 or dummy.state == 4))
	await wait_until(func(): return dummy.state == 0)
	player.health = player.max_health
	reset_position()
	dummy.idle_time = normal_idle
	dummy.state_time = 0.0


func run() -> void:
	var hud: CanvasLayer = dummy.get_parent().get_node("BossHUD")
	var home: Vector2 = dummy.position
	reset_position()
	await frames(5)

	# ---------- 1) Stats ----------
	check("archer: 240 health, 120 posture (lighter than the Warden's 400/200)", dummy.max_health == 240.0 and dummy.max_posture == 120.0)
	check("boss bar shows his name: '%s'" % hud.name_label.text, hud.name_label.text == "THE WIND ARCHER")

	# ---------- 2) Shooting ----------
	await wait_until(func(): return dummy.state == 1 and dummy.state_time > 0.3)
	check("drawing the bow: arrow nocked, string pulled back", dummy.nocked_arrow.visible and dummy.nocked_arrow.position.x < 0.0)
	await wait_until(func(): return arrows().size() > 0)
	var a = arrows()[0]
	var start_dist: float = a.global_position.distance_to(player.global_position)
	await frames(10)
	check("release: an arrow flies toward the platypus", is_instance_valid(a) and a.global_position.distance_to(player.global_position) < start_dist - 50.0)
	await wait_for_swing_to_end()
	check("arrow NOT deflected: -15 health (%d)" % player.health, player.health == player.max_health - 15.0)

	# ---------- 3) Deflecting arrows ----------
	await reset_fight()
	dummy.posture = 0.0
	await wait_for_arrow(0.07)
	await tap("deflect")
	await frames(3)
	var bounced: bool = arrows().size() > 0 and not arrows()[0].flying
	await wait_for_swing_to_end()
	check("arrow DEFLECTED: no damage (health %d)" % player.health, player.health == player.max_health)
	check("...it bounces off, harmless", bounced)
	check("...archer loses posture: +15 (%.0f)" % dummy.posture, is_equal_approx(dummy.posture, 15.0))

	# ---------- 4) Dodging arrows ----------
	await reset_fight()
	player.last_move_direction = Vector2.RIGHT
	await wait_for_arrow(0.08)
	await tap("dodge")
	await frames(20)
	var flew_past: bool = arrows().size() > 0 and arrows()[0].global_position.y > player.global_position.y
	check("arrow DODGED: no damage, it flies right past (health %d)" % player.health, player.health == player.max_health and flew_past)

	# ---------- 5) Pillars block arrows ----------
	await reset_fight()
	var pillar: Node2D = dummy.get_parent().find_child("Pillar2", true, false)
	dummy.position = pillar.position + Vector2(0, -220)
	player.position = pillar.position + Vector2(0, 220)
	await wait_until(func(): return arrows().size() > 0)
	await frames(50)
	check("arrow shot at a platypus behind a pillar: blocked (health %d)" % player.health, player.health == player.max_health)
	dummy.position = home
	await wait_for_swing_to_end()

	# ---------- 6) Power shot ----------
	use_combo([[POWER, 0.8]])
	await reset_fight()
	await wait_until(func(): return arrows().size() > 0)
	var p = arrows()[0]
	check("POWER shot: big glowing arrow, fast (%.0f px/s vs 650)" % p.velocity.length(), p.power and p.velocity.length() > 1000.0)
	await wait_for_swing_to_end()
	check("...hits hard: -30 (health %d)" % player.health, player.health == player.max_health - 30.0)
	await reset_fight()
	dummy.posture = 0.0
	await wait_for_arrow(0.07)
	await tap("deflect")
	await wait_for_swing_to_end()
	check("...deflecting it costs him 30 posture (%.0f)" % dummy.posture, is_equal_approx(dummy.posture, 30.0) and player.health == player.max_health)

	# ---------- 7) Spread ----------
	use_combo([[SPREAD, 0.6]])
	await reset_fight()
	await wait_until(func(): return arrows().size() > 0)
	await frames(1)
	check("SPREAD: a fan of 3 arrows (%d)" % arrows().size(), arrows().size() == 3)
	await wait_for_swing_to_end()

	# ---------- 8) Combo rhythm ----------
	use_combo([[SHOT, 0.6], [SHOT, 0.25], [SHOT, 0.25]])
	await reset_fight()
	var shots := []
	var seen: int = dummy.arrows_fired
	await wait_until(func(): return dummy.state == 1)
	while dummy.state == 1 or dummy.state == 2:
		var n: int = dummy.arrows_fired
		if n > seen:
			shots.append(Engine.get_physics_frames())
		seen = n
		player.health = player.max_health
		await physics_frame
	var g: Array = gaps(shots)
	check("Volley: 3 arrows, %s frames apart (expect ~[24, 24] = 0.15 + 0.25 s)" % str(g), shots.size() == 3 and g.size() == 2 and absi(g[0] - 24) <= 2 and absi(g[1] - 24) <= 2)
	await wait_for_swing_to_end()

	# ---------- 9) Footwork: keeps his distance ----------
	use_combo([[SHOT, 0.6]])
	normal_idle = 99.0   # just walking, no shooting
	dummy.can_move = true
	await reset_fight()
	var before_y: float = dummy.position.y
	Input.action_press("move_up")
	await frames(60)
	Input.action_release("move_up")
	check("walk toward him: he BACKS OFF (moved %d px away)" % (before_y - dummy.position.y), before_y - dummy.position.y > 80.0)

	# Leap away when rushed.
	dummy.can_leap = true
	dummy.make_space_chance = 1.0   # always springs away (knife fighting: test_phase2)
	dummy.leap_cooldown_timer = 0.0
	dummy.position = home
	player.position = home + Vector2(0, 150)
	var leapt: bool = await wait_until(func(): return dummy.state == LEAP, 30)
	check("rush him: he LEAPS away", leapt)
	check("...untouchable mid-leap", dummy.receive_hit(player.hitbox) == "dodged")
	await wait_until(func(): return dummy.state != LEAP)
	var gap_after: float = dummy.position.distance_to(player.position)
	check("...lands far away (%d px from you)" % gap_after, gap_after > 300.0)

	# Cornered while the leap recharges: KICK.
	dummy.melee_combos = [dummy.kick_combo]   # just the kick here
	dummy.can_move = false
	dummy.can_leap = false
	normal_idle = 0.8
	dummy.idle_time = 0.8
	dummy.position = home
	dummy.velocity = Vector2.ZERO  # (teleporting doesn't cancel his leftover leap speed)
	await reset_fight()  # calm moment first (no arrow in the air)
	player.position = home + Vector2(0, 100)
	dummy.posture = 0.0
	await wait_until(func(): return dummy.state == 1)
	check("cornered, no leap ready: he KICKS (move %d)" % dummy.current_move, dummy.current_move == KICK)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("...the kick can be deflected (posture +20 -> %.0f, health %d)" % [dummy.posture, player.health], is_equal_approx(dummy.posture, 20.0) and player.health == player.max_health)

	# ---------- 10) Stance break + critical ----------
	await reset_fight()
	dummy.posture = dummy.max_posture - 1.0
	dummy.posture_regen_timer = 99.0
	await wait_for_arrow(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 5, 30)
	check("deflected arrow fills his posture -> STANCE BROKEN", dummy.state == 5)
	player.position = dummy.position + Vector2(0, 90)  # run up to him
	await wait_until(func(): return player.state == 0)
	var hp: float = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d health" % (hp - dummy.health), hp - dummy.health == 70.0)   # 50 x 1.4
	await wait_for_swing_to_end()

	# ---------- 11) Phase 2 ----------
	dummy.health = 130.0
	await wait_until(func(): return dummy.state == 0 or dummy.state == 3)
	player.position = dummy.position + Vector2(0, 90)
	await tap("attack")
	await frames(10)
	player.position = dummy.position + Vector2(0, 300)
	var raged: bool = await wait_until(func(): return dummy.state == 7, 200)
	check("below half health -> ENRAGED (barrage unlocked: %d arrows)" % dummy.enraged_combos[0].size(), raged and dummy.enraged and dummy.enraged_combos[0].size() == 5)
	dummy.enraged_combos = []
	await wait_until(func(): return dummy.state == 1)
	check("enraged: draws faster (%.3f s = 0.6 x 0.75)" % dummy.current_windup, is_equal_approx(dummy.current_windup, 0.45))
	await wait_for_swing_to_end()

	# ---------- 12) Victory ----------
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	await reset_fight()
	dummy.health = 5.0
	player.position = dummy.position + Vector2(0, 90)
	await tap("attack")
	await wait_until(func(): return dummy.state == 8, 60)
	await wait_until(func(): return end_screen.visible, 240)
	check("archer defeated -> VICTORY: '%s'" % end_screen.subtitle.text.get_slice("\n", 0), end_screen.visible and end_screen.title.text == "VICTORY" and end_screen.subtitle.text.begins_with("The Wind Archer has fallen."))
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
