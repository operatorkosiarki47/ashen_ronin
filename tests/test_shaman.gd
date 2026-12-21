extends "res://tests/test_combat.gd"
## Fights THE STORM SHAMAN: orbs (and reflecting them back at him),
## lightning circles (unblockable: step out or dodge), his storm, his staff.
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_shaman.gd

const ORB := 0
const TWIN := 1
const LIGHTNING := 2
const STORM := 3
const STAFF := 4
var normal_idle: float = 0.9


func level_path() -> String:
	return "res://levels/shaman_arena.tscn"

func enemy_node_name() -> String:
	return "StormShaman"

func prepare_enemy() -> void:
	dummy.can_move = false
	use_combo([[ORB, 0.6]])
	dummy.blink_chance = 0.0   # crowded, he always swats (blinking is tested in test_new_moves)
	dummy.nova_chance = 0.0    # (the static burst and the orb rally are tested in test_phase2)
	dummy.return_chance = 0.0

func prepare_player() -> void:
	pass


func use_combo(c: Array) -> void:
	dummy.combos = [c]
	dummy.last_combo = []

## He fights from range: stand 300 px below him.
func reset_position() -> void:
	player.position = dummy.position + Vector2(0, 300)
	player.velocity = Vector2.ZERO

func magic() -> Array:
	return get_nodes_in_group("orb") + get_nodes_in_group("lightning")

func wait_for_swing_to_end() -> void:
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2 and magic().is_empty(), 900)
	await frames(2)

## Hold fire, wait until everything is calm, then let him go again.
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
	reset_position()
	await frames(5)

	# ---------- 1) Stats ----------
	check("shaman: 240 health, 200 posture", dummy.max_health == 240.0 and dummy.max_posture == 200.0)
	check("boss bar shows '%s'" % hud.name_label.text, hud.name_label.text == "THE STORM SHAMAN")

	# ---------- 2) Orb ----------
	await wait_until(func(): return get_nodes_in_group("orb").size() > 0)
	check("he casts a storm ORB", get_nodes_in_group("orb").size() == 1)
	await wait_for_swing_to_end()
	check("orb NOT deflected: -20 (health %d)" % player.health, player.health == player.max_health - 20.0)

	# ---------- 3) Reflect it back at him ----------
	await reset_fight()
	dummy.posture = 0.0
	var hp: float = dummy.health
	await wait_until(func(): return get_nodes_in_group("orb").size() > 0)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await frames(3)
	var orb = get_nodes_in_group("orb")[0] if get_nodes_in_group("orb").size() > 0 else null
	check("deflected orb is REFLECTED (flies back, glowing gold)", orb != null and orb.reflected and orb.velocity.y < 0.0)
	await wait_for_swing_to_end()
	check("...no damage to you (health %d)" % player.health, player.health == player.max_health)
	check("...it hits HIM: -%d health" % (hp - dummy.health), hp - dummy.health == 20.0)
	check("...and +46 posture (%.0f = 6 for the deflect + 40 for the hit)" % dummy.posture, is_equal_approx(dummy.posture, 46.0))

	# ---------- 4) Lightning ----------
	use_combo([[LIGHTNING, 0.5]])
	await reset_fight()
	await wait_until(func(): return get_nodes_in_group("lightning").size() > 0)
	var strike = get_nodes_in_group("lightning")[0]
	check("LIGHTNING: a circle appears under your feet", strike.global_position.distance_to(player.global_position) < 5.0)
	await wait_until(func(): return strike.time_until_strike() <= 0.07)
	await tap("deflect")   # deflecting lightning doesn't work
	await wait_for_swing_to_end()
	check("...UNBLOCKABLE: deflecting doesn't help, -24 (health %d)" % player.health, player.health == player.max_health - 24.0)

	await reset_fight()
	await wait_until(func(): return get_nodes_in_group("lightning").size() > 0)
	Input.action_press("move_right")
	await frames(30)   # half a second of walking
	Input.action_release("move_right")
	await wait_for_swing_to_end()
	check("step out of the circle: no damage (health %d)" % player.health, player.health == player.max_health)

	await reset_fight()
	await wait_until(func(): return get_nodes_in_group("lightning").size() > 0)
	strike = get_nodes_in_group("lightning")[0]
	player.last_move_direction = Vector2.RIGHT
	await wait_until(func(): return strike.time_until_strike() <= 0.06)
	await tap("dodge")
	await wait_for_swing_to_end()
	check("dodge as the bolt falls: no damage (health %d)" % player.health, player.health == player.max_health)

	# ---------- 5) Storm ----------
	use_combo([[STORM, 0.5]])
	await reset_fight()
	await wait_until(func(): return get_nodes_in_group("lightning").size() > 0)
	await frames(1)
	check("STORM: 5 circles at once (%d)" % get_nodes_in_group("lightning").size(), get_nodes_in_group("lightning").size() == 5)
	await wait_for_swing_to_end()

	# ---------- 6) Staff when you're close ----------
	await reset_fight()
	dummy.idle_time = 999.0
	player.position = dummy.position + Vector2(0, 100)
	dummy.idle_time = normal_idle
	dummy.state_time = 0.0
	dummy.posture = 0.0
	await wait_until(func(): return dummy.state == 1)
	check("too close: he swats with his STAFF (move %d)" % dummy.current_move, dummy.current_move == STAFF)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state != 1 and dummy.state != 2)
	check("...staff deflected (posture +14 -> %.0f, health %d)" % [dummy.posture, player.health], is_equal_approx(dummy.posture, 14.0) and player.health == player.max_health)

	# ---------- 7) Reflected orb breaks his stance -> critical ----------
	use_combo([[ORB, 0.6]])
	await reset_fight()
	dummy.posture = dummy.max_posture - 30.0
	dummy.posture_regen_timer = 99.0
	await wait_until(func(): return get_nodes_in_group("orb").size() > 0)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return dummy.state == 5, 120)
	check("a reflected orb breaks his STANCE", dummy.state == 5)
	player.position = dummy.position + Vector2(0, 90)
	await wait_until(func(): return player.state == 0)
	hp = dummy.health
	await tap("attack")
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit: -%d (50 x 1.5)" % (hp - dummy.health), hp - dummy.health == 75.0)

	# ---------- 8) Victory ----------
	var end_screen: CanvasLayer = dummy.get_parent().get_node("EndScreen")
	await reset_fight()
	dummy.health = 5.0
	await wait_until(func(): return get_nodes_in_group("orb").size() > 0)
	await wait_until(func(): return dummy.time_until_impact() <= 0.07)
	await tap("deflect")
	await wait_until(func(): return end_screen.visible, 300)
	check("killed by his own orb -> VICTORY: '%s'" % end_screen.subtitle.text.get_slice("\n", 0), end_screen.visible and end_screen.subtitle.text.begins_with("The Storm Shaman has fallen."))
	paused = false

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
