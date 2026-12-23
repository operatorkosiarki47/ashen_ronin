extends "res://tools/arena_kit.gd"
## THE GREAT PIECES in the middle of the back walls, and walls of rock and ice.

func paint() -> void:
	# The gate of the forge keep: 250 wide, 330 high, its teeth half down.
	begin("Gate", 301)
	var a: Array = arch(0, -150, 84, 120, 6)
	a.reverse()
	shape(torn(-126, 126, -318, 12, 12) + [S(126, 2), S(84, 2)] + a + [S(-84, 2), S(-126, 2)], STONE, STONE_2, {"bulge": 5.0})
	shape(arch(0, -150, 84, 120, 6) + [S(84, 0), S(-84, 0)], HOLE, NIGHT)
	for k in 9:
		var x: float = lerpf(-74, 74, k / 8.0)
		var end: float = -56 - r(0, 10) if k != 5 else -118.0
		shape([S(x - 3.6, -250 + absf(x) * 0.7), S(x + 3.6, -250 + absf(x) * 0.7), S(x + 3.6, end - 12), S(x, end), S(x - 3.6, end - 12)], IRON, STONE_3)
	for y in [-206.0, -160.0, -112.0]:
		limb([V(-82, y), V(0, y + 2), V(82, y - 1)], 6.5, 6.5, IRON, STONE_2)
	for k in 4:
		var g: float = 22.0 - k * 7.0
		limb([S(-84 - g, 0)] + arch(0, -150, 84 + g, 120 + g * 1.2, 6) + [S(84 + g, 0)], 8.5, 8.5, STONE, [STONE_1, STONE_2, STONE_1, STONE_3][k].darkened(0.05 * k))
	for s in [-1.0, 1.0]:
		block(s * 112 - 15, -80, 30, 80, STONE_1.darkened(0.1 if s < 0 else 0.3))
		saint(s * 112, -80, 116, "headless", STONE_1.darkened(0.0 if s < 0 else 0.2))
		limb([V(s * 104, -206), V(s * 112, -216), V(s * 120, -206)], 9.0, 9.0, STONE, STONE_1)
	shape([S(-26, -296), S(-16, -326), V(0, -336), S(16, -326), S(26, -296), S(12, -274), S(0, -266), S(-12, -274)], STONE, STONE_1)   # a great horned helm
	for s in [-1.0, 1.0]:
		limb([V(s * 18, -318), V(s * 44, -326), S(s * 52, -362)], 13.0, 2.0, STONE, STONE_1)
	shape([S(-15, -304), S(15, -304), S(13, -297), S(2, -296), S(2, -276), S(-2, -276), S(-2, -296), S(-13, -297)], HOLE, NIGHT)
	chain(Vector2(-84, -300), Vector2(-26, -290), 16.0, 7.0, STONE_3)
	chain(Vector2(26, -290), Vector2(84, -300), 16.0, 7.0, STONE_3)
	rubble(24, -124, 124, 2, 12.0, STONE_2)

	# The rose window of the dead cathedral, 250 wide, 380 high.
	begin("Rose", 311)
	var c := Vector2(0, -226)
	var ring: Array = []
	for k in 25:   # the hole, wound counter to the outline and joined at the bottom
		ring.append(S(c.x + sin(-TAU * k / 24.0) * 92, c.y + cos(TAU * k / 24.0) * 92))
	shape([S(-126, 2), S(-126, -300), S(-104, -334), S(-60, -366), S(-34, -352), S(-6, -384), S(20, -362), S(52, -372), S(66, -340), S(92, -346), S(126, -290), S(126, 2), S(1, 2)] + ring + [S(-1, 2)], STONE, STONE_2, {"bulge": 5.0})
	for k in 12:
		var d := Vector2.from_angle(TAU * k / 12.0 + 0.13)
		if k in [9, 10]:   # torn out
			limb([V(c.x + d.x * 88, c.y + d.y * 88), S(c.x + d.x * 70, c.y + d.y * 72)], 6.0, 3.5, STONE, STONE_2)
			continue
		limb([V(c.x + d.x * 22, c.y + d.y * 22), V(c.x + d.x * 92, c.y + d.y * 92)], 5.0, 6.5, STONE, STONE_2)
		var e := Vector2.from_angle(TAU * (k + 0.5) / 12.0 + 0.13)
		if k != 8:
			var f := Vector2.from_angle(TAU * (k + 1) / 12.0 + 0.13)
			limb([V(c.x + d.x * 66, c.y + d.y * 66), V(c.x + e.x * 80, c.y + e.y * 80), V(c.x + f.x * 66, c.y + f.y * 66)], 4.5, 4.5, STONE, STONE_2)
	var small: Array = []
	for k in 17:
		small.append(V(c.x + cos(TAU * k / 16.0) * 23, c.y + sin(TAU * k / 16.0) * 23))
	limb(small, 6.5, 6.5, STONE, STONE_1)
	for q in [[92.0, 9.0, 0.0, STONE_3], [101.0, 9.0, 0.0, STONE_1], [111.0, 6.0, 0.05, STONE_2]]:
		var rim: Array = []
		for k in 30:
			rim.append(V(c.x + cos(TAU * k / 29.0) * q[0], c.y + sin(TAU * k / 29.0) * q[0]))
		limb(rim, q[1], q[1], STONE, q[3])
	block(-126, -112, 252, 14, STONE_1, {"ash": 0.9})
	for k in 7:   # a row of saints under it
		var x: float = lerpf(-104, 104, k / 6.0)
		shape(arch(x, -72, 14, 24, 4) + [S(x + 14, -8), S(x - 14, -8)], HOLE, NIGHT)
		if k != 4:
			saint(x, -8, 74, ["veiled", "headless", "thorns"][k % 3], STONE_2)
		limb([S(x - 15, -8)] + arch(x, -72, 15, 26, 4) + [S(x + 15, -8)], 4.0, 4.0, STONE, STONE_1)
	block(-128, -9, 256, 13, STONE_1, {"ash": 0.9})
	rubble(14, -120, 120, 4, 9.0, STONE_2)

	# The gate of the blood shrine: charred beams, a hundred prayers. 260 wide.
	begin("ShrineGate", 321)
	for s in [-1.0, 1.0]:
		limb([V(s * 92, 4), V(s * 88, -120), V(s * 84, -236)], 26.0, 20.0, WOOD, TIMBER, {"fibre": 1.4, "crack": 0.7})
		block(s * 92 - 22, -14, 44, 20, STONE_2, {"ash": 0.9})
		for y in [-60.0, -54.0, -48.0]:
			limb([V(s * 90 - 14, y), V(s * 90, y + 4), V(s * 90 + 14, y)], 5.0, 5.0, STRAW, Color("5f5546"))
	limb([V(-112, -178), V(0, -174), V(112, -180)], 15.0, 15.0, WOOD, TIMBER.lightened(0.05), {"fibre": 1.2})
	shape([S(-142, -262), V(-90, -244), V(0, -238), V(60, -240), S(96, -246), S(104, -238), S(112, -248), S(128, -250), S(124, -232), V(60, -222), V(0, -219), V(-90, -225), S(-134, -238)], WOOD, TIMBER, {"bulge": 8.0, "fibre": 1.4, "grain_angle": 0.0, "ash": 0.8})
	block(-13, -222, 26, 44, TIMBER, {"fibre": 1.0}, WOOD)
	for k in 15:
		if k in [7]:
			continue
		paper(lerpf(-98, 98, k / 14.0) + r(-2, 2), -168 + r(-2, 3), r(26, 58))
	var rope: Array = [V(-84, -140), V(-40, -112), V(0, -104), V(44, -114), V(84, -142)]
	limb(rope, 9.0, 9.0, STRAW, Color("665b4a"), {"fibre": 1.2, "grain_angle": 0.4})
	for x in [-46.0, 0.0, 48.0]:
		for k in 5:
			limb([V(x + k * 2 - 4, -108), V(x + (k - 2) * 4.5, -76 + r(-8, 6))], 2.6, 1.0, STRAW, Color("5f5546"))
	thorns_ring(0, -200, 24)

	# Walls of rock, 220 wide, 230 high: coffins and bones in the strata.
	for k in 2:
		begin("Rock%d" % k, 331 + k * 7)
		shape([S(-112, 6)] + torn(-112, 112, -196, 22, 8) + [S(112, 6)], ROCK, STONE_3, {"bulge": 14.0})
		for i in 9:
			var x: float = r(-94, 94)
			var y: float = -r(16, 180)
			var w: float = r(24, 46)
			var h: float = r(20, 42)
			shape([S(x - w, y + h * 0.4), S(x - w * 0.7, y - h * 0.5), S(x - w * 0.1, y - h * 0.8), S(x + w * 0.7, y - h * 0.5), S(x + w, y + h * 0.3), S(x + w * 0.2, y + h * 0.7)], ROCK, STONE_3.lerp(STONE_2, r(0, 1)), {"shadow": 0.4})
		for i in 3:   # coffin ends sticking out
			var x: float = lerpf(-70, 70, i / 2.0) + r(-14, 14)
			var y: float = -r(40, 140)
			shape([S(x - 13, y + 10), S(x - 16, y - 8), S(x - 9, y - 18), S(x + 9, y - 18), S(x + 16, y - 8), S(x + 13, y + 10)], WOOD, TIMBER, {"ash": 0.7})
			shape([S(x - 9, y + 7), S(x - 11, y - 7), S(x - 6, y - 13), S(x + 6, y - 13), S(x + 11, y - 7), S(x + 9, y + 7)], HOLE, NIGHT)
			if i != 1:
				skull(x, y - 1, 6.5, r(-0.4, 0.4), BONES.darkened(0.2))
		if k == 1:   # the ribs of something enormous
			for i in 5:
				var x: float = -84 + i * 34
				limb([V(x + 20, 4), V(x - 6, -60), V(x + 2, -128), V(x + 34, -168 + i * 5)], 12.0, 4.0, BONE, BONES.darkened(0.3), {"crack": 1.0})
			limb([V(-60, -172), V(0, -186), V(70, -176), V(108, -150)], 17.0, 12.0, BONE, BONES.darkened(0.35), {"dent": 1.6})
		else:
			for i in 4:
				root(Vector2(r(-90, 90), -190), r(1.0, 2.1), r(90, 150), 7.0, TIMBER, 1, 1.0)
		rubble(24, -110, 110, 2, 13.0, STONE_3)

	# A wave of ice with a drowned arcade in it. 220 wide, 240 high.
	for k in 2:
		begin("Ice%d" % k, 351 + k * 5)
		shape([S(-112, 6)] + torn(-112, 112, -206, 26, 8) + [S(112, 6)], GLASS_ICE, Color("3f4246"), {"bulge": 16.0})
		for i in 2:
			var x: float = -52.0 + i * 104
			shape(arch(x, -96, 34, 60, 5) + [S(x + 34, 0), S(x - 34, 0)], HOLE, Color("0b0e12"))
			limb([S(x - 37, 0)] + arch(x, -96, 37, 64, 5) + [S(x + 37, 0)], 8.0, 8.0, STONE, STONE_3)
			if (i + k) % 2 == 0:
				saint(x, -4, 112, "veiled", STONE_3)
		for i in 15:
			var x: float = r(-106, 106)
			var h: float = r(40, 130)
			var w: float = r(7, 15)
			if i % 3 == 0:   # growing up
				shape([S(x - w, 6), S(x - w * 0.8, -h * 0.6), S(x + r(-6, 6), -h), S(x + w * 0.8, -h * 0.65), S(x + w, 6)], GLASS_ICE, Color("7c8186"), {"bulge": w * 0.5})
			else:   # hanging down
				shape([S(x - w, -208 + r(-6, 6)), V(x - w * 0.5, -208 + h * 0.5), S(x + r(-3, 3), -208 + h), V(x + w * 0.5, -208 + h * 0.5), S(x + w, -206 + r(-6, 6))], GLASS_ICE, Color("90959a"), {"bulge": w * 0.5})
		for i in 12:
			shape(oval(lerpf(-108, 108, i / 11.0), 2 + r(-4, 4), r(14, 24), r(7, 12)), ROCK, Color("8d9297"), {"bulge": 7.0, "crack": 0.0, "stain": 0.1})


func thorns_ring(x: float, y: float, s: float) -> void:
	var ring: Array = []
	for k in 20:
		ring.append(V(x + cos(TAU * k / 19.0) * s * (1.0 + 0.06 * sin(k * 2.0)), y + sin(TAU * k / 19.0) * s))
	for k in 15:
		var a: float = TAU * k / 15.0
		var p := Vector2(x, y) + Vector2.from_angle(a) * s
		var q := Vector2(x, y) + Vector2.from_angle(a + 0.15) * s * r(1.3, 1.65)
		limb([V(p.x, p.y), V(q.x, q.y)], 4.0, 0.8, IRON, STONE_4)
	limb(ring, 4.5, 4.5, IRON, STONE_3)
