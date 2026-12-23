extends Node2D
## A HOLE IN THE FLOOR: a broken rim, its far side going down in layers of
## stone, and the dark.

const Brush = preload("res://levels/brush.gd")

var points: PackedVector2Array
var depth: float = 60.0
var rock := Color(0.3, 0.29, 0.29)
var bottom := Color(0.006, 0.006, 0.008)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(points[0].x * 3.0 + points[0].y)
	for ring in Geometry2D.offset_polygon(points, 7.0):
		Brush.flat(self, Brush.rough(ring, 2.6, rng, 13.0), rock.darkened(0.55))
	Brush.flat(self, points, rock)
	var steps: int = clampi(roundi(depth / 5.0), 3, 14)
	for k in range(1, steps + 1):   # layer under layer
		var p: float = float(k) / steps
		for piece in Geometry2D.intersect_polygons(points, Transform2D(0.0, Vector2(rng.randf_range(-2, 2), depth * p)) * points):
			Brush.flat(self, Brush.rough(piece, 1.4, rng, 15.0) if k < steps else piece, rock.lerp(bottom, pow(p, 0.6)).darkened(0.16 * (k % 2)))
	var n: int = points.size()
	for k in n:   # splits running down the far side
		var a: Vector2 = points[k]
		var b: Vector2 = points[(k + 1) % n]
		var middle: Vector2 = Brush.bounds(points).get_center()
		if (a.y + b.y) * 0.5 > middle.y:
			continue
		for i in maxi(1, roundi(a.distance_to(b) / 17.0)):
			var p: Vector2 = a.lerp(b, rng.randf())
			draw_line(p + Vector2(0, 2), p + Vector2(rng.randf_range(-3, 3), depth * rng.randf_range(0.25, 0.7)), Color(0, 0, 0, 0.5), rng.randf_range(1.2, 2.6))
	for k in n:   # the lip catches the light: nobody should miss it
		var a: Vector2 = points[k]
		var b: Vector2 = points[(k + 1) % n]
		var far: bool = (a.y + b.y) * 0.5 < Brush.bounds(points).get_center().y
		draw_line(a, b, Color(rock.lightened(0.5), 0.85) if not far else Color(rock.lightened(0.25), 0.8), 2.6 if not far else 2.0, true)
