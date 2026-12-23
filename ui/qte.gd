extends CanvasLayer
## THE RECKONING: a skill check (like Dead by Daylight's). Parry a boss's
## attacks enough times in a row (BossBase.reckoning_parries) and time stops:
## a circle appears, a needle sweeps around it ONCE. Strike while it's in the
## white zone (SUCCESS) or the small solid part at its start (GREAT = perfect).
## Miss, or let the needle pass, and the moment is gone.
## (levels/boss_arena.gd does the slow-motion and the reward: a critical hit.)
##
## When it ends it sends `finished` with {"score": 0..1, "perfect", "kind"}.
## Passed = score >= PASS.

signal finished(result: Dictionary)

const PASS: float = 0.6

## Every boss's skill check: [kind, variant, title, how to play].
## Variants: "" (clockwise), "fast", "reverse" (counter-clockwise),
## "fast_reverse". TUNE sets each boss's speed and zone sizes.
const SETS := {
	"warden": [["skill", "", "THE HAMMER FALLS", "Strike in the white zone   [Space / Click]"]],
	"jailer": [["skill", "", "SLIP THE HOOK", "Strike in the white zone   [Space / Click]"]],
	"rhino": [["skill", "", "THE STAMPEDE", "Strike in the white zone   [Space / Click]"]],
	"archer": [["skill", "fast", "READ THE WIND", "Strike in the white zone   [Space / Click]"]],
	"duelist": [["skill", "reverse", "THE MIRROR", "Strike in the white zone   [Space / Click]"]],
	"monk": [["skill", "", "THE SUTRA", "Strike in the white zone   [Space / Click]"]],
	"widow": [["skill", "reverse", "THE LAST WALTZ", "Strike in the white zone   [Space / Click]"]],
	"shaman": [["skill", "", "THE STORM", "Strike in the white zone   [Space / Click]"]],
	"reaper": [["skill", "fast", "EVERY SWING ECHOES", "Strike in the white zone   [Space / Click]"]],
	"fox": [["skill", "fast_reverse", "WHICH ONE IS REAL?", "Strike in the white zone   [Space / Click]"]],
	"ronin": [["skill", "fast_reverse", "MIRROR OF ASH", "Strike in the white zone   [Space / Click]"]],
	"black_sun": [["skill", "fast", "THE LAST LIGHT", "Strike in the white zone   [Space / Click]"]],
	"toller": [["skill", "", "THE TOLLING", "Strike in the white zone   [Space / Click]"]],
}

## Per boss: [seconds for one sweep, good zone (degrees), great zone (degrees)].
const TUNE := {
	"warden": [1.15, 52.0, 13.0], "jailer": [1.1, 50.0, 12.0], "rhino": [1.1, 52.0, 13.0],
	"archer": [0.95, 46.0, 11.0], "duelist": [1.0, 44.0, 11.0], "monk": [1.0, 46.0, 11.0],
	"widow": [1.0, 44.0, 10.0], "shaman": [1.05, 46.0, 11.0], "reaper": [0.9, 42.0, 10.0],
	"fox": [0.9, 40.0, 10.0], "ronin": [0.85, 38.0, 9.0], "black_sun": [0.85, 36.0, 9.0], "toller": [1.05, 48.0, 12.0],
}

const Gothic = preload("res://ui/gothic.gd")
const GOLD := Color(1.0, 0.88, 0.62)
const RED := Color(0.72, 0.17, 0.14)
const RADIUS: float = 78.0

var kind: String = "skill"
var variant: String = ""
var title: String = "RECKONING"
var hint: String = ""
var boss_key: String = "warden"
var speed: float = 1.0          # hard mode: a faster needle
var accent: Color = GOLD

var score: float = 0.0
var perfect: bool = true

## Seconds the check stands there before the needle starts: a ring closes on
## the dial. You were in the middle of a fight, so clicks do NOTHING yet, and
## neither do they while the needle leaves the top (EARLY).
static var ready_time: float = 0.45
const EARLY: float = 1.05       # (radians: 60 degrees; the zone never starts before 130)
var wait: float = -1.0          # this check's own waiting time (-1 = ready_time)
var wide: float = 1.0           # bigger zones (mastery: "Clear Eye")

var _ui: Control
var _veil: ColorRect     # the world drained to ash
var _sun: ColorRect      # the black sun in the middle of the dial
var _phase: String = "in"       # in -> play -> out
var _phase_t: float = 0.0
var _t: float = 0.0
var _stamp: String = ""
var _flash: float = 0.0
var _shake: float = 0.0
var _rng := RandomNumberGenerator.new()

# The skill check.
var _sk_angle: float = 0.0      # how far the needle has swept (0..TAU)
var _sk_dir: float = 1.0        # 1 clockwise, -1 counter-clockwise
var _sk_spin: float = 1.1       # seconds for one full sweep
var _sk_zone: float = 0.0       # where the zone starts (swept angle)
var _sk_good: float = 0.0       # zone size (radians)
var _sk_great: float = 0.0      # the great part, at the zone's start
var _sk_hit_at: float = -1.0    # where the strike landed


## Pick this boss's skill check.
static func pick(key: String, _avoid: String = "") -> Array:
	var options: Array = SETS.get(key, SETS.warden)
	var entry: Array = options.pick_random().duplicate()
	entry.append(key if SETS.has(key) else "warden")
	return entry


func setup(entry: Array) -> void:
	kind = entry[0]
	variant = entry[1]
	title = entry[2]
	hint = _with_keys(entry[3])
	if entry.size() > 4:
		boss_key = entry[4]


func _ready() -> void:
	layer = 13
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_veil = Gothic.veil(Color(0.5, 0.45, 0.44), 0.12)
	add_child(_veil)
	_sun = Gothic.eclipse(Vector2.ZERO, RADIUS - 8.0, Color(0.6, 0.45, 0.33), 1.0)
	add_child(_sun)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	var tune: Array = TUNE.get(boss_key, TUNE.warden)
	_sk_spin = tune[0] / speed * (0.85 if variant.begins_with("fast") else 1.0)
	if wait < 0.0:
		wait = ready_time
	_sk_good = deg_to_rad(tune[1]) * wide
	_sk_great = deg_to_rad(tune[2]) * wide
	_sk_dir = -1.0 if variant.ends_with("reverse") else 1.0
	# The zone: somewhere in the second half of the sweep, never at the very end.
	_sk_zone = _rng.randf_range(deg_to_rad(130.0), TAU - _sk_good - deg_to_rad(25.0))
	_sfx("glint", -2.0, 0.0, 1.25)   # the warning ding


func _sfx(sound: String, db: float = 0.0, vary: float = 0.05, pitch: float = 1.0) -> void:
	var s: Node = get_node_or_null("/root/Sfx")
	if s != null:
		s.play(sound, db, vary, pitch)


func _process(delta: float) -> void:
	_t += delta
	_phase_t += delta
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_shake = maxf(_shake - delta * 5.0, 0.0)
	match _phase:
		"in":
			test_strike = false
			if _phase_t >= wait:
				_phase = "play"
				_phase_t = 0.0
				_sfx("ui_move", 0.0, 0.0, 1.3)
		"play":
			_tick_skill(delta)
		"out":
			if _phase_t >= 0.5:
				finished.emit({"score": score, "perfect": perfect, "kind": kind})
				queue_free()
				return
	_ui.queue_redraw()


## Nothing pauses or unpauses the game while a check runs.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()


## Tests set this to "press" Space once.
var test_strike: bool = false

func _strike_pressed() -> bool:
	if test_strike:
		test_strike = false
		return true
	return Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("attack")


func _tick_skill(delta: float) -> void:
	# The press is judged where the needle IS on screen, before it moves on.
	if _strike_pressed() and _sk_angle >= EARLY:
		_sk_hit_at = _sk_angle
		var into: float = _sk_angle - _sk_zone
		if into >= 0.0 and into <= _sk_great:
			_end(1.0, true)        # GREAT
		elif into >= 0.0 and into <= _sk_good:
			_end(0.8, false)       # GOOD
		else:
			_shake = 1.0
			_end(0.0, false)       # missed
		return
	_sk_angle += TAU / _sk_spin * delta
	if _sk_angle >= TAU:
		_sk_angle = TAU
		_end(0.0, false)           # the needle passed: too late


## The check is over: score it and stamp the result.
func _end(s: float, perf: bool) -> void:
	if _phase != "play":
		return
	score = clampf(s, 0.0, 1.0)
	perfect = perf and score >= 0.999
	_phase = "out"
	_phase_t = 0.0
	_flash = 1.0
	if score >= PASS:
		_stamp = "GREAT" if perfect else "GOOD"
		_sfx("critical", 0.0, 0.0, 1.1 if perfect else 0.95)
	else:
		_stamp = "MISSED"
		_sfx("stance_break", -2.0, 0.0, 0.6)


# =====================================================================
#                              DRAWING
# =====================================================================
## Screen angle of a swept angle: 0 = straight up, then around.
func _screen_angle(swept: float) -> float:
	return -PI * 0.5 + swept * _sk_dir


func _draw_ui() -> void:
	var size: Vector2 = _ui.size
	var center: Vector2 = size * 0.5 + Vector2(0, 40)
	var fade: float = clampf(_phase_t / 0.12, 0.0, 1.0) if _phase == "in" else (1.0 - clampf((_phase_t - 0.25) / 0.25, 0.0, 1.0) if _phase == "out" else 1.0)
	_veil.modulate.a = fade
	_sun.modulate.a = fade
	var s: float = 1.0
	if _phase == "in":
		var p: float = clampf(_phase_t / 0.12, 0.0, 1.0)
		s = 0.75 + 0.25 * p
	elif _phase == "out":
		s = 1.0 + 0.1 * clampf(_phase_t / 0.15, 0.0, 1.0)
	var shake := Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-5, 5)) * _shake
	_sun.position = center + shake - _sun.size * 0.5
	_ui.draw_set_transform(center + shake, 0.0, Vector2(s, s))
	var a: float = fade
	# The dial: a ring of worn iron with thorns growing out of it.
	_ui.draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 96, Color(Gothic.SOOT, 0.95 * a), 13.0, true)
	for i in 48:
		var a0: float = TAU * i / 48.0
		var wear: float = Gothic._h(i * 1.7)
		_ui.draw_arc(Vector2.ZERO, RADIUS, a0, a0 + TAU / 48.0, 3, Color(Gothic.TARNISH.lightened(0.2 * wear), (0.55 + 0.4 * wear) * a), 2.0 + wear, true)
		if i % 3 == 0:
			var d := Vector2.from_angle(a0)
			var o := d.orthogonal() * 2.2
			var tall: float = 7.0 + 8.0 * Gothic._h(i * 3.1)
			_ui.draw_colored_polygon(PackedVector2Array([d * (RADIUS + 5.0) - o, d * (RADIUS + 5.0) + o, d.rotated(0.05) * (RADIUS + 5.0 + tall)]), Color(Gothic.TARNISH.darkened(0.25), a))
	# The zone: bone (good), its first part burning pale gold (great).
	var z0: float = _screen_angle(_sk_zone)
	var z1: float = _screen_angle(_sk_zone + _sk_good)
	var g1: float = _screen_angle(_sk_zone + _sk_great)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, z1), maxf(z0, z1), 32, Color(Gothic.SOOT, a), 21.0, true)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, z1), maxf(z0, z1), 32, Color(Gothic.PALE, a), 15.0, true)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, z1), maxf(z0, z1), 32, Color(0.2, 0.19, 0.185, a), 10.0, true)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, g1), maxf(z0, g1), 12, Color(1.0, 0.8, 0.42, 0.35 * a), 26.0, true)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, g1), maxf(z0, g1), 12, Color(1.0, 0.93, 0.74, a), 16.0, true)
	# GET READY: a ring closes on the dial; when it touches, the needle goes.
	if _phase == "in":
		var left: float = 1.0 - clampf(_phase_t / maxf(wait, 0.01), 0.0, 1.0)
		_ui.draw_arc(Vector2.ZERO, RADIUS + 12.0 + 74.0 * left, 0.0, TAU, 72, Color(Gothic.SOOT, 0.8 * a), 6.0, true)
		_ui.draw_arc(Vector2.ZERO, RADIUS + 12.0 + 74.0 * left, 0.0, TAU, 72, Color(GOLD, (0.95 - 0.5 * left) * a), 2.6, true)
	# The key in the middle.
	_text("READY" if _phase == "in" else _key_label(), Vector2(0, 8), 22, Color(GOLD if _phase == "in" else Gothic.BONE, a))
	# The needle: a sword sweeping around the dead sun.
	var na: float = _screen_angle(_sk_angle)
	var way := Vector2.from_angle(na)
	var across := way.orthogonal()
	for grow in [2.2, 0.0]:
		var steel: Color = Color(Gothic.SOOT, 0.95 * a) if grow > 0.0 else Color(0.96, 0.95, 0.93, a)
		var blade := PackedVector2Array([way * (RADIUS + 15.0 + grow * 1.5), way * (RADIUS + 5.0) + across * (2.6 + grow), way * 45.0 + across * (2.1 + grow), way * 45.0 - across * (2.1 + grow), way * (RADIUS + 5.0) - across * (2.6 + grow)])
		_ui.draw_colored_polygon(blade, steel)
		blade.append(blade[0])
		_ui.draw_polyline(blade, steel, 1.0, true)
		_ui.draw_line(way * 45.0 - across * (8.0 + grow), way * 45.0 + across * (8.0 + grow), Color(Gothic.SOOT, a) if grow > 0.0 else Color(Gothic.BLOOD_WET, a), 2.6 + grow * 1.6, true)
		_ui.draw_line(way * 45.0, way * (34.0 - grow), Color(Gothic.SOOT, a) if grow > 0.0 else Color(Gothic.TARNISH, a), 2.6 + grow * 1.6, true)
	if _phase == "out" and _sk_hit_at >= 0.0:
		var hit := Vector2.from_angle(_screen_angle(_sk_hit_at)) * RADIUS
		var c: Color = GOLD if score >= PASS else RED
		for k in (7 if score >= PASS else 0):
			var d := Vector2.from_angle(k * TAU / 7.0 + 0.4)
			_ui.draw_line(hit + d * 5.0, hit + d * (13.0 + 26.0 * clampf(_phase_t / 0.2, 0.0, 1.0)), Color(c, a * 0.9), 2.0, true)
		_ui.draw_circle(hit, 6.0, Color(c, a))
	# The title above, the hint below.
	_text(title, Vector2(0, -RADIUS - 46), 27, Color(Gothic.BONE, a), 5)
	for side in [-1.0, 1.0]:
		Gothic.thorns(_ui, Vector2(side * 14, -RADIUS - 33), Vector2(side * 190, -RADIUS - 32), 9.0, Color(Gothic.TARNISH, 0.85 * a), 2.0 + side)
	_text(hint, Vector2(0, RADIUS + 50), 15, Color(Gothic.ASH, a), 1)
	_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _flash > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.87, 0.82, 0.1 * _flash))
	if _phase == "out" and _stamp != "":
		var good: bool = score >= PASS
		var st: float = 1.4 - 0.4 * clampf(_phase_t / 0.12, 0.0, 1.0)
		_ui.draw_set_transform(center + Vector2(0, -RADIUS - 104), 0.0, Vector2(st, st))
		_text(_stamp, Vector2(0, 0), 50, Color((GOLD if perfect else Gothic.PALE) if good else RED, 1.0 - clampf((_phase_t - 0.3) / 0.2, 0.0, 1.0)), 6)
		_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _text(t: String, at: Vector2, font_size: int, col: Color, spaced: int = 0) -> void:
	Gothic.text(_ui, at, t, font_size, col, 0.5, spaced)


## The strike key's short name ("SPACE"), shown in the middle of the dial.
func _key_label() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var settings: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	if settings == null or not settings.has_method("key_short"):
		return "SPACE"
	return String(settings.key_short("dodge")).to_upper()


func _with_keys(text: String) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var settings: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	if settings == null or not settings.has_method("key_short"):
		return text
	return text.replace("[Space / Click]", "[%s / %s]" % [settings.key_short("dodge"), settings.key_short("attack")]).replace("[Click]", "[%s]" % settings.key_short("attack"))
