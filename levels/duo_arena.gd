extends "res://levels/boss_arena.gd"
## TWO AT ONCE: a pair of bosses in one arena (ui/main_menu.gd DUOS).
##   - they take TURNS: one strikes, the other circles and waits for his moment
##     (BossBase.partner, is_waiting)
##   - each has one, shorter health bar and does not rise again...
##   - ...but when one falls the other GRIEVES: he heals a little and fights the
##     way he does in his second phase. So: who do you kill first?
##   - only the last one standing kneels for the fatality.
## They know you as well as they do in their own fights, but learn nothing here.

const Looks = preload("res://ui/boss_portrait.gd")
const HEALTH: float = 0.62        # of what each has alone
const HARDER_TO_BREAK: float = 0.9

@export var song: String = ""     # whose theme plays
var _answered: bool = false


func _prepare_bosses() -> void:
	for i in 2:
		var b: BossBase = bosses[i]
		b.partner = bosses[1 - i]
		b.rises_again = false
		b.player_potions = 4
		b.max_health *= HEALTH
		b.health = b.max_health
		b.max_posture *= HARDER_TO_BREAK
		b.strafe_direction = 1.0 if i == 0 else -1.0
	bosses[1]._last_blow = 0.01   # (the first one opens)
	player.attack_resolved.connect(func(result: String, attack):   # whoever hurt you last gets the last word
		if result == "hit" and attack != null and attack.attacker in bosses and not fight_over and not reckoning_active and attack.attacker.health > 0.0:
			boss = attack.attacker)


func _song() -> String:
	return song if song != "" else _key(bosses[0])


## enemies/iron_warden.tscn -> "warden".
func _key(who: Node = null) -> String:
	var called: String = (who if who != null else boss).scene_file_path.get_file().get_basename()
	for key in Looks.LOOKS:
		if Looks.LOOKS[key][0] == called:
			return key
	return "warden"


func _on_boss_defeated(who: Node) -> void:
	for b in bosses:
		if b != who and b.health > 0.0:
			_left_alone(b)
			return
	super(who)


func _left_alone(b: Node) -> void:
	boss = b
	if run != null and run.finishers_enabled:
		b.awaits_fatality = true
	await get_tree().create_timer(0.9).timeout   # he stops, and looks at the body
	if is_instance_valid(b) and b.health > 0.0 and player.health > 0.0:
		b.grieve()


func _physics_process(delta: float) -> void:
	super(delta)
	if _met_taunted and not _answered and stats.time > 6.0:
		_answered = true
		var other: Node = bosses[1] if boss == bosses[0] else bosses[0]
		if other.health > 0.0 and not fight_over:
			_taunt("meet", other)


func par_time() -> float:
	return super() + 45.0


func _fallen() -> String:
	return "%s have fallen." % str(_fight()[0]).capitalize() if not _fight().is_empty() else "Both have fallen."


func _more_lines(first_time: bool) -> String:
	if not first_time:
		return ""
	var left: int = MainMenuScript.DUOS.filter(func(d): return not Progress.is_defeated(d[2])).size()
	return "\nEvery pair lies in the ash." if left == 0 else "\n%d pair%s left." % [left, "" if left == 1 else "s"]
