extends "res://tests/test_combat.gd"
## Fights THE VEILED FOX: vanishing (untouchable), reappearing BEHIND you,
## why you must turn to deflect, his flurry and his throwing knives.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_fox.gd

const SLASH := 0
const VANISH := 1
const KNIVES := 2
var normal_idle: float = 0.8
var home: Vector2
var look: Vector2 = Vector2.ZERO   # ZERO = aim at the fox; otherwise look this way


func level_path() -> String:
	return "res://levels/fox_arena.tscn"

func enemy_node_name() -> String:
	return "VeiledFox"

func prepare_enemy() -> void:
	dummy.can_move = false
	use_combo([[SLASH, 0.6]])
	dummy.decoy_chance = 0.0   # (decoys and clones are tested in test_new_moves and test_phase2)
	dummy.enraged_decoy_chance = 0.0

func prepare_player() -> void:
	pass


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.last_combo = []

func knives() -> Array:
	return get_nodes_in_group("arrow")

func reset_fight(player_offset: Vector2 = Vector2(0, 100)) -> void:
	dummy.idle_time = 999.0
	await wait_until(func(): return dummy.state == 0 and player.state == 0 and knives().is_empty(), 900)
	dummy.position = home
	dummy.velocity = Vector2.ZERO
	player.position = home + player_offset
	player.velocity = Vector2.ZERO
	player.health = player.max_health
	await frames(2)
	dummy.idle_time = normal_idle
	dummy.state_time = 0.0


func run() -> void:
	home = dummy.position
	var hud: CanvasLayer = dummy.get_parent().get_node("BossHUD")
	# Our own fake mouse: aim at the fox, or look in a fixed direction.
	player.fake_mouse = func() -> Vector2:
		if look == Vector2.ZERO:
			return dummy.get_node("AimPivot").global_position
		return player.global_position + look * 300.0
	reset_position()
	await frames(5)

	# ---------- 1) Stats ----------
	check("fox: 330 health, 130 posture (fragile)", dummy.max_health == 330.0 and dummy.max_posture == 130.0)
	check("boss bar shows '%s'" % hud.name_label.text, hud.name_label.text == "THE VEILED FOX")

	# ---------- 2) VANISH and reappear BEHIND you ----------
	use_combo([[VANISH, 0.4], [SLASH, 0.4]])
	look = Vector2.RIGHT       # the platypus stands above the fox, looking RIGHT (not at him)
	await reset_fight(Vector2(0, -100))
	await wait_until(func(): return dummy.vanished)
	await frames(2)
	check("VANISH: he's gone (invisible)", dummy.visual.modulate.a < 0.05 and not dummy.aim_pivot.visible)
	check("...and untouchable", dummy.receive_hit(player.hitbox) == "dodged")
	var before: Vector2 = dummy.position
	await wait_until(func(): return not dummy.vanished)
	var offset: Vector2 = dummy.position - player.position
	check("...reappears BEHIND you (%s from you; you look right)" % str(offset.round()), offset.x < -60.0 and absf(offset.y) < 30.0)   # close enough that his blade reaches you
	check("...far from where he vanished (%d px)" % int(before.distance_to(dummy.position)), before.distance_to(dummy.position) > 100.0)
	# Deflect WITHOUT turning around: fails.
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 3, 120)
	check("deflect while looking AWAY from him: fails, -16 (health %d)" % player.health, player.health == player.max_health - 16.0)

	# Turn to face him, then deflect: works.
	look = Vector2.RIGHT
	await reset_fight(Vector2(0, -100))
	dummy.posture = 0.0
	await wait_until(func(): return dummy.vanished)
	look = Vector2.RIGHT
	await wait_until(func(): return not dummy.vanished)
	look = Vector2.ZERO        # TURN AROUND: aim at him
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2, 120)
	check("TURN to face him and deflect: works (health %d, posture +13 -> %.0f)" % [player.health, dummy.posture], player.health == player.max_health and is_equal_approx(dummy.posture, 13.0))

	# ---------- 3) Flurry ----------
	use_combo([[SLASH, 0.5], [SLASH, 0.2], [SLASH, 0.2], [SLASH, 0.2]])
	look = Vector2.ZERO
	await reset_fight()
	dummy.posture = 0.0
	dummy.posture_regen_timer = 99.0
	for k in 4:
		await deflect_hit(k)
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2, 120)
	check("FLURRY: all 4 cuts deflected (health %d, posture %.0f = 4 x 13), staggered" % [player.health, dummy.posture], player.health == player.max_health and is_equal_approx(dummy.posture, 52.0) and dummy.state == 4)

	# ---------- 4) Throwing knives ----------
	use_combo([[KNIVES, 0.5]])
	dummy.throw_combo = [[KNIVES, 0.5]]
	dummy.ambush_chance = 0.0   # far away: always throw (no random vanish)
	await reset_fight(Vector2(0, 300))
	await wait_until(func(): return knives().size() > 0)
	await frames(1)
	check("KNIVES: a fan of 3 (%d)" % knives().size(), knives().size() == 3)
	dummy.idle_time = 999.0   # one volley only (missed knives stick in the wall a while)
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2 and knives().is_empty(), 300)
	check("...not deflected: the middle one hits, -12 (health %d)" % player.health, player.health == player.max_health - 12.0)
	await reset_fight(Vector2(0, 300))
	dummy.posture = 0.0
	await wait_until(func(): return dummy.state == 1)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return knives().is_empty(), 300)
	check("...deflected: no damage (health %d), +7 posture (%.0f)" % [player.health, dummy.posture], player.health == player.max_health and is_equal_approx(dummy.posture, 7.0))

	# ---------- 5) Stance break + critical ----------
	use_combo([[SLASH, 0.6]])
	await reset_fight()
	dummy.posture = dummy.max_posture - 1.0
	dummy.posture_regen_timer = 99.0
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 5, 30)
	check("deflect fills his posture -> STANCE BROKEN", dummy.state == 5)
	await wait_until(func(): return player.state == 0)
	var hp: float = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d (50 x 1.5)" % (hp - dummy.health), hp - dummy.health == 75.0)

	# ---------- 6) Victory ----------
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	await reset_fight()
	dummy.idle_time = 999.0
	dummy.health = 5.0
	await tap("attack")
	await wait_until(func(): return end_screen.visible, 300)
	check("fox defeated -> VICTORY: '%s'" % end_screen.subtitle.text.get_slice("\n", 0), end_screen.visible and end_screen.subtitle.text.begins_with("The Veiled Fox has fallen."))
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
