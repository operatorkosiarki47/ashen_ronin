extends "res://tools/arena_kit.gd"
## WALL BAYS, 150 wide and about 330 high, set side by side by levels/wall_art.gd.

const H := 330.0
const SPRING := -168.0
const RISE := 104.0
const HALF := 50.0


func paint() -> void:
	# A tall window without glass; the sky shows through.
	begin("BayOpen", 201)
	_wall(false)
	_ribs(0.0, HALF, SPRING, RISE, -44)
	_tracery(0.0, HALF - 5, SPRING, RISE, -44)
	_sill()
	_piers()
	begin("BayOpenB", 207)
	_wall(false)
	_ribs(0.0, HALF, SPRING, RISE, -44)
	_tracery(0.0, HALF - 5, SPRING, RISE, -44)
	_sill()
	_piers()

	# Half of it has come down.
	begin("BayRuin", 211)
	var a: Array = arch(0, SPRING, HALF, RISE, 6)
	var left: Array = a.slice(0, 7)
	left.reverse()
	shape([S(-76, 0), S(-76, -300), S(-66, -318), S(-52, -306), S(-40, -322), S(-22, -300), S(-8, -304), S(2, -286), S(5, -278)] + left + [S(-HALF, 0)], STONE, STONE_2, {"bulge": 4.0})
	_stones(-74, -304, 22, 290, 8)
	_stones(-50, -310, 36, 30, 3)
	shape([S(HALF, 0), S(HALF, -96), S(56, -128), S(61, -112), S(68, -142), S(76, -124), S(76, 0)], STONE, STONE_2, {"bulge": 4.0})
	_stones(52, -110, 22, 100, 4)
	limb([V(-HALF - 3, -44), V(-HALF - 3, SPRING), V(-HALF * 0.86 - 2, SPRING - RISE * 0.45), V(-HALF * 0.45, SPRING - RISE * 0.86), V(-2, SPRING - RISE * 1.04)], 8.0, 6.0, STONE, STONE_1)
	limb([V(-HALF + 3, -44), V(-HALF + 3, SPRING), V(-HALF * 0.78, SPRING - RISE * 0.4), V(-HALF * 0.4, SPRING - RISE * 0.76), V(-12, SPRING - RISE * 0.9)], 5.0, 4.0, STONE, STONE_3)
	limb([V(-26, -44), V(-26, -120), V(-25, -146)], 4.5, 4.0, STONE, STONE_2)
	limb([V(-2, -44), V(-1, -84)], 4.5, 4.5, STONE, STONE_2)
	shaft(-63, -40, SPRING + 4, 13, STONE_1)
	shaft(63, -40, -92, 13, STONE_1.darkened(0.2))
	_sill()
	for k in 6:
		block(r(4, 50), -52 - r(0, 26), r(16, 30), r(11, 18), STONE_1.darkened(r(0, 0.3)))
	rubble(26, -40, 74, -2, 13.0, STONE_2)

	# Both sides stand, the crown is gone.
	begin("BayStump", 213)
	shape([S(-76, 0), S(-76, -196), S(-68, -214), S(-60, -190), S(-52, -206), S(-46, -170), S(-HALF, -120), S(-HALF, 0)], STONE, STONE_2, {"bulge": 4.0})
	shape([S(HALF, 0), S(HALF, -140), S(54, -168), S(63, -150), S(70, -176), S(76, -160), S(76, 0)], STONE, STONE_2, {"bulge": 4.0})
	_stones(-74, -186, 22, 176, 6)
	_stones(52, -146, 22, 136, 5)
	shaft(-62, -40, -166, 13, STONE_1)
	shaft(62, -40, -128, 13, STONE_1.darkened(0.2))
	_sill()
	rubble(24, -66, 70, -2, 13.0, STONE_2)
	crow(-60, -206, 18)

	# A blind arch with someone standing in it.
	for k in 2:
		begin(["BaySaint", "BayHeadless"][k], 221 + k)
		_wall(true)
		shape(arch(0, SPRING, HALF - 6, RISE - 8, 6) + [S(HALF - 6, -30), S(-HALF + 6, -30)], HOLE, Color("0c0c0f"))
		_ribs(0.0, HALF - 4, SPRING, RISE - 6, -30)
		shape([S(-34, -34), S(-26, -44), S(26, -44), S(34, -34), S(20, -26), S(-20, -26)], STONE, STONE_1, {"ash": 0.9})
		saint(0, -42, 150, ["veiled", "headless"][k], STONE_2)
		for i in 7:
			candle(-28 + i * 9 + r(-2, 2), -34, r(5, 16), r(4, 6.5))
		_sill(30.0)
		_piers()

	# Cells: bars, and what was left behind them.
	for k in 2:
		begin(["BayCell", "BayCellB"][k], 231 + k * 5)
		_wall(true)
		shape(arch(0, -112, HALF, 62, 5) + [S(HALF, 0), S(-HALF, 0)], HOLE, Color("08080a"))
		_ribs(0.0, HALF + 2, -112, 62, 0)
		if k == 0:
			bone(-16, -8, 34, 0.1, BONES.darkened(0.3))
			limb([V(-8, -10), V(-14, -34), V(-10, -58)], 5.5, 4.0, BONE, BONES.darkened(0.25))
			for i in 5:
				limb([V(-26, -30 - i * 6), V(-13, -26 - i * 6), V(2, -31 - i * 6)], 2.6, 1.6, BONE, BONES.darkened(0.25))
			skull(-7, -68, 10.0, 0.3, BONES.darkened(0.15))
		for i in 7:
			if k == 1 and i in [2, 3]:   # torn out: something got away
				continue
			var x: float = lerpf(-HALF + 6, HALF - 6, i / 6.0)
			limb([V(x, -158 + absf(x) * 0.9), V(x + r(-3, 3), -80), V(x, 0)], 5.5, 5.5, IRON, STONE_3)
		if k == 1:
			limb([V(-17, 0), V(-20, -30), V(-36, -52), S(-44, -50)], 5.5, 4.5, IRON, STONE_3)
			limb([V(0, -146), V(3, -120), S(14, -104)], 5.5, 4.5, IRON, STONE_3)
		for y in [-40.0, -104.0]:
			limb([V(-HALF, y), V(-HALF + (100 if k == 0 else 30), y + 1)], 6.0, 6.0, IRON, STONE_2)
			if k == 1:
				limb([V(12, y), V(HALF, y + 1)], 6.0, 6.0, IRON, STONE_2)
		block(-74, -206, 148, 13, STONE_1, {"ash": 0.9})
		for i in 5:
			limb([V(-60 + i * 9, -238), V(-59 + i * 9, -222)], 1.6, 1.4, FLAT, SOOT, {"shadow": 0.0})   # counted days
		limb([V(-64, -226), V(-20, -234)], 1.6, 1.4, FLAT, SOOT, {"shadow": 0.0})
		rubble(8, -70, 70, 2, 7.0, STONE_2)

	# Shelves of skulls.
	begin("BaySkulls", 241)
	_wall(true)
	shape(arch(0, SPRING, HALF, RISE, 6) + [S(HALF, -10), S(-HALF, -10)], HOLE, Color("0a0a0c"))
	var y: float = -22.0
	while y > SPRING - RISE * 0.7:
		var half: float = HALF - 8 if y > SPRING else (HALF - 8) * sqrt(maxf(1.0 - pow((SPRING - y) / RISE, 1.6), 0.0))
		var n: int = int(half * 2.0 / 17.0) + 1
		for i in n:
			if rng.randf() < 0.93:
				skull(lerpf(-half, half, (i + 0.5) / n) + r(-1.5, 1.5), y + r(-2, 2), r(7.6, 9.0), r(-0.25, 0.25), BONES.darkened(r(0.2, 0.5)))
		if int(-y) % 3 == 0:
			for i in 5:
				bone(r(-half, half) * 0.7, y - 10, 34, r(-0.1, 0.1), BONES.darkened(0.4))
		y -= 18.5
	_ribs(0.0, HALF, SPRING, RISE, -12)
	for i in 9:
		candle(-46 + i * 11.5 + r(-3, 3), 2, r(6, 24), r(5, 8))
	_piers()

	# An open belfry with its bell.
	begin("BayBell", 251)
	_wall(false)
	limb([V(-56, -218), V(56, -214)], 13.0, 12.0, WOOD, TIMBER, {"fibre": 1.2})
	shape(moved([S(-13, 14), V(0, 8), S(13, 14), V(21, 30), V(25, 58), V(31, 80), S(40, 94), V(0, 101), S(-40, 94), V(-31, 80), V(-25, 58), V(-21, 30)], Vector2(0, -218)), IRON, Color("4a4640"), {"bulge": 19.0, "dent": 0.6, "dent_freq": 0.1, "ash": 0.6, "gloss": 0.35})
	for q in [[23, 34.0, 4.0], [36, 84.0, 6.0]]:
		limb(moved([V(-q[0], q[1]), V(0, q[1] + 6), V(q[0], q[1])], Vector2(0, -218)), q[2], q[2], IRON, Color("56514a"))
	limb([V(0, -120), V(2, -100), V(-3, -72)], 2.6, 2.0, STRAW, Color("5f5546"))
	_ribs(0.0, HALF, SPRING, RISE, -44)
	_sill()
	_piers()

	# A furnace that has gone out.
	begin("BayFurnace", 261)
	_wall(true)
	shape(arch(0, -120, HALF, 80, 6) + [S(HALF, -8), S(-HALF, -8)], HOLE, Color("0a0807"))
	shape([V(-44, -10), V(-24, -26), V(0, -34), V(26, -24), V(44, -10), V(0, -4)], ROCK, STONE_4, {"bulge": 8.0, "crack": 0.0})
	for k in 26:
		var x: float = r(-36, 36)
		shape(oval(x, -14 - (1.0 - absf(x) / 40.0) * r(0, 18), r(2.5, 5.5), r(2, 3.6), r(0, 3)), EMBER if k % 3 == 0 else ROCK, FIRE.darkened(r(0.25, 0.6)) if k % 3 == 0 else STONE_4, {"bulge": 1.8})
	for k in 7:   # iron teeth
		var x: float = lerpf(-42, 42, k / 6.0)
		shape([S(x - 4, -190 + absf(x) * 0.7), S(x + 4, -190 + absf(x) * 0.7), S(x + 3, -112 - r(0, 16)), S(x, -98 - r(0, 16)), S(x - 3, -112)], IRON, STONE_3)
	_ribs(0.0, HALF + 2, -120, 80, -6, 9.0)
	shape([S(-22, -214), S(-14, -240), S(0, -248), S(14, -240), S(22, -214), S(12, -196), S(-12, -196)], STONE, STONE_1)   # a horned face above
	for s in [-1.0, 1.0]:
		limb([V(s * 16, -232), V(s * 34, -240), S(s * 38, -268)], 9.0, 1.5, STONE, STONE_1)
		shape([S(s * 4, -222), S(s * 14, -228), S(s * 12, -218)], HOLE, NIGHT)
	block(-74, -8, 148, 12, STONE_1, {"ash": 0.9})
	_piers()
	limb([V(-20, -120), V(0, -100)], 0.6, 0.6, FLAT, NIGHT, {"shadow": 0.0})

	# A low broken wall for the front edges and for slopes. 150 wide, 60 high.
	for k in 2:
		begin("Parapet%d" % k, 271 + k)
		shape(torn(-76, 76, -50, 10, 9) + [S(76, 6), S(-76, 6)], STONE, STONE_2, {"bulge": 4.0})
		_stones(-74, -44, 148, 44, 11)
		rubble(12, -76, 76, 3, 9.0, STONE_2)


## The wall itself, with or without the opening.
func _wall(closed: bool) -> void:
	var top: Array = torn(-76, 76, -H + 8, 11, 9)
	if closed:
		shape(top + [S(76, 2), S(-76, 2)], STONE, STONE_2, {"bulge": 4.0, "low_dark": 0.5})
	else:
		var a: Array = arch(0, SPRING, HALF, RISE, 6)
		a.reverse()
		shape(top + [S(76, 2), S(HALF, 2)] + a + [S(-HALF, 2), S(-76, 2)], STONE, STONE_2, {"bulge": 4.0, "low_dark": 0.5})
	_stones(-74, -H + 26, 148, 34, 7)
	_stones(-74, -236, 24, 190, 5)
	_stones(50, -236, 24, 190, 5)
	block(-76, -H + 22, 152, 9, STONE_1, {"ash": 0.9})


## Some blocks stand out a little; no two alike, no rows.
func _stones(x: float, y: float, w: float, h: float, n: int) -> void:
	for k in n:
		var bw: float = minf(r(15, 34), w)
		var bh: float = r(10, 19)
		block(x + r(0, maxf(w - bw, 0.0)), y + (k + r(0, 0.6)) * h / n, bw, bh, STONE_2.lerp(STONE_1, r(0, 0.8)).darkened(r(0, 0.2)), {"shadow": 0.35, "bulge": 2.2})


func _ribs(cx: float, half: float, spring: float, rise: float, foot: float, thick: float = 7.0) -> void:
	for k in 3:
		var g: float = [9.0, 2.0, -4.0][k]
		var a: Array = arch(cx, spring, half + g, rise + g * 1.3, 6)
		limb([S(cx - half - g, foot)] + a + [S(cx + half + g, foot)], thick - k * 1.4, thick - k * 1.4, STONE, [STONE_1, STONE_2, STONE_3][k], {"crack": 1.0})
	shape([S(cx - 7, spring - rise - 4), S(cx - 9, spring - rise - 25), S(cx, spring - rise - 32), S(cx + 9, spring - rise - 25), S(cx + 7, spring - rise - 4)], STONE, STONE_1)


## Stone ribs of a window; the glass went long ago, and so did some of the ribs.
func _tracery(cx: float, half: float, spring: float, rise: float, foot: float) -> void:
	var c := STONE_2
	var gone: int = rng.randi_range(0, 2)
	if gone != 0:
		limb([S(cx, foot), S(cx + r(-1, 1), spring + 4)], 5.0, 4.5, STONE, c)
	else:
		limb([S(cx, foot), S(cx + 2, foot - r(30, 60))], 5.0, 4.0, STONE, c)
	for s in [-1.0, 1.0]:
		var x: float = cx + s * half * 0.5
		if gone == 1 and s > 0.0:
			limb([S(x, foot), S(x - 1, foot - 44)], 3.6, 2.6, STONE, c)
			limb([V(cx + s * half, spring + 2), V(cx + s * half * 0.93, spring - 18), S(cx + s * half * 0.7, spring - 34)], 4.5, 2.5, STONE, c)
			continue
		limb([S(x, foot), S(x, spring - 26)], 3.6, 3.4, STONE, c)
		limb(arch(x, spring + 4, half * 0.5, 40, 4), 4.6, 4.6, STONE, c)
	var eye := Vector2(cx, spring - rise * 0.5)
	var full: float = TAU if gone != 2 else TAU * 0.62
	var ring: Array = []
	for k in 13:
		ring.append(V(eye.x + cos(full * k / 12.0 + 2.2) * 15.5, eye.y + sin(full * k / 12.0 + 2.2) * 15.5))
	limb(ring, 4.6, 4.6, STONE, c)
	for k in 4:
		if gone == 2 and k > 1:
			continue
		var d := Vector2.from_angle(PI * 0.5 * k + 2.4)
		limb([V(eye.x + d.x * 14, eye.y + d.y * 14), V(eye.x + d.x * 5, eye.y + d.y * 5)], 4.0, 2.0, STONE, c)


func _sill(h: float = 46.0) -> void:
	shape(torn(-77, 77, -h, 3.0, 7) + [S(77, 4), S(-77, 4)], STONE, STONE_2, {"bulge": 4.0, "ash": 0.9})
	_stones(-74, -h + 6, 148, h - 12, 8)
	rubble(7, -72, 72, 2, 7.0, STONE_2)


func _piers() -> void:
	for s in [-1.0, 1.0]:
		var dark: float = 0.0 if s < 0.0 else 0.25
		shaft(s * 68, -2, -238, 15, STONE_1.darkened(dark))
		shape([S(s * 68 - 11, -248), S(s * 68 - 7, -234), S(s * 68 + 7, -234), S(s * 68 + 11, -248), S(s * 68, -256)], STONE, STONE_1.darkened(dark), {"ash": 0.9})
