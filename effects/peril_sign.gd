extends Node2D
## PERIL: the big red warning over a boss before an attack you CAN'T deflect
## (Sekiro's 危). It slams in, burns for a moment, and fades.
## Jump out of the way, dodge... or dodge INTO a thrust for a mikiri.

const LIFE: float = 0.8
var color: Color = Color(1.0, 0.12, 0.08)
var _t: float = 0.0


func _ready() -> void:
	z_index = 90
	material = GameFeel.unshaded()


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var pop: float = clampf(_t / 0.12, 0.0, 1.0)
	var s: float = lerpf(2.3, 1.0, 1.0 - pow(1.0 - pop, 3.0)) + 0.08 * sin(pop * PI)
	var fade: float = 1.0 - clampf((_t - LIFE + 0.25) / 0.25, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	# A burst of light behind it, spikes turning slowly.
	draw_circle(Vector2.ZERO, 46.0, Color(color, 0.22 * fade))
	for k in 12:
		var a: float = k * TAU / 12.0 + _t * 0.8
		var r: float = 40.0 + (10.0 if k % 2 == 0 else 0.0)
		draw_colored_polygon(PackedVector2Array([Vector2.from_angle(a - 0.08) * 26.0, Vector2.from_angle(a) * (r + 18.0), Vector2.from_angle(a + 0.08) * 26.0]), Color(color, 0.55 * fade))
	# The seal: a dark diamond with a burning edge.
	var d := PackedVector2Array([Vector2(0, -34), Vector2(34, 0), Vector2(0, 34), Vector2(-34, 0)])
	draw_colored_polygon(d, Color(0.12, 0.0, 0.0, 0.92 * fade))
	d.append(d[0])
	draw_polyline(d, Color(color, fade), 4.0)
	# The glyph 危 ("danger"), brushed in white-hot strokes.
	var hot := Color(1.0, 0.95, 0.85, fade)
	for stroke in [
		[Vector2(-4, -21), Vector2(-13, -11)],
		[Vector2(-8, -17), Vector2(5, -17), Vector2(1, -11)],
		[Vector2(-14, -7), Vector2(16, -7)],
		[Vector2(-11, -7), Vector2(-11, 7), Vector2(-17, 19)],
		[Vector2(-3, -1), Vector2(12, -1), Vector2(12, 9), Vector2(8, 11)],
		[Vector2(-3, -1), Vector2(-3, 16), Vector2(16, 16), Vector2(16, 12)],
	]:
		draw_polyline(PackedVector2Array(stroke), Color(0, 0, 0, 0.8 * fade), 7.0)
		draw_polyline(PackedVector2Array(stroke), hot, 3.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
