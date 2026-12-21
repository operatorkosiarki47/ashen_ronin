extends "res://tests/test_combat.gd"
## Fights THE MIRROR DUELIST and checks his mechanics: his guard parries
## your swings, his riposte, his guard dropping after a combo, and feints.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_duelist.gd

const CUT := 0
const LUNGE := 1
const FEINT := 2
const RIPOSTE := 3
var home: Vector2


func level_path() -> String:
	return "res://levels/duelist_arena.tscn"

func enemy_node_name() -> String:
	return "MirrorDuelist"

func prepare_enemy() -> void:
	dummy.can_move = false
	use_combo([[CUT, 0.6]])
	dummy.riposte_answers = [[[RIPOSTE, 0.45]]]   # a fixed answer (the variety is tested in test_phase2)

func prepare_player() -> void:
	pass


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.last_combo = []


func reset_fight(idle: float = 0.9) -> void:
	player.position = home + Vector2(0, 600)   # out of his reach: he won't attack
	await wait_until(func(): return player.state == 0 and dummy.state == 0)
	dummy.position = home
	dummy.velocity = Vector2.ZERO
	dummy.idle_time = idle
	dummy.state_time = 0.0
	player.health = player.max_health
	reset_position()


func run() -> void:
	home = dummy.position
	var hud: CanvasLayer = dummy.get_parent().get_node("BossHUD")
	reset_position()
	await frames(5)

	# ---------- 1) Stats ----------
	check("duelist: 260 health, 140 posture", dummy.max_health == 260.0 and dummy.max_posture == 140.0)
	check("boss bar shows '%s'" % hud.name_label.text, hud.name_label.text == "THE MIRROR DUELIST")

	# ---------- 2) His guard PARRIES your swing ----------
	await reset_fight(999.0)   # he just stands en garde
	var hp: float = dummy.health
	check("standing still, he's en garde", dummy.is_guarding())
	await tap("attack")
	await wait_until(func(): return dummy.parries > 0, 20)
	await frames(1)
	check("swing into his guard: PARRIED (no damage to him: %d)" % dummy.health, dummy.parries == 1 and dummy.health == hp)
	check("...the platypus staggers back (state %d)" % player.state, player.state == 4)
	check("...and he answers with a RIPOSTE (move %d)" % dummy.current_move, dummy.state == 1 and dummy.current_move == RIPOSTE)
	# Deflect the riposte.
	dummy.posture = 0.0
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("...the riposte can be deflected (health %d, his posture +18 -> %.0f)" % [player.health, dummy.posture], player.health == player.max_health and is_equal_approx(dummy.posture, 18.0))
	check("...deflecting it staggers him", dummy.state == 4)

	# Riposte NOT deflected.
	await reset_fight(999.0)
	await tap("attack")
	await wait_until(func(): return dummy.parries == 2, 20)
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("riposte not deflected: -26 (health %d)" % player.health, player.health == player.max_health - 26.0)

	# ---------- 3) Guard DOWN right after his combo ----------
	await reset_fight()
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 3 or dummy.state == 4)   # recovering / staggered
	await wait_until(func(): return player.state == 0)
	check("after his combo his guard is down", not dummy.is_guarding())
	hp = dummy.health
	var parries_before: int = dummy.parries
	await tap("attack")
	await wait_until(func(): return player.state == 0)
	check("...so your swing HITS (-%d), no parry" % (hp - dummy.health), hp - dummy.health == 10.0 and dummy.parries == parries_before)

	# ---------- 4) FEINT ----------
	use_combo([[FEINT, 0.5], [CUT, 0.3]])
	await reset_fight()
	await wait_until(func(): return dummy.state == 2 and dummy.current_move == FEINT)
	var feint_hit := false
	while dummy.state == 2 and dummy.current_move == FEINT:
		feint_hit = feint_hit or dummy.cut_hitbox.active or dummy.lunge_hitbox.active
		await physics_frame
	check("FEINT: looks like a cut, but no blade comes (health %d)" % player.health, not feint_hit and player.health == player.max_health)
	await wait_until(func(): return dummy.state == 3, 120)
	check("...then the REAL cut lands: -18 (health %d)" % player.health, player.health == player.max_health - 18.0)
	# Deflect timed for the feint: wasted, the real cut still hits.
	await reset_fight()
	await wait_until(func(): return dummy.state == 1 and dummy.current_move == FEINT and dummy.current_windup - dummy.state_time <= 0.05)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 3, 120)
	check("deflect fooled by the feint: the real cut still hits (health %d)" % player.health, player.health == player.max_health - 18.0)

	# ---------- 5) Stance break + critical ----------
	use_combo([[CUT, 0.6]])
	await reset_fight()
	dummy.posture = dummy.max_posture - 1.0
	dummy.posture_regen_timer = 99.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 5, 30)
	check("deflect fills his posture -> STANCE BROKEN", dummy.state == 5)
	await wait_until(func(): return player.state == 0)
	hp = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d (50 x 1.5)" % (hp - dummy.health), hp - dummy.health == 75.0)

	# ---------- 6) Victory ----------
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	await reset_fight()
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 3 or dummy.state == 4)
	await wait_until(func(): return player.state == 0)
	dummy.health = 5.0
	await tap("attack")
	await wait_until(func(): return end_screen.visible, 300)
	check("duelist defeated -> VICTORY: '%s'" % end_screen.subtitle.text.get_slice("\n", 0), end_screen.visible and end_screen.subtitle.text.begins_with("The Mirror Duelist has fallen."))
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
