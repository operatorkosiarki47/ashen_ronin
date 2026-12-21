extends CanvasLayer
## THE TRAINING ROOM (Run.mode "training", from the Character menu): the
## Iron Warden's arena, but he stands still like a straw dummy and never
## dies. A panel counts what your weapon does: every hit, damage per second,
## bleed and burn. Press T and he fights back (to practise deflects and the
## weapon's dodges); press T again and he stands still.
## Nothing here counts: no records, no mastery, and he learns nothing.

const WINDOW: float = 5.0     # damage per second over this many seconds

var arena: Node
var boss: Node
var player: Node
var fights_back: bool = false

var _panel: Control
var _hits: Array = []         # [time, damage]
var _clock: float = 0.0
var _last_hp: float = 0.0
var _last_hit: float = 0.0
var _total: float = 0.0
var _biggest: float = 0.0
var _stuck: float = 0.0       # seconds he's been staggered or broken (while still)


func _ready() -> void:
	layer = 6
	boss.display_name = "TRAINING  ·  " + boss.display_name
	_last_hp = boss.health
	_set_fights_back(false)
	_panel = Control.new()
	_panel.position = Vector2(20, 130)
	_panel.size = Vector2(300, 230)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)


func _set_fights_back(on: bool) -> void:
	fights_back = on
	boss.set_physics_process(on)
	if not on:
		boss.velocity = Vector2.ZERO
		if boss.state != 5:      # (not BROKEN: let him stay open for a critical)
			boss._change_state(0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		_set_fights_back(not fights_back)
		GameFeel.floating_text(arena, boss.global_position + Vector2(0, -boss.head_height - 40),
				"HE FIGHTS BACK" if fights_back else "HE STANDS STILL", Color(1.0, 0.8, 0.5), 22)


func _physics_process(delta: float) -> void:
	_clock += delta
	# Count every bit of health he lost (cuts, bolts, bleed, burn, criticals).
	if boss.health < _last_hp - 0.001:
		var dmg: float = _last_hp - boss.health
		_hits.append([_clock, dmg])
		_last_hit = dmg
		_total += dmg
		_biggest = maxf(_biggest, dmg)
	while not _hits.is_empty() and _hits[0][0] < _clock - WINDOW:
		_hits.pop_front()
	# He never dies: below half, he's whole again.
	if boss.health < boss.max_health * 0.5:
		boss.health = boss.max_health
		GameFeel.floating_text(arena, boss.global_position + Vector2(0, -boss.head_height - 70), "RESTORED", Color(0.6, 0.9, 1.0), 18)
	_last_hp = boss.health
	# Standing still: staggers and stance breaks wear off by themselves.
	if not fights_back:
		boss.velocity = Vector2.ZERO
		if boss.state != 0:
			_stuck += delta
			if _stuck > (3.0 if boss.state == 5 else 1.2):
				boss.posture = 0.0
				boss._change_state(0)
				_stuck = 0.0
		else:
			_stuck = 0.0
	_panel.queue_redraw()


func dps() -> float:
	var sum: float = 0.0
	for h in _hits:
		sum += h[1]
	return sum / WINDOW


func _draw_panel() -> void:
	var font: Font = _panel.get_theme_font("font")
	_panel.draw_rect(Rect2(Vector2.ZERO, _panel.size), Color(0, 0, 0, 0.55))
	_panel.draw_rect(Rect2(Vector2.ZERO, _panel.size), Color(0.85, 0.66, 0.36, 0.8), false, 1.0)
	var gold := Color(1.0, 0.85, 0.5)
	var text := Color(0.92, 0.88, 0.8)
	var dim := Color(0.65, 0.62, 0.58)
	_panel.draw_string(font, Vector2(12, 26), "TRAINING:  " + str(player.weapon.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, gold)
	var rows: Array = [
		["Last hit", "%.1f" % _last_hit],
		["Damage / second", "%.1f" % dps()],
		["Biggest hit", "%.1f" % _biggest],
		["Total", "%d" % int(_total)],
		["Stance", "%d%%" % int(100.0 * boss.posture / maxf(boss.max_posture, 1.0))],
	]
	var aff: Node = boss.get_node_or_null("Afflictions")
	if aff != null and "bleed" in aff:
		rows.append(["Bleed", "%d%%" % int(aff.bleed)])
	var y: float = 54.0
	for r in rows:
		_panel.draw_string(font, Vector2(12, y), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, text)
		_panel.draw_string(font, Vector2(170, y), r[1], HORIZONTAL_ALIGNMENT_RIGHT, 118, 15, gold)
		y += 22.0
	var settings: Node = get_node_or_null("/root/Settings")
	var pause_key: String = settings.key_short("pause") if settings != null else "P"
	_panel.draw_string(font, Vector2(12, _panel.size.y - 30), "T:  he %s" % ("fights back" if fights_back else "stands still"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, dim)
	_panel.draw_string(font, Vector2(12, _panel.size.y - 10), "%s:  pause / leave" % pause_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, dim)
