extends "res://tests/test_combat.gd"
## Checks the healing potion: drinking, the risk of being hit while
## drinking, and refilling it with 3 successful deflects.
## Reuses the setup and helpers from test_combat.gd (training arena).
## Run (from the project folder):
##   Godot_console.exe --headless --path . -s res://tests/test_potion.gd

const HEAL := 7


func prepare_enemy() -> void:
	super.prepare_enemy()
	dummy.max_posture = 9999.0  # many deflects in a row: don't break its stance


## Deflect one dummy swing.
func deflect_one() -> void:
	await prepare_fight()
	await wait_for_dummy_swing(0.07)
	await tap("deflect")
	await wait_for_swing_to_end()


func run() -> void:
	var hud: CanvasLayer = dummy.get_parent().get_node("PlayerHUD")
	dummy.idle_time = 999.0  # calm dummy for the first checks
	reset_position()
	player.position += Vector2(0, 300)  # out of its reach
	await frames(5)

	# ---------- Drinking ----------
	check("start with 1 potion", player.potions == 1)
	await tap("heal")
	await frames(2)
	check("R at full health does nothing (potion kept)", player.potions == 1 and player.state == 0)

	player.health = 30.0
	await tap("heal")
	await frames(2)
	check("R when hurt -> drinking (state %d), potion used" % player.state, player.state == HEAL and player.potions == 0 and player.flask.visible)
	var before_x: float = player.position.x
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	var crawl: float = player.position.x - before_x
	check("while drinking you only shuffle slowly (%d px in 1/3 s; walking = ~80)" % crawl, crawl > 5.0 and crawl < 40.0)
	check("...health not restored yet mid-drink (%d)" % player.health, player.health == 30.0)
	await wait_until(func(): return player.state == 0)
	check("after drinking: health 30 -> %d (+60)" % player.health, player.health == 90.0 and not player.flask.visible)
	await tap("heal")
	await frames(2)
	check("R with NO potion does nothing", player.state == 0 and player.health == 90.0)
	check("HUD: empty flask, 0/3 dots", hud.liquid.color == hud.LIQUID_EMPTY and hud.pips_box.visible)

	# ---------- Hit while drinking = heal minus damage ----------
	dummy.idle_time = 1.2
	player.potions = 1
	player.health = 50.0
	await prepare_fight()
	await wait_for_dummy_swing(0.3)  # the dummy's blade lands 0.3 s into our drink
	await tap("heal")
	await wait_for_swing_to_end()
	await frames(40)
	check("HIT (20) while drinking (heal 60): 50 + (60 - 20) = 90 (health %d, potions %d)" % [player.health, player.potions], player.health == 90.0 and player.potions == 0)
	check("...the hit still ends the drink (flinch)", player.state != HEAL)

	# A hit STRONGER than the potion: take only the difference.
	player.potions = 1
	player.health = 50.0
	dummy.hitbox.damage = 80.0
	await prepare_fight()
	await wait_for_dummy_swing(0.3)
	await tap("heal")
	await wait_for_swing_to_end()
	await frames(5)
	check("HIT (80) while drinking (heal 60): 50 - (80 - 60) = 30 (health %d)" % player.health, player.health == 30.0)
	dummy.hitbox.damage = dummy.attack_damage

	# ---------- Refill with 3 deflects ----------
	player.health = player.max_health
	player.parry_charge = 0
	for i in 2:
		await deflect_one()
	check("2 deflects: 2/3 charged, still empty (charge %d, potions %d)" % [player.parry_charge, player.potions], player.parry_charge == 2 and player.potions == 0)
	await frames(2)
	var lit := 0
	for pip in hud.pips:
		if pip.color == hud.PIP_ON:
			lit += 1
	check("HUD shows 2 of 3 dots lit (%d)" % lit, lit == 2)
	await deflect_one()
	check("3rd deflect: POTION REFILLED (potions %d, charge back to %d)" % [player.potions, player.parry_charge], player.potions == 1 and player.parry_charge == 0)
	await frames(2)
	check("HUD: full green flask, dots hidden", hud.liquid.color == hud.LIQUID_FULL and not hud.pips_box.visible)

	await deflect_one()
	check("deflects while the potion is full don't bank up (charge %d)" % player.parry_charge, player.parry_charge == 0 and player.potions == 1)

	# ---------- Critical hit = 1 charge ----------
	player.potions = 0
	player.parry_charge = 0
	dummy.idle_time = 999.0
	await prepare_fight()
	dummy.posture = dummy.max_posture - 1.0
	await tap("attack")  # this normal hit fills the posture -> stance broken
	await wait_until(func(): return dummy.state == 5, 60)
	await wait_until(func(): return player.state == 0)
	check("normal hits don't charge the potion (charge %d)" % player.parry_charge, player.parry_charge == 0)
	await tap("attack")  # -> critical hit
	await wait_until(func(): return player.state == 5, 10)
	await wait_until(func(): return player.state != 5)
	check("CRITICAL hit adds 1 potion charge (charge %d)" % player.parry_charge, player.parry_charge == 1)

	# ---------- ...and that difference CAN kill ----------
	player.respawn_on_death = false  # real death for this last check
	player.potions = 1
	player.health = 15.0
	dummy.hitbox.damage = 80.0
	dummy.idle_time = 1.2
	await prepare_fight()
	await wait_for_dummy_swing(0.3)
	await tap("heal")
	await wait_for_swing_to_end()
	check("HIT (80) while drinking at 15 health: 15 - 20 -> platypus dies (state %d)" % player.state, player.state == 6 and player.health == 0.0)

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
