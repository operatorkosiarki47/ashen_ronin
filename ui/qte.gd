extends CanvasLayer
## THE RECKONING: a quick-time event. In a boss's SECOND PHASE, deflect his
## whole combo and time stops: one of these trials appears. Pass it and you
## strike back hard (levels/boss_arena.gd does the reward and the slow-motion).
##
## Seven kinds:
##   skill    - a needle sweeps around a circle: strike when it crosses the
##              mark. Each hit, the needle BOUNCES the other way, faster, and
##              the mark jumps (Dead by Daylight's skill checks).
##   keys     - press the shown keys in order before time runs out
##              ("mirror": press the OPPOSITE way of each arrow).
##   clash    - blows fly in from all sides: strike as each meets your guard
##              (the fight's own deflect timing, in miniature).
##   targets  - rings close in on circles: click each as its ring closes (osu!)
##              ("decoy": some are masks; never click those).
##   rhythm   - notes slide to the line: strike on the beat ("lanes2": two
##              lanes, left fist and right fist).
##   soul     - move a heart around a box and survive the attacks (Undertale):
##              "rain", "bolts" or "rings".
##   lanterns - keep every flame alight: click one to refill it before any
##              goes out (Ultimate Custom Night).
##
## When it ends it sends `finished` with {"score": 0..1, "perfect", "kind"}.
## Passed = score >= PASS.

signal finished(result: Dictionary)

const PASS: float = 0.6

## Every boss's trials: [kind, variant, title, how to play].
const SETS := {
	"warden": [["skill", "", "THE HAMMER FALLS", "Strike as the needle crosses the mark   [Space / Click]"],
		["clash", "", "HOLD THE LINE", "Strike as each blow meets your guard   [Space / Click]"]],
	"jailer": [["keys", "", "BREAK THE CHAINS", "Press the keys in order   [W A S D]"],
		["skill", "", "SLIP THE HOOK", "Strike as the needle crosses the mark   [Space / Click]"]],
	"rhino": [["clash", "", "MEET THE HORNS", "Strike as each blow meets your guard   [Space / Click]"],
		["skill", "", "THE STAMPEDE", "Strike as the needle crosses the mark   [Space / Click]"]],
	"archer": [["targets", "", "CUT THE ARROWS", "Click each circle as its ring closes   [Click]"],
		["keys", "", "READ THE WIND", "Press the keys in order   [W A S D]"]],
	"duelist": [["keys", "mirror", "THE MIRROR", "Press the OPPOSITE way of each arrow   [W A S D]"],
		["skill", "", "BLADE TO BLADE", "Strike as the needle crosses the mark   [Space / Click]"]],
	"monk": [["rhythm", "lanes2", "FIST FOR FIST", "Left fist [A], right fist [D], on the line"],
		["keys", "", "THE SUTRA", "Press the keys in order   [W A S D]"]],
	"widow": [["soul", "rain", "THE BLIZZARD", "Survive the ice   [W A S D]"],
		["rhythm", "", "THE LAST WALTZ", "Strike on the beat   [Space / Click]"]],
	"shaman": [["soul", "bolts", "THE STORM", "Stay out of the lightning   [W A S D]"],
		["lanterns", "", "THE RUNESTONES", "Keep every rune lit: click one to refill it   [Click]"]],
	"reaper": [["skill", "fast", "EVERY SWING ECHOES", "Strike as the needle crosses the mark   [Space / Click]"],
		["lanterns", "candles", "THE LAST CANDLES", "Keep every candle burning: click one to refill it   [Click]"]],
	"fox": [["targets", "decoy", "WHICH ONE IS REAL?", "Click the real ones as their rings close. NEVER the masks   [Click]"],
		["soul", "bolts", "FOXFIRE", "Stay out of the foxfire   [W A S D]"]],
	"ronin": [["skill", "fast", "MIRROR OF ASH", "Strike as the needle crosses the mark   [Space / Click]"],
		["clash", "", "BLADE TO BLADE", "Strike as each blow meets your guard   [Space / Click]"]],
	"toller": [["rhythm", "", "THE TOLLING", "Strike with the bell   [Space / Click]"],
		["soul", "rings", "THE RINGING", "Slip through the gaps in the rings   [W A S D]"]],
}

const GOLD := Color(1.0, 0.84, 0.45)
const RED := Color(1.0, 0.25, 0.18)
const PANEL := Rect2(-300, -210, 600, 450)

var kind: String = "skill"
var variant: String = ""
var title: String = "RECKONING"
var hint: String = ""
var speed: float = 1.0          # hard mode: everything a bit faster
var accent: Color = GOLD

var score: float = 0.0
var perfect: bool = true

var _ui: Control
var _phase: String = "in"       # in -> play -> out
## Seconds the trial shows "GET READY" (frozen, counting down) before it starts.
static var ready_time: float = 0.7
var _phase_t: float = 0.0
var _t: float = 0.0
var _stamp: String = ""
var _flash: float = 0.0
var _shake: float = 0.0
var _rng := RandomNumberGenerator.new()
var _time_total: float = 0.0    # timed trials: the bar at the bottom
var _time_left: float = 0.0


## Pick one of this boss's trials (not `avoid`, if it has others).
static func pick(boss_key: String, avoid: String = "") -> Array:
	var options: Array = SETS.get(boss_key, SETS.warden)
	var pool: Array = options.filter(func(o): return o[0] + o[1] != avoid)
	return (pool if not pool.is_empty() else options).pick_random()


func setup(entry: Array) -> void:
	kind = entry[0]
	variant = entry[1]
	title = entry[2]
	hint = _with_keys(entry[3])


func _ready() -> void:
	layer = 13
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	call("_setup_" + kind)
	_sfx("glint", -2.0, 0.0, 0.7)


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
			var before: int = ceili(ready_time - _phase_t + delta)
			var now: int = ceili(ready_time - _phase_t)
			if now != before and now > 0:
				_sfx("glint", -10.0, 0.0, 0.9 + 0.15 * (3 - now))   # a tick each second
			if _phase_t >= ready_time:
				_sfx("deflect", -6.0, 0.0, 1.3)   # GO
				_phase = "play"
				_phase_t = 0.0
		"play":
			call("_tick_" + kind, delta)
		"out":
			if _phase_t >= 0.6:
				finished.emit({"score": score, "perfect": perfect, "kind": kind})
				queue_free()
				return
	_ui.queue_redraw()


## Nothing pauses or unpauses the game while a trial runs.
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


## The trial is over: score it and stamp the result.
func _end(s: float, perf: bool) -> void:
	if _phase != "play":
		return
	score = clampf(s, 0.0, 1.0)
	perfect = perf and score >= 0.999
	_phase = "out"
	_phase_t = 0.0
	if score >= PASS:
		_stamp = "PERFECT" if perfect else "SUCCESS"
		_sfx("critical", 0.0, 0.0, 1.1 if perfect else 0.95)
	else:
		_stamp = "FAILED"
		_sfx("stance_break", -2.0, 0.0, 0.6)
	_flash = 1.0


func _hit_feedback(good: bool = true) -> void:
	_flash = 0.6 if good else 0.0
	if not good:
		_shake = 1.0


## The mouse in the trial's own space (0, 0 = the middle of the screen).
func _mouse() -> Vector2:
	return _ui.get_local_mouse_position() - _ui.size * 0.5


# =====================================================================
#                        SKILL CHECK (bouncing needle)
# =====================================================================
var _sk_angle: float = 0.0       # 0 = straight up, clockwise
var _sk_dir: float = 1.0
var _sk_speed: float = 0.0
var _sk_zone: float = 0.0        # the mark's middle (an angle)
var _sk_half: float = 0.0
var _sk_perfect_half: float = 0.0
var _sk_hits: int = 0
var _sk_need: int = 3
var _sk_travel: float = 0.0
var _sk_reach: float = 0.0
var _sk_marks: Array = []        # where earlier hits landed (little sparks)

func _setup_skill() -> void:
	_sk_need = 4 if variant == "fast" else 3
	_sk_speed = TAU / (0.95 if variant == "fast" else 1.25) * speed
	_sk_half = deg_to_rad(17.0)
	_sk_perfect_half = deg_to_rad(5.0)
	_sk_angle = _rng.randf() * TAU
	_skill_new_zone(150.0)   # the first mark: time to see it coming


func _skill_new_zone(min_ahead: float = 115.0) -> void:
	var ahead: float = deg_to_rad(_rng.randf_range(min_ahead, 235.0))
	_sk_zone = _sk_angle + _sk_dir * ahead
	_sk_travel = 0.0
	_sk_reach = ahead + _sk_half


func _tick_skill(delta: float) -> void:
	_sk_angle += _sk_dir * _sk_speed * delta
	_sk_travel += _sk_speed * delta
	if _strike_pressed():
		var off: float = absf(wrapf(_sk_angle - _sk_zone, -PI, PI))
		if off <= _sk_half:
			_sk_hits += 1
			if off > _sk_perfect_half:
				perfect = false
			_sk_marks.append(_sk_angle)
			_hit_feedback()
			_sfx("deflect", -3.0, 0.0, 1.0 + _sk_hits * 0.12)
			if _sk_hits >= _sk_need:
				_end(1.0, perfect)
				return
			# BOUNCE: the other way, faster, and the mark jumps.
			_sk_dir = -_sk_dir
			_sk_speed *= 1.18
			_sk_half *= 0.92
			_skill_new_zone()
		else:
			_hit_feedback(false)
			_end(0.5 * _sk_hits / _sk_need, false)
		return
	if _sk_travel > _sk_reach:   # it swept past the mark
		_hit_feedback(false)
		_end(0.5 * _sk_hits / _sk_need, false)


func _draw_skill() -> void:
	var r: float = 110.0
	_ui.draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(0, 0, 0, 0.7), 16.0)
	_ui.draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(0.85, 0.82, 0.78, 0.6), 3.0)
	# The mark: a good zone and a small perfect zone at its heart.
	var z: float = _sk_zone - PI * 0.5
	_ui.draw_arc(Vector2.ZERO, r, z - _sk_half, z + _sk_half, 16, Color(accent, 0.9), 12.0)
	_ui.draw_arc(Vector2.ZERO, r, z - _sk_perfect_half, z + _sk_perfect_half, 8, Color(1, 1, 1), 14.0)
	for m in _sk_marks:
		var p: Vector2 = Vector2(sin(m), -cos(m)) * r
		_ui.draw_circle(p, 4.0, Color(accent, 0.6))
	# The needle, and which way it's turning.
	var tip: Vector2 = Vector2(sin(_sk_angle), -cos(_sk_angle))
	_ui.draw_line(tip * 20.0, tip * (r + 16.0), Color(0, 0, 0, 0.7), 7.0)
	_ui.draw_line(tip * 20.0, tip * (r + 16.0), RED, 4.0)
	var side: Vector2 = tip.orthogonal() * _sk_dir
	_ui.draw_colored_polygon(PackedVector2Array([tip * (r + 26.0) + side * 10.0, tip * (r + 20.0) - side * 2.0, tip * (r + 32.0) - side * 2.0]), Color(RED, 0.7))
	_ui.draw_circle(Vector2.ZERO, 9.0, RED)
	_pips(_sk_hits, _sk_need, Vector2(0, 150))


# =====================================================================
#                        KEYS (a sequence; "mirror": opposite)
# =====================================================================
const DIR_ACTIONS: Array = ["move_up", "move_right", "move_down", "move_left"]
var _ks_seq: Array = []
var _ks_i: int = 0
var _ks_wrong: int = -1

func _setup_keys() -> void:
	var n: int = 5 if variant != "mirror" else 4
	for i in n:
		var d: int = _rng.randi_range(0, 3)
		while i > 0 and d == _ks_seq[i - 1] and _rng.randf() < 0.6:
			d = _rng.randi_range(0, 3)
		_ks_seq.append(d)
	_time_total = (0.5 * n + 0.55) / speed
	_time_left = _time_total


func _tick_keys(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		_end(0.5 * _ks_i / _ks_seq.size(), false)
		return
	for d in 4:
		if Input.is_action_just_pressed(DIR_ACTIONS[d]):
			var want: int = _ks_seq[_ks_i] if variant != "mirror" else (_ks_seq[_ks_i] + 2) % 4
			if d == want:
				_ks_i += 1
				_hit_feedback()
				_sfx("chain", -6.0, 0.0, 0.9 + _ks_i * 0.1)
				if _ks_i >= _ks_seq.size():
					_end(1.0, _time_left > _time_total * 0.35)
			else:
				_ks_wrong = _ks_i
				_hit_feedback(false)
				_end(0.5 * _ks_i / _ks_seq.size(), false)
			return


func _draw_keys() -> void:
	var n: int = _ks_seq.size()
	var gap: float = 92.0
	var x0: float = -gap * (n - 1) * 0.5
	for i in n:
		var c := Vector2(x0 + gap * i, -10)
		var box := Rect2(c - Vector2(36, 36), Vector2(72, 72))
		var done: bool = i < _ks_i
		var current: bool = i == _ks_i and _phase == "play"
		var col: Color = accent if done else (Color(1, 1, 1) if current else Color(0.55, 0.52, 0.5))
		if i == _ks_wrong:
			col = RED
		_ui.draw_rect(box, Color(0, 0, 0, 0.6))
		_ui.draw_rect(box, col, false, 3.0 if current else 2.0)
		if current:
			var grow: float = 4.0 + 3.0 * sin(_t * 12.0)
			_ui.draw_rect(box.grow(grow), Color(col, 0.4), false, 2.0)
		_arrow(c, _ks_seq[i], 22.0, col if not done else Color(accent, 0.9))
	if variant == "mirror":
		# A mirror line through the row: what you see is reversed.
		_ui.draw_line(Vector2(x0 - 60, 50), Vector2(-x0 + 60, 50), Color(0.7, 0.85, 1.0, 0.6), 2.0)
		_text("press the OPPOSITE", Vector2(0, 78), 16, Color(0.7, 0.85, 1.0))


## An arrow pointing `dir` (0 up, 1 right, 2 down, 3 left).
func _arrow(c: Vector2, dir: int, s: float, col: Color) -> void:
	var a: float = dir * PI * 0.5
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s * 0.8, 0), Vector2(s * 0.3, 0), Vector2(s * 0.3, s), Vector2(-s * 0.3, s), Vector2(-s * 0.3, 0), Vector2(-s * 0.8, 0)])
	for i in pts.size():
		pts[i] = c + pts[i].rotated(a)
	_ui.draw_colored_polygon(pts, col)


# =====================================================================
#                        CLASH (deflect the blows, like the real fight)
# =====================================================================
var _cl: Array = []            # {angle, t (arrival), state (0 coming, 1 parried, -1 missed)}
var _cl_clock: float = 0.0
const CL_GUARD: float = 48.0     # the guard ring around you
const CL_FROM: float = 150.0
const CL_TRAVEL: float = 0.62
const CL_WINDOW: float = 0.13
const CL_PERFECT: float = 0.05

func _setup_clash() -> void:
	var t: float = 0.25 + CL_TRAVEL / speed
	var angle: float = _rng.randf() * TAU
	for i in 4:
		_cl.append({"angle": angle, "t": t, "state": 0})
		# The next blow: from somewhere else (often the far side), on an
		# uneven beat so it can't be mashed through.
		angle += _rng.randf_range(PI * 0.45, PI * 1.55)
		t += _rng.randf_range(0.38, 0.62) / speed


func _tick_clash(delta: float) -> void:
	_cl_clock += delta
	if _strike_pressed():
		var best = null
		for b in _cl:
			if b.state == 0 and absf(b.t - _cl_clock) < 0.3:
				if best == null or absf(b.t - _cl_clock) < absf(best.t - _cl_clock):
					best = b
		if best != null:
			var err: float = absf(best.t - _cl_clock)
			if err <= CL_WINDOW:
				best.state = 1
				if err > CL_PERFECT:
					perfect = false
				_hit_feedback()
				_sfx("deflect", -3.0, 0.05, 1.0 + 0.08 * _cl.filter(func(b): return b.state == 1).size())
			else:
				best.state = -1   # too early: it gets through
				perfect = false
				_hit_feedback(false)
				_sfx("hurt", -8.0)
	var open: int = 0
	var hits: int = 0
	for b in _cl:
		if b.state == 0 and _cl_clock > b.t + CL_WINDOW:
			b.state = -1
			perfect = false
			_hit_feedback(false)
			_sfx("hurt", -8.0)
		if b.state == 0:
			open += 1
		elif b.state == 1:
			hits += 1
	if open == 0:
		_end(float(hits) / _cl.size(), perfect)


func _draw_clash() -> void:
	var travel: float = CL_TRAVEL / speed
	# You: a guard ring with a little blade at its heart.
	_ui.draw_circle(Vector2.ZERO, CL_GUARD, Color(0, 0, 0, 0.6))
	_ui.draw_arc(Vector2.ZERO, CL_GUARD, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 3.0)
	_ui.draw_line(Vector2(-14, 14), Vector2(14, -14), Color(0.9, 0.9, 0.95), 4.0)
	for b in _cl:
		var dir := Vector2(cos(b.angle), sin(b.angle))
		var hit_at: Vector2 = dir * CL_GUARD
		if b.state == 1:
			var f: float = clampf((_cl_clock - b.t) / 0.3, 0.0, 1.0)
			for k in 6:
				var sp: Vector2 = dir.rotated(-1.2 + k * 0.48)
				_ui.draw_line(hit_at, hit_at + sp * (10.0 + 36.0 * f), Color(1, 0.9, 0.55, 1.0 - f), 3.0)
			continue
		if b.state == -1:
			var f2: float = clampf((_cl_clock - b.t) / 0.3, 0.0, 1.0)
			if f2 < 1.0:
				_ui.draw_line(hit_at, -dir * CL_GUARD * 0.5, Color(RED, 1.0 - f2), 6.0)
			continue
		var k: float = (b.t - _cl_clock) / travel   # 1 = just thrown, 0 = arriving
		if k > 1.35:
			continue
		if k > 1.0:
			# The glint before he swings: where the next one comes from.
			var g: Vector2 = dir * CL_FROM
			var gs: float = 10.0 * (1.35 - k) / 0.35
			_ui.draw_line(g - Vector2(gs, 0), g + Vector2(gs, 0), Color(1, 1, 0.9), 2.0)
			_ui.draw_line(g - Vector2(0, gs), g + Vector2(0, gs), Color(1, 1, 0.9), 2.0)
			continue
		var tip: Vector2 = dir * lerpf(CL_GUARD, CL_FROM, maxf(k, 0.0))
		var close: bool = absf(b.t - _cl_clock) <= CL_WINDOW
		var col: Color = Color(1, 1, 1) if close else accent
		_ui.draw_line(tip, tip + dir * 46.0, Color(0, 0, 0, 0.7), 8.0)
		_ui.draw_line(tip, tip + dir * 46.0, col, 4.0)
		_ui.draw_line(tip + dir * 46.0 + dir.orthogonal() * 10.0, tip + dir * 46.0 - dir.orthogonal() * 10.0, col, 4.0)
		# The line it will cross, lighting up as it closes in.
		_ui.draw_arc(Vector2.ZERO, CL_GUARD, b.angle - 0.35, b.angle + 0.35, 10, Color(col, 0.3 + 0.7 * (1.0 - clampf(k, 0.0, 1.0))), 6.0)
	_pips(_cl.filter(func(b): return b.state == 1).size(), _cl.size(), Vector2(0, 150))


# =====================================================================
#                        TARGETS (closing rings; "decoy" masks)
# =====================================================================
var _tg: Array = []            # {pos, t, state (0 waiting, 1 hit, -1 missed, 2 decoy gone), decoy}
var _tg_clock: float = 0.0
const TG_APPROACH: float = 0.85
const TG_RADIUS: float = 30.0
const TG_WINDOW: float = 0.18

func _setup_targets() -> void:
	var n: int = 6 if variant == "decoy" else 4
	var decoys: Array = []
	if variant == "decoy":
		decoys = [_rng.randi_range(1, 2), _rng.randi_range(3, 5)]
	var last := Vector2.ZERO
	for i in n:
		var p := Vector2.ZERO
		for tries in 20:
			p = Vector2(_rng.randf_range(-240, 240), _rng.randf_range(-100, 120))
			if p.distance_to(last) > 130.0:
				break
		last = p
		_tg.append({"pos": p, "t": (0.2 + TG_APPROACH + i * _rng.randf_range(0.4, 0.5)) / speed, "state": 0, "decoy": i in decoys})


func _tick_targets(delta: float) -> void:
	_tg_clock += delta
	var approach: float = TG_APPROACH / speed
	if Input.is_action_just_pressed("attack"):
		var m: Vector2 = _mouse()
		var best = null
		for g in _tg:
			if g.state == 0 and _tg_clock >= g.t - approach and m.distance_to(g.pos) <= TG_RADIUS + 6.0:
				if best == null or g.t < best.t:
					best = g
		if best != null:
			if best.decoy:
				best.state = -1
				_stamp_decoy()
				return
			var err: float = absf(_tg_clock - best.t)
			if err <= TG_WINDOW:
				best.state = 1
				if err > 0.07:
					perfect = false
				_hit_feedback()
				_sfx("deflect", -4.0, 0.05, 1.2)
			else:
				best.state = -1
				perfect = false
				_sfx("hurt", -10.0)
	var open: int = 0
	for g in _tg:
		if g.state == 0 and _tg_clock > g.t + TG_WINDOW:
			g.state = 2 if g.decoy else -1
			if not g.decoy:
				perfect = false
		if g.state == 0:
			open += 1
	if open == 0:
		var real: int = 0
		var hits: int = 0
		for g in _tg:
			if not g.decoy:
				real += 1
				if g.state == 1:
					hits += 1
		_end(float(hits) / real, perfect)


func _stamp_decoy() -> void:
	_hit_feedback(false)
	_end(0.0, false)
	_stamp = "A MASK!"


func _draw_targets() -> void:
	var approach: float = TG_APPROACH / speed
	var number: int = 0
	for g in _tg:
		if not g.decoy:
			number += 1
		var since: float = _tg_clock - (g.t - approach)
		if since < 0.0:
			continue
		var p: Vector2 = g.pos
		if g.state == 1:
			var f: float = clampf((_tg_clock - g.t) / 0.3, 0.0, 1.0)
			_ui.draw_arc(p, TG_RADIUS + 30.0 * f, 0.0, TAU, 24, Color(accent, 1.0 - f), 4.0)
			continue
		if g.state != 0:
			continue
		var col: Color = Color(0.7, 0.45, 1.0) if g.decoy else accent
		_ui.draw_circle(p, TG_RADIUS, Color(0, 0, 0, 0.75))
		_ui.draw_arc(p, TG_RADIUS, 0.0, TAU, 28, col, 4.0)
		if g.decoy:
			# A fox mask: pointed ears and slit eyes.
			_ui.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -6), p + Vector2(-12, -26), p + Vector2(-4, -10), p + Vector2(4, -10), p + Vector2(12, -26), p + Vector2(18, -6), p + Vector2(0, 18)]), Color(0.92, 0.9, 0.95))
			_ui.draw_line(p + Vector2(-11, -2), p + Vector2(-4, 1), RED, 2.5)
			_ui.draw_line(p + Vector2(11, -2), p + Vector2(4, 1), RED, 2.5)
		else:
			_text(str(number), p + Vector2(0, 7), 20, Color(1, 1, 1))
		var ring: float = TG_RADIUS + 80.0 * clampf((g.t - _tg_clock) / approach, 0.0, 1.0)
		_ui.draw_arc(p, ring, 0.0, TAU, 32, Color(col, 0.9), 2.5)


# =====================================================================
#                        RHYTHM (notes to the line)
# =====================================================================
var _rh: Array = []          # {t, lane, state (0 coming, 1 hit, -1 missed)}
var _rh_clock: float = 0.0
var _rh_lanes: int = 1
const RH_LINE_X: float = -210.0
const RH_START_X: float = 270.0
const RH_TRAVEL: float = 1.0
const RH_WINDOW: float = 0.16

func _setup_rhythm() -> void:
	_rh_lanes = 2 if variant == "lanes2" else 1
	var beat: float = 0.4 / speed
	var t: float = RH_TRAVEL / speed + 0.15
	for i in 6:
		var lane: int = _rng.randi_range(0, _rh_lanes - 1)
		_rh.append({"t": t, "lane": lane, "state": 0})
		# Mostly on the beat, sometimes a quick double, sometimes a pause.
		var r: float = _rng.randf()
		t += beat * (0.5 if r < 0.2 else (2.0 if r > 0.85 else 1.0))


func _tick_rhythm(delta: float) -> void:
	_rh_clock += delta
	var pressed: Array = [false, false]
	if _rh_lanes == 1:
		pressed[0] = _strike_pressed()
	else:
		pressed[0] = Input.is_action_just_pressed("move_left")
		pressed[1] = Input.is_action_just_pressed("move_right")
	for lane in _rh_lanes:
		if not pressed[lane]:
			continue
		var best = null
		for n in _rh:
			if n.state == 0 and n.lane == lane and absf(n.t - _rh_clock) <= RH_WINDOW:
				if best == null or absf(n.t - _rh_clock) < absf(best.t - _rh_clock):
					best = n
		if best != null:
			best.state = 1
			if absf(best.t - _rh_clock) > 0.06:
				perfect = false
			_hit_feedback()
			_sfx("deflect" if variant != "" else "glint", -4.0, 0.0, 1.0 if lane == 0 else 1.25)
		else:
			perfect = false   # a stray beat
	var open: int = 0
	var hits: int = 0
	for n in _rh:
		if n.state == 0 and _rh_clock > n.t + RH_WINDOW:
			n.state = -1
			perfect = false
		if n.state == 0:
			open += 1
		elif n.state == 1:
			hits += 1
	if open == 0:
		_end(float(hits) / _rh.size(), perfect)


func _draw_rhythm() -> void:
	var travel: float = RH_TRAVEL / speed
	for lane in _rh_lanes:
		var y: float = 0.0 if _rh_lanes == 1 else (-50.0 if lane == 0 else 50.0)
		_ui.draw_line(Vector2(RH_LINE_X - 40, y), Vector2(RH_START_X, y), Color(1, 1, 1, 0.15), 30.0)
		_ui.draw_arc(Vector2(RH_LINE_X, y), 26.0, 0.0, TAU, 24, Color(1, 1, 1, 0.85), 3.0)
		if _rh_lanes == 2:
			_text("A" if lane == 0 else "D", Vector2(RH_LINE_X - 60, y + 7), 20, Color(0.8, 0.78, 0.75))
	for n in _rh:
		var y: float = 0.0 if _rh_lanes == 1 else (-50.0 if n.lane == 0 else 50.0)
		if n.state == 1:
			var f: float = clampf((_rh_clock - n.t) / 0.25, 0.0, 1.0)
			_ui.draw_arc(Vector2(RH_LINE_X, y), 26.0 + 24.0 * f, 0.0, TAU, 24, Color(accent, 1.0 - f), 4.0)
			continue
		if n.state == -1:
			continue
		var x: float = RH_LINE_X + (n.t - _rh_clock) / travel * (RH_START_X - RH_LINE_X)
		if x > RH_START_X + 20.0:
			continue
		var col: Color = accent if n.lane == 0 else Color(1.0, 0.55, 0.4)
		_ui.draw_circle(Vector2(x, y), 18.0, col)
		_ui.draw_arc(Vector2(x, y), 18.0, 0.0, TAU, 20, Color(0, 0, 0, 0.6), 2.0)


# =====================================================================
#                        SOUL (a heart in a box)
# =====================================================================
const BOX := Rect2(-130, -120, 260, 260)
var _sl_heart := Vector2(0, 10)
var _sl_hits: int = 0
var _sl_invuln: float = 0.0
var _sl_shots: Array = []     # rain: {p, v}; bolts: {x, vertical, t}; rings: {r, gap}
var _sl_spawn: float = 0.0

func _setup_soul() -> void:
	_time_total = 3.2
	_time_left = _time_total
	_sl_heart = BOX.get_center()


func _tick_soul(delta: float) -> void:
	_time_left -= delta
	_sl_invuln = maxf(_sl_invuln - delta, 0.0)
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	_sl_heart += move * 190.0 * delta
	_sl_heart = _sl_heart.clamp(BOX.position + Vector2(8, 8), BOX.end - Vector2(8, 8))
	_sl_spawn -= delta
	var hit: bool = false
	match variant:
		"rain":
			if _sl_spawn <= 0.0:
				_sl_spawn = 0.16 / speed
				var x: float = _rng.randf_range(BOX.position.x + 6, BOX.end.x - 6)
				_sl_shots.append({"p": Vector2(x, BOX.position.y), "v": Vector2(_rng.randf_range(-30, 30), _rng.randf_range(230, 300) * speed)})
			for s in _sl_shots:
				s.p += s.v * delta
				if s.p.distance_to(_sl_heart) < 10.0:
					hit = true
			_sl_shots = _sl_shots.filter(func(s): return s.p.y < BOX.end.y)
		"bolts":
			if _sl_spawn <= 0.0:
				_sl_spawn = 0.45 / speed
				var vertical: bool = _rng.randf() < 0.6
				# Half the time it aims at you.
				var at: float = (_sl_heart.x if vertical else _sl_heart.y) if _rng.randf() < 0.5 else (_rng.randf_range(BOX.position.x + 20, BOX.end.x - 20) if vertical else _rng.randf_range(BOX.position.y + 20, BOX.end.y - 20))
				_sl_shots.append({"at": at, "vertical": vertical, "t": 0.0})
			for s in _sl_shots:
				s.t += delta
				if s.t > 0.5 and s.t < 0.75:
					var d: float = absf((_sl_heart.x if s.vertical else _sl_heart.y) - s.at)
					if d < 22.0:
						hit = true
				if s.t > 0.5 and s.t - delta <= 0.5:
					_sfx("thunder", -14.0, 0.1, 1.6)
			_sl_shots = _sl_shots.filter(func(s): return s.t < 0.75)
		"rings":
			if _sl_spawn <= 0.0:
				_sl_spawn = 0.7 / speed
				_sl_shots.append({"r": 128.0, "gap": _rng.randf() * TAU})
				_sfx("glint", -12.0, 0.05, 0.6)
			var c: Vector2 = BOX.get_center()
			for s in _sl_shots:
				s.r -= 110.0 * speed * delta   # closing in on the middle
				var d: Vector2 = _sl_heart - c
				if absf(d.length() - s.r) < 9.0:
					var off: float = absf(wrapf(d.angle() - s.gap, -PI, PI))
					if off > deg_to_rad(32.0):
						hit = true
			_sl_shots = _sl_shots.filter(func(s): return s.r > 4.0)
	if hit and _sl_invuln <= 0.0:
		_sl_hits += 1
		_sl_invuln = 0.7
		perfect = false
		_hit_feedback(false)
		_sfx("hurt", -6.0)
		if _sl_hits >= 3:
			_end(0.0, false)
			return
	if _time_left <= 0.0:
		_end(1.0 - _sl_hits * 0.3, _sl_hits == 0)


func _draw_soul() -> void:
	_ui.draw_rect(BOX, Color(0, 0, 0, 0.85))
	match variant:
		"rain":
			for s in _sl_shots:
				_ui.draw_colored_polygon(PackedVector2Array([s.p + Vector2(-4, -12), s.p + Vector2(4, -12), s.p + Vector2(0, 8)]), Color(0.8, 0.92, 1.0))
		"bolts":
			for s in _sl_shots:
				var warn: bool = s.t < 0.5
				var col: Color = Color(accent, 0.25 + 0.3 * sin(_t * 30.0)) if warn else Color(1, 1, 1, 0.95)
				var wdt: float = 44.0 if warn else 40.0
				if s.vertical:
					_ui.draw_rect(Rect2(s.at - wdt * 0.5, BOX.position.y, wdt, BOX.size.y), col)
				else:
					_ui.draw_rect(Rect2(BOX.position.x, s.at - wdt * 0.5, BOX.size.x, wdt), col)
		"rings":
			var c: Vector2 = BOX.get_center()
			for s in _sl_shots:
				var g: float = deg_to_rad(32.0)
				_ui.draw_arc(c, s.r, s.gap + g, s.gap + TAU - g, 48, Color(0.95, 0.9, 0.75), 8.0)
	_ui.draw_rect(BOX, Color(1, 1, 1), false, 4.0)
	# The heart (blinking while it can't be hurt).
	if _sl_invuln <= 0.0 or fmod(_t * 12.0, 1.0) < 0.5:
		var h: Vector2 = _sl_heart
		_ui.draw_circle(h + Vector2(-4, -2), 5.0, RED)
		_ui.draw_circle(h + Vector2(4, -2), 5.0, RED)
		_ui.draw_colored_polygon(PackedVector2Array([h + Vector2(-9, 0), h + Vector2(9, 0), h + Vector2(0, 10)]), RED)
	for i in 3:
		var col: Color = RED if i >= _sl_hits else Color(0.3, 0.3, 0.3)
		_ui.draw_circle(Vector2(BOX.end.x + 26, BOX.position.y + 20 + i * 24), 8.0, col)


# =====================================================================
#                        LANTERNS (keep every flame alive)
# =====================================================================
var _ln: Array = []            # {pos, level, rate, gust}
var _ln_gust_timer: float = 0.35
var _ln_lowest: float = 1.0

func _setup_lanterns() -> void:
	var n: int = 4 if variant == "candles" else 3
	var gap: float = 140.0
	for i in n:
		_ln.append({"pos": Vector2(-gap * (n - 1) * 0.5 + gap * i, 0), "level": _rng.randf_range(0.4, 0.75), "rate": _rng.randf_range(0.26, 0.4) * speed, "gust": 0.0})
	_time_total = 3.2
	_time_left = _time_total


func _tick_lanterns(delta: float) -> void:
	_time_left -= delta
	_ln_gust_timer -= delta
	if _ln_gust_timer <= 0.0:
		_ln_gust_timer = _rng.randf_range(0.6, 1.0) / speed
		_ln.pick_random().gust = 0.6   # a gust: one flame gutters fast
	if Input.is_action_just_pressed("attack"):
		var m: Vector2 = _mouse()
		for l in _ln:
			if m.distance_to(l.pos + Vector2(0, -20)) < 55.0:
				l.level = 1.0
				_hit_feedback()
				_sfx("glint", -6.0, 0.05, 1.2)
	for l in _ln:
		l.gust = maxf(l.gust - delta, 0.0)
		l.level -= l.rate * (3.0 if l.gust > 0.0 else 1.0) * delta
		_ln_lowest = minf(_ln_lowest, l.level)
		if l.level <= 0.0:
			l.level = 0.0
			_hit_feedback(false)
			_end(0.0, false)
			return
	if _time_left <= 0.0:
		_end(1.0, _ln_lowest > 0.25)


func _draw_lanterns() -> void:
	for l in _ln:
		var p: Vector2 = l.pos
		var lv: float = l.level
		var low: bool = lv < 0.3
		var flame: Color = Color(0.55, 0.8, 1.0) if variant == "" else Color(1.0, 0.75, 0.35)
		if low:
			flame = flame.lerp(RED, 0.5 + 0.5 * sin(_t * 18.0))
		_ui.draw_circle(p + Vector2(0, -30), 30.0 + 40.0 * lv, Color(flame, 0.08 + 0.15 * lv))
		if variant == "candles":
			_ui.draw_rect(Rect2(p + Vector2(-10, -10), Vector2(20, 70)), Color(0.85, 0.82, 0.72))
			_ui.draw_line(p + Vector2(0, -10), p + Vector2(0, -16), Color(0.2, 0.2, 0.2), 2.0)
		else:
			# A rune-stone with a glowing sigil.
			_ui.draw_colored_polygon(PackedVector2Array([p + Vector2(-26, 60), p + Vector2(-20, -4), p + Vector2(0, -12), p + Vector2(20, -4), p + Vector2(26, 60)]), Color(0.3, 0.3, 0.33))
			_ui.draw_line(p + Vector2(0, 8), p + Vector2(0, 40), Color(flame, 0.3 + 0.7 * lv), 3.0)
			_ui.draw_line(p + Vector2(-9, 16), p + Vector2(9, 28), Color(flame, 0.3 + 0.7 * lv), 3.0)
		var h: float = (12.0 + 26.0 * lv) * (1.0 + 0.1 * sin(_t * 14.0 + p.x))
		var base: Vector2 = p + Vector2(0, -16)
		_ui.draw_colored_polygon(PackedVector2Array([base + Vector2(-8 * lv - 3, 0), base + Vector2(sin(_t * 9.0 + p.x) * 3.0, -h), base + Vector2(8 * lv + 3, 0)]), flame)
		_ui.draw_colored_polygon(PackedVector2Array([base + Vector2(-3, 0), base + Vector2(0, -h * 0.5), base + Vector2(3, 0)]), Color(1, 1, 0.9))
		var bar := Rect2(p + Vector2(-30, 74), Vector2(60, 7))
		_ui.draw_rect(bar, Color(0, 0, 0, 0.7))
		_ui.draw_rect(Rect2(bar.position, Vector2(60 * lv, 7)), flame)


# =====================================================================
#                              DRAWING
# =====================================================================
func _draw_ui() -> void:
	var size: Vector2 = _ui.size
	var center: Vector2 = size * 0.5
	# Time stands still: the world goes dark and red around the edges.
	var fade: float = clampf(_phase_t / 0.22, 0.0, 1.0) if _phase == "in" else (1.0 - clampf((_phase_t - 0.3) / 0.3, 0.0, 1.0) if _phase == "out" else 1.0)
	_ui.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.0, 0.01, 0.62 * fade))
	for k in 6:
		var inset: float = k * 24.0
		_ui.draw_rect(Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0), Color(0.5, 0.03, 0.02, 0.07 * fade * (6 - k)), false, 24.0)
	# The panel pops in (and out).
	var s: float = 1.0
	if _phase == "in":
		var p: float = clampf(_phase_t / 0.22, 0.0, 1.0)
		s = 0.7 + 0.3 * (1.0 - pow(1.0 - p, 3.0)) + 0.06 * sin(p * PI)
	elif _phase == "out":
		s = 1.0 + 0.08 * clampf(_phase_t / 0.2, 0.0, 1.0) - 0.4 * clampf((_phase_t - 0.3) / 0.3, 0.0, 1.0)
	var shake := Vector2(_rng.randf_range(-8, 8), _rng.randf_range(-5, 5)) * _shake
	_ui.draw_set_transform(center + shake, 0.0, Vector2(s, s))
	var a: float = fade
	_ui.draw_rect(PANEL, Color(0.05, 0.035, 0.035, 0.92 * a))
	_ui.draw_rect(PANEL, Color(accent, 0.8 * a), false, 2.0)
	_ui.draw_rect(PANEL.grow(-6), Color(accent, 0.25 * a), false, 1.0)
	_text("RECKONING", Vector2(0, PANEL.position.y + 34), 16, Color(RED, a))
	_text(title, Vector2(0, PANEL.position.y + 70), 30, Color(1.0, 0.92, 0.75, a))
	call("_draw_" + kind)
	_text(hint, Vector2(0, PANEL.end.y - 44), 17, Color(0.85, 0.8, 0.75, a))
	if _time_total > 0.0:
		var bar := Rect2(PANEL.position.x + 30, PANEL.end.y - 26, PANEL.size.x - 60, 6)
		_ui.draw_rect(bar, Color(0, 0, 0, 0.7))
		var left: float = clampf(_time_left / _time_total, 0.0, 1.0)
		_ui.draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, 6)), accent if left > 0.3 else RED)
	_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# A white flash on every good beat, and the result stamped across.
	if _flash > 0.0:
		_ui.draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.95, 0.85, 0.12 * _flash))
	if _phase == "in" and ready_time > 0.3:
		# GET READY, and a ring closing in: the trial starts when it shuts.
		var left: float = clampf(1.0 - _phase_t / ready_time, 0.0, 1.0)
		var ra: float = clampf(_phase_t / 0.2, 0.0, 1.0)
		_ui.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35 * ra))
		_text("GET READY", center + Vector2(0, -16), 46, Color(GOLD, ra))
		_text(str(ceili(ready_time - _phase_t)), center + Vector2(0, 46), 34, Color(1, 1, 1, ra * 0.9))
		_ui.draw_arc(center + Vector2(0, 34), 40.0 + 90.0 * left, 0.0, TAU, 64, Color(accent, 0.7 * ra), 3.0)
	if _phase == "out" and _stamp != "":
		var good: bool = score >= PASS
		var st: float = 1.6 - 0.6 * clampf(_phase_t / 0.15, 0.0, 1.0)
		_ui.draw_set_transform(center, -0.08, Vector2(st, st))
		_text(_stamp, Vector2(0, 20), 64, Color(GOLD if good else RED, 1.0 - clampf((_phase_t - 0.38) / 0.22, 0.0, 1.0)))
		_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _text(t: String, at: Vector2, font_size: int, col: Color) -> void:
	var font: Font = _ui.get_theme_font("font")
	var w: float = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_ui.draw_string_outline(font, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, col.a))
	_ui.draw_string(font, at - Vector2(w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


## Small diamonds: hits so far.
func _pips(done: int, total: int, at: Vector2) -> void:
	for i in total:
		var c: Vector2 = at + Vector2((i - (total - 1) * 0.5) * 26.0, 0)
		var d := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)])
		if i < done:
			_ui.draw_colored_polygon(d, accent)
		else:
			d.append(d[0])
			_ui.draw_polyline(d, Color(0.6, 0.55, 0.5), 1.5)


## The prompts name YOUR keys (Settings > Controls).
func _with_keys(text: String) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var settings: Node = tree.root.get_node_or_null("Settings") if tree != null else null
	if settings == null or not settings.has_method("key_short"):
		return text
	return text.replace("[Space / Click]", "[%s / %s]" % [settings.key_short("dodge"), settings.key_short("attack")]).replace("[Click]", "[%s]" % settings.key_short("attack"))
