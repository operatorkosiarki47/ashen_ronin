extends "res://tests/test_combat.gd"
## Fights THE HOOK JAILER: the hook pulling you in (unblockable), dodging it
## (he's left open), pillars stopping it, his lash and his 360-degree sweep.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_jailer.gd

const HOOK := 0
const LASH := 1
const SWEEP := 2
const SLAM := 3
var normal_idle: float = 1.0
var home: Vector2


func level_path() -> String:
	return "res://levels/jailer_arena.tscn"

func enemy_node_name() -> String:
	return "HookJailer"

func prepare_enemy() -> void:
	dummy.can_move = false
	use_combo([[LASH, 0.6]])

func prepare_player() -> void:
	pass


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.ranged_combos = [c]
	dummy.last_combo = []

func reset_position() -> void:
	player.position = dummy.position + Vector2(0, 250)
	player.velocity = Vector2.ZERO

func reset_fight(boss_at: Vector2 = Vector2.INF, player_offset: Vector2 = Vector2(0, 250)) -> void:
	dummy.idle_time = 999.0
	await wait_until(func(): return dummy.state == 0 and player.state == 0, 900)
	dummy.position = home if boss_at == Vector2.INF else boss_at
	dummy.velocity = Vector2.ZERO
	player.position = dummy.position + player_offset
	player.velocity = Vector2.ZERO
	player.health = player.max_health
	await frames(2)
	dummy.idle_time = normal_idle
	dummy.state_time = 0.0

## Wait for his next combo to START, then to finish.
func wait_combo() -> void:
	await wait_until(func(): return dummy.state == 1, 300)
	await wait_combo_over()

func wait_combo_over() -> void:
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2, 300)


func run() -> void:
	home = dummy.position
	var hud: CanvasLayer = dummy.get_parent().get_node("BossHUD")
	await frames(5)

	# ---------- 1) Stats ----------
	check("jailer: 400 health, 200 posture", dummy.max_health == 400.0 and dummy.max_posture == 200.0)
	check("boss bar shows '%s'" % hud.name_label.text, hud.name_label.text == "THE HOOK JAILER")

	# ---------- 2) HOOK catches you and drags you in ----------
	use_combo([[HOOK, 0.75], [SLAM, 0.3]])
	await reset_fight(home, Vector2(0, 450))
	dummy.posture = 0.0
	await wait_until(func(): return dummy.state == 1 and dummy.state_time > 0.5)
	check("HOOK windup: glowing red (perilous)", dummy.body.color.r > 0.7 and dummy.body.color.r > dummy.body.color.g * 3.0)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")   # can't deflect the hook
	await wait_until(func(): return dummy.catches > 0, 60)
	check("the hook can NOT be deflected: CAUGHT, -12 (health %d)" % player.health, dummy.catches == 1 and player.health == player.max_health - 12.0)
	await wait_until(func(): return player.state == 0, 60)
	var gap: float = player.position.distance_to(dummy.position)
	check("...and YANKED right up to him (from 450 px to %d px)" % int(gap), gap < 140.0)
	check("...he follows up with a SLAM (move %d)" % dummy.current_move, dummy.state == 1 and dummy.current_move == SLAM)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_combo_over()
	check("...deflect the SLAM (health %d, posture +24 -> %.0f), staggers him" % [player.health, dummy.posture], player.health == player.max_health - 12.0 and is_equal_approx(dummy.posture, 24.0) and dummy.state == 4)

	# ---------- 3) Dodge the hook: it misses, his combo is cut short ----------
	await reset_fight(home, Vector2(0, 450))
	player.last_move_direction = Vector2.RIGHT
	var slammed := false
	await wait_until(func(): return dummy.state == 1)
	await wait_until(func(): return dummy.time_until_impact() <= 0.08)
	await tap("dodge")
	while dummy.state == 1 or dummy.state == 2:
		slammed = slammed or dummy.current_move == SLAM
		await physics_frame
	check("dodge the hook: it MISSES (health %d, caught %d times)" % [player.health, dummy.catches], player.health == player.max_health and dummy.catches == 1)
	check("...no slam follows: he's left open (state %d)" % dummy.state, not slammed and dummy.state == 3)

	# ---------- 4) Pillars stop the hook ----------
	var pillar: Node2D = dummy.get_parent().find_child("Pillar2", true, false)
	await reset_fight(pillar.position + Vector2(0, -250), Vector2(0, 450))   # you: 200 px behind the pillar
	await wait_until(func(): return dummy.state == 2)
	check("hook thrown at a platypus behind a pillar: stops short (%d px)" % int(dummy.hook_reach), dummy.hook_reach < 260.0)
	await wait_combo_over()
	check("...you're safe (health %d)" % player.health, player.health == player.max_health and dummy.catches == 1)

	# ---------- 5) LASH ----------
	use_combo([[LASH, 0.6]])
	await reset_fight()
	await wait_combo()
	await wait_until(func(): return dummy.state == 3 and player.state == 0)
	check("LASH reaches 250 px away: -20 (health %d)" % player.health, player.health == player.max_health - 20.0)
	await reset_fight()
	dummy.posture = 0.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_combo_over()
	check("...deflected (health %d, posture +16 -> %.0f)" % [player.health, dummy.posture], player.health == player.max_health and is_equal_approx(dummy.posture, 16.0))

	# ---------- 6) SWEEP: all around him ----------
	use_combo([[SWEEP, 0.7]])
	await reset_fight(home, Vector2(-180, 0))   # beside him this time
	await wait_combo()
	check("SWEEP hits all around him (you were to his LEFT): -26 (health %d)" % player.health, player.health == player.max_health - 26.0)
	await reset_fight(home, Vector2(-180, 0))
	dummy.posture = 0.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_combo_over()
	check("...deflected, facing him (health %d, posture +20 -> %.0f)" % [player.health, dummy.posture], player.health == player.max_health and is_equal_approx(dummy.posture, 20.0))
	await reset_fight(home, Vector2(0, 300))
	await wait_combo()
	await frames(5)
	check("...out of its reach (300 px > 230): safe (health %d)" % player.health, player.health == player.max_health)

	# ---------- 7) Stance break + critical ----------
	use_combo([[LASH, 0.6]])
	await reset_fight()
	dummy.posture = dummy.max_posture - 1.0
	dummy.posture_regen_timer = 99.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 5, 30)
	check("deflect fills his posture -> STANCE BROKEN", dummy.state == 5)
	player.position = dummy.position + Vector2(-100, 0)
	await wait_until(func(): return player.state == 0)
	var hp: float = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d (50 x 2.2)" % (hp - dummy.health), hp - dummy.health == 110.0)

	# ---------- 8) Victory ----------
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	await reset_fight(home, Vector2(-100, 0))
	dummy.idle_time = 999.0
	dummy.health = 5.0
	await tap("attack")
	await wait_until(func(): return end_screen.visible, 300)
	check("jailer defeated -> VICTORY: '%s'" % end_screen.subtitle.text.get_slice("\n", 0), end_screen.visible and end_screen.subtitle.text.begins_with("The Hook Jailer has fallen."))
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
