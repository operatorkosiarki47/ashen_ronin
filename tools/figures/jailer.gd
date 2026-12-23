extends "res://tools/paint/figure.gd"
## THE HOOK JAILER: he locked everyone in and starved with them. A giant of
## skin and ribs under a pillory beam, his skull shut in a rusted birdcage,
## chains and keys grown into the flesh. The last prisoner still hangs there.

const AIM := Vector2(0, -62)
const SKIN := Color("75726c")
const SKIN_DARK := Color("454342")
const RUSTY := Color("55463c")
const LINE := {"shadow": 0.2, "ash": 0.0, "wear": 0.0, "bulge": 0.8}

func paint() -> void:
	keep = ["AimPivot/Chain", "Spin/ChainArm"]
	# The gibbet: somebody small, long dead, in a cage of his own.
	part("Visual", "LanternGibbet", Vector2(-50, -126))
	_chain(Vector2(-50, -126), Vector2(-50, -104), 0.0, 2.4, Color("6a5a4e"))
	shape([S(-60, -92), S(-50, -103), S(-40, -92), S(-42, -89), S(-58, -89)], IRON, Color("3c332e"), {"bulge": 2.0, "tone2": RUST})
	limb([V(-50, -88), V(-51, -74), V(-49, -64)], 13, 10, FLAT, Color("0e0d0e"), {"shadow": 0.0})
	shape([V(-54, -83), V(-50, -86.5), V(-45.5, -84), V(-45, -79), V(-47, -76.5), V(-51, -76), V(-54, -79)], BONE, BONES)
	shape(oval(-47.8, -80.6, 1.3, 1.5), FLAT, SOOT, {"shadow": 0.0})
	shape(oval(-51.2, -80.4, 1.2, 1.5), FLAT, SOOT, {"shadow": 0.0})
	limb([V(-52, -74), V(-54, -68), V(-49, -63)], 2.6, 1.6, BONE, PALE)
	limb([V(-47, -74), V(-45.6, -68), V(-51, -62)], 2.4, 1.6, BONE, PALE)
	limb([V(-55, -70), V(-61, -62), V(-61.5, -54)], 1.7, 1.0, BONE, PALE)   # an arm through the bars
	for x in [-57.4, -52.6, -47.6, -42.6]:
		limb([V(x, -90), V(x + (x + 50) * 0.14, -76), V(x, -60)], 1.4, 1.3, IRON, RUSTY)
	limb([V(-59, -76), V(-50, -74), V(-41, -76)], 1.6, 1.6, IRON, RUSTY)
	shape([S(-60, -61.6), V(-50, -59.4), S(-40, -61.6), S(-43, -57), V(-50, -54), S(-57, -57)], IRON, Color("3c332e"), {"bulge": 2.0, "tone2": RUST})
	part("Visual", "BackLeg")
	_leg(-15, -3, SKIN_DARK)
	part("Visual", "LegFront")
	_leg(13, 0, SKIN)
	part("Visual", "ArmBack")
	_arm(-1.0, SKIN_DARK)
	shape([S(-23, -76), S(-15, -72), S(-19, -63.6), S(-27, -68)], IRON, RUSTY, {"bulge": 2.0})
	part("Visual", "Body")
	# Rags from the hip bones down.
	shape([S(-20, -66), V(0, -64), S(20, -66), V(27, -46), V(31, -28), S(33, -9), S(-33, -8), V(-32, -28), V(-26, -46)], CLOTH, Color("2e2b2b"), {"tear": 17.0, "tear_from": 0.58, "tear_freq": 0.34, "fold": 1.5})
	# Belly: a pit under the ribs.
	shape([V(-15, -92), V(14, -92), V(12, -80), V(11, -72), V(18, -62), V(8, -56), V(-8, -56), V(-18, -62), V(-11, -72), V(-13, -80)], FLESH, Color("5a534e"), {"bulge": 7.0})
	limb([V(1, -90), V(1.6, -76), V(0, -62)], 2.0, 0.8, FLAT, Color("37312f"), LINE)
	limb([V(-15.6, -63), V(-8, -60), V(-3, -54)], 3.4, 2.0, FLESH, SKIN, LINE)
	limb([V(16, -63), V(9, -60), V(4, -54)], 3.6, 2.0, FLESH, SKIN, LINE)
	# The rib cage.
	shape([V(-35, -118), V(-24, -126), V(-6, -124), V(8, -124), V(24, -126), V(35, -118), V(31, -106), V(23, -92), V(16, -83), S(4, -90), S(0, -93), S(-5, -89), V(-17, -82), V(-24, -92), V(-31, -106)], FLESH, SKIN, {"bulge": 9.0, "stain": 0.7, "tone2": Color("3f2a26")})
	for k in 6:
		var y: float = -114.0 + k * 5.6
		var w: float = [23, 25, 24, 21.5, 18.5, 15][k]
		for s in [-1.0, 1.0]:
			limb([V(s * 3.4 + 1, y + 1), V(s * w * 0.55 + 1, y + 1.4), V(s * w + 1, y - 4.2)], 2.7, 1.8, FLESH, Color("99907f") if s > 0.0 else Color("7f776a"), {"shadow": 0.95, "ash": 0.05, "bulge": 1.5})
	limb([V(1, -120), V(1.6, -104), V(1, -92)], 3.6, 2.6, FLESH, Color("9a9181"), {"ash": 0.0})
	limb([V(2, -119), V(14, -122.6), V(29, -120)], 3.2, 2.6, FLESH, Color("9a9181"))
	limb([V(0, -119), V(-12, -122.6), V(-28, -120)], 3.2, 2.6, FLESH, Color("7f776a"))
	# Chain that has healed into him, and three keys driven in like nails.
	_chain(Vector2(27, -116), Vector2(-17, -86), 5.0, 2.7, Color("6b5b50"))
	for wound in [[27, -116], [-17, -86]]:
		shape(oval(wound[0], wound[1], 3.4, 2.6, 0.4), FLESH, Color("3a1614"), {"ink": 0.8, "bulge": 1.6})
	for k in [[-22, -106, 0.5], [17, -97, -0.3], [-9, -99, 0.15]]:
		shape(oval(k[0], k[1], 2.4, 1.7), FLESH, Color("3a1614"), {"bulge": 1.2})
		limb([V(k[0], k[1] + 0.6), V(k[0] + 0.6, k[1] + 9)], 0.9, 0.5, CLOTH, Color("3a1614"), LINE)
		_key(Vector2(k[0], k[1]), -PI / 2.0 + k[2], 0.62)
	part("Visual", "Apron", Vector2(2, -64))
	shape([S(-10, -66), V(2, -63), S(15, -66), V(17, -40), S(16, -11), S(-10, -13), V(-11, -40)], LEATHER, Color("262120"), {"dent": 0.12, "tear": 9.0, "tear_from": 0.6, "tear_freq": 0.3, "bulge": 3.0, "ash": 0.35})
	for d in [[0, -50, -30, 3.0], [4.6, -54, -20, 4.4], [9, -51, -34, 2.6]]:
		limb([V(d[0], d[1]), V(d[0] + 1, (d[1] + d[2]) * 0.5), V(d[0] + 0.4, d[2])], d[3], 0.8, LEATHER, Color("260e10"), {"shadow": 0.0, "ink": 0.0, "fray": 1.2, "dent": 0.1})
	limb([V(-7, -50), V(-3, -49), V(-5, -40)], 0.8, 0.6, LEATHER, PALE, LINE)
	part("Visual", "Belt")
	limb([V(-20, -66), V(-2, -61.6), V(20, -66.6)], 6.0, 5.4, LEATHER, Color("191616"))
	shape([S(-2, -66), S(6, -66.4), S(6.4, -58), S(-2, -57.6)], IRON, RUSTY, {"bulge": 1.5})
	shape([S(0, -64), S(4, -64), S(4.2, -60), S(0, -60)], FLAT, SOOT, {"shadow": 0.0})
	part("Visual", "Keys", Vector2(-19, -63))
	limb([V(-19, -64), V(-25, -58), V(-22, -51), V(-15, -52), V(-14, -59), V(-19, -64)], 1.5, 1.5, IRON, Color("665a4b"))
	_key(Vector2(-23, -53), PI / 2.0 + 0.35, 1.25)
	_key(Vector2(-15.6, -52), PI / 2.0 - 0.3, 1.0)
	_key(Vector2(-19.4, -51), PI / 2.0 + 0.02, 1.5)
	# The beam he once locked necks in. Now it is his.
	part("Visual", "Beam")
	shape([S(-59, -131), V(-30, -133), V(0, -131), V(30, -129), S(50, -126), S(47.6, -122), S(51, -118), V(30, -119.6), V(0, -121), V(-30, -122.4), S(-56, -121), S(-58, -125)], WOOD, Color("453b33"), {"grain_angle": 0.05, "crack": 0.4, "bulge": 2.6, "ash": 0.5})
	for x in [-53.0, -30.0, 26.0, 43.0]:
		limb([V(x, -132.4 + (x + 53) * 0.04), V(x + 0.6, -120.4)], 3.4, 3.2, IRON, RUSTY)
		shape(oval(x + 0.3, -126, 1.2, 1.2), IRON, PALE, {"bulge": 1.0, "ash": 0.0})
	_chain(Vector2(-29, -121), Vector2(-7, -121), 9.0, 2.0, Color("5d4f46"))
	_chain(Vector2(43, -120), Vector2(44, -99), 0.0, 2.2, Color("5d4f46"))
	_ring(Vector2(44.2, -93), 5.0, 5.6, RUSTY, 1.8)      # an empty shackle
	part("Visual", "ArmFront")
	_arm(1.0, SKIN)
	shape([S(24, -77.6), S(16, -73), S(19, -62), S(28, -66.6)], IRON, RUSTY, {"bulge": 2.0})
	# The head in its cage.
	part("Visual", "HeadNeck")
	limb([V(1, -118), V(6, -128), V(12, -138)], 11, 7.5, FLESH, SKIN_DARK)
	limb([V(5, -120), V(8, -128), V(12, -136)], 1.6, 1.0, FLESH, SKIN, LINE)
	part("Visual", "CageBack")
	shape([V(-4, -132), V(-5, -152), V(2, -167), V(13, -173), V(24, -167), V(31, -152), V(30, -132)], FLAT, Color(0.04, 0.04, 0.045, 0.72), {"shadow": 0.0})
	for x in [-1.0, 8.0, 18.0, 27.0]:
		limb([V(13 + (x - 13) * 0.25, -171), V(x, -154), V(x, -134)], 1.2, 1.1, IRON, Color("2c2522"))
	part("Visual", "Head")
	# A face that starved to the bone and is still asking for something.
	shape([V(11, -142), V(17, -139), V(23.4, -137.6), V(22.6, -131), V(17, -130), V(11, -135)], FLAT, Color("080708"), {"shadow": 0.0})
	shape([V(8.6, -144), V(11, -137), V(16, -131.6), S(22.6, -130.4), S(24.4, -127), V(21, -124.4), V(15, -126), V(9.6, -131.6), V(6.4, -139)], BONE, Color("857e6f"), {"bulge": 2.4, "crack": 0.2, "tone2": Color("3f332c")})
	shape([V(1.6, -148), V(2.6, -157), V(8, -164), V(16, -165.4), V(23, -161.6), V(26, -155), S(26.6, -151.4), V(24.8, -148.6), S(27.4, -143.4), S(24.8, -141.8), S(24.4, -138), V(19, -138.4), V(14, -140), V(9.6, -139), V(6, -142)], BONE, Color("a39b88"), {"bulge": 7.0, "crack": 0.6, "tone2": Color("4a3a30"), "stain": 0.7})
	shape([V(12.6, -152), V(17, -153.6), S(22.4, -151.6), V(22, -147.4), V(18, -144.4), V(13.6, -146)], FLAT, Color("060506"), {"shadow": 0.0, "fray": 0.6})
	shape([S(24, -151), S(26.2, -150.8), S(25, -147.8), S(23.8, -148)], FLAT, Color("060506"), {"shadow": 0.0})
	shape([V(10, -145), V(15, -143), V(19.6, -141.6), V(15, -140.6), V(11.4, -140.8)], FLAT, Color("2a2320"), {"shadow": 0.0, "fray": 0.6})
	limb([V(11, -153.4), V(17, -156), V(24, -153.4)], 1.7, 1.2, BONE, Color("b8b09c"), LINE)
	for k in 4:
		limb([V(17.4 + k * 1.9, -138.8), V(17.6 + k * 1.9, -135.6 + (k % 2) * 1.2)], 1.2, 0.8, BONE, BONES, LINE)
		if k != 1:
			limb([V(16.8 + k * 1.9, -130.6 + k * 0.3), V(17 + k * 1.9, -133 + (k % 2))], 1.1, 0.7, BONE, PALE, LINE)
	for k in 5:   # what hair is left
		limb([V(4 + k * 2.4, -160 + absf(k - 3)), V(-0.6 + k * 0.9, -148 + k), V(-1.6 + k * 1.6, -132 + k * 2.6)], 1.0, 0.4, CLOTH, Color("3b3836"), LINE)
	part("Visual", "EyeL")
	shape(oval(18.6, -148.6, 1.9, 1.7), EMBER, Color("f0a050"), {"tone2": Color("8a3416"), "bulge": 1.0})
	part("Visual", "CageIron")
	for b in [[-5.5, 0.0], [3.6, -0.3], [13.4, 0.2], [22.8, 0.6], [31.4, 0.0]]:
		var x: float = b[0]
		if x > 20.0 and x < 24.0:   # this one is bent open: somebody tried
			limb([V(16, -172), V(25, -161), V(28.4, -148), V(25.6, -139), V(23, -131)], 1.9, 1.8, IRON, Color("6b574a"))
			continue
		limb([V(13 + (x - 13) * 0.2, -172), V(13 + (x - 13) * 0.82, -164), V(x, -150), V(13 + (x - 13) * 0.94, -131)], 2.0, 1.9, IRON, Color("6b574a"))
	limb([V(-5, -143), V(5, -140.4), V(20, -140.4), V(31, -143)], 1.8, 1.8, IRON, Color("5d4c41"))
	limb([V(-3, -160), V(8, -157.4), V(18, -157.4), V(29.4, -160)], 1.5, 1.5, IRON, Color("5d4c41"))
	shape([S(-7, -134), V(13, -130.6), S(33, -134), S(34, -128), V(26, -125), V(13, -123.6), V(0, -125), S(-8, -128)], IRON, Color("4e4038"), {"bulge": 2.2, "tone2": RUST})
	for k in 5:
		limb([V(-3 + k * 8, -127.4 + (2.0 if k % 4 else 0.0)), V(-4 + k * 8.6, -119.4 + (2.0 if k % 4 else 0.0))], 2.4, 0.4, IRON, Color("7c6a5c"))
	shape([S(24.6, -134), S(31, -134.6), S(31.6, -124), S(25, -123.4)], IRON, Color("7d6d5a"), {"bulge": 1.6})   # the lock
	limb([V(28, -131), V(28.2, -127)], 1.7, 1.0, FLAT, SOOT, {"shadow": 0.0})
	shape([S(3, -170), V(13, -175.6), S(23, -170), V(13, -167.6)], IRON, Color("4e4038"), {"bulge": 1.8})
	_ring(Vector2(13, -180), 4.4, 5.0, Color("6b574a"), 1.7)
	_chain(Vector2(10, -183), Vector2(-28, -131), 12.0, 2.2, Color("5d4f46"))
	_hands()


## Skin over two bones, and a string of muscle that forgot what it was for.
func _arm(s: float, tone: Color) -> void:
	shape([V(s * 22, -119), V(s * 29, -124), V(s * 36, -121), V(s * 38.6, -113), V(s * 37, -106), V(s * 40, -97), S(s * 43.6, -88), V(s * 41, -82.6), V(s * 37.4, -86), V(s * 35, -95), V(s * 31.4, -103), V(s * 27, -109)], FLESH, tone, {"bulge": 3.6})
	limb([V(s * 33, -118), V(s * 36.4, -104), V(s * 40, -90)], 1.6, 0.8, FLESH, tone.lightened(0.24), LINE)
	limb([V(s * 29.6, -110), V(s * 34.6, -98), V(s * 38, -89)], 1.0, 0.5, FLESH, tone.darkened(0.6), LINE)
	limb([V(s * 41, -89), V(s * 36, -76), V(s * 23, -65), V(s * 2, -60)], 4.6, 3.4, FLESH, tone)
	limb([V(s * 38.6, -89), V(s * 30, -78.6), V(s * 19, -70), V(s * 3, -64)], 4.2, 3.2, FLESH, tone.lightened(0.06))
	limb([V(s * 36, -82.6), V(s * 28, -73), V(s * 18, -67)], 1.0, 0.7, FLESH, tone.darkened(0.75), LINE)
	shape([V(s * 37, -92), V(s * 41, -93), S(s * 46.4, -87), V(s * 42, -81.6), V(s * 37.6, -84)], FLESH, tone.lightened(0.14), {"bulge": 2.6})


func _leg(
x: float, up: float, tone: Color) -> void:
	limb([V(x - x * 0.2, -62), V(x + 2, -48), V(x + 3, -36)], 11, 6.5, FLESH, tone)
	limb([V(x + 3, -36), V(x - 1, -22), V(x - 1, -6 + up)], 7, 4.4, FLESH, tone)
	shape(oval(x + 3.4, -35.4, 5.0, 5.4), FLESH, tone.lightened(0.1))
	limb([V(x + 4, -29), V(x + 1.6, -18), V(x + 0.8, -9 + up)], 1.3, 0.8, FLESH, tone.lightened(0.22), LINE)
	shape([V(x - 6.4, -2 + up), V(x - 4.4, -7 + up), V(x + 1, -9 + up), V(x + 6, -5 + up), V(x + 12, -3 + up), S(x + 13, 1 + up), V(x + 4, -0.4 + up), S(x - 5, 1.4 + up)], FLESH, tone)
	for k in 4:   # long toes, black nails
		limb([V(x + 9 - k * 1.2, -2.2 + up + k * 0.4), V(x + 13 - k * 1.8, -2.4 + up + k * 0.9), V(x + 16.6 - k * 2.4, 0.6 + up + k * 0.4)], 2.6, 1.7, FLESH, tone.lightened(0.05 * k))
		limb([V(x + 15.6 - k * 2.4, -0.2 + up + k * 0.4), V(x + 17.8 - k * 2.4, 1.2 + up + k * 0.4)], 1.5, 0.5, FLAT, SOOT, LINE)
	shape([S(x - 5, -13.6 + up), V(x - 1, -12 + up), S(x + 4.6, -14 + up), S(x + 5, -8.6 + up), V(x, -7 + up), S(x - 5, -8.4 + up)], IRON, RUSTY, {"bulge": 1.8})
	if x < 0.0:
		_chain(Vector2(x - 5, -10 + up), Vector2(x - 25, 1), 3.0, 2.3, Color("5d4f46"))


func _key(at: Vector2, turn: float, big: float) -> void:
	var way := Vector2.from_angle(turn)
	var side := way.orthogonal()
	var tone := Color("766a58")
	var bow: Vector2 = at + way * 3.0 * big
	shape(oval(bow.x, bow.y, 3.2 * big, 2.7 * big, turn), IRON, tone, {"bulge": 1.0, "ash": 0.1})
	shape(oval(bow.x, bow.y, 1.6 * big, 1.2 * big, turn), FLAT, SOOT, {"shadow": 0.0})
	limb([_p(at + way * 5.6 * big), _p(at + way * 15.0 * big)], 1.4 * big, 1.2 * big, IRON, tone, {"ash": 0.1})
	limb([_p(at + way * 14.0 * big), _p(at + way * 14.0 * big + side * 3.4 * big)], 1.4 * big, 1.6 * big, IRON, tone)
	limb([_p(at + way * 11.4 * big), _p(at + way * 11.4 * big + side * 2.6 * big)], 1.1 * big, 1.2 * big, IRON, tone)


func _ring(at: Vector2, rx: float, ry: float, tone: Color, wide: float) -> void:
	var pts: Array = []
	for k in 9:
		var a: float = TAU * k / 8.0
		pts.append(V(at.x + cos(a) * rx, at.y + sin(a) * ry))
	limb(pts, wide, wide, IRON, tone)


static func _p(v: Vector2, sharp: float = 0.0) -> Vector3:
	return Vector3(v.x, v.y, sharp)


func _chain(a: Vector2, b: Vector2, sag: float, big: float, tone: Color) -> void:
	var n: int = maxi(int((a.distance_to(b) + sag * 0.6) / (big * 1.45)), 2)
	for k in n + 1:
		var t: float = float(k) / n
		var p: Vector2 = a.lerp(b, t) + Vector2(0, sag * 4.0 * t * (1.0 - t))
		var way: Vector2 = (b - a + Vector2(0, sag * 4.0 * (1.0 - 2.0 * t))).normalized()
		if k % 2 == 0:
			shape(oval(p.x, p.y, big, big * 0.68, way.angle()), IRON, tone, {"bulge": 0.9, "ash": 0.1})
			shape(oval(p.x, p.y, big * 0.5, big * 0.24, way.angle()), FLAT, SOOT, {"shadow": 0.0})
		else:
			limb([_p(p - way * big * 0.95), _p(p + way * big * 0.95)], big * 0.5, big * 0.5, IRON, tone.darkened(0.2))



func _hands() -> void:
	part("AimPivot/Fist", "Forearm")
	limb([V(-3, 0), V(10, 1), V(24, 0)], 6.5, 9, FLESH, SKIN)
	limb([V(2, -1.6), V(20, -2)], 1.0, 0.8, FLESH, Color("9a9181"), LINE)
	part("AimPivot/Fist", "Gauntlet")
	shape([S(16, -9), V(22, -11), S(28, -14), V(36, -13.4), V(44, -10), S(51, -5), S(52, 3), V(48, 9), S(42, 14), V(32, 13), S(26, 12.4), V(20, 10), S(16, 9)], IRON, Color("6b5a4e"), {"bulge": 4.0, "tone2": RUST, "crack": 0.3})
	for k in 4:
		limb([V(33, -8.6 + k * 5.6), V(42, -8 + k * 5.2), V(48.6, -4.6 + k * 3.8)], 4.4, 3.4, IRON, Color("7d6b5d"), {"tone2": RUST})
	limb([V(26, -12), V(29, 0), V(26, 11)], 2.0, 2.0, IRON, Color("8a7a6c"))
	for k in 3:
		limb([V(43, -7 + k * 6.0), V(49.5, -9.4 + k * 7.0)], 2.6, 0.4, IRON, PALE)
	part("AimPivot/HookTip", "Hook")
	_hook()
	part("Spin", "Hook")
	for p in pictures[-2].shapes:      # the same hook, at the end of the whirling chain
		var line := PackedVector2Array()
		for q in p.points:
			line.append(q * 0.62 + Vector2(97, 0))
		var look: Dictionary = p.look.duplicate()
		look["bulge"] = look.get("bulge", 2.0) * 0.62
		pictures[-1].shapes.append({"points": line, "look": look})


## A butcher's hook, as big as a man's chest.
func _hook() -> void:
	limb([V(-5, 0), V(4, -1), V(14, -7), V(22, -5), V(25, 4), V(20, 13), V(11, 16), V(6, 12)], 5.6, 1.4, STEEL, Color("a09c97"), {"bevel_blade": 0.0, "tone2": RUST, "stain": 0.6, "bulge": 2.4})
	shape([S(18, -9), S(28, -15), S(25.4, -3)], STEEL, Color("b0aca6"), {"bulge": 2.0, "tone2": RUST, "stain": 0.6})
	shape([S(3.4, 14), S(7, 7), S(9.6, 13.4)], STEEL, Color("b0aca6"), {"bulge": 1.6, "tone2": RUST})
	_ring(Vector2(-4, 0), 4.2, 3.8, Color("7a6656"), 2.0)
