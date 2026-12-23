extends "res://tools/arena_kit.gd"
## Fire baskets, drowned candles, cages, bells, chains, barrels.

func paint() -> void:
	# A fire basket on thorned legs. Bowl rim at y = -70, 60 wide.
	begin("Brazier", 61)
	for k in [-1.0, 1.0, 0.0]:
		limb([V(k * 25, 2 + (4 if k == 0.0 else 0)), V(k * 13, -16), V(k * 5, -33), V(k * 9, -45), V(k * 16, -56)], 5.5, 4.2, IRON, STONE_3)
		for y in [-14.0, -40.0]:
			shape([S(k * 11 - 2, y - 2), S(k * 11 + (11 if k >= 0.0 else -11), y - 7), S(k * 11 + 2, y + 2)], IRON, STONE_4, {"bulge": 1.2})
	limb([V(-10, -33), V(0, -30), V(10, -33)], 3.0, 3.0, IRON, STONE_3)
	shape([V(-28, -71), V(0, -78), V(28, -71), V(24, -62), V(0, -57), V(-24, -62)], ROCK, Color("37353a"), {"bulge": 4.0, "crack": 0.0, "low_dark": 0.0})
	for k in 15:
		var x: float = r(-20, 20)
		shape(oval(x, -72 + absf(x) * 0.12 + r(-3, 3), r(2.4, 4.4), r(1.8, 3.0), r(0, 3)), EMBER if rng.randf() < 0.55 - absf(x) * 0.012 else ROCK, FIRE.darkened(r(0.1, 0.5)) if k % 2 else STONE_4, {"bulge": 1.6})
	for k in 10:   # bars, bent outward, two torn off
		if k in [3, 7]:
			continue
		var c: float = cos(PI * k / 9.0)
		var q: float = sin(PI * k / 9.0)
		limb([S(c * 34, -76 - r(0, 12) + q * 6), V(c * 30, -68 + q * 7), V(c * 23, -56 + q * 6), V(c * 6, -44)], 1.8, 4.0, IRON, STONE_3.lightened(0.05))
	limb([V(-31, -69), V(-18, -63), V(0, -61), V(18, -63), V(31, -69)], 4.0, 4.0, IRON, STONE_2)
	limb([V(-23, -56), V(0, -50), V(23, -56)], 3.2, 3.2, IRON, STONE_3)
	for k in 8:
		shape(oval(r(-24, 24), r(-1, 8), r(1.5, 4), r(1, 2.4)), ROCK, SOOT, {"bulge": 1.5})

	# An iron candle tree drowned in wax. Candles at x -18, 0, 18, tops near y = -102.
	begin("CandleTree", 63)
	limb([V(1, -4), V(-1, -32), V(1.5, -62), V(0, -86)], 6.0, 3.8, IRON, STONE_3)
	for k in [-1.0, 1.0]:
		limb([V(0, -64), V(k * 9, -61), V(k * 19, -72), V(k * 18, -84)], 4.2, 3.0, IRON, STONE_3)
		limb([V(0, -44), V(k * 9, -40), V(k * 15, -48), S(k * 12, -55)], 3.0, 1.2, IRON, STONE_3)
		limb([V(0, -14), V(k * 12, -10), V(k * 19, 1)], 4.5, 3.0, IRON, STONE_3)
	for x in [-18.0, 18.0, 0.0]:
		var y: float = -88.0 if x == 0.0 else -84.0
		shape([S(x - 8, y - 2), V(x, y), S(x + 8, y - 2), V(x + 5, y + 4), V(x, y + 6), V(x - 5, y + 4)], IRON, STONE_3)
		shape([V(x - 6, y - 2), V(x, y - 5), V(x + 6, y - 2), V(x + 4, y + 2), V(x - 4, y + 2)], WAX, WAX_C)
		for k in 5:   # wax hangs like roots
			var dx: float = r(-6, 6)
			limb([V(x + dx, y), V(x + dx * 0.8, y + r(8, 28))], r(1.4, 2.6), 0.7, WAX, WAX_C.darkened(r(0, 0.25)))
		candle(x, y - 2, 13, 6.0)
	_heap(24, 26, 11)
	for c in [[-14, 7, 16], [11, 9, 12], [25, 7, 8]]:   # (these burn: levels/prop.gd)
		candle(c[0], c[1], c[2], 6.0)

	begin("CandleHeap", 65)
	_heap(34, 36, 17)
	for c in [[-20, 9, 20], [6, 11, 27], [27, 8, 12]]:
		candle(c[0], c[1], c[2], 6.5)
	begin("CandleHeapS", 66)
	_heap(20, 22, 9)
	for c in [[-8, 7, 15], [10, 8, 9]]:
		candle(c[0], c[1], c[2], 6.0)

	# A cage nobody opened. 60 wide, 112 high (+ chain).
	begin("Cage", 67)
	_cage(30, 108, true)
	begin("CageHang", 68)
	_cage(22, 78, false)
	chain(Vector2(0, -92), Vector2(2, -190), 0.0, 5.5, STONE_3)
	begin("CageHangB", 69)
	_cage(26, 96, true)
	chain(Vector2(0, -110), Vector2(-2, -190), 0.0, 5.5, STONE_3)

	# A cathedral bell with a crack through it. Hangs from y = 0 down.
	begin("Bell", 71)
	_bell(0, 0, 1.0)
	begin("BellFallen", 72)
	shape([S(-62, 6), V(-50, -26), V(-34, -58), V(-10, -82), V(18, -84), V(40, -60), V(54, -20), S(70, 8), V(0, 18)], IRON, Color("4a4640"), {"bulge": 22.0, "dent": 0.7, "dent_freq": 0.1, "ash": 0.7, "gloss": 0.3})
	limb([V(-58, -2), V(0, 9), V(64, 0)], 8.0, 8.0, IRON, Color("56514a"))
	limb([V(-30, -56), V(4, -48), V(38, -56)], 4.0, 4.0, IRON, Color("56514a"))
	shape([S(10, -83), S(16, -62), S(8, -40), S(17, -18), S(9, 6), S(19, 8), S(24, -16), S(16, -40), S(23, -62), S(20, -84)], HOLE, NIGHT)
	rubble(18, -86, 90, 8, 11.0, STONE_2)

	begin("Chain", 73)
	chain(Vector2(0, 0), Vector2(1, 150), 0.0, 6.5, STONE_3)
	begin("ChainHook", 74)
	chain(Vector2(0, 0), Vector2(0, 104), 0.0, 6.5, STONE_3)
	limb([V(0, 108), V(1, 122), V(12, 134), V(20, 126), S(19, 113)], 6.0, 1.5, IRON, STONE_2)
	begin("ChainSlack", 75)
	chain(Vector2(-75, 0), Vector2(75, 6), 34.0, 6.5, STONE_3)

	# An oil barrel, 34 wide, 44 high.
	begin("Barrel", 77)
	shape([S(-16, 0), V(-20, -22), S(-16, -44), S(16, -44), V(20, -22), S(16, 0), V(0, 4)], WOOD, Color("4a4038"), {"bulge": 14.0, "ash": 0.2})
	for k in 5:
		var x: float = lerpf(-11, 11, k / 4.0)
		limb([V(x, -43), V(x * 1.25, -22), V(x, 1)], 0.9, 0.9, FLAT, SOOT, {"shadow": 0.0})
	for y in [-7.0, -36.0]:
		limb([V(-18.5, y), V(0, y + 3), V(18.5, y)], 4.2, 4.2, IRON, STONE_3)
	shape(oval(0, -44, 16, 4.6), WOOD, Color("5a4e43"), {"bulge": 2.0, "grain_angle": 0.0})
	shape([S(-5, -16), S(-6, -24), S(0, -31), S(6, -24), S(4, -16)], EMBER, Color("a8481c"), {"bulge": 2.5, "glow": 0.8})
	limb([V(5, -44), V(8, -50), V(12, -53)], 1.6, 1.2, CLOTH, BONES)


func _heap(w: float, h: float, n: int) -> void:
	shape([S(-w * 1.3, 6), V(-w * 0.9, 0), V(-w * 0.4, -h * 0.3), V(w * 0.05, -h * 0.42), V(w * 0.5, -h * 0.24), V(w * 0.95, 1), S(w * 1.35, 6), V(w * 0.5, 10), V(-w * 0.5, 10)], WAX, WAX_C.darkened(0.25), {"bulge": 7.0})
	for k in n:
		var deep: float = float(k) / n
		var t: float = r(-1, 1)
		var y: float = lerpf(-h * 0.36 * (1.0 - absf(t)), 7, deep)
		candle(t * w * 0.95, y, h * r(0.25, 0.75) * (1.0 - 0.4 * absf(t)), r(4.5, 7.5))


func _cage(w: float, h: float, someone: bool) -> void:
	shape([S(-w + 2, -4), S(-w + 2, -h + 10), S(w - 2, -h + 10), S(w - 2, -4)], HOLE, Color(0.02, 0.02, 0.025, 0.86))
	for k in 4:
		limb([V(lerpf(-w + 9, w - 9, k / 3.0), -h + 8), V(lerpf(-w + 9, w - 9, k / 3.0), -6)], 2.4, 2.4, IRON, SOOT)
	if someone:
		bone(-7, -9, 28, 0.12, BONES.darkened(0.2))
		bone(11, -18, 26, -1.05, BONES.darkened(0.15))
		limb([V(3, -11), V(-3, -26), V(-4, -44)], 4.5, 3.4, BONE, BONES.darkened(0.1))
		for k in 5:
			limb([V(-12 - k * 0.2, -22 - k * 4.6), V(-3, -19 - k * 4.6), V(7 - k * 0.5, -23 - k * 4.6)], 2.2, 1.4, BONE, BONES.darkened(0.08))
		limb([V(-3, -43), V(8, -37), V(w - 6, -50)], 3.2, 2.2, BONE, BONES)
		skull(-8, -52, 8.5, -0.4)
	shape([S(-w - 3, -8), S(w + 3, -8), S(w + 4, 1), V(0, 4), S(-w - 4, 1)], IRON, STONE_3)
	for k in 6:
		var x: float = lerpf(-w + 1, w - 1, k / 5.0)
		var bow: float = 9.0 if k == 3 else r(-3, 3)
		limb([V(x, -h + 8), V(x + bow, -h * 0.5), V(x, -6)], 4.2, 4.2, IRON, STONE_2)
	for y in [-h + 8, -h * 0.44]:
		limb([V(-w - 2, y - 2), V(0, y + 3), V(w + 2, y - 2)], 5.0, 5.0, IRON, STONE_3.lightened(0.05))
	for k in [-1.0, 1.0, -0.4, 0.4]:
		limb([V(k * w, -h + 8), V(k * w * 0.82, -h - 6), V(k * 2, -h - 17)], 4.2, 3.0, IRON, STONE_3)
	shape(oval(0, -h - 20, 5.5, 6.5), IRON, STONE_2)
	shape(oval(0, -h - 20, 2.2, 3.2), HOLE, NIGHT)


func _bell(x: float, y: float, s: float) -> void:
	var c := Color("4a4640")
	limb([V(x, y - 4), V(x, y + 16 * s)], 9.0, 9.0, WOOD, TIMBER)
	shape(moved([S(-14, 14), V(0, 8), S(14, 14), V(22, 30), V(26, 58), V(33, 84), S(46, 102), V(0, 110), S(-46, 102), V(-33, 84), V(-26, 58), V(-22, 30)], Vector2(x, y), 0.0, s), IRON, c, {"bulge": 20.0 * s, "dent": 0.6, "dent_freq": 0.1, "ash": 0.6, "gloss": 0.35, "tone2": Color("26241f")})
	for q in [[24, 34.0, 4.0], [26, 60.0, 4.0], [40, 92.0, 6.5]]:
		limb(moved([V(-q[0], q[1]), V(0, q[1] + 6), V(q[0], q[1])], Vector2(x, y), 0.0, s), q[2] * s, q[2] * s, IRON, c.lightened(0.07))
	shape(moved([S(8, 108), S(12, 88), S(5, 70), S(10, 52), S(8, 40), S(14, 54), S(10, 70), S(18, 88), S(16, 108)], Vector2(x, y), 0.0, s), HOLE, NIGHT)
	shape(moved(oval(-2, 114, 7, 7), Vector2(x, y), 0.0, s), IRON, STONE_3)
