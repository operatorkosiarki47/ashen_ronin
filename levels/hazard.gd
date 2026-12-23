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
	"lava": [Color(1.0, 0.35, 0.08), Color(1.0, 0.85, 0.4)],
	"steam": [Color(0.75, 0.8, 0.85), Color(1.0, 1.0, 1.0)],
	"flame": [Color(1.0, 0.25, 0.15), Color(1.0, 0.75, 0.4)],
	"miasma": [Color(0.45, 0.85, 0.3), Color(0.8, 1.0, 0.55)],
	"rock": [Color(0.55, 0.48, 0.4), Color(0.85, 0.78, 0.65)],
	"masonry": [Color(0.55, 0.55, 0.58), Color(0.85, 0.85, 0.9)],
	"glass": [Color(0.55, 0.7, 1.0), Color(0.9, 0.95, 1.0)],
	"icicle": [Color(0.7, 0.88, 1.0), Color(0.95, 1.0, 1.0)],
	"lightning": [Color(0.6, 0.75, 1.0), Color(1.0, 1.0, 1.0)],
	"branch": [Color(0.35, 0.27, 0.2), Color(0.6, 0.5, 0.4)],
	"debris": [Color(0.5, 0.42, 0.32), Color(0.85, 0.7, 0.45)],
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
	# The crack in the floor: always faintly glowing, so you know it's there.
	draw_colored_polygon(_ellipse(Vector2.ZERO, r * 0.55, 16), Color(0.05, 0.03, 0.03, 0.8))
	var idle: float = 0.25 + 0.08 * sin(_t * 2.0)
	for k in 5:
		var a: float = TAU * k / 5.0 + 0.4
		draw_line(Vector2.ZERO, Vector2(cos(a) * r.x * 0.75, sin(a) * r.y * 0.75), Color(c[0], idle), 2.0)
	match _phase:
		"warn":
			# Glowing brighter and brighter, the danger zone marked on the floor.
			var p: float = 1.0 - _timer / VENT_WARN
			var ring := _ellipse(Vector2.ZERO, r, 28)
			draw_colored_polygon(ring, Color(c[0], 0.12 + 0.2 * p))
			ring.append(ring[0])
			draw_polyline(ring, Color(c[0], 0.5 + 0.5 * p * (0.6 + 0.4 * sin(_t * 30.0))), 2.5)
			draw_colored_polygon(_ellipse(Vector2.ZERO, r * (0.3 + 0.25 * p), 16), Color(c[1], 0.5 + 0.4 * p))
			for k in 4:   # bubbles
				var bx: float = sin(_t * 5.0 + k * 1.9) * r.x * 0.35
				var by: float = -fmod(_t * 60.0 + k * 13.0, 40.0)
				draw_circle(Vector2(bx, by), 3.0 + p * 3.0, Color(c[1], 0.6 * p))
		"burst":
			draw_colored_polygon(_ellipse(Vector2.ZERO, r, 28), Color(c[1], 0.35 * _timer / VENT_BURST))


## A column shooting up out of the floor.
func _draw_column(c: Array) -> void:
	var r: Vector2 = VENT_RADII
	var p: float = _timer / VENT_BURST   # 1 -> 0
	var h: float = 170.0 * (0.6 + 0.4 * p)
	var wdt: float = r.x * 0.7
	for k in 3:
		var s: float = 1.0 - k * 0.3
		var sway: float = sin(_t * 25.0 + k) * 6.0
		_sky.draw_colored_polygon(PackedVector2Array([Vector2(-wdt * s, 0), Vector2(-wdt * 0.3 * s + sway, -h * s), Vector2(sway, -h * s - 20), Vector2(wdt * 0.3 * s + sway, -h * s), Vector2(wdt * s, 0)]), Color(c[0] if k < 2 else c[1], (0.55 + 0.3 * k * 0.5) * p))


func _draw_shadow(at: Vector2, p: float) -> void:
	# The shadow on the floor grows and darkens; a red edge warns you.
	var ring := _ellipse(at, FALL_RADII * (0.35 + 0.65 * p), 24)
	draw_colored_polygon(ring, Color(0, 0, 0, 0.25 + 0.35 * p))
	ring.append(ring[0])
	draw_polyline(ring, Color(1.0, 0.3, 0.2, 0.3 + 0.6 * p), 2.0)


func _draw_falling(at: Vector2, p: float, c: Array) -> void:
	# The thing itself, dropping in from high above in the last moment.
	if p > 0.6:
		var drop: float = (1.0 - p) / 0.4   # 1 -> 0
		var top: Vector2 = at + Vector2(0, -700.0 * drop * drop - 20.0)
		match style:
			"lightning":
				var pts := PackedVector2Array([at + Vector2(0, -900)])
				for k in 6:
					pts.append(at + Vector2(_rng.randf_range(-25, 25), -900.0 + 150.0 * (k + 1)))
				pts.append(at)
				if p > 0.9:
					_sky.draw_polyline(pts, Color(c[1], 0.9), 4.0)
			"icicle", "glass":
				_sky.draw_colored_polygon(PackedVector2Array([top + Vector2(-10, -50), top + Vector2(10, -50), top + Vector2(0, 10)]), Color(c[1], 0.9))
				_sky.draw_line(top + Vector2(-3, -45), top + Vector2(0, 0), Color(1, 1, 1, 0.8), 1.5)
			"branch":
				_sky.draw_line(top + Vector2(-30, -10), top + Vector2(30, 6), c[0], 7.0)
				_sky.draw_line(top + Vector2(5, -2), top + Vector2(18, -20), c[0], 4.0)
			_:
				_sky.draw_colored_polygon(_ellipse(top + Vector2(0, -16), Vector2(22, 18), 9), c[0])
				_sky.draw_colored_polygon(_ellipse(top + Vector2(-6, -22), Vector2(8, 6), 7), c[1])


static func _ellipse(center: Vector2, radii: Vector2, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a: float = TAU * i / n
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts
