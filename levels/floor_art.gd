extends Node2D
## THE FLOOR of an arena, painted once: great worn slabs of no two shapes,
## sunken, tilted, split; broken rings of paving; old engravings; bare earth,
## roots, bones. Calm in the middle, rich at the edges.
## (effects/floor_paint.gdshader then lays years of ash and cracks over it.)

const Brush = preload("res://levels/brush.gd")
const Gothic = preload("res://levels/gothic.gd")

var decor: Node2D
var rng := RandomNumberGenerator.new()
var wear := FastNoiseLite.new()
var base: Color


func _draw() -> void:
	var c: Dictionary = decor.cfg
	base = c.floor
	rng.seed = hash(decor.theme)
	wear.seed = rng.randi() % 1000
	wear.frequency = 0.008
	var all := Rect2(-c.half_width - 120, c.top - 120, c.half_width * 2 + 240, c.bottom - c.top + 240)
	draw_rect(all, base.darkened(0.72))
	match decor.theme:
		"keep":
			_slabs(all, 15000.0, 0.05)
			_ring_paving(Vector2(0, -20), Vector2(330, 172), [0.36, 0.7, 1.0], 0.12)
			_engrave_wheel(Vector2(0, -20), Vector2(222, 116))
			for y in range(-370, 480, 90):   # the track something heavy was dragged along
				for x in [-34.0, 34.0]:
					_gouge(Vector2(x + rng.randf_range(-6, 6), y), rng.randf_range(60, 110), PI * 0.5)
		"ruins", "yard":
			_slabs(all, 17000.0, 0.16)
			_engrave_procession(-70.0)
			_engrave_procession(210.0)
			for i in 26:   # arrows nobody pulled out
				var p := _edge_spot()
				_arrow(p)
		"cathedral":
			_slabs(all, 21000.0, 0.03)
			_carpet()
			_window_light()
			_effigy(Vector2(-250, 60), 0.05)
			_effigy(Vector2(255, 80), -0.07)
			_effigy(Vector2(-560, -100), 0.1)
			_effigy(Vector2(575, -95), -0.06)
		"crypt":
			_slabs(all, 11000.0, 0.06)
			for p in [Vector2(-260, -180), Vector2(-90, -150), Vector2(90, -160), Vector2(265, -170), Vector2(-240, 170), Vector2(-80, 200), Vector2(85, 190), Vector2(250, 175)]:
				_effigy(p, rng.randf_range(-0.05, 0.05))
			for p in [Vector2(-660, -290), Vector2(660, -290), Vector2(-660, 120), Vector2(660, 120)]:
				_effigy(p, rng.randf_range(-0.12, 0.12))
			_bones(44)
		"oubliette":
			_slabs(all, 8500.0, 0.07)
			_drain(Vector2(0, 65), Vector2(92, 50))
			for a in [0.5, 2.6, 3.7, 5.6]:
				_gutter(Vector2(0, 65), a)
			for i in 9:
				_tally(_edge_spot())
			_bones(30)
		"belfry":
			_slabs(all, 13000.0, 0.09)
			_ring_paving(Vector2(0, 15), Vector2(420, 218), [0.3, 0.52, 0.76, 1.0], 0.09)
			_engrave_dial(Vector2(0, 15), Vector2(380, 197))
		"shrine":
			_boards(all)
			_engrave_brush_circle(Vector2(0, 20), Vector2(236, 130))
			for i in 70:
				Gothic.paper(self, _edge_spot(), rng.randf_range(12, 22), rng)
		"henge":
			_earth(all)
			_ring_paving(Vector2(0, 20), Vector2(300, 158), [0.45, 0.75, 1.0], 0.34)
			_engrave_spiral(Vector2(0, 20), Vector2(130, 70))
			_ring_paving(Vector2(0, 20), Vector2(672, 372), [0.9, 1.0], 0.5, 0.89)
			_tufts(420)
			_roots(9)
		"forest":
			_earth(all)
			_roots(34)
			_tufts(260)
			_bones(16)
			for i in 30:
				Gothic.paper(self, _edge_spot(), rng.randf_range(10, 18), rng)
		"quarry":
			_earth(all)
			for i in 26:   # fallen gravestones, face up
				_flat_grave(_edge_spot() if i > 5 else Vector2(rng.randf_range(-500, 500), rng.randf_range(-260, 330)))
			for i in 7:
				_claws(Vector2(rng.randf_range(-600, 600), rng.randf_range(-300, 380)))
			_bones(40)
		"peak":
			_earth(all)
			_ring_paving(Vector2(0, -20), Vector2(330, 172), [0.4, 0.72, 1.0], 0.2)
			_engrave_sun(Vector2(0, -20), Vector2(128, 67))
			for i in 46:
				_blade(_edge_spot())
			_bones(18)
		"eclipse":
			draw_rect(all, base)
			_ring_paving(Vector2(0, 0), Vector2(690, 430), [0.3, 0.5, 0.72, 1.0], 0.2)
			_engrave_sun(Vector2(0, 0), Vector2(205, 107), 0.3)
			for i in 34:
				_blade(_edge_spot())
			_bones(26)
		"glacier":
			draw_rect(all, base)
			for i in 13:   # shapes under the ice, looking up
				_drowned(_edge_spot() if i > 3 else Vector2([-190, 230, 60, -330][i], [170, -190, 300, -210][i]), rng.randf_range(80, 130))
	# Stones along the edge, and shade gathering there.
	var n: int = decor.outline.size()
	for k in n:
		var a: Vector2 = decor.outline[k]
		var b: Vector2 = decor.outline[(k + 1) % n]
		var inward: Vector2 = (b - a).normalized().orthogonal() * -1.0
		if not Geometry2D.is_point_in_polygon((a + b) * 0.5 + inward * 12.0, decor.outline):
			inward = -inward
		var t: float = 0.0
		while t < a.distance_to(b):
			var p: Vector2 = a + (b - a).normalized() * t + inward * absf(rng.randfn(0.0, 34.0))
			_pebble(p, rng.randf_range(2.0, 8.5))
			t += rng.randf_range(5.0, 15.0)
	for i in 9:
		for ring in Geometry2D.offset_polygon(decor.outline, -5.0 - i * 13.0):
			Brush.line(self, ring, Color(0, 0, 0, 0.3 * pow(1.0 - i / 9.0, 1.3)), 14.0, true)
	_outside(all)
	for pit in decor.pits:   # and around the holes
		for i in 4:
			for ring in Geometry2D.offset_polygon(pit[1], 3.0 + i * 8.0):
				Brush.line(self, ring, Color(0, 0, 0, 0.3 * (1.0 - i / 4.0)), 9.0, true)
		for i in 34:
			var p: Vector2 = pit[1][rng.randi() % pit[1].size()].lerp(pit[1][rng.randi() % pit[1].size()], rng.randf_range(0.0, 0.15))
			_pebble(p + (p - _middle(pit[1])).normalized() * rng.randf_range(4, 30), rng.randf_range(2, 7))


## Past the edge there is no floor (NOTHING is cut out by floor_paint.gdshader);
## where rock closes the place in, tumbled blocks sink into the dark.
const NOTHING := Color(0.3, 0, 0.3)   # (dark, or the bloom would smear it over the floor)

func _outside(all: Rect2) -> void:
	var half := Vector2(all.size.x * 0.5, all.size.y)
	for side in [Rect2(all.position, half), Rect2(all.position + Vector2(half.x, 0), half)]:
		for piece in Geometry2D.clip_polygons(Brush.box(side.position.x, side.position.y, side.size.x, side.size.y), decor.outline):
			draw_colored_polygon(piece, NOTHING)
	var kind: String = decor.edge()
	var n: int = decor.outline.size()
	for k in n:
		var a: Vector2 = decor.outline[k]
		var b: Vector2 = decor.outline[(k + 1) % n]
		var along: Vector2 = (b - a).normalized()
		var out := Vector2(along.y, -along.x)
		var long: float = a.distance_to(b)
		if kind == "solid" and b.x - a.x <= 40.0:
			for row in range(6, -1, -1):
				var t: float = -30.0
				while t < long + 30.0:
					var p: Vector2 = a + along * t + out * (7.0 + row * 13.5 + rng.randf_range(-4, 4))
					if not Geometry2D.is_point_in_polygon(p, decor.outline):
						_rock(p, rng.randf_range(11, 21), base.darkened(0.12 + row * 0.14))
					t += rng.randf_range(11, 21)
		elif kind != "solid":   # a crumbling lip
			var t: float = 0.0
			while t < long:
				_rock(a + along * t + out * rng.randf_range(-3, 5), rng.randf_range(6, 13), base.darkened(0.2 if kind == "void" else 0.45))
				t += rng.randf_range(9, 17)


## A tumbled block.
func _rock(p: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	var n: int = rng.randi_range(5, 7)
	var turn: float = rng.randf() * TAU
	for k in n:
		pts.append(p + Vector2(cos(turn + TAU * k / n), sin(turn + TAU * k / n) * 0.8) * r * rng.randf_range(0.75, 1.15))
	c = Gothic.tone(c, 0.08, rng)
	Brush.flat(self, Transform2D(0, Vector2(2, 3)) * pts, c.darkened(0.75))
	Brush.flat(self, pts, c.darkened(0.4))
	var top := PackedVector2Array()
	for q in pts:
		top.append(p + (q - p) * 0.74 - Vector2(r * 0.12, r * 0.17))
	Brush.flat(self, top, c)


static func _middle(pts: PackedVector2Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in pts:
		sum += p
	return sum / pts.size()


## 0 in the middle of the fight, 1 at the walls.
func _far(p: Vector2) -> float:
	var c: Dictionary = decor.cfg
	return smoothstep(0.35, 0.95, (p - Vector2(0, 15)).length() / lerpf(c.half_width, 465.0, absf((p - Vector2(0, 15)).normalized().y)))


func _edge_spot() -> Vector2:
	for k in 30:
		var p := Vector2(rng.randf_range(-decor.cfg.half_width, decor.cfg.half_width), rng.randf_range(decor.cfg.top, decor.cfg.bottom))
		if _far(p) > rng.randf_range(0.3, 0.9) and decor.is_floor(p, 24.0):
			return p
	return Vector2(-decor.cfg.half_width * 0.6, 200)


# ------------------------------------------------------------ SLABS
## Splits the ground again and again along crooked lines.
func _slabs(all: Rect2, size: float, missing: float) -> void:
	var todo: Array = [Brush.box(all.position.x, all.position.y, all.size.x, all.size.y)]
	while not todo.is_empty():
		var piece: PackedVector2Array = todo.pop_back()
		var box: Rect2 = Brush.bounds(piece)
		if box.get_area() < size * rng.randf_range(0.6, 2.1) or minf(box.size.x, box.size.y) < 46.0:
			_slab(piece, missing)
			continue
		var along: float = 0.0 if box.size.x > box.size.y * rng.randf_range(1.1, 1.9) else PI * 0.5
		var way := Vector2.from_angle(along + PI * 0.5 + rng.randfn(0.0, 0.13))
		var side := way.orthogonal()
		var at: Vector2 = box.get_center() + Vector2(rng.randf_range(-0.2, 0.2) * box.size.x, rng.randf_range(-0.2, 0.2) * box.size.y)
		for s in [-1.0, 1.0]:
			var cutter := PackedVector2Array([at - way * 3000.0, at + way * 3000.0, at + way * 3000.0 + side * s * 3000.0, at - way * 3000.0 + side * s * 3000.0])
			todo.append_array(Geometry2D.intersect_polygons(piece, cutter))


func _slab(piece: PackedVector2Array, missing: float) -> void:
	var c: Vector2 = _middle(piece)
	var far: float = _far(c)
	if far > 0.25 and rng.randf() < missing * (0.5 + far):
		_hole(piece)
		return
	var gaps: Array = Geometry2D.offset_polygon(piece, -rng.randf_range(1.2, 2.2 + far * 2.5))
	if gaps.is_empty():
		return
	var pts: PackedVector2Array = Brush.rough(gaps[0], 0.8 + far * 1.4, rng, 17.0)
	if Geometry2D.triangulate_polygon(pts).is_empty():
		return
	var tone: Color = Gothic.tone(base, 0.05 + far * 0.13, rng)
	# Each has sunk its own way: lighter on one side, darker on the other.
	var tip := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.02, 0.07 + far * 0.13)
	var box: Rect2 = Brush.bounds(pts)
	var colors := PackedColorArray()
	for p in pts:
		var v: float = ((p - c) / (box.size * 0.5)).dot(tip)
		colors.append(tone.lightened(v) if v > 0.0 else tone.darkened(-v * 1.6))
	draw_polygon(pts, colors)
	var strength: float = 0.45 + 0.55 * far
	for k in pts.size():   # worn pale lips above and left, dark ones below and right
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[(k + 1) % pts.size()]
		var out: Vector2 = (b - a).normalized().orthogonal()
		if (a + b) * 0.5 != c and out.dot((a + b) * 0.5 - c) < 0.0:
			out = -out
		var lit: float = out.dot(Vector2(-0.6, -0.8))
		if lit > 0.1:
			draw_line(a - out, b - out, Color(tone.lightened(0.42), lit * 0.6 * strength), 1.8, true)
		elif lit < -0.1:
			draw_line(a - out * 1.4, b - out * 1.4, Color(tone.darkened(0.75), -lit * 0.75 * strength), 3.0, true)
	if rng.randf() < 0.14 + far * 0.3:   # split across
		var a: float = rng.randf() * PI
		Brush.crack(self, c - Vector2.from_angle(a) * minf(box.size.x, box.size.y) * 0.45, minf(box.size.x, box.size.y) * 0.9, rng, 1.4 + far, a, Color(Brush.INK, 0.5 + far * 0.4))
	if rng.randf() < 0.1 + far * 0.35:   # a corner has come off
		var p: Vector2 = pts[rng.randi() % pts.size()]
		for i in 5:
			_pebble(p.lerp(c, 0.08) + Vector2(rng.randf_range(-13, 13), rng.randf_range(-9, 9)), rng.randf_range(2, 6))


## A slab is gone: earth, rubble.
func _hole(piece: PackedVector2Array) -> void:
	var pts: PackedVector2Array = Brush.rough(piece, 3.0, rng, 14.0)
	Brush.flat(self, pts, base.darkened(0.48))
	var box: Rect2 = Brush.bounds(piece)
	for i in roundi(box.get_area() / 190.0):
		var p := box.position + Vector2(rng.randf(), rng.randf()) * box.size
		if Geometry2D.is_point_in_polygon(p, piece):
			_pebble(p, rng.randf_range(2.0, 9.0))


func _pebble(p: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	var n: int = rng.randi_range(5, 7)
	var turn: float = rng.randf() * TAU
	for k in n:
		pts.append(p + Vector2(cos(turn + TAU * k / n), sin(turn + TAU * k / n) * 0.72) * r * rng.randf_range(0.72, 1.15))
	var c: Color = Gothic.tone(base.lightened(0.06), 0.16, rng)
	Brush.flat(self, Transform2D(0, Vector2(r * 0.3, r * 0.42)) * pts, Color(0, 0, 0, 0.6))
	Brush.flat(self, pts, c.darkened(0.35))
	var top := PackedVector2Array()
	for q in pts:
		top.append(p + (q - p) * 0.72 - Vector2(r * 0.14, r * 0.18))
	Brush.flat(self, top, c.lightened(0.08))


## Broken rings of paving around a middle: sectors of uneven width, some sunk,
## some gone. `inner` leaves the middle alone.
func _ring_paving(at: Vector2, r: Vector2, rings: Array, missing: float, inner: float = 0.0) -> void:
	var from: float = inner
	if inner == 0.0:
		Brush.flat(self, Brush.rough(Brush.ellipse(at, r * 1.02, 40), 5.0, rng, 26.0), base.darkened(0.42))   # (earth, not black: it must not look like a pit)
	for k in rings.size():
		var to: float = rings[k]
		if from == 0.0:   # the middle stone, split in four
			var turn: float = rng.randf() * TAU
			for i in 4:
				var wedge := PackedVector2Array([at + Vector2(rng.randf_range(-4, 4), rng.randf_range(-3, 3))])
				for j in 6:
					var a: float = turn + TAU * (i + j / 5.0) / 4.0
					wedge.append(at + Vector2(cos(a), sin(a)) * r * to)
				_slab(wedge, 0.0)
		else:
			var a: float = rng.randf() * TAU
			var end: float = a + TAU
			while a < end - 0.05:
				var step: float = minf(rng.randf_range(0.2, 0.46) / maxf(to, 0.4), end - a)
				if end - a - step < 0.12:
					step = end - a
				if rng.randf() > missing * (0.4 + to * 0.6):
					var arc := PackedVector2Array()
					var out: float = to * rng.randf_range(0.97, 1.02)
					for j in 5:
						arc.append(at + Vector2(cos(a + step * j / 4.0), sin(a + step * j / 4.0)) * r * out)
					for j in range(4, -1, -1):
						arc.append(at + Vector2(cos(a + step * j / 4.0), sin(a + step * j / 4.0)) * r * from)
					_slab(arc, 0.0)
				else:
					for j in 9:
						var q: float = a + step * rng.randf()
						_pebble(at + Vector2(cos(q), sin(q)) * r * rng.randf_range(from, to), rng.randf_range(2, 7))
				a += step
		from = to


## Old boards, long as the hall, none straight.
func _boards(all: Rect2) -> void:
	var y: float = all.position.y
	while y < all.end.y:
		var tall: float = rng.randf_range(21, 40)
		var x: float = all.position.x - rng.randf_range(0, 200)
		while x < all.end.x:
			var long: float = rng.randf_range(170, 430)
			var c := Vector2(x + long * 0.5, y + tall * 0.5)
			var far: float = _far(c)
			if far > 0.35 and rng.randf() < 0.05 + far * 0.05:
				_hole(Brush.box(x, y, long * 0.6, tall))
			else:
				var tone: Color = Gothic.tone(base, 0.07 + far * 0.12, rng)
				var pts := Brush.rough(Brush.box(x + 1.2, y + 1.2, long - 2.4 - rng.randf_range(0, 5), tall - 2.6), 0.7 + far, rng, 26.0)
				Brush.flat(self, pts, tone)
				for k in rng.randi_range(4, 7):   # grain
					var gy: float = y + rng.randf_range(4, tall - 4)
					var line := PackedVector2Array()
					var gx: float = x + rng.randf_range(4, long * 0.4)
					var end: float = x + long * rng.randf_range(0.6, 0.98)
					while gx < end:
						line.append(Vector2(gx, clampf(gy + wear.get_noise_2d(gx * 1.4, gy * 9.0) * 7.0, y + 3, y + tall - 4)))
						gx += 13.0
					Brush.line(self, line, Color(tone.darkened(0.6), 0.55), rng.randf_range(0.8, 1.9))
				draw_line(Vector2(x + 3, y + 2.4), Vector2(x + long - 6, y + 2.4), Color(tone.lightened(0.4), 0.45), 1.5)
				draw_line(Vector2(x + 3, y + tall - 3), Vector2(x + long - 6, y + tall - 3), Color(tone.darkened(0.75), 0.7), 3.0)
				for nail in [x + 7, x + long - 12]:
					draw_circle(Vector2(nail, y + tall * 0.3), 1.6, Color(0.03, 0.03, 0.03))
					draw_circle(Vector2(nail, y + tall * 0.72), 1.6, Color(0.03, 0.03, 0.03))
			x += long
		y += tall


# ------------------------------------------------------------ BARE GROUND
func _earth(all: Rect2) -> void:
	draw_rect(all, base)
	for i in 900:
		var p := Vector2(rng.randf_range(all.position.x, all.end.x), rng.randf_range(all.position.y, all.end.y))
		var far: float = _far(p)
		if rng.randf() < 0.18 + far:
			_pebble(p, rng.randf_range(1.2, 3.0 + far * 5.0))


func _tufts(n: int) -> void:
	for i in n:
		var p := Vector2(rng.randf_range(-decor.cfg.half_width, decor.cfg.half_width), rng.randf_range(decor.cfg.top, decor.cfg.bottom))
		if rng.randf() < _far(p) + 0.08:
			Brush.grass(self, p, rng.randf_range(8, 17), Color(0.31, 0.3, 0.27).darkened(rng.randf_range(0, 0.4)), rng, rng.randi_range(4, 9))


func _roots(n: int) -> void:
	for i in n:
		var p := _edge_spot()
		var a: float = (Vector2.ZERO - p).angle() + rng.randf_range(-1.3, 1.3)
		Gothic.root(self, p, a, rng.randf_range(120, 330), rng.randf_range(6, 15), Color(0.21, 0.195, 0.18), rng, 0.6, 2)


func _bones(n: int) -> void:
	for i in n:
		var p := _edge_spot()
		var c: Color = Gothic.BONE.darkened(rng.randf_range(0.25, 0.5))
		if rng.randf() < 0.28:
			Brush.soft(self, p + Vector2(2, 3), Vector2(12, 7), Color(0, 0, 0, 0.6))
			Brush.skull(self, p, rng.randf_range(5, 8), c, rng.randf_range(-0.9, 0.9))
		else:
			Brush.bone(self, p, rng.randf_range(14, 30), rng.randf() * TAU, c)


func _flat_grave(p: Vector2) -> void:
	var far: float = _far(p)
	var t := Transform2D(rng.randf() * TAU, Vector2(1, 0.72), 0.0, p)
	var w: float = rng.randf_range(20, 32)
	var h: float = rng.randf_range(60, 96)
	var pts := PackedVector2Array([Vector2(-w, h * 0.5), Vector2(-w, -h * 0.25), Vector2(-w * 0.55, -h * 0.43), Vector2(0, -h * 0.5), Vector2(w * 0.55, -h * 0.43), Vector2(w, -h * 0.25), Vector2(w, h * 0.5)])
	pts = t * Brush.rough(pts, 1.4, rng, 14.0)
	Brush.flat(self, Transform2D(0, Vector2(3, 4)) * pts, Color(0, 0, 0, 0.55))
	_slab(pts, 0.0)
	var ink := Color(Brush.INK, 0.3 + far * 0.35)
	draw_line(t * Vector2(0, -h * 0.36), t * Vector2(0, -h * 0.1), ink, 2.4)
	draw_line(t * Vector2(-w * 0.4, -h * 0.27), t * Vector2(w * 0.4, -h * 0.27), ink, 2.4)
	for k in 4:
		draw_line(t * Vector2(-w * rng.randf_range(0.3, 0.7), h * 0.02 + k * 9), t * Vector2(w * rng.randf_range(0.2, 0.7), h * 0.02 + k * 9), ink, 1.8)


func _claws(p: Vector2) -> void:
	var a: float = rng.randf_range(-0.6, 0.6)
	for k in 3:
		_gouge(p + Vector2(0, k * 17), rng.randf_range(90, 160), a)


func _gouge(p: Vector2, long: float, angle: float) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		pts.append(p + Vector2.from_angle(angle) * long * k / 6.0 + Vector2(0, 7.0 * sin(k * 0.5)).rotated(angle) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)))
	Brush.line(self, Transform2D(0, Vector2(1.5, 2)) * pts, Color(base.lightened(0.35), 0.22), 2.4)
	Brush.line(self, pts, Color(Brush.INK, 0.42), 3.4)


func _arrow(p: Vector2) -> void:
	var lean: float = rng.randf_range(-0.5, 0.5)
	var top: Vector2 = p + Vector2(lean * 30, -rng.randf_range(24, 36))
	draw_line(p + Vector2(1, 1), p + Vector2(24, 8), Color(0, 0, 0, 0.4), 2.0, true)
	draw_line(p, top, Brush.INK, 3.2, true)
	draw_line(p, top, Color(0.4, 0.37, 0.33), 1.7, true)
	for k in 3:
		for s in [-1.0, 1.0]:
			draw_line(top.lerp(p, k * 0.09), top.lerp(p, k * 0.09) + Vector2(s * 4.5, -5), Color(0.36, 0.35, 0.35), 1.6, true)


func _blade(p: Vector2) -> void:   # a broken sword lying in the ash
	var a: float = rng.randf() * TAU
	var d := Vector2(cos(a), sin(a) * 0.7)
	var long: float = rng.randf_range(24, 52)
	draw_line(p + Vector2(1, 2), p + d * long + Vector2(1, 2), Color(0, 0, 0, 0.5), 4.4)
	draw_line(p, p + d * long, Color(0.36, 0.36, 0.375).darkened(rng.randf_range(0, 0.4)), 3.2, true)
	draw_line(p - d.orthogonal() * 7, p + d.orthogonal() * 7, Color(0.2, 0.19, 0.19), 3.0, true)
	draw_line(p, p - d * 12, Color(0.14, 0.12, 0.11), 3.2, true)


# ------------------------------------------------------------ OLD ENGRAVINGS
## A carved line, worn away in places.
func _carve(pts: PackedVector2Array, width: float = 2.4, strong: float = 0.5) -> void:
	for k in pts.size() - 1:
		var steps: int = maxi(1, roundi(pts[k].distance_to(pts[k + 1]) / 9.0))
		for i in steps:
			var a: Vector2 = pts[k].lerp(pts[k + 1], float(i) / steps)
			var b: Vector2 = pts[k].lerp(pts[k + 1], float(i + 1) / steps)
			var left: float = clampf(0.62 + wear.get_noise_2dv(a) * 1.7, 0.0, 1.0)
			if left < 0.12:
				continue
			draw_line(a + Vector2(1.1, 1.3), b + Vector2(1.1, 1.3), Color(base.lightened(0.5), left * strong * 0.42), width * 0.7, true)
			draw_line(a, b, Color(Brush.INK, left * strong), width, true)


func _round(at: Vector2, r: Vector2, width: float = 2.4, strong: float = 0.5) -> void:
	var ring := Brush.ellipse(at, r, 64)
	ring.append(ring[0])
	_carve(ring, width, strong)


func _on(at: Vector2, r: Vector2, a: float, k: float) -> Vector2:
	return at + Vector2(cos(a), sin(a)) * r * k


func _engrave_wheel(at: Vector2, r: Vector2) -> void:
	_round(at, r, 3.6)
	_round(at, r * 0.9, 1.8)
	for k in 32:   # teeth
		var a: float = TAU * k / 32.0
		_carve(PackedVector2Array([_on(at, r, a, 1.0), _on(at, r, a + 0.03, 1.09), _on(at, r, a + 0.13, 1.09), _on(at, r, a + 0.16, 1.0)]), 2.2, 0.42)
	for k in 8:   # and chained men for spokes
		var a: float = TAU * (k + 0.5) / 8.0
		_carve(PackedVector2Array([_on(at, r, a, 0.42), _on(at, r, a, 0.86)]), 3.0)
		_carve(PackedVector2Array([_on(at, r, a - 0.14, 0.7), _on(at, r, a, 0.62), _on(at, r, a + 0.14, 0.7)]), 2.2)
		_round(_on(at, r, a, 0.35), Vector2(8, 6), 2.2)


func _engrave_sun(at: Vector2, r: Vector2, dark: float = 0.75) -> void:
	for k in 7:
		_round(at + Vector2(3, 0), r * (0.5 + k * 0.012), 3.0, 0.5)
	Brush.flat(self, Brush.ellipse(at, r * 0.5, 40), Color(0.02, 0.02, 0.024, dark))
	for k in 24:
		var a: float = TAU * k / 24.0
		_carve(PackedVector2Array([_on(at, r, a, 0.62), _on(at, r, a + 0.05, 0.78), _on(at, r, a, 1.0 if k % 2 else 1.7)]), 2.6)


func _engrave_dial(at: Vector2, r: Vector2) -> void:
	for k in [1.0, 0.95, 0.72, 0.5, 0.28]:
		_round(at, r * k, 2.6)
	for k in 48:
		var a: float = TAU * k / 48.0
		_carve(PackedVector2Array([_on(at, r, a, 0.95), _on(at, r, a, 0.89 if k % 4 else 0.8)]), 2.2)
	for k in 12:   # twelve bells
		var a: float = TAU * (k + 0.5) / 12.0
		var p: Vector2 = _on(at, r, a, 0.61)
		_carve(PackedVector2Array([p + Vector2(-13, 9), p + Vector2(-7, 2), p + Vector2(-5, -8), p + Vector2(0, -11), p + Vector2(5, -8), p + Vector2(7, 2), p + Vector2(13, 9), p + Vector2(-13, 9)]), 2.2, 0.45)
	_engrave_star(at, r * 0.28, 6)


func _engrave_star(at: Vector2, r: Vector2, n: int) -> void:
	for k in n * 2:
		_carve(PackedVector2Array([_on(at, r, PI * k / n, 1.0 if k % 2 == 0 else 0.42), _on(at, r, PI * (k + 1) / n, 1.0 if k % 2 else 0.42)]), 2.4)


func _engrave_spiral(at: Vector2, r: Vector2) -> void:
	for arm in 3:
		var pts := PackedVector2Array()
		for k in 34:
			pts.append(_on(at, r, k * 0.27 + TAU * arm / 3.0, k / 34.0))
		_carve(pts, 4.0, 0.62)


## A long line of bent figures, walking one way.
func _engrave_procession(y: float) -> void:
	var x: float = -560.0
	while x < 560.0:
		var h: float = rng.randf_range(46, 58)
		var o := Vector2(x, y)
		_carve(PackedVector2Array([o + Vector2(-13, 0), o + Vector2(-8, -h * 0.55), o + Vector2(2, -h * 0.8), o + Vector2(11, -h * 0.72), o + Vector2(9, -h * 0.35), o + Vector2(14, 0), o + Vector2(-13, 0)]), 2.2, 0.26)
		_round(o + Vector2(9, -h * 0.83), Vector2(6, 6), 2.0, 0.26)
		_carve(PackedVector2Array([o + Vector2(20, 2), o + Vector2(20, -h)]), 1.8, 0.22)
		x += rng.randf_range(38, 50)
	_carve(PackedVector2Array([Vector2(-600, y + 9), Vector2(600, y + 9)]), 2.4, 0.4)
	_carve(PackedVector2Array([Vector2(-600, y - 74), Vector2(600, y - 74)]), 2.4, 0.4)


## A circle painted in one stroke with a brush as wide as a man, in old blood.
func _engrave_brush_circle(at: Vector2, r: Vector2) -> void:
	for hair in 26:
		var k: float = hair / 25.0
		var from: float = -2.0 + rng.randf_range(0.0, 0.3)
		var to: float = from + TAU * rng.randf_range(0.8, 0.97)
		var pts := PackedVector2Array()
		var a: float = from
		while a < to:
			pts.append(_on(at, r * (1.0 + (k - 0.5) * 0.17 + 0.02 * wear.get_noise_2d(a * 90.0, hair * 30.0)), a, 1.0))
			a += 0.09
		Brush.line(self, pts, Color(0.085, 0.035, 0.03, rng.randf_range(0.2, 0.6)), rng.randf_range(1.2, 4.2))


## A tomb lid set into the floor: someone lies carved on it.
func _effigy(at: Vector2, turn: float) -> void:
	var t := Transform2D(turn, Vector2(1, 0.8), 0.0, at)
	var lid := Brush.rough(Brush.box(-36, -76, 72, 152), 1.3, rng, 20.0)
	Brush.flat(self, t * Brush.box(-41, -81, 84, 164), base.darkened(0.75))
	_slab(t * lid, 0.0)
	var c := func(p: Array) -> void:
		_carve(t * PackedVector2Array(p), 2.2, 0.5)
	c.call([Vector2(-29, -69), Vector2(29, -69), Vector2(29, 69), Vector2(-29, 69), Vector2(-29, -69)])
	c.call([Vector2(-12, -30), Vector2(-15, -8), Vector2(-13, 30), Vector2(-17, 60), Vector2(17, 60), Vector2(13, 30), Vector2(15, -8), Vector2(12, -30), Vector2(-12, -30)])
	for k in 4:
		c.call([Vector2(-7 + k * 4.5, 2), Vector2(-10 + k * 6.6, 58)])
	c.call([Vector2(-14, -20), Vector2(0, -10), Vector2(14, -20)])
	var head := Brush.ellipse(Vector2(0, -44), Vector2(9, 12), 14)
	head.append(head[0])
	_carve(t * head, 2.2, 0.5)
	for s in [-1.0, 1.0]:
		draw_circle(t * Vector2(s * 3.6, -45), 1.9, Color(Brush.INK, 0.6))
	c.call([Vector2(-20, -44), Vector2(-14, -58), Vector2(0, -65), Vector2(14, -58), Vector2(20, -44)])


# ------------------------------------------------------------ SINGLE THINGS
## What is left of the long carpet: threadbare, torn into islands.
func _carpet() -> void:
	var y: float = -300.0
	while y < 480.0:
		var long: float = rng.randf_range(230, 420)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var n: int = roundi(long / 13.0)
		for k in n + 1:
			var fray: float = 62.0 * pow(absf(float(k) / n * 2.0 - 1.0), 7.0)
			left.append(Vector2(-88 + rng.randf_range(-3, 6) + fray * rng.randf(), y + long * k / n))
			right.append(Vector2(88 - rng.randf_range(-3, 6) - fray * rng.randf(), y + long * k / n))
		var pts := PackedVector2Array(left)
		right.reverse()
		pts.append_array(right)
		var cloth := Color(0.15, 0.085, 0.085)
		Brush.flat(self, Transform2D(0, Vector2(2, 3)) * pts, Color(0, 0, 0, 0.45))
		Brush.flat(self, pts, cloth)
		for x in range(-84, 86, 5):   # threads
			draw_line(Vector2(x, y + rng.randf_range(4, 24)), Vector2(x + rng.randf_range(-2, 2), y + long - rng.randf_range(4, 24)), Color(cloth.lightened(0.2) if x % 2 else cloth.darkened(0.5), 0.3), 1.4)
		for i in 6:   # worn through
			var hole := Brush.ellipse(Vector2(rng.randf_range(-80, 80), y + rng.randf_range(0.1, 0.95) * long), Vector2(rng.randf_range(6, 22), rng.randf_range(9, 32)), 12)
			Brush.flat(self, Brush.rough(hole, 4.0, rng, 9.0), base.darkened(0.12))
		for x in [-74.0, 74.0]:
			_carve(PackedVector2Array([Vector2(x, y + 12), Vector2(x, y + long - 12)]), 2.6, 0.6)
			draw_line(Vector2(x * 0.93, y + 14), Vector2(x * 0.93, y + long - 14), Color(0.4, 0.35, 0.27, 0.35), 2.2)
		y += long + rng.randf_range(8, 26)


## Moonlight through the great rose, lying broken across the floor.
func _window_light() -> void:
	var at := Vector2(40, 130)
	var r := Vector2(265, 150)
	var pale := Color(0.62, 0.65, 0.68, 0.085)
	for k in 12:
		if k in [3, 8]:
			continue
		var pts := PackedVector2Array()
		var a: float = TAU * k / 12.0
		for i in 6:
			pts.append(_on(at, r, a + 0.045 + (TAU / 12.0 - 0.09) * i / 5.0, 1.0 - 0.06 * absf(i - 2.5)))
		pts.append(_on(at, r, a + TAU / 12.0 - 0.09, 0.32))
		pts.append(_on(at, r, a + 0.09, 0.32))
		var skew := Transform2D(Vector2(1, 0), Vector2(0.35, 1), Vector2(-45, 0))
		Brush.flat(self, skew * pts, pale)
	Brush.flat(self, Transform2D(Vector2(1, 0), Vector2(0.35, 1), Vector2(-45, 0)) * Brush.ellipse(at, r * 0.24, 20), pale)


func _drain(at: Vector2, r: Vector2) -> void:
	Brush.flat(self, Brush.rough(Brush.ellipse(at, r * 1.12, 30), 2.0, rng, 12.0), base.darkened(0.6))
	Brush.flat(self, Brush.ellipse(at, r, 36), Color(0.012, 0.012, 0.014))
	for k in 9:
		var x: float = lerpf(-0.86, 0.86, k / 8.0)
		var y: float = sqrt(1.0 - x * x)
		draw_line(at + Vector2(x, -y) * r, at + Vector2(x, y) * r, Color(0.02, 0.02, 0.02), 8.0)
		draw_line(at + Vector2(x, -y) * r, at + Vector2(x, y) * r, Color(0.2, 0.19, 0.19), 5.0, true)
		draw_line(at + Vector2(x, -y) * r - Vector2(1.5, 0), at + Vector2(x, y) * r - Vector2(1.5, 0), Color(0.36, 0.34, 0.33, 0.7), 1.2, true)
	for k in [0.98, 0.5]:
		var ring := Brush.ellipse(at, r * k, 36)
		Brush.line(self, ring, Color(0.02, 0.02, 0.02), 9.0, true)
		Brush.line(self, ring, Color(0.21, 0.2, 0.2), 6.0, true)
		Brush.line(self, Transform2D(0, Vector2(-1, -1.6)) * ring, Color(0.38, 0.36, 0.35, 0.7), 1.4, true)


func _gutter(from: Vector2, angle: float) -> void:
	var pts := PackedVector2Array()
	for k in 14:
		pts.append(from + Vector2(cos(angle), sin(angle) * 0.6) * (100.0 + k * 45.0) + Vector2(0, rng.randf_range(-3, 3)))
	Brush.line(self, pts, base.darkened(0.45), 21.0)
	Brush.line(self, pts, Color(0.03, 0.032, 0.03), 12.0)
	Brush.line(self, Transform2D(0, Vector2(0, 7)) * pts, Color(base.lightened(0.4), 0.3), 1.6)


## Counted days.
func _tally(p: Vector2) -> void:
	for g in rng.randi_range(2, 5):
		var o: Vector2 = p + Vector2(g * 34, rng.randf_range(-4, 4))
		for k in 4:
			_carve(PackedVector2Array([o + Vector2(k * 6, 0), o + Vector2(k * 6 + rng.randf_range(-2, 2), 20)]), 2.0, 0.6)
		_carve(PackedVector2Array([o + Vector2(-4, 15), o + Vector2(23, 4)]), 2.0, 0.6)


## Someone under the ice.
func _drowned(p: Vector2, long: float) -> void:
	var t := Transform2D(rng.randf() * TAU, Vector2(1, 0.75), 0.0, p)
	for k in 3:
		var g: float = 1.0 + k * 0.14
		var a: float = 0.16 - k * 0.04
		Brush.flat(self, t * _scaled(PackedVector2Array([Vector2(-0.12, -0.3), Vector2(0.12, -0.3), Vector2(0.15, 0.05), Vector2(0.26, 0.5), Vector2(0.0, 0.42), Vector2(-0.24, 0.52), Vector2(-0.14, 0.05)]), long * g), Color(0.55, 0.56, 0.57, a))
		Brush.flat(self, t * Brush.ellipse(Vector2(0, -0.41 * long), Vector2(0.075, 0.1) * long * g, 14), Color(0.6, 0.61, 0.62, a))
	for s in [-1.0, 1.0]:
		Brush.soft(self, t * Vector2(s * 0.03 * long, -0.42 * long), Vector2(4, 4), Color(0, 0, 0, 0.8))


static func _scaled(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(by, by), 0.0, Vector2.ZERO) * Brush.smooth(pts)
