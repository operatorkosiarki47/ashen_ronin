extends "res://tools/arena_kit.gd"
## Piers, stumps, standing stones, tomb heaps, crags, graves, rubble.

func paint() -> void:
	# A cathedral pier: a cluster of shafts. 66 wide, 196 high.
	begin("Pier", 3)
	_foot(33.0)
	for s in [[-22, 15, 0.12], [22, 15, 0.42], [-11, 17, 0.0], [12, 17, 0.26], [0, 18, 0.0]]:
		shaft(s[0], -23, -168, s[1], STONE_1.darkened(s[2]))
	block(-31, -104, 62, 9, STONE_1, {"bulge": 3.5})
	for k in 7:   # a capital of dead leaves
		var x: float = lerpf(-27, 27, k / 6.0)
		shape([V(x * 0.9, -160), V(x - 6, -170), V(x * 1.1 - 4, -181), S(x * 1.3, -189), V(x * 1.12 + 4, -178), V(x + 5, -168)], STONE, STONE_1.darkened(0.2 * (k % 2) + 0.012 * absf(x)), {"fibre": 0.8, "bulge": 3.0})
	shape([S(-37, -184), S(-31, -193), S(-12, -194), S(8, -192), S(31, -194), S(38, -184), S(35, -177), V(0, -176), S(-35, -177)], STONE, STONE_1, {"ash": 1.0})
	shape([S(-20, -190), S(-22, -206), S(-12, -219), S(-6, -205), S(3, -210), S(9, -200), S(16, -203), S(18, -190)], STONE, STONE_2)
	limb([V(-6, -160), V(-2, -140), V(-9, -122), V(-3, -108)], 1.8, 0.6, FLAT, NIGHT, {"shadow": 0.0})
	rubble(9, -42, 42, 0, 7.0, STONE_2)

	# What is left of one. 62 wide, 112 high.
	begin("Stump", 5)
	_foot(31.0)
	shape(torn(-22, 24, -98, 7, 6) + [S(24, -30), S(-22, -30)], STONE, STONE_3, {"crack": 1.2})
	for s in [[-20, 15, 0.1, -84], [20, 15, 0.42, -66], [-10, 17, 0.0, -96], [11, 17, 0.26, -78], [0, 18, 0.0, -88]]:
		var w: float = s[1] * 0.5
		shape(torn(s[0] - w, s[0] + w, s[3], 3.5, 3) + [S(s[0] + w, -23), S(s[0] - w, -23)], STONE, STONE_1.darkened(s[2]), {"bulge": w, "ash": 0.9})
	limb([V(-8, -84), V(-3, -62), V(-10, -44), V(-5, -28)], 2.2, 0.7, FLAT, NIGHT, {"shadow": 0.0})
	rubble(20, -54, 56, 2, 10.0, STONE_2)

	# A pier drum that fell over (lies along the wall).
	begin("Fallen", 7)
	for k in 3:
		var x: float = -52.0 + k * 38
		shape([S(x, -31 + k * 2), S(x + 33, -30 + k * 3), S(x + 35, -2), S(x - 1, 0)], STONE, STONE_1.darkened(k * 0.1), {"bulge": 13.0, "fold": 0.9, "fold_freq": 0.2, "grain_angle": 0.0})
		shape(oval(x + 34, -16 + k * 1.5, 6, 14), STONE, STONE_1.lightened(0.06), {"bulge": 2.0})
	rubble(12, -66, 70, 3, 9.0, STONE_2)

	# A standing stone with roots, bones and charms. 56 wide, 165 high.
	begin("Menhir", 9)
	shape([S(-28, 2), V(-26, -50), V(-19, -100), S(-14, -145), S(-3, -166), S(8, -152), S(11, -128), V(20, -92), V(22, -46), S(28, 2), V(10, 6), V(-12, 6)], ROCK, STONE_1)
	shape([S(-2, -164), S(4, -118), S(1, -70), S(9, 4), S(26, 1), V(21, -46), V(19, -92), S(11, -127), S(7, -152)], ROCK, STONE_3, {"shadow": 0.2, "ash": 0.2})
	var spiral: Array = []
	for k in 22:
		spiral.append(V(-7 + cos(k * 0.55) * k * 0.56, -96 + sin(k * 0.55) * k * 0.64))
	limb(spiral, 2.6, 2.0, FLAT, NIGHT, {"shadow": 0.0})
	for k in 4:
		var x: float = [-24, 22, -10, 8][k]
		limb([V(x * 1.25, 4), V(x, -26), V(x * 0.45 + 5, -56), V(x * 0.8, -r(80, 122))], 6.0, 1.6, WOOD, TIMBER)
	limb([V(-19, -128), V(-4, -114), V(15, -124)], 1.8, 1.8, WOOD, Color("5a5145"))
	for k in 6:
		var x: float = lerpf(-15, 12, k / 5.0)
		var y: float = -128 + 14 * sin(PI * (k + 0.5) / 6.0)
		var l: float = r(7, 22)
		limb([V(x, y), V(x + r(-1, 1), y + l)], 0.9, 0.7, WOOD, Color("5a5145"))
		if k % 2:
			bone(x, y + l + 6, 13, 1.45)
		else:
			skull(x, y + l + 4, 4.4)
	rubble(9, -38, 38, 3, 7.0, STONE_2)
	begin("MenhirBroken", 10)
	shape([S(-27, 2), V(-25, -40), S(-20, -74), S(-9, -66), S(-3, -86), S(8, -72), S(14, -80), V(21, -46), S(27, 2), V(8, 6), V(-12, 6)], ROCK, STONE_1)
	shape([S(-2, -84), S(3, -50), S(8, 4), S(25, 1), V(20, -44), S(13, -78), S(7, -72)], ROCK, STONE_3, {"shadow": 0.2, "ash": 0.2})
	limb([V(-26, 4), V(-16, -24), V(0, -38), V(16, -30), V(25, 3)], 5.0, 3.0, WOOD, TIMBER)
	skull(-8, -58, 6.0)
	rubble(14, -48, 48, 3, 9.0, STONE_2)

	# Tombstones thrown together. 134 wide, 84 high.
	begin("TombHeap", 11)
	_tombs(0.0, 67.0, 84.0, 15)
	begin("TombHeapB", 23)
	_tombs(0.0, 60.0, 74.0, 12)

	# Raw rock with swords left in it. 130 wide.
	begin("Crag", 13)
	grave_sword(-30, -42, 74, -0.14)
	grave_sword(2, -62, 80, 0.06)
	grave_sword(32, -40, 66, 0.2, false)
	for s in [[-28, 36, 62], [32, 32, 52], [2, 34, 76], [-14, 40, 36], [24, 34, 28]]:
		var x: float = s[0]
		var w: float = s[1]
		var t: float = s[2]
		shape([S(x - w, 4), S(x - w * 0.86, -t * 0.44), S(x - w * 0.42, -t * 0.84), S(x + w * r(-0.1, 0.2), -t), S(x + w * 0.6, -t * 0.66), S(x + w * 0.94, -t * 0.3), S(x + w, 4), V(x, 9)], ROCK, STONE_2)
		shape([S(x + w * 0.08, -t * 0.96), S(x + w * 0.58, -t * 0.65), S(x + w * 0.92, -t * 0.3), S(x + w * 0.97, 4), S(x + w * 0.24, 7), S(x + w * 0.12, -t * 0.4)], ROCK, STONE_4, {"shadow": 0.1, "ash": 0.15})
	rubble(16, -74, 74, 6, 10.0, STONE_2)

	# Graves.
	begin("Grave", 15)
	_mound(26)
	grave_sword(20, 0, 54, 0.2)
	_tomb(-4, 2, 40, 54, -0.1, 1, STONE_1)
	rubble(6, -30, 32, 4, 5.0, STONE_3)
	begin("GraveCross", 16)
	_mound(24)
	_tomb(0, 2, 40, 62, 0.13, 0, STONE_1)
	rubble(5, -28, 28, 4, 5.0, STONE_3)
	begin("SwordGrave", 17)
	_mound(18)
	grave_sword(0, 1, 62, -0.08)
	begin("SwordGraves", 18)
	for s in [[-34, -8, 48, -0.2], [30, -9, 52, 0.17], [-12, -3, 64, 0.05], [14, 2, 56, -0.1], [-46, 3, 44, 0.12]]:
		grave_sword(s[0], s[1], s[2], s[3], rng.randf() < 0.6)

	for k in 3:   # heaps to lay along the walls
		begin("Rubble%d" % k, 31 + k)
		for i in 5:
			var x: float = r(-30, 30)
			block(x - 9, -r(8, 22), r(16, 28), r(9, 15), STONE_1.darkened(r(0, 0.3)))
		rubble(26, -58, 58, 2, 11.0, STONE_2)
		if k == 1:
			skull(12, -4, 6.0, 0.4)
			bone(-14, 2, 24, 0.3)


func _foot(w: float) -> void:
	for k in 2:
		var g: float = 5.0 - k * 5.0
		var y: float = -k * 11.0
		shape([S(-w - g, y - 11), S(-w * 0.78 - g, y - 16), S(w * 0.76 + g, y - 16), S(w + g, y - 11), S(w + g - 1, y - 1), S(w * 0.7 + g, y + 4), S(-w * 0.72 - g, y + 4), S(-w - g, y - 1)], STONE, STONE_1.darkened(0.08), {"ash": 0.9, "bulge": 3.0})


func _mound(w: float) -> void:
	shape([S(-w * 1.5, 7), V(-w, -1), V(0, -5), V(w, -2), S(w * 1.5, 7), V(0, 11)], ROCK, STONE_4, {"bulge": 4.0, "crack": 0.0, "ash": 0.8})


## One tombstone: 0 cross, 1 pointed, 2 broken, 3 rounded.
func _tomb(x: float, y: float, w: float, h: float, turn: float, kind: int, color: Color) -> void:
	var a: float = w * 0.5
	var p: Array
	match kind:
		0: p = [S(-a * 0.26, 0), S(-a * 0.24, -h * 0.5), S(-a * 0.85, -h * 0.51), S(-a * 0.88, -h * 0.73), S(-a * 0.24, -h * 0.74), S(-a * 0.22, -h), S(a * 0.2, -h * 0.98), S(a * 0.24, -h * 0.74), S(a * 0.66, -h * 0.72), S(a * 0.62, -h * 0.52), S(a * 0.24, -h * 0.5), S(a * 0.28, 0)]
		1: p = [S(-a, 0), S(-a, -h * 0.6), V(-a * 0.5, -h * 0.86), S(0, -h), V(a * 0.5, -h * 0.86), S(a, -h * 0.6), S(a, 0)]
		2: p = [S(-a, 0), S(-a, -h * 0.78), S(-a * 0.4, -h * 0.66), S(a * 0.1, -h * 0.86), S(a * 0.5, -h * 0.5), S(a, -h * 0.56), S(a, 0)]
		_: p = [S(-a, 0), S(-a, -h * 0.66), V(-a * 0.75, -h * 0.9), V(0, -h), V(a * 0.75, -h * 0.9), S(a, -h * 0.66), S(a, 0)]
	shape(moved(p, Vector2(x + 5, y - 2), turn), STONE, color.darkened(0.55), {"ash": 0.2})
	shape(moved(p, Vector2(x, y), turn), STONE, color, {"bulge": 2.6})
	if kind != 0:
		for k in 3:
			limb(moved([V(-a * r(0.3, 0.6), -h * (0.2 + k * 0.1)), V(a * r(0.1, 0.6), -h * (0.2 + k * 0.1) + 0.6)], Vector2(x, y), turn), 1.3, 0.9, FLAT, SOOT, {"shadow": 0.0})
	if kind in [1, 3]:
		limb(moved([V(0, -h * 0.84), V(0, -h * 0.56)], Vector2(x, y), turn), 1.9, 1.9, FLAT, SOOT, {"shadow": 0.0})
		limb(moved([V(-a * 0.32, -h * 0.74), V(a * 0.32, -h * 0.74)], Vector2(x, y), turn), 1.9, 1.9, FLAT, SOOT, {"shadow": 0.0})


func _tombs(x0: float, w: float, h: float, n: int) -> void:
	var m: Array = [S(x0 - w, 5)]
	for k in 7:
		m.append(V(x0 - w * cos(PI * (k + 0.5) / 7.0), -h * 0.62 * sin(PI * (k + 0.5) / 7.0)))
	m += [S(x0 + w, 5), V(x0, 12)]
	shape(m, ROCK, STONE_4)
	for k in n:
		var deep: float = 1.0 - float(k) / (n - 1)
		var t: float = r(-1.0, 1.0)
		var x: float = x0 + t * w * lerpf(0.84, 0.5, deep)
		var y: float = lerpf(7.0, -h * 0.52, deep) * (1.0 - 0.45 * absf(t) * deep)
		var tall: float = h * r(0.42, 0.62)
		_tomb(x, y, tall * r(0.55, 0.7), tall, t * 0.75 + r(-0.35, 0.35), rng.randi_range(0, 3), STONE_1.darkened(deep * 0.3))
	for k in 4:
		bone(x0 + r(-w * 0.8, w * 0.8), r(2, 9), r(16, 28), r(-0.7, 0.7))
	skull(x0 + w * r(-0.6, 0.6), 4, 8.0, r(-0.5, 0.5))
	skull(x0 + w * r(-0.6, 0.6), 7, 6.0, r(-0.5, 0.5))
	rubble(16, x0 - w - 8, x0 + w + 8, 7, 9.0, STONE_2)
