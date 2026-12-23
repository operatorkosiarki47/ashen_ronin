extends Node2D
## A boss arena (used by every boss level). Finds the boss in the "boss"
## group and connects the fight's ending to the end screen:
## the boss falls -> VICTORY, the player falls -> YOU DIED.
##
## Also: the fight's STATS (time, deflects, hits taken, potions) and RANK,
## HARD MODE and BOSS RUSH (effects/run.gd), the boss's INTRO when you've
## just picked him, and the crosshair.

const MainMenuScript = preload("res://ui/main_menu.gd")
const BossIntroScript = preload("res://ui/boss_intro.gd")
const CrosshairScript = preload("res://ui/crosshair.gd")
const QteScript = preload("res://ui/qte.gd")
const FinisherScript = preload("res://levels/finisher.gd")
const TauntScript = preload("res://effects/taunts.gd")
const TauntBubbleScript = preload("res://effects/taunt_bubble.gd")
const TAUNT_REACH: float = 460.0   # walk this close and he greets you

@onready var player: Node = $Player
@onready var end_screen: CanvasLayer = $EndScreen
var boss: Node                 # the one the fight is about (of two: the one you deal with now)
var bosses: Array = []         # everyone in the "boss" group (levels/duo_arena.gd: two)
var fight_over: bool = false   # the FIRST ending counts (no YOU DIED after a VICTORY)
var run: Node                  # the Run autoload (mode: normal / hard / rush)
var intro: Node = null         # the boss intro, while it plays

## This fight's numbers (shown on the victory screen).
var stats: Dictionary = {"time": 0.0, "deflects": 0, "hits": 0, "potions": 0, "knives": 0, "mikiri": 0, "reckonings": 0}
var reckoning_active: bool = false
var _last_trial: String = ""
## FINISHERS (levels/finisher.gd): the phase-break cinematic and the FATALITY.
var fatality_pending: bool = false   # he kneels: FINISH HIM
var fatality_playing: bool = false
var _finisher: Node = null
var _finish_wait: float = 0.0
var _met_taunted: bool = false
var _kill_line: String = ""
const FINISH_AUTO: float = 4.5        # no click? the hero does it anyway
const FINISH_REACH: float = 340.0


func _ready() -> void:
	bosses = get_tree().get_nodes_in_group("boss").filter(func(b): return is_ancestor_of(b))
	boss = bosses[0]
	run = get_node_or_null("/root/Run")
	_prepare_bosses()
	# Potions for THIS fight (harder fights give a few more).
	if "player_potions" in boss:
		var extra: int = 1 if player.has_charm("extra_potion") else 0
		player.max_potions = boss.player_potions + extra
		player.potions = boss.player_potions + extra
	if run != null:
		_apply_mode()
	_restore_mind()
	# THE MUSIC: his own theme. It sinks when he falls and swells with an
	# extra layer when he rises for the second phase (effects/music.gd).
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		music.play_theme(_song())
	_watch_player()
	for b in bosses:
		_wire(b)
	player.died.connect(func():
		if fight_over:
			return
		fight_over = true
		_remember_mind()
		if music != null:
			music.fade_out(1.5)
		_kill_line = _taunt("kill")
		_show_death())
	var crosshair = CrosshairScript.new()
	crosshair.name = "Crosshair"
	crosshair.player = player
	add_child(crosshair)
	# You just PICKED this boss (not a retry): he introduces himself.
	if run != null and run.intro_pending:
		run.intro_pending = false
		if run.intros_enabled:
			intro = BossIntroScript.new()
			intro.name = "BossIntro"
			intro.boss = boss
			intro.place = _fight()[1] if not _fight().is_empty() else ""
			if bosses.size() > 1:
				intro.other = bosses[1]
				intro.title = _fight()[0] if not _fight().is_empty() else ""
				intro.line_key = scene_file_path.get_file().get_basename().trim_suffix("_arena")
			intro.short = run.is_rush()
			add_child(intro)


## Everything one boss can set off.
func _wire(b: Node) -> void:
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		b.fell.connect(music.hush)
		b.risen.connect(music.rise_up)
	var place: Node = get_node_or_null("Decor")   # the arena breaks when he rises
	if place != null and place.has_method("turn"):
		b.risen.connect(func(): place.turn(b.global_position))
	b.combo_mastered.connect(func():
		if not reckoning_active and not fight_over:
			boss = b
		_on_combo_mastered())
	if "mind" in b and b.mind != null:
		b.mind.adapted.connect(func(tactic: String, _text: String):
			if tactic == "arms" and b.mind._clock > 3.0 and not get_tree().paused:
				_taunt.call_deferred("arms", b)
			elif TauntScript.ADAPT.has(tactic) and b.mind._clock - _adapt_taunt_at > 14.0 and not fight_over and not get_tree().paused:
				_adapt_taunt_at = b.mind._clock
				_taunt.call_deferred("adapt_" + tactic, b))
	# Phase two: tell the player what a perfect defence now earns.
	b.risen.connect(func():
		get_tree().create_timer(1.2).timeout.connect(func():
			if is_instance_valid(b) and not get_tree().paused:
				_taunt("rise", b))
		if run != null and run.reckonings_enabled and player.has_flag("reckoning"):
			GameFeel.floating_text(self, player.global_position + Vector2(0, -130), "Parry %d blows in a row to earn a RECKONING" % b.parries_needed(), Color(1.0, 0.8, 0.45), 18))
	if run != null and run.finishers_enabled:
		b.awaits_fatality = bosses.size() == 1   # (of two: only the last one left kneels)
		b.fell.connect(_on_phase_break)
		b.finish_him.connect(_on_finish_him)
	b.defeated.connect(_on_boss_defeated.bind(b))


func _on_boss_defeated(_who: Node) -> void:
	if fight_over and not fatality_pending:
		return
	fatality_pending = false
	fatality_playing = false
	fight_over = true
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		music.fade_out(3.0)
	_clear_attacks()
	_show_victory()


## Before anything is measured (two at once: levels/duo_arena.gd).
func _prepare_bosses() -> void:
	pass


## Which theme plays, and whose lines, epitaph and memory a boss uses.
func _song() -> String:
	return get_node("/root/Music").key_for_scene(scene_file_path)


func _key(_who: Node = null) -> String:
	return scene_file_path.get_file().get_basename().trim_suffix("_arena")


## Hard mode and boss rush change the numbers before the fight starts.
func _apply_mode() -> void:
	if run.is_training():
		var room = load("res://levels/training.gd").new()
		room.name = "Training"
		room.arena = self
		room.boss = boss
		room.player = player
		add_child.call_deferred(room)
		return
	if run.is_hard():
		boss.max_health *= run.HARD_BOSS_HEALTH
		boss.health = boss.max_health
		boss.windup_scale = run.HARD_WINDUP
		boss.idle_time *= run.HARD_PAUSES
		player.damage_taken_scale = run.HARD_DAMAGE_TAKEN
	# (Every fight starts with the same 3 potions: normal, hard and the rush.)
	_apply_modifiers()


## Count what happens in the fight.
func _watch_player() -> void:
	player.attack_resolved.connect(func(result: String, _attack):
		if result == "deflected":
			stats.deflects += 1
			if player.parry_streak >= 6:
				_jeer("parried", 0.2)
			if player.parry_streak >= 10:
				Progress.unlock("wall_of_steel")
			if player.parry_streak >= 25:
				Progress.unlock("fortress"))
	player.damaged.connect(func(_amount: float):
		stats.hits += 1
		_jeer("low" if player.health < player.max_health * 0.3 else "hit", 0.38))
	player.action_started.connect(func(what: String):
		if what == "potion":
			stats.potions += 1
			if stats.potions <= 2 and randf() < 0.6 and is_instance_valid(boss) and boss.state != boss.State.DEAD:
				_taunt.call_deferred("potion")
		elif what == "knife":
			stats.knives += 1)
	player.mikiri_countered.connect(func():
		stats.mikiri += 1
		if stats.mikiri >= 5:
			Progress.unlock("mikiri_master"))
	player.counter_landed.connect(func():
		stats["counters"] = stats.get("counters", 0) + 1
		if Progress.add_total("counters") >= 10:
			Progress.unlock("patience"))


func _physics_process(delta: float) -> void:
	# FINISH HIM: click near him (or wait) and the fatality begins.
	if fatality_pending and not fatality_playing:
		_finish_wait += delta
		var near: bool = player.global_position.distance_to(boss.global_position) <= FINISH_REACH
		if (near and Input.is_action_just_pressed("attack")) or _finish_wait >= FINISH_AUTO:
			_start_fatality()
	if not _met_taunted and not fight_over and (intro == null or not is_instance_valid(intro)) \
			and player.global_position.distance_to(boss.global_position) <= TAUNT_REACH:
		_met_taunted = true
		_taunt("meet")
	if not fight_over and (intro == null or not is_instance_valid(intro)):
		stats.time += delta / maxf(Engine.time_scale, 0.01)   # (hitstop slow-motion doesn't count)


## Leaving the fight (menu, retry, next boss): the music fades quickly.
func _exit_tree() -> void:
	_remember_mind()
	var music: Node = get_node_or_null("/root/Music")
	if music != null and music.current == _song():
		music.fade_out(0.4)


## The boss fell: its attacks still on their way (red circles, rings of
## sound, arrows, orbs) vanish with it. A dead boss can't kill you.
func _clear_attacks() -> void:
	for group in ["ground_strike", "shock_ring", "arrow", "orb", "fox_shade"]:
		for attack in get_tree().get_nodes_in_group(group):
			attack.queue_free()
	for hazard in get_tree().get_nodes_in_group("hazard"):
		hazard.set_process(false)
		hazard.visible = false


## This arena's line on the ladder: [name, place, arena, potions, difficulty].
func _fight() -> Array:
	for f in MainMenuScript.FIGHTS:
		if f[2] == scene_file_path:
			return f
	for f in [MainMenuScript.SECRET_FIGHT, MainMenuScript.LAST_FIGHT] + MainMenuScript.DUOS:
		if f[2] == scene_file_path:
			return f
	return []


# ============================ THE RANK ============================
## Par time: a fight this long (or shorter) loses nothing for time.
func par_time() -> float:
	var f: Array = _fight()
	return 75.0 + 20.0 * (f[4] if not f.is_empty() else 3)


## 100 points to start: hits taken and potions drunk cost points, deflects
## and mikiri counters earn some back, and every 2 s over par costs one.
static func rank_for(s: Dictionary, par: float) -> String:
	var score: float = 100.0 - s.hits * 9.0 - s.potions * 5.0 + minf(s.deflects, 30) * 0.6 + s.mikiri * 3.0 + s.get("reckonings", 0) * 4.0 + s.get("bonus", 0) - maxf(s.time - par, 0.0) * 0.5
	if score >= 90.0:
		return "S"
	if score >= 75.0:
		return "A"
	if score >= 55.0:
		return "B"
	if score >= 35.0:
		return "C"
	return "D"


const RANK_COLORS := {"S": Color(1.0, 0.82, 0.3), "A": Color(0.95, 0.55, 0.3), "B": Color(0.75, 0.75, 0.8), "C": Color(0.6, 0.6, 0.62), "D": Color(0.5, 0.45, 0.45)}


## The weapon and charms you won with.
## WEAPON TRIAL (weapons.gd TRIALS): won with his trial weapon? Its title.
func _trial_line() -> String:
	var trial: Array = player.Weapons.trial_for(scene_file_path)
	if trial.is_empty() or str(trial[0]) != str(player.weapon_id):
		return ""
	var first: bool = not scene_file_path in Progress.totals.get("trials", [])
	var done: int = Progress.add_to_list("trials", scene_file_path)
	if done >= 11:
		Progress.unlock("trial_master")
	return ("\nWEAPON TRIAL COMPLETE:  \u201C%s\u201D" if first else "\nWeapon trial:  \u201C%s\u201D") % trial[1]


## Mastery experience for this fight, and a level up if one came.
func _mastery_line(won: bool, rank: String, hard: bool) -> String:
	var W = player.Weapons
	var xp: int = W.mastery_for(won, rank, hard)
	var levels: Array = Progress.add_mastery(str(player.weapon_id), xp)
	var line: String = "\nMastery +%d  (%s, level %d)" % [xp, player.weapon.get("name", ""), levels[1]]
	if levels[1] > levels[0]:
		var points: int = levels[1] - levels[0]
		line += "\nMASTERY UP:  %d new point%s for the %s tree  -  spend %s in the Armory" % [points, "" if points == 1 else "s", player.weapon.get("name", ""), "it" if points == 1 else "them"]
	if levels[1] >= W.MASTERY_MAX:
		Progress.unlock("weapon_master")
	return line


func _loadout_line() -> String:
	var line: String = "Weapon:  %s" % player.weapon.get("name", "Katana")
	var names: Array = []
	for id in player.charms:
		names.append(player.Charms.get_charm(str(id)).get("name", id))
	if not names.is_empty():
		line += "   ·   Charms:  " + ", ".join(names)
	return line


func _stats_line() -> String:
	var line: String = "Time %s   ·   Deflects %d   ·   Hits taken %d   ·   Potions %d" % [Progress.format_time(stats.time), stats.deflects, stats.hits, stats.potions]
	if stats.mikiri > 0:
		line += "   ·   Mikiri %d" % stats.mikiri
	if stats.reckonings > 0:
		line += "   ·   Reckonings %d" % stats.reckonings
	if run != null and not run.modifiers.is_empty() and not stats.get("mods_off", false):
		line += "\n%s   (+%d rank)" % [run.mod_names(), run.mod_bonus()]
	return line


# ============================ ENDINGS ============================
func _fallen() -> String:
	return "%s has fallen." % boss.display_name.capitalize()


func _show_victory() -> void:
	_remember_mind()
	if run != null and run.is_rush():
		_rush_victory()
		return
	var hard: bool = run != null and run.is_hard()
	var rank: String = rank_for(stats, par_time())
	var text: String = _fallen()
	var first_time: bool = Progress.mark_defeated(scene_file_path)
	var best: Dictionary = Progress.submit_record(scene_file_path, hard, stats.time, rank)
	text += "\n" + _stats_line()
	text += "\n" + _loadout_line()
	text += _mastery_line(true, rank, hard)
	text += _trial_line()
	if best.time and best.rank:
		text += "\nNEW BEST TIME AND RANK"
	elif best.time:
		text += "\nNEW BEST TIME"
	elif best.rank:
		text += "\nNEW BEST RANK"
	if hard and best.first:
		text += "\nHard mode conquered."
	elif not hard and first_time and MainMenuScript.on_ladder(scene_file_path):
		text += "\nHard mode unlocked for this foe."
	var next: Array = MainMenuScript.next_fight_after(scene_file_path)
	if scene_file_path == MainMenuScript.SECRET_FIGHT[2]:
		text += "\nYour shadow lies still on the Ashen Peak."
		if first_time:
			text += "\nAbove it, the BLACK SUN has opened its eye.  It waits at the foot of the Journey."
	elif scene_file_path == MainMenuScript.LAST_FIGHT[2]:
		text += "\nThere is no light left to be afraid of.  It is over."
	elif not MainMenuScript.on_ladder(scene_file_path):
		text += _more_lines(first_time)
	elif next.is_empty():
		if MainMenuScript.slain_count() == MainMenuScript.boss_count() and first_time:
			text += "\nAll eleven have fallen. The path is yours.\nBOSS RUSH is open."
	elif not hard:
		end_screen.offer_next(next[2], next[0])
		if first_time:
			text += "\nA new foe awaits:  %s" % next[0]
	_win_achievements(rank)
	end_screen.show_rank(rank, RANK_COLORS[rank])
	end_screen.show_result("VICTORY" if not hard else "VICTORY  (HARD)", Color(1.0, 0.85, 0.3), text, 2.0)


## (levels/duo_arena.gd: which pair opens next.)
func _more_lines(_first_time: bool) -> String:
	return ""


func _show_death() -> void:
	if run != null and run.is_rush():
		var beaten: int = run.rush_index
		var best: bool = Progress.submit_rush(beaten, run.rush_time + stats.time)
		var text: String = "The rush ends at %s.\nBosses beaten: %d / %d   ·   Time %s" % [boss.display_name.capitalize(), beaten, MainMenuScript.boss_count(), Progress.format_time(run.rush_time + stats.time)]
		if best and beaten > 0:
			text += "\nNEW BEST RUSH"
		end_screen.restart_as("Start the rush again", func(): get_tree().change_scene_to_file(run.start_rush()))
		end_screen.show_result("YOU DIED", Color(0.85, 0.15, 0.15), text, 1.5)
		return
	end_screen.show_result("YOU DIED", Color(0.85, 0.15, 0.15), _death_text() + ("" if run != null and run.is_training() else _mastery_line(false, "", false)), 1.5)


## Boss rush: on to the next boss, potions carried over (plus one).
func _rush_victory() -> void:
	var name_now: String = boss.display_name.capitalize()
	var index: int = run.rush_index
	_win_achievements(rank_for(stats, par_time()))
	var next_arena: String = run.rush_won_fight(player.potions, stats.time, stats.hits)
	var text: String = "%s has fallen.   (%d / %d)\n%s" % [name_now, index + 1, MainMenuScript.boss_count(), _stats_line()]
	if next_arena == "":
		var best: bool = Progress.submit_rush(MainMenuScript.boss_count(), run.rush_time)
		Progress.unlock("unbroken_chain")
		text = "All eleven, one after another.\nTotal time %s   ·   Hits taken %d" % [Progress.format_time(run.rush_time), run.rush_hits]
		if best:
			text += "\nNEW BEST RUSH"
		run.mode = "normal"
		end_screen.restart_as("", Callable())
		end_screen.show_result("THE RUSH IS WON", Color(1.0, 0.82, 0.3), text, 2.5)
		return
	text += "\nPotions for the next fight: %d" % run.rush_potions
	end_screen.offer_next(next_arena, MainMenuScript.FIGHTS[run.rush_index][0], "Onward:  %s")
	end_screen.restart_as("", Callable())
	end_screen.show_result("VICTORY", Color(1.0, 0.85, 0.3), text, 2.0)


## YOU DIED: the boss's tip, plus how to beat what it learned about you.
func _death_text() -> String:
	var tip: String = boss.mind.death_tip() if "mind" in boss and boss.mind != null else ""
	var quote: String = "" if _kill_line == "" else (_kill_line if _kill_line.begins_with("(") else "\"%s\"" % _kill_line) + "\n\n"
	return quote + boss.death_hint + ("\n" + tip if tip != "" else "")


# ============================ THE RECKONING ============================
## The player parried enough blows in a row (BossBase.reckoning_parries).
##   1. SLOW-MOTION: the world nearly stops, the camera leans in, a flash.
##   2. TIME STANDS STILL: the boss's skill check (ui/qte.gd).
##   3. Passed: the hero vanishes and reappears behind him in one huge
##      slash, in slow motion. Failed: the moment passes, he shoves you off.
func _on_combo_mastered() -> void:
	if reckoning_active or fight_over or run == null or not run.reckonings_enabled:
		return
	if not player.has_flag("reckoning"):
		return   # only the katana earns the Reckoning
	if player.health <= 0.0 or player.state == 5:   # (5 = CRITICAL: mid-finisher)
		return
	reckoning_active = true
	var hitstop_was: bool = GameFeel.hitstop_enabled
	GameFeel.hitstop_enabled = false
	var sfx: Node = get_node("/root/Sfx")
	# 0. A beat to get ready: the call, a glint, a breath.
	sfx.play("glint", 0.0, 0.0, 0.6)
	GameFeel.floating_text(self, boss.global_position + Vector2(0, -boss.head_height - 60), "RECKONING", Color(1.0, 0.82, 0.4), 36)
	GameFeel.glint(self, boss.global_position + Vector2(0, -boss.body_center), Color(1.0, 0.85, 0.45))
	await get_tree().create_timer(0.1, true, false, true).timeout
	if fight_over or not is_inside_tree() or player.health <= 0.0 or boss.health <= 0.0:
		_reckoning_done(hitstop_was)
		return
	# 1. The world slows to a crawl.
	Engine.time_scale = 0.12
	sfx.play("stance_break", 0.0, 0.0, 0.55)
	GameFeel.screen_pulse(player, 1.0)
	GameFeel.shockwave(self, boss.global_position, Color(1.0, 0.8, 0.4, 0.9), 220.0)
	player.punch_zoom(0.18)
	await get_tree().create_timer(0.2, true, false, true).timeout
	while get_tree().paused and not fight_over:   # the pause menu was opened: wait
		await get_tree().process_frame
	if fight_over or not is_inside_tree():
		_reckoning_done(hitstop_was)
		return
	# 2. Time stands still.
	Engine.time_scale = 1.0
	get_tree().paused = true
	var qte = QteScript.new()
	qte.name = "Reckoning"
	var entry: Array = QteScript.pick(_key(boss), _last_trial)
	_last_trial = entry[0] + entry[1]
	qte.setup(entry)
	qte.speed = 1.15 if run.is_hard() else 1.0
	qte.wide = float(player.weapon.get("qte_wide", 1.0))
	add_child(qte)
	var result: Dictionary = await qte.finished
	# A PERFECT? The chain: a second, faster check for a bigger blow.
	var chain: float = 1.0
	if result.perfect and result.score >= QteScript.PASS and not fight_over:
		var link = QteScript.new()
		link.name = "ReckoningChain"
		var again: Array = entry.duplicate()
		again[1] = "fast_reverse" if not str(entry[1]).ends_with("reverse") else "fast"
		again[2] = "RECKONING CHAIN"
		link.setup(again)
		link.speed = qte.speed * 1.35
		link.wait = 0.6
		link.wide = qte.wide
		link.accent = Color(1.0, 0.45, 0.3)
		add_child(link)
		var second: Dictionary = await link.finished
		if second.score >= QteScript.PASS:
			chain = CHAIN_PERFECT if second.perfect else CHAIN_GOOD
	get_tree().paused = false
	player.dodge_buffer_timer = 0.0   # presses made in the trial stay in the trial
	player.attack_buffer_timer = 0.0
	# 3. The blow (or the shove).
	if result.score >= QteScript.PASS:
		await _reckoning_strike(result.score, result.perfect, chain)
	else:
		_reckoning_fail()
	_reckoning_done(hitstop_was)


func _reckoning_done(hitstop_was: bool) -> void:
	Engine.time_scale = 1.0
	GameFeel.hitstop_enabled = hitstop_was
	reckoning_active = false


## The chain's reward: the Reckoning hits this much harder.
const CHAIN_GOOD: float = 1.5
const CHAIN_PERFECT: float = 1.8

func _reckoning_strike(score: float, perfect: bool, chain: float = 1.0) -> void:
	stats.reckonings += 1
	if perfect:
		Progress.unlock("reckoning_day")
	if Progress.add_total("reckonings") >= 20:
		Progress.unlock("judge")
	var sfx: Node = get_node("/root/Sfx")
	var from: Vector2 = player.global_position
	var through: Vector2 = boss.global_position - from
	if through.length() < 1.0:
		through = Vector2.UP
	player._change_state(0)   # MOVE
	player._set_pass_through_enemies(true)   # (solid again once out of his body)
	# Behind him (unless a wall is there: then beside him, on our side).
	var target: Vector2 = boss.global_position + through.normalized() * 80.0
	if player.test_move(player.global_transform, target - from):
		target = boss.global_position - through.normalized() * 70.0
	player.mikiri_timer = 1.2   # untouchable through the whole blow
	Engine.time_scale = 0.2
	# A trail of ghosts along the dash, then the hero is just... there.
	for k in 6:
		player.global_position = from.lerp(target, (k + 1) / 6.0)
		player._leave_afterimage()
	player.global_position = target
	player.velocity = Vector2.ZERO
	player.facing = (boss.global_position - target).normalized()
	# One huge slash line through him.
	var slash := Line2D.new()
	slash.width = 10.0
	slash.default_color = Color(1.0, 0.95, 0.85)
	slash.material = GameFeel.unshaded()
	slash.z_index = 8
	var chest := Vector2(0, -boss.body_center)
	var dir: Vector2 = through.normalized()
	slash.points = PackedVector2Array([from + chest * 0.5 - dir * 40.0, target + chest * 0.5 + dir * 40.0])
	add_child(slash)
	var fade := slash.create_tween().set_ignore_time_scale(true)
	fade.tween_property(slash, "width", 0.0, 0.5).set_ease(Tween.EASE_IN)
	fade.tween_callback(slash.queue_free)
	sfx.play("critical", 4.0, 0.0, 0.8)
	sfx.play("deflect", 0.0, 0.0, 0.5)
	GameFeel.impact(self, boss.global_position + chest, dir, Color(1.0, 0.85, 0.5), 3.0)
	GameFeel.blood(self, boss.global_position + chest, boss.global_position, dir, 3.0)
	player.kick(dir, 18.0)
	player.punch_zoom(0.2)
	player.shake(12.0, 0.5)
	GameFeel.screen_pulse(player, 1.0)
	boss.receive_reckoning(score, perfect, chain)
	if chain > 1.0:
		GameFeel.floating_text(self, player.global_position + Vector2(0, -150), "CHAIN  x%.1f" % chain, Color(1.0, 0.5, 0.3), 30)
		Progress.unlock("chain_breaker")
	if perfect:
		GameFeel.floating_text(self, player.global_position + Vector2(0, -120), "PERFECT RECKONING", Color(1.0, 0.9, 0.5), 26)
	await get_tree().create_timer(0.55, true, false, true).timeout
	# Time comes back up to speed.
	for k in 6:
		Engine.time_scale = lerpf(0.2, 1.0, (k + 1) / 6.0)
		await get_tree().create_timer(0.05, true, false, true).timeout


func _reckoning_fail() -> void:
	GameFeel.floating_text(self, player.global_position + Vector2(0, -110), "THE MOMENT PASSES", Color(0.85, 0.35, 0.3), 22)
	get_node("/root/Sfx").play("heavy_swing", 0.0, 0.05, 0.8)
	player.receive_blast(8.0, boss.global_position)


# ============================ FINISHERS ============================
## His first bar is gone: the phase-break cinematic (slow-motion, ink slash).
func _on_phase_break() -> void:
	if fight_over:
		return
	var f = FinisherScript.new()
	f.name = "PhaseBreak"
	f.mode = "phase"
	f.arena = self
	f.boss = boss
	f.player = player
	add_child(f)
	f.play_phase_break()


## His last bar is gone, but he kneels: FINISH HIM.
func _on_finish_him() -> void:
	if fight_over:
		return
	fight_over = true          # (the clock stops; nothing can kill you now)
	fatality_pending = true
	_finish_wait = 0.0
	player.mikiri_timer = 1.0e6   # untouchable until it's over
	_clear_attacks()
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		music.fade_out(2.5)
	_finisher = FinisherScript.new()
	_finisher.name = "Fatality"
	_finisher.mode = "fatality"
	_finisher.arena = self
	_finisher.boss = boss
	_finisher.player = player
	_finisher.boss_key = _key(boss)
	add_child(_finisher)
	_finisher.show_finish_him()


func _start_fatality() -> void:
	fatality_playing = true
	_count_fatality()
	stats["fatality"] = true
	_finisher.done.connect(func():
		player.mikiri_timer = 0.0
		boss.complete_fatality())
	_finisher.play_fatality()


## The modifiers picked in the menu (effects/run.gd, MODIFIERS).
func _apply_modifiers() -> void:
	# A challenge: only for bosses you've already slain (a first fight is a fair one).
	if not run.modifiers.is_empty() and not run.is_rush() and not Progress.is_defeated(scene_file_path):
		stats["bonus"] = 0
		stats["mods_off"] = true
		return
	stats["bonus"] = run.mod_bonus()
	if run.has_mod("no_potions"):
		player.max_potions = 0
		player.potions = 0
		player.can_refill_potion = false
	if run.has_mod("one_hit"):
		player.damage_taken_scale = 1000.0
	if run.has_mod("frenzy"):
		for b in bosses:
			b.windup_scale *= 0.67
			b.idle_time *= 0.6
			b.recover_time *= 0.6
			b.move_speed *= 1.5
	if run.has_mod("no_knives"):
		player.max_knives = 0
		player.knives = 0
	if run.has_mod("iron_stance"):
		for b in bosses:
			b.max_posture *= 2.0


# ============================ ACHIEVEMENTS ============================
## A fight is won: everything that a win can unlock (effects/achievements.gd).
func _win_achievements(rank: String) -> void:
	var M = MainMenuScript
	Progress.unlock("first_blood")
	var slain: int = M.slain_count()
	if slain >= 6:
		Progress.unlock("halfway")
	if slain >= M.boss_count():
		Progress.unlock("the_path")
	if run != null and run.is_hard():
		Progress.unlock("tempered")
	var all_hard := true
	var all_s := true
	for f in M.FIGHTS:
		if not Progress.is_defeated_hard(f[2]):
			all_hard = false
		var s_normal: bool = str(Progress.record(f[2], false).get("rank", "")) == "S"
		var s_hard: bool = str(Progress.record(f[2], true).get("rank", "")) == "S"
		if not (s_normal or s_hard):
			all_s = false
	if all_hard:
		Progress.unlock("ashen_steel")
	if rank == "S":
		Progress.unlock("flawless_form")
	if all_s:
		Progress.unlock("master")
	if stats.hits == 0:
		Progress.unlock("untouched")
	if stats.potions == 0:
		Progress.unlock("abstinent")
	if stats.time < 60.0:
		Progress.unlock("swift")
	if run != null and not run.modifiers.is_empty():
		Progress.unlock("self_imposed")
		if run.is_ultimate():
			Progress.unlock("ashen_death")
	if scene_file_path == M.SECRET_FIGHT[2]:
		Progress.unlock("shadow")
	if scene_file_path == M.LAST_FIGHT[2]:
		Progress.unlock("black_sun")
	if bosses.size() > 1:
		Progress.unlock("two_graves")
		if M.DUOS.all(func(d): return Progress.is_defeated(d[2])):
			Progress.unlock("every_pair")
	# weapons and charms
	var wid: String = str(player.weapon_id)
	var per_weapon := {"odachi": "heavy_hand", "daggers": "thousand_cuts", "yari": "long_reach", "talisman": "ash_sorcerer", "kusarigama": "chain_reaper", "fists": "iron_knuckles", "bow": "far_sight"}
	if per_weapon.has(wid):
		Progress.unlock(per_weapon[wid])
	if Progress.add_to_list("weapons_won", wid) >= player.Weapons.ORDER.size():
		Progress.unlock("armory")
	if player.charms.size() >= 2:
		Progress.unlock("charmed")


func _count_fatality() -> void:
	var music: Node = get_node_or_null("/root/Music")
	if music == null:
		return
	Progress.add_to_list("fatalities", _key(boss))
	var done: Array = Progress.totals.get("fatalities", [])
	for f in MainMenuScript.FIGHTS:
		if not music.key_for_scene(f[2]) in done:
			return
	Progress.unlock("executioner")


# ============================ TAUNTS ============================
var _last_taunt: float = -99.0
const JEER_GAP: float = 13.0     # he has to breathe between insults

## Now and then he comments on the fight: a blow landed, you are nearly dead,
## you will not stop parrying.
func _jeer(when: String, chance: float) -> void:
	if fight_over or fatality_pending or stats.time - _last_taunt < JEER_GAP or player.health <= 0.0 or randf() > chance:
		return
	if is_instance_valid(boss) and boss.health > 0.0 and get_node_or_null("Taunt") == null:
		_taunt.call_deferred(when)


## The boss spits a line at you (effects/taunts.gd). Returns it ("" if none).
func _taunt(when: String, who: Node = null) -> String:
	if who == null:
		who = boss
	if run != null and run.is_training():
		return ""
	if run != null and not run.taunts_enabled:
		return ""
	var key: String = _key(who)
	var kind: String = when
	if when == "meet" and "mind" in who and who.mind != null and who.mind.familiarity() > 0:
		var what: float = randf()
		if what < 0.6:   # he remembers you... or he knows your weapon
			kind = "arms" if who.mind.has("arms") and what < 0.25 else "again"
	var line: String = TauntScript.arms(key, str(player.weapon_id)) if kind == "arms" else TauntScript.pick(key, kind)
	if line == "" or who == null or not is_instance_valid(who):
		return ""
	var old: Node = get_node_or_null("Taunt")
	if old != null:
		old.name = "OldTaunt"
		old.queue_free()
	_last_taunt = stats.time
	var bubble = TauntBubbleScript.new()
	bubble.name = "Taunt"
	bubble.target = who
	bubble.text = line
	bubble.head = who.head_height
	bubble.voice = key
	add_child(bubble)
	return line


# ============================ THE BOSS REMEMBERS YOU ============================
## What the boss learned about you lives in the game file: the next fight
## with him starts where this one left off. Only normal fights TEACH him
## (hard mode, the rush and modifiers face what he learned, and don't change it).
var _mind_saved: bool = false
var _adapt_taunt_at: float = -99.0   # (his clock: he doesn't comment on everything)

func _restore_mind() -> void:
	if Progress.persist:   # (tests: every fight starts from a stranger)
		for b in bosses:
			_wake_mind(b)


func _wake_mind(b: Node) -> void:
	if b == null or not "mind" in b or b.mind == null:
		return
	var known: Dictionary = Progress.mind_state(_key(b))
	b.mind.restore(known)
	if b.mind.familiarity() > 0:
		var note: String = "%s REMEMBERS YOU" % b.short_name
		get_tree().create_timer(1.2).timeout.connect(func():
			if is_instance_valid(b) and b.health > 0.0:
				GameFeel.floating_text(self, b.global_position + Vector2(0, -b.head_height - 50), note, Color(0.75, 0.6, 1.0), 22))
	elif known.is_empty() and b.mind.hear(Progress.minds.values()):
		get_tree().create_timer(1.2).timeout.connect(func():
			if is_instance_valid(b) and b.health > 0.0:
				GameFeel.floating_text(self, b.global_position + Vector2(0, -b.head_height - 50), "%s HAS HEARD OF YOU" % b.short_name, Color(0.75, 0.6, 1.0), 22))


func _remember_mind() -> void:
	if not Progress.persist:
		return
	if _mind_saved or boss == null or not is_instance_valid(boss) or not "mind" in boss or boss.mind == null:
		return
	if bosses.size() > 1 or (run != null and (run.mode != "normal" or not run.modifiers.is_empty())):
		return
	var music: Node = get_node_or_null("/root/Music")
	if music == null:
		return
	_mind_saved = true
	Progress.store_mind(music.key_for_scene(scene_file_path), boss.mind.to_state())
