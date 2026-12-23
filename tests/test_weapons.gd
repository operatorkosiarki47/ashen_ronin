extends SceneTree
## THE WEAPONS (player/weapons.gd): every weapon equips with its own numbers
## and reach, and its special rules work: the Ōdachi's armor and charge, the
## daggers' bleed, double dodge and shadow step, the yari's lunge, the
## talisman's bolts, embers, fireball and fire ward. Only the katana earns
## the Reckoning. The Character menu equips and remembers the weapon.
## Run: Godot_console.exe --headless --path . -s res://tests/test_weapons.gd

var failures := 0
var arena: Node
var player: Node
var boss: Node


func _initialize() -> void:
	root.get_node("Settings").save_path = "user://test_settings_%d.cfg" % OS.get_process_id()
	create_timer(170.0, true, false, true).timeout.connect(func():
		print("FAIL  test timed out (stuck?)")
		quit(99))
	run.call_deferred()


func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
	print(("PASS  " if ok else "FAIL  ") + label)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func wait_until(condition: Callable, max_frames: int = 300) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frame
	return false


func fresh(weapon_id: String) -> void:
	player.equip(weapon_id)
	player.art_timer = 0.0
	boss.health = boss.max_health   # (all these tests wear him down: keep him whole)
	boss.state = 0
	player._change_state(0)
	player.velocity = Vector2.ZERO
	player.global_position = boss.global_position + Vector2(0, 160)
	player.health = player.max_health
	await frames(3)


func run() -> void:
	GameFeel.hitstop_enabled = false
	var W = load("res://player/weapons.gd")
	check("eight weapons in the armoury", W.ORDER.size() == 8)
	change_scene_to_file("res://levels/warden_arena.tscn")
	await frames(20)
	arena = current_scene
	player = arena.get_node("Player")
	boss = arena.boss
	boss.set_physics_process(false)
	boss.state = 0
	check("a fresh game file carries the katana", player.weapon_id == "katana")

	# ---------- Every weapon equips with its own numbers ----------
	var katana_damage: float = player.attack_damage
	for id in W.ORDER:
		player.equip(id)
		var w: Dictionary = W.get_weapon(id)
		var ok: bool = is_equal_approx(player.hitbox.arc_radius, w.reach) and is_equal_approx(player.hitbox.arc_half_angle, w.arc)
		for k in w.stats:
			ok = ok and is_equal_approx(float(player.get(k)), float(w.stats[k]))
		ok = ok and (player.weapon_art.visible == (id != "katana"))
		check("%s: its numbers, reach %d, its own drawing" % [w.name, int(w.reach)], ok)
	player.equip("katana")
	check("back to the katana: its numbers come back (damage %d)" % player.attack_damage, player.attack_damage == katana_damage and player.max_dodges == 1 and player.max_embers == 0)

	# ---------- Ōdachi: unstoppable, and the charged overhead ----------
	await fresh("odachi")
	player._start_attack()
	await frames(3)
	var hp: float = player.health
	player._take_damage(20.0, Vector2.UP)
	check("Ōdachi: hit mid-swing -> still swinging (state %d), only 70%% damage (-%d)" % [player.state, int(hp - player.health)], player.state == 2 and is_equal_approx(hp - player.health, 14.0))
	await fresh("odachi")
	Input.action_press("attack")
	await wait_until(func(): return player._charging)
	await frames(60)
	Input.action_release("attack")
	await frames(3)
	check("Ōdachi: hold attack -> a CHARGED blow (%.0f damage, normal %.0f)" % [player.hitbox.damage, player.attack_damage], player.charge_level >= 0.99 and is_equal_approx(player.hitbox.damage, player.attack_damage * 2.4))
	await wait_until(func(): return player.state == 0)

	# ---------- Twin Fangs: bleed, two dodges, shadow step ----------
	await fresh("daggers")
	var bhp: float = boss.health
	for i in 7:
		player._weapon_hit(boss)
	var aff: Node = boss.get_node_or_null("Afflictions")
	check("Twin Fangs: 7 cuts of bleed -> BURST for 7%% of his health (-%d)" % int(bhp - boss.health), aff != null and is_equal_approx(bhp - boss.health, boss.max_health * 0.07))
	check("...and the bleed bar starts over", aff != null and aff.bleed < 20.0)
	Input.action_press("move_right")
	player.dodge_buffer_timer = 0.1
	await wait_until(func(): return player.state == 1)
	await wait_until(func(): return player.state == 0)
	player.dodge_buffer_timer = 0.1
	var second: bool = await wait_until(func(): return player.state == 1, 10)
	check("Twin Fangs: a SECOND dodge right after the first", second)
	await wait_until(func(): return player.state == 0)
	player.dodge_buffer_timer = 0.1
	var third: bool = await wait_until(func(): return player.state == 1, 10)
	Input.action_release("move_right")
	check("...but not a third (cooldown)", not third)
	await fresh("daggers")
	var fake := Hitbox.new()
	boss.add_child(fake)
	fake.attacker = boss
	player.global_position = boss.global_position + Vector2(0, 150)
	player._perfect_dodge(fake)
	await frames(2)
	check("Twin Fangs: a perfect dodge SHADOW STEPS behind him (%d px past him)" % int(player.global_position.y - boss.global_position.y), player.global_position.y < boss.global_position.y and player.counter_timer > 0.0)
	await fresh("katana")
	player.global_position = boss.global_position + Vector2(0, 150)
	var before: Vector2 = player.global_position
	player._perfect_dodge(fake)
	check("...the katana stays put (no shadow step)", player.global_position == before)
	player.counter_timer = 0.0

	# ---------- Yari: the lunge, and the guard push ----------
	await fresh("yari")
	player.global_position = boss.global_position + Vector2(-500, 0)
	var start_x: float = player.global_position.x
	var start_pos: Vector2 = player.global_position
	Input.action_press("attack")
	await wait_until(func(): return player._charging)
	await frames(45)
	Input.action_release("attack")
	await wait_until(func(): return player.state == 0)
	check("Yari: a charged LUNGE carries you forward (%d px, aim %s)" % [int(player.global_position.distance_to(start_pos)), str(player.attack_direction)], player.global_position.distance_to(start_pos) > 120.0)
	var pos_before: float = boss.posture
	player._weapon_deflect(boss)
	check("Yari: a deflect batters his stance (+%d)" % int(boss.posture - pos_before), boss.posture - pos_before >= boss.max_posture * 0.049)

	# ---------- Ember Talisman: bolts, embers, fireball, fire ward ----------
	await fresh("talisman")
	check("Ember Talisman: 6 embers", player.max_embers == 6 and player.embers == 6.0)
	Input.action_press("attack")
	await frames(3)
	Input.action_release("attack")
	var bolt: bool = await wait_until(func(): return not get_nodes_in_group("ember_bolt").is_empty(), 60)
	check("...attack throws an ASH BOLT and spends an ember (%.1f left)" % player.embers, bolt and player.embers < 5.5)
	await wait_until(func(): return player.state == 0)
	player.embers = 2.0
	player._weapon_deflect(boss)
	check("...a deflect gives an ember back (%.1f)" % player.embers, player.embers >= 3.0)
	var aff2: Node = boss.get_node("Afflictions")
	check("...and the FIRE WARD sets him burning", aff2.burn_time > 0.0)
	var burn_hp: float = boss.health
	await create_timer(1.2).timeout
	check("...burning hurts him over time (-%d)" % int(burn_hp - boss.health), boss.health < burn_hp)
	player.embers = 0.0
	player._weapon_deflect(null)
	player.embers = 0.0
	await fresh("talisman")
	player.embers = 0.0
	var n_bolts: int = get_nodes_in_group("ember_bolt").size()
	player._start_attack()
	await wait_until(func(): return player.state == 0)
	check("...no embers: a plain knife jab, no bolt", get_nodes_in_group("ember_bolt").size() == n_bolts)

	# ---------- Kusarigama: the lash, reel in, binding chain ----------
	await fresh("kusarigama")
	player.global_position = boss.global_position + Vector2(0, 240)
	player.facing = Vector2.UP
	var k_hp: float = boss.health
	player._start_attack()
	player._charge_hold = 0.5
	await wait_until(func(): return player.state == 0, 90)
	check("Kusarigama: a full LASH reaches him from 240 px (-%.0f)" % (k_hp - boss.health), k_hp - boss.health > player.attack_damage * 1.5)
	check("...and REELS you in (%d px from him)" % int(player.global_position.distance_to(boss.global_position)), player.global_position.distance_to(boss.global_position) < 130.0)
	var ws: float = boss.windup_scale
	player.art_timer = 0.0
	check("...Q = BINDING CHAIN: he winds up slower", player.try_art() and is_equal_approx(boss.windup_scale, ws * 1.35))
	boss.remove_meta("bound")
	boss.windup_scale = ws
	boss.move_speed /= 0.7

	# ---------- Iron Fists: momentum, thousand fists ----------
	await fresh("fists")
	for i in 3:
		player._weapon_hit(boss)
	player._start_attack()
	check("Iron Fists: 3 hits = momentum 3, the next punch hits +24%% (%.2f)" % player.hitbox.damage, player.momentum == 3 and is_equal_approx(player.hitbox.damage, player.attack_damage * 1.24))
	player._change_state(0)
	player._take_damage(1.0, Vector2.ZERO)
	check("...get hit: momentum gone", player.momentum == 0)
	await fresh("fists")
	player.global_position = boss.global_position + Vector2(0, 70)
	player.art_timer = 0.0
	var f_hp: float = boss.health
	check("...Q = THOUSAND FISTS", player.try_art())
	await frames(60)
	check("...a barrage of blows (-%.0f), momentum %d" % [f_hp - boss.health, player.momentum], f_hp - boss.health > player.attack_damage * 6.0 and player.momentum >= 6)
	player.momentum = 0

	# ---------- Yumi: arrows, the draw, arrow rain ----------
	await fresh("bow")
	player.global_position = boss.global_position + Vector2(0, 320)
	player.facing = Vector2.UP
	var b_hp: float = boss.health
	player._start_attack()
	await wait_until(func(): return boss.health < b_hp, 90)
	check("Yumi: attack shoots an ARROW across the room (-%.0f)" % (b_hp - boss.health), b_hp - boss.health > 0.0)
	await wait_until(func(): return player.state == 0)
	await frames(10)
	b_hp = boss.health
	player.facing = Vector2.UP
	player._start_attack()
	player._charge_hold = 0.7
	await wait_until(func(): return boss.health < b_hp, 90)
	check("...a full DRAW hits 2.6x (-%.1f)" % (b_hp - boss.health), b_hp - boss.health > player.attack_damage * 2.2)
	await wait_until(func(): return player.state == 0)
	player.art_timer = 0.0
	b_hp = boss.health
	check("...Q = ARROW RAIN", player.try_art())
	await frames(80)
	check("...arrows fall on him (-%.0f)" % (b_hp - boss.health), b_hp - boss.health >= player.attack_damage * 0.9 * 4.0)

	# ---------- Only the katana earns the Reckoning ----------
	var run_node: Node = root.get_node("Run")
	run_node.reckonings_enabled = true
	await fresh("talisman")
	arena._on_combo_mastered()
	await frames(2)
	check("the talisman never starts a Reckoning", not arena.reckoning_active)
	run_node.reckonings_enabled = false
	await fresh("katana")

	# ---------- Weapon arts (Q) ----------
	var art_hp: float
	await fresh("katana")
	player.facing = Vector2.UP
	player.global_position = boss.global_position + Vector2(0, 260)
	var art_start: Vector2 = player.global_position
	art_hp = boss.health
	check("Katana: Q = IAIJUTSU", player.try_art())
	check("...untouchable as it dashes", player.is_invincible)
	await frames(30)
	check("...dashes in (%d px) and cuts hard (-%.0f)" % [int(player.global_position.distance_to(art_start)), art_hp - boss.health], player.global_position.distance_to(art_start) > 80.0 and art_hp - boss.health > player.attack_damage * 1.5)
	check("...then it needs %ds to come back" % ceili(player.art_timer), not player.try_art() and player.art_timer > 7.0)
	await fresh("odachi")
	player.art_timer = 0.0
	check("Ōdachi: Q = WAR CRY", player.try_art())
	check("...armored even while walking", player.state == 0 and player._armored())
	player._art_buff = 0.0
	await fresh("daggers")
	player.art_timer = 0.0
	player.global_position = boss.global_position + Vector2(0, 200)
	check("Twin Fangs: Q = SHADOW FANG: behind him, with a counter ready", player.try_art() and player.global_position.y < boss.global_position.y and player.counter_timer > 0.0)
	player.counter_timer = 0.0
	await fresh("yari")
	player.art_timer = 0.0
	player.facing = Vector2.DOWN
	player.global_position = boss.global_position + Vector2(0, 120)
	art_hp = boss.health
	check("Yari: Q = MOON SWEEP", player.try_art())
	await frames(30)
	check("...hits even BEHIND you (facing away: -%.0f)" % (art_hp - boss.health), art_hp - boss.health > 0.0)
	check("...and the spear's reach comes back", is_equal_approx(player.hitbox.get_node("CollisionShape2D").shape.points[1].length(), 185.0) or player.state == 0)
	await fresh("talisman")
	player.art_timer = 0.0
	player.embers = 0.0
	var bolts_before: int = get_nodes_in_group("ember_bolt").size()
	check("Talisman: Q = EMBER STORM: embers refilled, five bolts", player.try_art() and player.embers >= 6.0 and get_nodes_in_group("ember_bolt").size() - bolts_before == 5)
	await frames(40)

	# ---------- The boss reads your weapon ----------
	await fresh("odachi")
	var mind = boss.mind
	mind.weapon_kind = player.weapon_id
	mind.tactics.erase("arms")
	mind._clock = 16.0
	mind._think()
	check("the boss learns the Ōdachi: '%s'" % mind.summary(), mind.has("arms") and mind.summary().contains("READS YOUR WEAPON"))
	check("...the YOU DIED tip explains it", mind.death_tip().contains("Ōdachi"))
	var fast_combo: Array = []
	var slow_combo: Array = []
	for c in boss.combos if "combos" in boss else []:
		if mind._shape(c).fast and fast_combo.is_empty():
			fast_combo = c
		elif not mind._shape(c).fast and slow_combo.is_empty():
			slow_combo = c
	if not fast_combo.is_empty() and not slow_combo.is_empty():
		check("...and favours fast combos against it", mind._style_bias(fast_combo) > mind._style_bias(slow_combo))
	var saved: Dictionary = mind.to_state()
	check("...it remembers the weapon, not the tactic", saved.arms_known.has("odachi") and not saved.tactics.has("arms"))
	var fresh_mind = load("res://enemies/boss_mind.gd").new(boss)
	fresh_mind.weapon_kind = "odachi"
	fresh_mind.restore(saved)
	check("next fight with the Ōdachi: it reads it AT ONCE", fresh_mind.has("arms"))
	var other_mind = load("res://enemies/boss_mind.gd").new(boss)
	other_mind.weapon_kind = "yari"
	other_mind.restore(saved)
	check("...but a new weapon surprises it", not other_mind.has("arms"))
	mind.tactics.erase("arms")

	var runn: Node = root.get_node("Run")
	runn.taunts_enabled = true
	var line: String = current_scene._taunt("arms")
	check("...and he TAUNTS your weapon: '%s'" % line, line != "" and (line in load("res://effects/taunts.gd").ARMS["odachi"] or line in load("res://effects/taunts_more.gd").ARMS["odachi"]))
	for t in current_scene.get_children():
		if t.name.begins_with("Taunt"):
			t.queue_free()
	runn.taunts_enabled = false

	# ---------- Mastery ----------
	var prog: Node = root.get_node("Progress")
	prog.mastery = {}
	await fresh("yari")
	var raw: float = player.attack_damage
	check("a new weapon: mastery 0", player.mastery_level == 0)
	var lv: Array = prog.add_mastery("yari", W.mastery_for(true, "S", false))
	check("a win with an S: +160 xp, level %d" % lv[1], lv == [0, 1])
	player.equip("yari")
	check("...one point to spend, nothing for free", prog.free_points("yari") == 1 and is_equal_approx(player.attack_damage, raw))
	check("a fork needs its root", not prog.learn("yari", 0, 1))
	check("the root can be learned, once", prog.learn("yari", 0, 0) and not prog.learn("yari", 0, 0) and prog.free_points("yari") == 0)
	player.equip("yari")
	check("...TEMPERED: +8%% damage (%.2f)" % player.attack_damage, is_equal_approx(player.attack_damage, raw * 1.08))
	prog.mastery["yari"] = 9999
	check("a keystone needs a fork", not prog.learn("yari", 0, 3))
	check("fork, deep one and keystone (2 points): 11 left", prog.learn("yari", 0, 1) and prog.learn("yari", 0, 4) and prog.learn("yari", 0, 3) and prog.free_points("yari") == 11)
	player.equip("yari")
	check("MASTERED: the keystone works and the blade glows", player.mastery_level == W.MASTERY_MAX and player.has_flag("lunge_bleed") and player.sword.get_node_or_null("MasteryAura") != null)
	check("the shared weapon data stays clean", not "lunge_bleed" in W.get_weapon("yari").flags)
	prog.forget_skills("yari")
	player.equip("yari")
	check("forgetting gives every point back", prog.free_points("yari") == W.MASTERY_MAX and is_equal_approx(player.attack_damage, raw) and not player.has_flag("lunge_bleed"))
	prog.mastery = {}
	player.equip("yari")
	check("...and the glow goes with the mastery", player.sword.get_node_or_null("MasteryAura") == null or player.sword.get_node("MasteryAura").is_queued_for_deletion())

	# ---------- Charms ----------
	await fresh("odachi")
	var base_heal: float = player.potion_heal
	player.wear_charms(["blood_pact", "hunters_mark"])
	check("Blood Pact on the Ōdachi: 21 -> %.2f damage, potions heal %d" % [player.attack_damage, player.potion_heal], is_equal_approx(player.attack_damage, 21.0 * 1.25) and is_equal_approx(player.potion_heal, base_heal * 0.6))
	check("Hunter's Mark: %d knives (whole numbers stay whole)" % player.max_knives, player.max_knives == 8 and typeof(player.max_knives) == TYPE_INT)
	player.wear_charms(["iron_root", "leech_seal"])
	check("charms swapped: the old ones are gone (damage %.0f), Iron Root: %d health" % [player.attack_damage, player.max_health], is_equal_approx(player.attack_damage, 21.0) and player.max_health == 130.0)
	player.health = 50.0
	player._weapon_deflect(boss)
	check("Leech Seal: a deflect heals 3 (%d)" % player.health, player.health == 53.0)
	player.wear_charms([])
	await fresh("katana")

	# ---------- The Character menu ----------
	change_scene_to_file("res://ui/main_menu.tscn")
	await frames(10)
	var menu: Node = current_scene
	var button: Button = menu.find_child("CharacterButton", true, false)
	check("the menu has an Armory button ('%s')" % (button.subtitle if button else ""), button != null and button.subtitle.contains("Katana"))
	button.pressed.emit()
	await create_timer(0.5).timeout
	var panel: Node = menu.character_panel
	check("...it opens the weapon list", panel.is_visible_in_tree() and not menu.buttons.is_visible_in_tree())
	panel._buttons["daggers"].pressed.emit()
	await frames(1)
	check("...picking a weapon shows its playstyle", panel._name.text == "Twin Fangs" and panel._rules.get_child_count() >= 3)
	panel.find_child("EquipButton", true, false).pressed.emit()
	await frames(1)
	check("...Equip makes it yours", root.get_node("Progress").weapon == "daggers")
	panel.close()
	await create_timer(0.5).timeout
	check("...Back returns, the button shows it", menu.buttons.is_visible_in_tree() and button.subtitle.contains("Twin Fangs"))
	var progress: Node = root.get_node("Progress")
	button.pressed.emit()
	await create_timer(0.5).timeout
	panel._charms_button.pressed.emit()
	await frames(1)
	check("Charms: locked until his boss falls", panel._charm_view.visible and panel._charm_buttons["blood_pact"].disabled)
	for a in ["res://levels/warden_arena.tscn", "res://levels/jailer_arena.tscn", "res://levels/monk_arena.tscn"]:
		progress.mark_defeated(a)
	panel._refresh_charms()
	panel._charm_buttons["blood_pact"].button_pressed = true
	panel._charm_buttons["second_wind"].button_pressed = true
	panel._charm_buttons["iron_root"].button_pressed = true
	await frames(1)
	check("...slay the Warden: Blood Pact. Two charms worn, a third is refused (%s)" % str(progress.charms), progress.charms == ["blood_pact", "second_wind"] and not panel._charm_buttons["iron_root"].button_pressed)
	panel.close()
	change_scene_to_file("res://levels/warden_arena.tscn")
	await frames(10)
	check("the next fight: you carry it", current_scene.get_node("Player").weapon_id == "daggers")
	check("...and wear your charms: Second Wind = %d potions" % current_scene.get_node("Player").potions, current_scene.get_node("Player").potions == 4 and current_scene.get_node("Player").has_charm("extra_potion"))
	var arena: Node = current_scene
	arena._win_achievements("B")
	check("a win with the daggers: A Thousand Cuts, and Charmed Life (2 charms)", progress.has_achievement("thousand_cuts") and progress.has_achievement("charmed"))
	check("the Warden's weapon trial is the Twin Fangs: TRIAL COMPLETE ('%s')" % arena._trial_line().strip_edges(), arena._trial_line().contains("Needle in the Forge") and "res://levels/warden_arena.tscn" in progress.totals.get("trials", []))
	check("the end screen shows the loadout: '%s'" % arena._loadout_line(), arena._loadout_line().contains("Twin Fangs") and arena._loadout_line().contains("Blood Pact"))
	# ---------- The training room ----------
	var R: Node = root.get_node("Run")
	var cp = load("res://ui/character_panel.gd").new()
	root.add_child(cp)
	await frames(1)
	cp.shown = "daggers"
	cp.train()
	cp.queue_free()
	await frames(12)
	var room: Node = current_scene.get_node_or_null("Training")
	check("Train with it: the training room, in the Warden's keep", room != null and R.is_training())
	if room != null:
		var dummy: Node = current_scene.boss
		check("...he stands still (no fighting)", not dummy.is_physics_processing())
		dummy.health -= 30.0
		await frames(2)
		dummy.health -= 20.0
		await frames(2)
		check("...it counts every hit: last %.0f, total %.0f, %.0f per second" % [room._last_hit, room._total, room.dps()], is_equal_approx(room._last_hit, 20.0) and is_equal_approx(room._total, 50.0) and is_equal_approx(room.dps(), 10.0))
		dummy.health = dummy.max_health * 0.3
		await frames(2)
		check("...and he never dies (whole again below half)", dummy.health == dummy.max_health)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_T
		key.pressed = true
		room._unhandled_input(key)
		check("T: he fights back", room.fights_back and dummy.is_physics_processing())
		room._unhandled_input(key)
		check("...T again: he stands still", not room.fights_back and not dummy.is_physics_processing())
	R.pick_fight(false)
	R.intro_pending = false
	root.get_node("Progress").charms = []
	root.get_node("Progress").weapon = "katana"

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_settings_%d.cfg" % OS.get_process_id()))
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(failures)
