extends Node2D
## PERIL: the big red warning over a boss before an attack you CAN'T deflect
## (Sekiro's 危). It slams in, burns for a moment, and fades.
## Jump out of the way, dodge... or dodge INTO a thrust for a mikiri.

const LIFE: float = 0.85
var color: Color = Color(1.0, 0.12, 0.08)
var _t: float = 0.0
var _fire: Polygon2D
var _mat: ShaderMaterial


func _ready() -> void:
	z_index = 90
	material = GameFeel.unshaded()
	# The burning seal behind the sign (a shader).
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://effects/peril_seal.gdshader")
	_mat.set_shader_parameter("tint", color)
	_mat.set_shader_parameter("age", 0.0)
	_fire = Polygon2D.new()
	_fire.polygon = PackedVector2Array([Vector2(-110, -110), Vector2(110, -110), Vector2(110, 110), Vector2(-110, 110)])
	_fire.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	_fire.texture = DeflectCue._blank()
	_fire.material = _mat
	_fire.show_behind_parent = true
	add_child(_fire)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
		return
	_mat.set_shader_parameter("age", _t / LIFE)
	queue_redraw()


func _draw() -> void:
	var pop: float = clampf(_t / 0.12, 0.0, 1.0)
	var s: float = lerpf(2.6, 1.0, 1.0 - pow(1.0 - pop, 3.0)) + 0.1 * sin(pop * PI) + 0.03 * sin(_t * 40.0)
	var fade: float = 1.0 - clampf((_t - LIFE + 0.25) / 0.25, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	# The glyph 危 ("danger"), brushed: black under, red bleeding, white-hot on top.
	var hot := Color(1.0, 0.96, 0.88, fade)
	for layer in [[Color(0.05, 0.0, 0.0, 0.9 * fade), 10.0], [Color(color, fade), 7.0], [hot, 3.8]]:
		for stroke in [
			[Vector2(-4, -21), Vector2(-7, -16), Vector2(-14, -10)],
			[Vector2(-8, -17), Vector2(6, -18), Vector2(1, -11)],
			[Vector2(-15, -7), Vector2(17, -8)],
			[Vector2(-11, -7), Vector2(-12, 7), Vector2(-19, 20)],
			[Vector2(-3, -1), Vector2(12, -2), Vector2(12, 9), Vector2(7, 11)],
			[Vector2(-3, -1), Vector2(-3, 14), Vector2(0, 17), Vector2(16, 17), Vector2(18, 11)],
		]:
			var pts := PackedVector2Array(stroke)
			draw_polyline(pts, layer[0], layer[1], true)
			draw_circle(pts[0], layer[1] * 0.55, layer[0])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
