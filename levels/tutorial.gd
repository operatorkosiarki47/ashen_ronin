extends CanvasLayer
## THE TUTORIAL (Run.mode "tutorial", from the main menu): seven short
## lessons against the Iron Warden, one thing at a time. He only does what
## the lesson needs, slowly, and nobody can die. A card at the top says what
## to do; its marks fill as you do it. Enter skips a lesson.
## Always taught with the katana (your own weapon is left as it was).
## Nothing counts: no records, no mastery, and he learns nothing.

signal lesson_done(index: int)

const Gothic = preload("res://ui/gothic.gd")
const SLASH: int = 0     # (IronWarden.Move)
const THRUST: int = 2
const IDLE: int = 0      # (BossBase.State)
const BROKEN: int = 5
const GAP: float = 0.9          # a breath between his attacks
const REST: float = 1.1         # ...and between lessons

## [title, how many times, what to do]. {action} becomes your own key.
const LESSONS: Array = [
	["MOVE", 1, "Walk with {move_up} {move_left} {move_down} {move_right}.  You always face the cursor."],
	["ATTACK", 3, "Get close, aim at him and press {attack}."],
	["PARRY", 3, "Aim at him.  When his blade flashes white, press {deflect}."],
	["DODGE THE RED", 2, "Red attacks cannot be parried.  Press {dodge} just before he hits you."],
	["BREAK HIM", 1, "Hits and parries fill his stance bar.  When it breaks, press {attack} beside him."],
	["SKILL CHECK", 1, "Parry 3 blows in a row.  Then stop the needle in the bright zone with {dodge}."],
	["HEAL", 1, "You are hurt.  Press {heal} to drink.  Parries refill your flasks."],
]
const LAST_WORDS: String = "{throw} throws a knife.  {skill} is your weapon's own art.  Now go and use it."

var arena: Node
var boss: Node
var player: Node

var lesson: int = -1
var count: int = 0
var finished: bool = false

var _card: Control
var _wait: float = 0.0          # >0: the last lesson is done, a breath
var _gap: float = 0.0
var _walked: float = 0.0
var _was_at: Vector2
var _checks_before: int = 0
var _flash: float = 0.0


func _ready() -> void:
	layer = 6
	player.equip("katana")
	player.respawn_on_death = true
	player.damage_taken_scale = 0.4
	boss.idle_time = 99999.0      # he strikes only when the lesson says so
	boss.break_free_hits = 99999
	boss.broken_time = 8.0
	_was_at = player.global_position
	player.attack_resolved.connect(_on_blow)
	player.action_started.connect(func(what: String):
		if what == "potion" and lesson == 6:
			_did_it())
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.draw.connect(_draw_card)
	add_child(_card)
	_begin(0)


func _begin(index: int) -> void:
	lesson = index
	count = 0
	_gap = 1.6
	_wait = 0.0
	boss.reckoning_parries = 99999
	boss.parry_chain = 0
	boss.posture = 0.0
	if boss.state == BROKEN:
		boss._change_state(IDLE)
	if index >= LESSONS.size():
		_finish()
		return
	match index:
		4: boss.posture = boss.max_posture * 0.7
		5:
			boss.reckoning_parries = 3
			boss._reckon_timer = 0.0
			_checks_before = arena.stats.reckonings
		6:
			player.potions = maxi(player.potions, 1)
			player.health = player.max_health * 0.35
			player.health_bar.set_ratio(0.35)
	_card.queue_redraw()


func _finish() -> void:
	finished = true
	var progress: Node = get_node("/root/Progress")
	progress.tutorial_done = true
	progress.save_progress()
	_card.queue_redraw()


func _did_it() -> void:
	if finished or _wait > 0.0:
		return
	count += 1
	_flash = 1.0
	if count >= LESSONS[lesson][1]:
		_wait = REST
		get_node("/root/Sfx").play("refill")
		lesson_done.emit(lesson)
	_card.queue_redraw()


## A blow of his reached you: parried, dodged or taken?
func _on_blow(result: String, attack: Node) -> void:
	if lesson == 2 and result == "deflected":
		_did_it()
	elif lesson == 3 and result == "dodged" and attack != null and attack.unblockable:
		_did_it()


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta * 2.0, 0.0)
	_card.queue_redraw()
	if finished:
		_keep_whole()
		return
	if _wait > 0.0:
		_keep_whole()
		_wait -= delta
		if _wait <= 0.0:
			_begin(lesson + 1)
		return
	match lesson:
		0:
			_walked += player.global_position.distance_to(_was_at)
			_was_at = player.global_position
			if _walked > 260.0:
				_did_it()
		1:
			if boss.health < boss.max_health:   # one of your cuts landed
				_did_it()
		2: _strike([[SLASH, 1.0]], 185.0, delta)
		3: _strike([[THRUST, 1.1]], 430.0, delta)
		4:
			if player.state == player.State.CRITICAL:
				_did_it()
			elif boss.state != BROKEN:
				boss.posture = maxf(boss.posture, boss.max_posture * 0.7)
		5:
			_strike([[SLASH, 0.9], [SLASH, 0.8], [SLASH, 0.8]], 185.0, delta)
			if arena.stats.reckonings > _checks_before:
				_did_it()
			elif not arena.reckoning_active:
				boss._reckon_timer = 0.0      # missed it? The next three count again
	_keep_whole()


## He never dies, and never gets angry.
func _keep_whole() -> void:
	if boss.health > 0.0:
		boss.health = boss.max_health
	boss.enrage_pending = false


func _strike(combo: Array, reach: float, delta: float) -> void:
	if boss.state != IDLE or arena.reckoning_active or player.state == player.State.HURT:
		_gap = GAP
		return
	_gap -= delta
	if _gap <= 0.0 and boss.global_position.distance_to(player.global_position) < reach:
		boss._start_combo(combo)


## Enter: this lesson is over (or, at the end, back to the menu).
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		if finished:
			load("res://ui/main_menu.gd").go_to_menu(get_tree())
		elif _wait <= 0.0 and not arena.reckoning_active:
			_begin(lesson + 1)


## Your own keys, wherever a text names an action.
func words(text: String) -> String:
	var settings: Node = get_node("/root/Settings")
	for a in settings.ACTIONS:
		text = text.replace("{%s}" % a[0], settings.key_name(a[0]))
	return text


func _draw_card() -> void:
	# (right of your health bar, and flat: his head stays in sight)
	var box := Rect2(326, 10, _card.size.x - 340, 78)
	var mid: float = box.get_center().x
	var gold := Color(1.0, 0.8, 0.46)
	var pale := Color(0.97, 0.95, 0.9)
	var dim := Color(0.72, 0.7, 0.66)
	_card.draw_rect(box, Color(0.03, 0.028, 0.032, 0.88))
	_card.draw_rect(box, Color(0.6, 0.5, 0.36, 0.9).lerp(gold, _flash), false, 1.6 + _flash * 2.0)
	if finished:
		Gothic.text(_card, Vector2(mid, 36), "YOU ARE READY", 24, gold, 0.5, 3)
		Gothic.text(_card, Vector2(mid, 60), words(LAST_WORDS), 18, pale, 0.5)
		Gothic.text(_card, Vector2(mid, 80), "Enter:  back to the menu", 15, dim, 0.5)
		return
	var it: Array = LESSONS[clampi(lesson, 0, LESSONS.size() - 1)]
	Gothic.text(_card, Vector2(box.position.x + 16, 36), "%d / %d" % [lesson + 1, LESSONS.size()], 16, dim)
	Gothic.text(_card, Vector2(box.end.x - 16, 36), "Enter:  skip", 15, dim, 1.0)
	Gothic.text(_card, Vector2(mid, 38), it[0], 26, gold, 0.5, 3)
	Gothic.text(_card, Vector2(mid, 70), words(it[2]), 18, pale, 0.5)
	for i in it[1]:      # one mark for every time
		var c := Vector2(box.position.x + 78 + i * 24.0, 31)
		var gem := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)])
		_card.draw_colored_polygon(gem, gold if i < count else Color(0.12, 0.115, 0.11))
		gem.append(gem[0])
		_card.draw_polyline(gem, gold if i < count else dim, 1.6, true)
