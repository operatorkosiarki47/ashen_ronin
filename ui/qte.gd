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
	"toller": [["skill", "", "THE TOLLING", "Strike in the white zone   [Space / Click]"]],
}

## Per boss: [seconds for one sweep, good zone (degrees), great zone (degrees)].
const TUNE := {
	"warden": [1.15, 52.0, 13.0], "jailer": [1.1, 50.0, 12.0], "rhino": [1.1, 52.0, 13.0],
	"archer": [0.95, 46.0, 11.0], "duelist": [1.0, 44.0, 11.0], "monk": [1.0, 46.0, 11.0],
	"widow": [1.0, 44.0, 10.0], "shaman": [1.05, 46.0, 11.0], "reaper": [0.9, 42.0, 10.0],
	"fox": [0.9, 40.0, 10.0], "ronin": [0.85, 38.0, 9.0], "toller": [1.05, 48.0, 12.0],
}

const GOLD := Color(1.0, 0.84, 0.45)
const RED := Color(1.0, 0.25, 0.18)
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

## Seconds the check shows before the needle starts (no countdown).
static var ready_time: float = 0.2

var _ui: Control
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
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	var tune: Array = TUNE.get(boss_key, TUNE.warden)
	_sk_spin = tune[0] / speed * (0.85 if variant.begins_with("fast") else 1.0)
	_sk_good = deg_to_rad(tune[1])
	_sk_great = deg_to_rad(tune[2])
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
			if _phase_t >= ready_time:
				_phase = "play"
				_phase_t = 0.0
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
	if _strike_pressed():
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
	# Time stands still: the world dims, red creeps in at the edges.
	_ui.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.0, 0.01, 0.45 * fade))
	for k in 5:
		var inset: float = k * 24.0
		_ui.draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0), Color(0.5, 0.03, 0.02, 0.06 * fade * (5 - k)), false, 24.0)
	var s: float = 1.0
	if _phase == "in":
		var p: float = clampf(_phase_t / 0.12, 0.0, 1.0)
		s = 0.75 + 0.25 * p
	elif _phase == "out":
		s = 1.0 + 0.1 * clampf(_phase_t / 0.15, 0.0, 1.0)
	var shake := Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-5, 5)) * _shake
	_ui.draw_set_transform(center + shake, 0.0, Vector2(s, s))
	var a: float = fade
	# The dial.
	_ui.draw_circle(Vector2.ZERO, RADIUS + 10.0, Color(0.0, 0.0, 0.0, 0.55 * a))
	_ui.draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 96, Color(1, 1, 1, 0.75 * a), 3.0, true)
	# The zone: a white outline (good), its first part solid (great).
	var z0: float = _screen_angle(_sk_zone)
	var z1: float = _screen_angle(_sk_zone + _sk_good)
	var g1: float = _screen_angle(_sk_zone + _sk_great)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, z1), maxf(z0, z1), 32, Color(1, 1, 1, a), 14.0, true)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, z1), maxf(z0, z1), 32, Color(0.05, 0.05, 0.05, a), 8.0, true)
	_ui.draw_arc(Vector2.ZERO, RADIUS, minf(z0, g1), maxf(z0, g1), 12, Color(1, 1, 1, a), 14.0, true)
	# The key in the middle.
	_text(_key_label(), Vector2(0, 9), 24, Color(1, 1, 1, 0.9 * a))
	# The needle.
	var na: float = _screen_angle(_sk_angle)
	var tip := Vector2(cos(na), sin(na)) * (RADIUS + 10.0)
	var base := Vector2(cos(na), sin(na)) * (RADIUS - 26.0)
	_ui.draw_line(base, tip, Color(RED, a), 4.0, true)
	if _phase == "out" and _sk_hit_at >= 0.0:
		var ha: float = _screen_angle(_sk_hit_at)
		_ui.draw_circle(Vector2(cos(ha), sin(ha)) * RADIUS, 7.0, Color(GOLD if score >= PASS else RED, a))
	# The title above, the hint below.
	_text(title, Vector2(0, -RADIUS - 34), 26, Color(GOLD, a))
	_text(hint, Vector2(0, RADIUS + 46), 16, Color(0.85, 0.8, 0.75, a))
	_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _flash > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.95, 0.85, 0.1 * _flash))
	if _phase == "out" and _stamp != "":
		var good: bool = score >= PASS
		var st: float = 1.4 - 0.4 * clampf(_phase_t / 0.12, 0.0, 1.0)
		_ui.draw_set_transform(center + Vector2(0, -RADIUS - 90), -0.06, Vector2(st, st))
		_text(_stamp, Vector2(0, 0), 48, Color(GOLD if good else RED, 1.0 - clampf((_phase_t - 0.3) / 0.2, 0.0, 1.0)))
		_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _text(t: String, at: Vector2, font_size: int, col: Color) -> void:
	var font: Font = _ui.get_theme_font("font")
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_ui.draw_string_outline(font, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, col.a))
	_ui.draw_string(font, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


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
