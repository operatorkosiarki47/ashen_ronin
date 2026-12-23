extends Node2D
## AN ARENA HAZARD. Two kinds:
##
##   "vent"  - a fixed spot on the floor (lava, steam, flame, miasma). Every
##             few seconds it glows and bubbles... then ERUPTS.
##   "fall"  - things fall from above (rocks, icicles, glass, debris...):
##             a shadow grows on the floor, then it crashes down. Now and
##             then it falls right where you're standing.
##
## Both hurt ANYONE whose feet are in them, the boss too: lure him in!
## They also set off barrels. Dodging through them (i-frames) saves you.
## Built by levels/arena_decor.gd (the DANGERS table there).

const BarrelScript = preload("res://levels/barrel.gd")

## Looks: [main color, hot color, what falls / erupts]
const STYLES := {
	"lava": [Color(0.95, 0.38, 0.1), Color(1.0, 0.82, 0.45)],
	"steam": [Color(0.6, 0.61, 0.62), Color(0.92, 0.93, 0.94)],
	"flame": [Color(0.92, 0.36, 0.14), Color(1.0, 0.78, 0.45)],
	"miasma": [Color(0.5, 0.56, 0.42), Color(0.82, 0.86, 0.68)],
	"rock": [Color(0.4, 0.385, 0.37), Color(0.72, 0.7, 0.66)],
	"masonry": [Color(0.42, 0.42, 0.425), Color(0.75, 0.75, 0.76)],
	"glass": [Color(0.42, 0.45, 0.5), Color(0.9, 0.93, 0.97)],
	"icicle": [Color(0.55, 0.59, 0.63), Color(0.93, 0.95, 0.97)],
	"lightning": [Color(0.7, 0.76, 0.86), Color(1.0, 1.0, 1.0)],
	"branch": [Color(0.27, 0.25, 0.235), Color(0.5, 0.47, 0.43)],
	"debris": [Color(0.38, 0.36, 0.335), Color(0.7, 0.66, 0.58)],
}

const VENT_RADII := Vector2(70, 42)
const VENT_WARN: float = 1.2          # glowing before it erupts
const VENT_BURST: float = 0.6         # the eruption itself
const VENT_REST := Vector2(4.5, 8.0)  # seconds between eruptions (random)
const VENT_DAMAGE := Vector3(18.0, 22.0, 28.0)   # player damage, boss damage, boss posture

const FALL_RADII := Vector2(62, 38)
const FALL_WARN: float = 1.15         # the shadow grows this long
const FALL_EVERY := Vector2(3.5, 6.5)
const FALL_AT_PLAYER: float = 0.45    # chance it aims at you
const FALL_DAMAGE := Vector3(16.0, 18.0, 24.0)

var kind: String = "vent"
var style: String = "lava"
var area: Rect2                     # "fall": where things may land

var _phase: String = "rest"         # vent: rest / warn / burst
var _timer: float = 0.0
var _t: float = 0.0
var _falls: Array = []              # "fall": [spot, time left] for each shadow
var _rng := RandomNumberGenerator.new()
var _sky: Node2D   # what's up in the air (drawn above everyone)


func _ready() -> void:
	add_to_group("hazard")
	z_index = -6
	material = GameFeel.unshaded()
	_sky = Node2D.new()
	_sky.name = "Sky"
	_sky.z_as_relative = false
	_sky.z_index = 6
	_sky.use_parent_material = true
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	_rng.randomize()
	_timer = _rng.randf_range(2.0, 5.0)   # a quiet moment at the start


func _process(delta: float) -> void:
	_t += delta
	if kind == "vent":
		_vent(delta)
	else:
		_fall(delta)
	queue_redraw()
	_sky.queue_redraw()


func _colors() -> Array:
	return STYLES.get(style, STYLES.lava)


# ---------------------------------------------------------------- VENTS
func _vent(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	match _phase:
		"rest":
			_phase = "warn"
			_timer = VENT_WARN
		"warn":
			_phase = "burst"
			_timer = VENT_BURST
			_erupt()
		"burst":
			_phase = "rest"
			_timer = _rng.randf_range(VENT_REST.x, VENT_REST.y)


func _erupt() -> void:
	var c: Array = _colors()
	get_node("/root/Sfx").play("slam" if style != "steam" else "vanish", -4.0, 0.1, 0.7 if style == "lava" else 1.1)
	GameFeel.impact(get_parent(), global_position + Vector2(0, -30), Vector2.UP, c[0], 1.2)
	GameFeel.spark(get_parent(), global_position + Vector2(0, -50), c[1], 60.0)
	BarrelScript.blast(get_tree(), global_position, VENT_RADII, VENT_DAMAGE.x, VENT_DAMAGE.y, VENT_DAMAGE.z)


# ---------------------------------------------------------------- FALLING
func _fall(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(FALL_EVERY.x, FALL_EVERY.y)
		_falls.append([_pick_spot(), FALL_WARN])
	for f in _falls:
		f[1] -= delta
		if f[1] <= 0.0:
			_crash(f[0])
	_falls = _falls.filter(func(f): return f[1] > 0.0)


func _pick_spot() -> Vector2:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null and _rng.randf() < FALL_AT_PLAYER:
		return player.global_position + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-25, 25))
	var spot := area.get_center()
	for k in 12:   # on the floor, not in a pit or on a wall
		spot = Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		if not get_parent().has_method("is_floor") or get_parent().is_floor(spot, 30.0):
			break
	return spot


func _crash(spot: Vector2) -> void:
	var c: Array = _colors()
	match style:
		"lightning":
			get_node("/root/Sfx").play("thunder", -2.0, 0.1)
		"glass", "icicle":
			get_node("/root/Sfx").play("deflect", -6.0, 0.15, 1.7)
			get_node("/root/Sfx").play("slam", -8.0, 0.1, 1.4)
		_:
			get_node("/root/Sfx").play("slam", -2.0, 0.1, 0.9)
	GameFeel.shockwave(get_parent(), spot, Color(c[1], 0.8), FALL_RADII.x, FALL_RADII.y / FALL_RADII.x)
	GameFeel.spark(get_parent(), spot + Vector2(0, -10), c[1], 50.0)
	BarrelScript.blast(get_tree(), spot, FALL_RADII, FALL_DAMAGE.x, FALL_DAMAGE.y, FALL_DAMAGE.z)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null and player.has_method("shake") and player.global_position.distance_to(spot) < 400.0:
		player.shake(4.0, 0.15)


# ---------------------------------------------------------------- DRAWING
func _draw() -> void:
	var c: Array = _colors()
	if kind == "vent":
		_draw_vent(c)
	else:
		for f in _falls:
			_draw_shadow(to_local(f[0]), 1.0 - f[1] / FALL_WARN)


func _draw_sky() -> void:
	var c: Array = _colors()
	if kind == "vent":
		if _phase == "burst":
			_draw_column(c)
	else:
		for f in _falls:
			_draw_falling(to_local(f[0]), 1.0 - f[1] / FALL_WARN, c)


func _draw_vent(c: Array) -> void:
	var r: Vector2 = VENT_RADII
	# A split in the floor: always faintly alight, so you know it's there.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 7.0 + position.y)
	var p: float = 1.0 - _timer / VENT_WARN if _phase == "warn" else (1.0 if _phase == "burst" else 0.0)
	var soft: Texture2D = FlickerLight.soft_texture()
	draw_texture_rect(soft, Rect2(-r, r * 2.0), false, Color(0, 0, 0, 0.75))
	draw_texture_rect(soft, Rect2(-r * 0.8, r * 1.6), false, Color(c[0], 0.12 + 0.04 * sin(_t * 1.7) + 0.5 * p))
	for k in 7:
		var a: float = TAU * k / 7.0 + rng.randf_range(-0.3, 0.3)
		var line := PackedVector2Array([Vector2.ZERO])
		var reach: float = rng.randf_range(0.5, 0.9)
		for i in 5:
			a += rng.randf_range(-0.35, 0.35)
			line.append(Vector2(cos(a) * r.x, sin(a) * r.y) * reach * (i + 1) / 5.0)
		for i in 5:
			var wide: float = 1.0 - i / 5.5
			draw_line(line[i], line[i + 1], Color(0.015, 0.013, 0.013), 9.0 * wide, true)
			draw_line(line[i], line[i + 1], Color((c[0] as Color).lerp(c[1], p), 0.35 + 0.1 * sin(_t * 2.0 + k) + 0.6 * p), (1.6 + 3.0 * p) * wide, true)
	match _phase:
		"warn":   # brighter and brighter, the danger zone marked on the floor
			var ring := _ellipse(Vector2.ZERO, r, 32)
			draw_colored_polygon(ring, Color(c[0], 0.08 + 0.16 * p))
			for k in 32:   # a broken ring
				if k % 4 != 3:
					draw_line(ring[k], ring[(k + 1) % 32], Color(c[0], 0.55 + 0.45 * p * (0.6 + 0.4 * sin(_t * 30.0))), 3.0, true)
			for k in 9:   # what comes up first
				var up: float = fmod(_t * (0.9 + 0.13 * k) + k * 0.37, 1.0)
				var at := Vector2(sin(k * 2.4 + _t) * r.x * 0.45, -up * 62.0)
				var s: float = (4.0 + 9.0 * p) * (1.0 - up)
				draw_texture_rect(soft, Rect2(at - Vector2(s, s), Vector2(s, s) * 2.0), false, Color(c[1], p * 0.9))
		"burst":
			draw_texture_rect(soft, Rect2(-r * 1.3, r * 2.6), false, Color(c[1], 0.8 * _timer / VENT_BURST))


## A column bursting up out of the floor: a heap of soft, tumbling clouds.
func _draw_column(c: Array) -> void:
	var p: float = _timer / VENT_BURST   # 1 -> 0
	var soft: Texture2D = FlickerLight.soft_texture()
	for k in 30:
		var up: float = float(k) / 29.0
		var w: float = lerpf(VENT_RADII.x * 0.62, 24.0, sqrt(up)) * (1.0 + 0.6 * (1.0 - p))
		var at := Vector2(sin(k * 2.4 + _t * 9.0) * w * 0.55, -up * 205.0 * (1.15 - 0.4 * p) - 4.0)
		var s: float = w * (0.75 + 0.25 * sin(k * 5.1 + _t * 21.0))
		var hot: float = clampf(1.0 - up * 1.3, 0.0, 1.0) * p
		_sky.draw_texture_rect(soft, Rect2(at - Vector2(s, s * 1.3), Vector2(s, s * 1.3) * 2.0), false, Color((c[0] as Color).darkened(up * 0.55).lerp(c[1], hot), 0.62 * p))
	for k in 12:   # splinters
		var a: float = -PI * 0.5 + (k - 5.5) * 0.17
		var far: float = (1.0 - p) * (150.0 + 60.0 * sin(k * 3.7)) + 20.0
		_sky.draw_line(Vector2.from_angle(a) * far, Vector2.from_angle(a) * (far + 14.0 * p), Color(c[1], p), 2.4, true)


func _draw_shadow(at: Vector2, p: float) -> void:
	# The shadow on the floor grows and darkens; a red edge warns you.
	var r: Vector2 = FALL_RADII * (0.35 + 0.65 * p)
	draw_texture_rect(FlickerLight.soft_texture(), Rect2(at - r * 1.25, r * 2.5), false, Color(0, 0, 0, 0.45 + 0.5 * p))
	var ring := _ellipse(at, r, 32)
	for k in 32:
		if k % 4 != 3:
			draw_line(ring[k], ring[(k + 1) % 32], Color(1.0, 0.26, 0.17, 0.35 + 0.6 * p), 2.6, true)


func _draw_falling(at: Vector2, p: float, c: Array) -> void:
	# The thing itself, dropping in from high above in the last moment.
	if p <= 0.6:
		return
	var drop: float = (1.0 - p) / 0.4   # 1 -> 0
	var top: Vector2 = at + Vector2(0, -700.0 * drop * drop - 20.0)
	if style != "lightning":   # air torn behind it
		for k in 3:
			_sky.draw_line(top + Vector2((k - 1) * 11, -50), top + Vector2((k - 1) * 9, -150 - 60 * drop), Color(0.7, 0.7, 0.7, 0.16), 4.0, true)
	match style:
		"lightning":
			if p > 0.9:
				var pts := PackedVector2Array([at + Vector2(0, -900)])
				for k in 11:
					pts.append(at + Vector2(_rng.randf_range(-30, 30), -900.0 + 75.0 * (k + 1)))
				pts.append(at)
				_sky.draw_polyline(pts, Color(c[0], 0.35), 16.0, true)
				_sky.draw_polyline(pts, Color(c[1], 0.95), 4.5, true)
		"icicle", "glass":
			for s in [[-9.0, 0.75], [8.0, 0.65], [0.0, 1.0]]:
				var o: Vector2 = top + Vector2(s[0], (1.0 - s[1]) * -26.0)
				_shape([o + Vector2(-9, -56) * s[1], o + Vector2(2, -64) * s[1], o + Vector2(10, -50) * s[1], o + Vector2(1, 12) * s[1]], c)
		"branch":
			_shape([top + Vector2(-40, -20), top + Vector2(-8, -10), top + Vector2(36, 4), top + Vector2(40, 9), top + Vector2(-6, 2), top + Vector2(-42, -9)], c)
			_shape([top + Vector2(2, -8), top + Vector2(18, -34), top + Vector2(21, -32), top + Vector2(11, -4)], c)
			_shape([top + Vector2(-20, -14), top + Vector2(-30, -38), top + Vector2(-26, -38), top + Vector2(-12, -12)], c)
		_:
			_shape([top + Vector2(-23, -12), top + Vector2(-17, -34), top + Vector2(4, -42), top + Vector2(22, -29), top + Vector2(25, -8), top + Vector2(9, 3), top + Vector2(-12, 1)], c)


## One falling lump: inked, lit from the upper left.
func _shape(points: Array, c: Array) -> void:
	var pts := PackedVector2Array(points)
	var middle := Vector2.ZERO
	for q in pts:
		middle += q / pts.size()
	var peak: Vector2 = middle + Vector2(-5, -7)
	_sky.draw_colored_polygon(pts, (c[0] as Color).darkened(0.35))
	for k in pts.size():   # facets
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var lit: float = ((a + b) * 0.5 - middle).normalized().dot(Vector2(-0.6, -0.8))
		_sky.draw_colored_polygon(PackedVector2Array([a, b, peak]), (c[0] as Color).darkened(0.35).lerp(c[1], maxf(lit, 0.0) * 0.4).darkened(maxf(-lit, 0.0) * 0.5))
	pts.append(pts[0])
	_sky.draw_polyline(pts, Color(0.02, 0.018, 0.02), 2.4, true)


static func _ellipse(center: Vector2, radii: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts
