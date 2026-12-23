extends RefCounted
## The timing outline around a painted weapon follows its big shape only: thorns,
## vertebrae and hanging rags are skipped, so the flash stays one clean line.
## (Picture only: BossBase still decides its colour, width and moment.)

static func calm(lines: Array[Line2D], gap: float = 5.0) -> void:
	for line in lines:
		var shape: PackedVector2Array = line.points
		var wide: PackedVector2Array = _largest(Geometry2D.offset_polygon(shape, gap, Geometry2D.JOIN_ROUND))
		if wide.size() < 3:
			continue
		var back: PackedVector2Array = _largest(Geometry2D.offset_polygon(wide, -gap + 0.6, Geometry2D.JOIN_ROUND))
		if back.size() < 3:
			continue
		var clean := PackedVector2Array()
		for p in back:
			if clean.is_empty() or clean[-1].distance_to(p) > 1.5:
				clean.append(p)
		if clean.size() >= 3:
			line.points = clean


static func _largest(all: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := PackedVector2Array()
	var most: float = 0.0
	for poly in all:
		if poly.size() < 3:
			continue
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		if box.get_area() > most:
			most = box.get_area()
			best = poly
	return best
