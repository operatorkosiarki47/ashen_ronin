extends "res://tests/test_combat.gd"
## Fights THE STONE RHINO: the unblockable charge, baiting it into a pillar
## (crash -> dazed), deflecting its gore and stomp.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_rhino.gd

const CHARGE := 0
const GORE := 1
const STOMP := 2
var normal_idle: float = 1.0
var home: Vector2


func level_path() -> String:
	return "res://levels/rhino_arena.tscn"

func enemy_node_name() -> String:
	return "StoneRhino"

func prepare_enemy() -> void:
	dummy.can_move = false
	use_combo([[GORE, 0.6]])

func prepare_player() -> void:
	pass


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.ranged_combos = [c]
	dummy.last_combo = []

func reset_position() -> void:
	player.position = dummy.position + Vector2(0, 120)
	player.velocity = Vector2.ZERO

## Hold still, wait for calm, put everyone at (boss_at, player_at).
func reset_fight(boss_at: Vector2 = Vector2.INF, player_offset: Vector2 = Vector2(0, 120)) -> void:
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


func run() -> void:
	home = dummy.position
	var hud: CanvasLayer = dummy.get_parent().get_node("BossHUD")
	reset_position()
	await frames(5)

	# ---------- 1) Stats ----------
	check("rhino: 600 health, 220 posture (the tankiest)", dummy.max_health == 600.0 and dummy.max_posture == 220.0)
	check("boss bar shows '%s'" % hud.name_label.text, hud.name_label.text == "THE STONE RHINO")

	# ---------- 2) CHARGE: unblockable ----------
	use_combo([[CHARGE, 0.8]])
	await reset_fight(home, Vector2(0, 300))
	await wait_until(func(): return dummy.state == 1 and dummy.state_time > 0.6)
	check("CHARGE windup: glowing red (perilous)", dummy.body.color.r > 1.5 and dummy.body.color.r > dummy.body.color.g * 2.5)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2, 300)
	check("charge can NOT be deflected: -35 (health %d)" % player.health, player.health == player.max_health - 35.0)
	check("...in the open it skids to a stop: no crash", dummy.crashes == 0)
	check("...it ran right past you (now %d px below where you stood)" % int(dummy.position.y - (home.y + 300)), dummy.position.y > home.y + 300.0)

	# ---------- 3) Bait it into a PILLAR ----------
	var pillar: Node2D = dummy.get_parent().find_child("Pillar2", true, false)
	await reset_fight(pillar.position + Vector2(0, -440), Vector2(0, 340))   # you: 100 px in front of the pillar
	player.last_move_direction = Vector2.RIGHT
	var hp: float = dummy.health
	dummy.posture = 0.0
	dummy.posture_regen_timer = 99.0
	await wait_until(func(): return dummy.state == 1)
	await wait_until(func(): return dummy.time_until_impact() <= 0.08)
	await tap("dodge")
	await wait_until(func(): return dummy.crashes > 0 or (dummy.state != 1 and dummy.state != 2), 300)
	check("dodge aside in front of a pillar: it CRASHES into it", dummy.crashes == 1)
	check("...you're unhurt (health %d)" % player.health, player.health == player.max_health)
	check("...the crash hurts it: -%d health, +%.0f posture" % [hp - dummy.health, dummy.posture], hp - dummy.health == 20.0 and is_equal_approx(dummy.posture, 55.0))
	check("...DAZED (stagger for %.1f s)" % dummy.stagger_length, dummy.state == 4 and is_equal_approx(dummy.stagger_length, 1.6))
	# Free hits while it's dazed (from the side: the pillar is behind it).
	player.position = dummy.position + Vector2(-110, 0)
	await wait_until(func(): return player.state == 0)
	player.counter_timer = 0.0   # a plain hit (no dodge counter)
	hp = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 0)
	check("hit it while it's dazed: -%d" % (hp - dummy.health), hp - dummy.health == 10.0)
	var dazed_frames := 0
	while dummy.state == 4:
		dazed_frames += 1
		await physics_frame
	check("...dazed a long time (%.1f s total)" % (dazed_frames / 60.0 + 0.3), dazed_frames > 60)

	# ---------- 4) GORE and STOMP: deflectable ----------
	use_combo([[GORE, 0.6]])
	await reset_fight()
	dummy.posture = 0.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("GORE deflected (posture +16 -> %.0f, health %d), staggers it" % [dummy.posture, player.health], is_equal_approx(dummy.posture, 16.0) and player.health == player.max_health and dummy.state == 4)

	use_combo([[STOMP, 0.6]])
	await reset_fight()
	dummy.posture = 0.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("STOMP deflected (posture +24 -> %.0f, health %d)" % [dummy.posture, player.health], is_equal_approx(dummy.posture, 24.0) and player.health == player.max_health)

	use_combo([[STOMP, 0.6]])
	await reset_fight()
	await wait_until(func(): return dummy.state == 3)
	check("STOMP not deflected: -30, hits all around (health %d)" % player.health, player.health == player.max_health - 30.0)

	# ---------- 5) A crash can break its stance -> critical ----------
	use_combo([[CHARGE, 0.8]])
	await reset_fight(pillar.position + Vector2(0, -440), Vector2(0, 340))
	player.last_move_direction = Vector2.RIGHT
	dummy.posture = dummy.max_posture - 10.0
	dummy.posture_regen_timer = 99.0
	await wait_until(func(): return dummy.state == 1)
	await wait_until(func(): return dummy.time_until_impact() <= 0.08)
	await tap("dodge")
	await wait_until(func(): return dummy.state == 5, 300)
	check("crash with low posture: STANCE BROKEN", dummy.state == 5)
	player.position = dummy.position + Vector2(-110, 0)
	await wait_until(func(): return player.state == 0)
	hp = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d (50 x 2.0)" % (hp - dummy.health), hp - dummy.health == 100.0)

	# ---------- 6) Victory ----------
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	use_combo([[GORE, 0.6]])
	await reset_fight()
	dummy.idle_time = 999.0
	dummy.health = 5.0
	player.position = dummy.position + Vector2(-110, 0)
	await frames(2)
	await tap("attack")
	await wait_until(func(): return end_screen.visible, 300)
	check("rhino defeated -> VICTORY: '%s'" % end_screen.subtitle.text.get_slice("\n", 0), end_screen.visible and end_screen.subtitle.text.begins_with("The Stone Rhino has fallen."))
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
