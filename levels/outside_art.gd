extends Node2D
## BEYOND THE ARENA: ruined spires in the haze, and the flanks of a place that
## hangs over nothing or stands in water.

const Gothic = preload("res://levels/gothic.gd")
const Brush = preload("res://levels/brush.gd")

var decor: Node2D
var kind: String = "spires"     # spires / flank
var haze := Color(0.3, 0.3, 0.31)
var rng := RandomNumberGenerator.new()


func _draw() -> void:
	rng.seed = hash(decor.theme) + 5
	if kind == "spires":
		_spires()
	elif kind == "mist":   # where water meets sky
		var w: float = decor.cfg.half_width + 1100.0
		var y: float = decor.cfg.top - 60.0
		_band(w, y - 90.0, y, 0.0, 0.95)
		_band(w, y, y + 190.0, 0.95, 0.0)
	else:
		_flank()


func _spires() -> void:
	var w: float = decor.cfg.half_width + 700.0
	var open: bool = decor.edge() == "void"
	for row in 3:
		var base: float = decor.cfg.top + (40.0 if not open else 60.0 + row * 60.0)
		var ink: Color = haze.lerp(Color(0.045, 0.045, 0.055), [0.32, 0.6, 0.82][row])
		var x: float = -w
		while x < w:
			var tall: float = rng.randf_range(210, 430) * [1.15, 0.95, 0.75][row]
			Gothic.spire(self, x, base, rng.randf_range(17, 38) * (1.0 + row * 0.15), tall, ink, haze.lerp(ink, 0.35), rng)
			if rng.randf() < 0.6:   # a nave with its roof fallen in
				var long: float = rng.randf_range(80, 190)
				var top := PackedVector2Array([Vector2(x, base)])
				for k in 9:
					top.append(Vector2(x + long * k / 8.0, base - tall * 0.32 - rng.randf_range(0, 34)))
				top.append(Vector2(x + long, base))
				Brush.flat(self, top, ink)
			x += rng.randf_range(80, 230)
		# Fog in front of each row.
		var deep: float = 210.0 if not open else 320.0
		_band(w, base - deep, base, 0.0, 0.8)
		_band(w, base, base + 170.0, 0.8, 0.0)


func _band(w: float, from: float, to: float, a: float, b: float) -> void:
	var fog := Color(haze.r * 0.82, haze.g * 0.82, haze.b * 0.82)
	draw_polygon(PackedVector2Array([Vector2(-w, from), Vector2(w, from), Vector2(w, to), Vector2(-w, to)]), PackedColorArray([Color(fog, a), Color(fog, a), Color(fog, b), Color(fog, b)]))


func _flank() -> void:
	var out: PackedVector2Array = decor.outline
	var rock: Color = (decor.cfg.stone as Color).darkened(0.45)
	if decor.edge() == "water":   # rotten posts under the boards
		for k in 5:
			Brush.flat(self, Transform2D(0.0, Vector2(0, 30.0 - k * 6.0)) * out, rock.darkened(0.75 - k * 0.12))
		return
	var fog := Color(haze.r * 0.3, haze.g * 0.3, haze.b * 0.32)
	for k in out.size():   # splinters of the mountain, hanging down
		var a: Vector2 = out[k]
		var b: Vector2 = out[(k + 1) % out.size()]
		if b.x > a.x:
			continue
		var n: int = maxi(1, roundi(a.distance_to(b) / 58.0))
		for i in n:
			var p: Vector2 = a.lerp(b, (i + 0.5) / n)
			var deep: float = rng.randf_range(170, 420)
			var w: float = rng.randf_range(34, 62)
			draw_polygon(PackedVector2Array([p + Vector2(-w, -14), p + Vector2(w, -14), p + Vector2(w * 0.5, deep * 0.5), p + Vector2(rng.randf_range(-9, 9), deep), p + Vector2(-w * 0.6, deep * 0.4)]), PackedColorArray([rock, rock.darkened(0.35), fog.lerp(rock, 0.3), Color(fog, 0.0), fog.lerp(rock, 0.45)]))
	for k in range(9, -1, -1):
		Brush.flat(self, Transform2D(0.0, Vector2(0, 5.0 + k * 8.0)) * Brush.rough(out, 4.0, rng, 40.0), rock.lerp(fog, k / 11.0).darkened(0.12 * (k % 2)))
