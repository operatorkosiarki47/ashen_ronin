extends Node2D
## What a fighter's movement leaves in the air (effects/motion.gd feeds it):
##   the RIBBON: a glowing crescent behind a swinging blade
##   SPEED LINES behind a dash
##   DUST kicked up from the floor
## Everything is in world coordinates (this node never moves).

const RIBBON_TIME: float = 0.13
const STREAK_TIME: float = 0.16
const MAX_PUFFS: int = 60

var tint := Color.WHITE
var _ribbons: Dictionary = {}     # weapon number -> {pivot, angle, radius, parts: [...]}
var _streaks: Array = []          # [from, to, age, width]
var _puffs: Array = []            # [where, speed, age, life, size]
var _floor: Node2D                # dust is drawn under the fighters


func _ready() -> void:
	material = GameFeel._additive()
	_floor = Node2D.new()
	_floor.material = GameFeel.unshaded()
	_floor.z_index = -1
	_floor.draw.connect(_draw_dust)
	add_child(_floor)


## The blade is at `tip` now, swinging around `pivot`. `on` = it's striking.
func swing(which: int, pivot: Vector2, tip: Vector2, on: bool) -> void:
	var r: Dictionary = _ribbons.get(which, {})
	if r.is_empty():
		r = {"angle": 0.0, "radius": 0.0, "on": false, "parts": []}
		_ribbons[which] = r
	var arm: Vector2 = tip - pivot
	var angle: float = arm.angle()
	var radius: float = arm.length()
	if on and r.on:
		var turned: float = wrapf(angle - r.angle, -PI, PI)
		# Only a real cut leaves light, not a slow shift of the hands.
		if absf(turned) > 0.02 and absf(turned) < 2.6:
			var steps: int = clampi(ceili(absf(turned) / 0.09), 1, 24)
			for i in steps:
				var a: float = r.angle + turned * i / steps
				var b: float = r.angle + turned * (i + 1) / steps
				var ra: float = lerpf(r.radius, radius, float(i) / steps)
				var rb: float = lerpf(r.radius, radius, float(i + 1) / steps)
				# (the older end of the arc starts out a little faded: a tapered tail)
				r.parts.append([pivot, a, b, ra, rb, 0.016 * (1.0 - float(i) / steps), tint])
	r.on = on
	r.angle = angle
	r.radius = radius


func streak(feet: Vector2, v: Vector2, tall: float) -> void:
	for i in 3:
		var from: Vector2 = feet + Vector2(randf_range(-0.2, 0.2), -randf_range(0.1, 0.95)) * tall
		_streaks.append([from, from - v * randf_range(0.07, 0.15), 0.0, randf_range(1.5, 3.5)])


func dust(feet: Vector2, dir: Vector2, count: int, big: float) -> void:
	for i in count:
		var push: Vector2 = dir * randf_range(40.0, 170.0) + Vector2.from_angle(randf() * TAU) * randf_range(10.0, 90.0) * (2.0 if dir == Vector2.ZERO else 0.6)
		push.y *= 0.55   # along the floor
		_puffs.append([feet + Vector2(randf_range(-16, 16), randf_range(-4, 5)) * big, push * big, 0.0, randf_range(0.28, 0.6), randf_range(4.0, 10.0) * big])
	if _puffs.size() > MAX_PUFFS:
		_puffs = _puffs.slice(_puffs.size() - MAX_PUFFS)


func _process(delta: float) -> void:
	var busy: bool = false
	for which in _ribbons:
		var parts: Array = _ribbons[which].parts
		for p in parts:
			p[5] += delta
		while not parts.is_empty() and parts[0][5] >= RIBBON_TIME:
			parts.pop_front()
			busy = true
		busy = busy or not parts.is_empty()
	if not _streaks.is_empty():
		busy = true
		for s in _streaks:
			s[2] += delta
		_streaks = _streaks.filter(func(s): return s[2] < STREAK_TIME)
	if busy:
		queue_redraw()
	if not _puffs.is_empty():
		for p in _puffs:
			p[2] += delta
			p[0] += p[1] * delta
			p[1] *= exp(-5.0 * delta)
		_puffs = _puffs.filter(func(p): return p[2] < p[3])
		_floor.queue_redraw()


func _draw() -> void:
	var pts := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	for which in _ribbons:
		for p in _ribbons[which].parts:
			var k: float = clampf(1.0 - p[5] / RIBBON_TIME, 0.0, 1.0)
			var c: Color = p[6]
			var da: Vector2 = Vector2.from_angle(p[1])
			var db: Vector2 = Vector2.from_angle(p[2])
			# The old end thins toward the edge. A wide coloured body...
			var inner: float = lerpf(0.96, 0.45, k)
			_quad(pts, colors, idx, p[0] + da * p[3] * inner, p[0] + db * p[4] * inner, p[0] + da * p[3], p[0] + db * p[4],
				Color(c, 0.0), Color(c, 0.6 * k * k))
			# ...and a white-hot cutting edge.
			var rim: float = lerpf(0.995, 0.93, k)
			_quad(pts, colors, idx, p[0] + da * p[3] * rim, p[0] + db * p[4] * rim, p[0] + da * p[3], p[0] + db * p[4],
				Color(c, 0.0), Color(1, 1, 1, 0.9 * k))
	for s in _streaks:
		var k: float = 1.0 - s[2] / STREAK_TIME
		var across: Vector2 = (s[1] - s[0]).orthogonal().normalized() * s[3] * k
		_quad(pts, colors, idx, s[0] - across, s[1], s[0] + across, s[1], Color(tint, 0.45 * k), Color(tint, 0.45 * k))
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, colors)


## in_a, in_b: the inner side; out_a, out_b: the outer side.
static func _quad(pts: PackedVector2Array, colors: PackedColorArray, idx: PackedInt32Array, in_a: Vector2, in_b: Vector2, out_a: Vector2, out_b: Vector2, inner: Color, outer: Color) -> void:
	var n: int = pts.size()
	pts.append(in_a)
	pts.append(in_b)
	pts.append(out_a)
	pts.append(out_b)
	colors.append(inner)
	colors.append(inner)
	colors.append(outer)
	colors.append(outer)
	for i in [0, 1, 2, 1, 3, 2]:
		idx.append(n + i)


func _draw_dust() -> void:
	for p in _puffs:
		var k: float = p[2] / p[3]
		_floor.draw_circle(p[0] - Vector2(0, k * 9.0), p[4] * (0.5 + k), Color(0.62, 0.56, 0.5, 0.26 * (1.0 - k)))
