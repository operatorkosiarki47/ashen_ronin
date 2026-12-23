extends "res://tools/paint/figure.gd"
## THE BELL TOLLER: he rang for the dead until nobody was left to die. The
## cathedral's cracked bell has grown into his back; he carries it bent double,
## and beats with the tongue he tore out of it.

const AIM := Vector2(0, -58)
const BRONZE := Color("5a5548")
const VERDIGRIS := Color("34423d")
const SKIN := Color("8a8175")
const LINE := {"shadow": 0.2, "ash": 0.0, "wear": 0.0, "bulge": 0.8}
# The bell, drawn standing up around its own middle, then laid on his back.
const LEAN := -0.42
const SEAT := Vector2(-13, -76)

func paint() -> void:
	keep = []
	part("Visual/Bell", "BellBody", Vector2(-14, -108))
	# The crown it once hung from, a stump of its beam, one last chain.
	_put_shape([S(-6, -66), V(-7, -75), V(0, -80), V(7, -75), S(6, -66), S(2.4, -66), V(3, -72), V(0, -74.6), V(-3, -72), S(-2.4, -66)], IRON, Color("454039"), {"bulge": 1.6})
	_put_shape([S(-22, -74), S(-12, -77.6), V(4, -77), S(17, -78.6), S(14, -75.6), S(18, -72), V(2, -70.6), S(-19, -69.6), S(-16, -72)], WOOD, Color("40352c"), {"bulge": 2.4, "grain_angle": LEAN, "ash": 0.5})
	for x in [-5.0, 5.0]:
		_put_limb([[x, -79], [x + 0.4, -69]], 2.6, 2.4, IRON, Color("4d4742"))
	# The mouth of it: dark.
	_put_shape(oval(0, -2, 33, 7), FLAT, Color("0c0b0b"), {})
	# The bell.
	_put_shape([S(-34, -1), V(-29, -9), V(-24, -24), V(-21.6, -42), V(-17, -58), V(-9, -66), V(0, -68), V(9, -66), V(17, -58), V(21.6, -42), V(24, -24), V(29, -9), S(35, -1), V(20, 3.4), S(12, 4.6), S(9, 0.4), S(4, 5.2), V(-16, 4.4)], IRON, BRONZE, {"bulge": 15.0, "depth": 1.0, "tone2": VERDIGRIS, "stain": 0.95, "crack": 0.6, "crack_freq": 0.055, "gloss": 0.22, "dent": 0.7, "ash": 0.5})
	for band in [[-60, 15.8, 1.6], [-55.6, 18.4, 1.0], [-20, 25.4, 1.3], [-16, 26.6, 1.9], [-6.4, 31, 2.2]]:
		_put_limb([[-band[1], band[0]], [0, band[0] + 4.0], [band[1], band[0]]], band[2], band[2], IRON, Color("77705f"), {"tone2": VERDIGRIS, "ash": 0.4, "shadow": 0.5})
	# Saints in niches, their faces worn off.
	for k in 5:
		var x: float = -17.6 + k * 8.8
		var y: float = -25.0 + 3.4 * (1.0 - pow((k - 2.0) / 2.0, 2.0))
		_put_shape([S(x - 3.3, y), V(x - 3.0, y - 16), S(x * 0.97, y - 24), V(x + 3.0, y - 16), S(x + 3.3, y)], IRON, Color("252420"), {"bulge": 1.2, "shadow": 0.0, "tone2": VERDIGRIS})
		if k != 3:   # that one fell out
			_put_shape([S(x - 2.7, y - 0.4), V(x - 2.2, y - 9), V(x - 1.6, y - 14), V(x, y - 17.6), V(x + 1.6, y - 14), V(x + 2.2, y - 9), S(x + 2.7, y - 0.4)], IRON, Color("5c5748"), {"tone2": VERDIGRIS, "bulge": 2.0, "fold": 0.5})
			_put_shape(oval(x + 0.2, y - 14, 0.9, 1.3), FLAT, Color("1a1916"), {"shadow": 0.0})
	for k in 9:   # a prayer cast round its waist, unreadable
		var x: float = -21.0 + k * 5.2
		var y: float = -11.0 + 3.0 * (1.0 - pow((k - 4.0) / 4.0, 2.0))
		_put_limb([[x, y - 1.8], [x + (k % 3 - 1), y + 1.8]], 1.0, 0.8, FLAT, Color("24221d"), LINE)
	# The crack, from lip to shoulder.
	var crack := [[10, 5], [8, -5], [12, -14], [7.4, -25], [11.6, -36], [7, -46], [8.6, -55]]
	_put_limb(crack, 5.6, 0.7, FLAT, Color("060505"), {"shadow": 0.0, "fray": 0.7})
	_put_limb([[11, -14], [17, -20], [18, -27]], 1.7, 0.3, FLAT, Color("060505"), {"shadow": 0.0})
	_put_limb([[8, -26], [1, -31], [-1, -37]], 1.5, 0.3, FLAT, Color("060505"), {"shadow": 0.0})
	part("Visual/Bell", "GlowRift", Vector2(-14, -108))
	_put_limb([[9.6, 1], [8.4, -5], [11.8, -14], [7.8, -25], [11.2, -35], [7.6, -44]], 2.2, 0.4, EMBER, Color("c25c26"), {"tone2": Color("4a1c0c"), "bulge": 1.2})
	part("Visual", "BackLeg")
	_leg(-13, -2, Color("5a534c"))
	part("Visual", "LegFront")
	_leg(9, 0, SKIN)
	part("Visual", "ArmBack")
	limb([V(-14, -80), V(-24, -70), V(-24, -60)], 8, 5.6, CLOTH, Color("2c2826"), {"bulge": 3.0})
	limb([V(-24, -61), V(-14, -56), V(-1, -58)], 5.4, 4.0, FLESH, Color("5a534c"))
	part("Visual", "Body")
	# The habit: bent double, the back swollen up to meet the bronze.
	shape([V(-27, -72), V(-24, -86), V(-12, -95), V(4, -95), V(18, -89), V(26, -78), V(25, -64), V(17, -52), V(17, -42), V(20, -28), S(26, -10), S(-24, -8), V(-19, -26), V(-17, -44), V(-24, -58)], CLOTH, Color("37322f"), {"tear": 17.0, "tear_from": 0.55, "tear_freq": 0.42, "fold": 1.7, "fold_freq": 0.42, "bulge": 9.0})
	shape([V(-21, -66), V(-10, -58), V(-7, -44), V(-10, -26), S(-17, -13), S(-21, -14), V(-17, -28), V(-15, -44)], CLOTH, Color("4a443f"), {"tear": 12.0, "tear_from": 0.5, "tear_freq": 0.5, "fold": 1.3, "fold_freq": 0.5})
	shape([V(-24, -80), V(-12, -92), V(4, -93), V(12, -88), V(2, -78), V(-8, -72), V(-18, -70)], CLOTH, Color("4a443f"), {"fold": 1.4, "grain_angle": 0.5, "bulge": 5.0, "ash": 0.6})
	shape([V(-6, -92), V(10, -92), V(21, -84), V(24, -70), V(14, -60), V(4, -66), V(-4, -76)], CLOTH, Color("292524"), {"fold": 1.2, "grain_angle": 0.9, "bulge": 4.0})
	shape([S(2, -86), V(10, -80), V(17, -68), V(15, -52), S(9, -46), V(6, -58), V(2, -70)], FLESH, Color("6b635a"), {"bulge": 3.0})   # his open chest
	for k in 4:
		limb([V(5 + k * 1.2, -76 + k * 6.4), V(10.6 + k * 0.9, -74.6 + k * 6.0), V(15.6 + k * 0.2, -77 + k * 6.4)], 2.0, 1.2, FLESH, Color("958b7c"), {"shadow": 0.9, "ash": 0.0, "bulge": 1.2})
	limb([V(-20, -86), V(-4, -70), V(14, -46), V(21, -36)], 3.4, 3.4, LEATHER, Color("1d1918"))
	for k in 4:
		shape(oval(-11.6 + k * 8, -78 + k * 10.6, 1.0, 1.0), IRON, PALE, {"bulge": 0.9, "ash": 0.0})
	part("Visual", "Sinew")
	# Flesh that climbed the bell and held on: a web, then fingers of it.
	var meat := {"tone2": Color("2c1312"), "stain": 0.8, "shadow": 0.9, "gloss": 0.16, "bulge": 2.6, "fibre": 0.5, "grain_angle": 1.2}
	shape([V(-28, -62), S(-38, -66), V(-31, -70), S(-46, -78), V(-34, -78), V(-30, -82), S(-41, -96), V(-28, -87), V(-24, -90), S(-28, -112), V(-19, -93), V(-14, -96), S(-10, -119), V(-7, -98), V(-1, -98), S(6, -113), V(5, -97), S(17, -104), V(12, -92), V(4, -86), V(-8, -86), V(-18, -78), V(-22, -68)], FLESH, Color("4c423d"), meat)
	for r in [[-20, -76, -29, -83, -39, -94], [-16, -84, -22, -94, -27, -109], [-7, -89, -9, -102, -10, -116], [2, -90, 2, -99, 5, -110], [-23, -68, -32, -73, -43, -77.6]]:
		limb([V(r[0], r[1]), V(r[2], r[3]), V(r[4], r[5])], 2.6, 0.7, FLESH, Color("7a6459"), {"tone2": Color("2c1312"), "ash": 0.0, "shadow": 0.4, "gloss": 0.2})
	for k in 4:   # stitched, once, by someone kind
		limb([V(-17 + k * 6.0, -80 - k * 2.6), V(-15.6 + k * 6.0, -86 - k * 2.4)], 0.9, 0.9, CLOTH, BONES, LINE)
	part("Visual", "Apron", Vector2(6, -44))
	shape([S(-4, -45), V(8, -43), S(20, -46), V(21, -28), S(19, -8), S(-3, -9), V(-5, -28)], LEATHER, Color("211d1d"), {"dent": 0.12, "tear": 9.0, "tear_from": 0.55, "tear_freq": 0.34, "ash": 0.35})
	shape([S(9, -42), S(14.4, -42.6), S(15.4, -21), S(12.6, -23), S(9.6, -20)], CLOTH, Color("a2977f"), {"fold": 0.3, "tear": 2.0, "bulge": 1.0, "ash": 0.1})
	for k in 5:
		limb([V(11 + k * 0.2, -38.6 + k * 3.4), V(13.2 + k * 0.2, -38.4 + k * 3.4)], 1.3, 0.9, FLAT, OLD_BLOOD, {"shadow": 0.0})
	part("Visual", "RopeBelt")
	for y in [0.0, 3.4]:
		limb([V(-23, -46 + y), V(-2, -42 + y), V(22, -47 + y)], 2.6, 2.6, STRAW, Color("6b5f4b"), {"grain_angle": 0.7, "fibre": 1.0})
	part("Visual", "TattersRope", Vector2(-9, -42))
	limb([V(-9, -42), V(-12, -30), V(-9, -19)], 2.4, 2.0, STRAW, Color("6b5f4b"), {"fibre": 1.0})
	shape([S(-10.6, -21), S(-7.4, -21), S(-6, -12), S(-8, -14), S(-9.4, -10.6), S(-11, -14), S(-12.4, -12)], STRAW, Color("7a6c55"), {"bulge": 1.2})
	shape(oval(-11.6, -31, 2.4, 2.2), STRAW, Color("7a6c55"))
	# Hand bells for the children he tolled for.
	for b in [[-17, -40, 1.0], [-20.6, -36, 0.8]]:
		var s: float = b[2]
		shape([S(b[0] - 4 * s, b[1] + 9 * s), V(b[0] - 2.6 * s, b[1] + 3 * s), V(b[0], b[1]), V(b[0] + 2.6 * s, b[1] + 3 * s), S(b[0] + 4 * s, b[1] + 9 * s)], IRON, Color("6d6654"), {"tone2": VERDIGRIS, "bulge": 2.0})
	part("Visual", "ArmFront")
	limb([V(14, -84), V(27, -76), V(29, -65)], 10.5, 7.5, CLOTH, Color("45403c"), {"bulge": 4.0, "fold": 1.2})
	limb([V(29, -66), V(20, -57.6), V(3, -57)], 6.4, 4.4, FLESH, SKIN)
	limb([V(27, -62.6), V(19, -57), V(8, -56)], 1.1, 0.6, FLESH, Color("6b5f56"), LINE)
	shape([S(23, -70), V(29, -72), S(35, -67), S(32, -58), S(29.4, -62), S(26, -57), S(24.6, -63)], CLOTH, Color("2c2826"), {"tear": 0.0, "bulge": 2.0, "fray": 1.2})
	# The head hangs far forward: bald, blindfolded, mouth open to a sound he can't hear.
	part("Visual", "HeadNeck")
	limb([V(12, -86), V(20, -88), V(28, -89)], 12, 8, FLESH, Color("6b635a"))
	for k in 2:
		limb([V(14, -88 + k * 5), V(22, -89 + k * 4), V(28, -88 + k * 3)], 1.2, 0.8, FLESH, Color("968c7d"), LINE)
	part("Visual", "Head")
	shape([V(24, -84), V(29, -80), V(35, -75), V(40, -72.4), S(42, -75), V(40, -79.6), V(35, -81), V(30, -86)], FLESH, Color("6f675d"), {"bulge": 2.4})
	shape([V(29, -89), V(37, -88.6), V(41.6, -86), V(41, -78.6), V(36, -78), V(31, -82)], FLAT, Color("060505"), {"shadow": 0.0})
	shape([V(24, -90), V(25, -100), V(31, -105), V(37, -103), V(41, -97.4), S(41.6, -94.4), S(45.6, -89), S(42.6, -87.6), S(42.4, -84.6), V(37, -86.4), V(33, -84), V(28, -83)], FLESH, Color("8f877a"), {"bulge": 5.0, "stain": 0.6, "tone2": Color("4d3a33")})
	shape([V(29.6, -90.4), V(34, -90), V(35.4, -87), V(32, -84.6), V(29.4, -86.6)], FLAT, Color("3b322d"), {"shadow": 0.0, "fray": 0.8})   # sunken cheek
	for k in 4:
		if k != 2:
			limb([V(35.6 + k * 1.9, -86), V(35.8 + k * 1.8, -83.2 + (k % 2) * 0.8)], 1.2, 0.7, BONE, BONES, LINE)
		if k != 1:
			limb([V(34.4 + k * 1.9, -78.4 + k * 0.9), V(34.6 + k * 1.9, -80.6 + k * 0.9)], 1.1, 0.7, BONE, PALE, LINE)
	# Bandaged where the eyes were.
	for w in [[23, -96.4, 41.6, -98.4], [23.4, -93.6, 42, -95.2], [23, -99, 40.4, -101]]:
		limb([V(w[0], w[1]), V((w[0] + w[2]) * 0.5, (w[1] + w[3]) * 0.5 - 0.8), V(w[2], w[3])], 3.6, 3.4, CLOTH, Color("6c655b"), {"fold": 0.2, "ash": 0.1, "stain": 0.9, "tone2": Color("35211d")})
	shape(oval(36.4, -96.6, 2.4, 1.7), FLAT, Color("240c0d"), {"shadow": 0.0, "fray": 1.0})
	limb([V(36.6, -95.4), V(35.8, -89), V(36.6, -82), V(36, -76)], 1.9, 0.5, CLOTH, Color("2c0e10"), LINE)
	limb([V(40.6, -95), V(41, -91.6)], 1.1, 0.4, CLOTH, Color("2c0e10"), LINE)
	part("Visual", "HoodRag")
	# A cowl worn through to threads.
	shape([S(42, -101), V(37, -107.6), V(29, -110.4), V(20, -107), V(13, -99), V(8, -91), S(4, -84), S(10, -85), S(11, -78), S(16, -84), S(19, -76), S(22, -84), V(26, -88), V(25.6, -96), V(29, -101.6), V(35, -103)], CLOTH, Color("332e2c"), {"bulge": 4.0, "fold": 1.2, "grain_angle": 0.7, "fray": 1.2, "ash": 0.55})
	limb([V(39.6, -101.8), V(33, -104.4), V(27.4, -101), V(25, -95), V(24.4, -89)], 1.5, 1.2, CLOTH, Color("5a534c"), {"fold": 0.0, "ash": 0.2})
	_club()


func _put(points: Array) -> Array:
	return moved(points, SEAT, LEAN)


func _put_shape(points: Array, stuff: Dictionary, tone: Color, more: Dictionary = {}) -> void:
	shape(_put(points), stuff, tone, more)


func _put_limb(points: Array, from: float, to: float, stuff: Dictionary, tone: Color, more: Dictionary = {}) -> void:
	limb(_put(points.map(func(p): return V(p[0], p[1]))), from, to, stuff, tone, more)


func _leg(x: float, up: float, tone: Color) -> void:
	limb([V(x - 1, -40), V(x + 4, -24)], 9, 6, FLESH, tone.darkened(0.2))
	limb([V(x + 4, -25), V(x - 1, -14), V(x - 1, -4 + up)], 6, 4.2, FLESH, tone)
	for k in 3:
		limb([V(x - 3.6, -14 + k * 3.4 + up), V(x + 2.4, -12.6 + k * 3.4 + up)], 1.7, 1.6, CLOTH, Color("4b4540"), {"fold": 0.0, "ash": 0.1})
	shape([V(x - 5.4, -1.6 + up), V(x - 3.6, -5.4 + up), V(x + 1, -7 + up), V(x + 5, -4 + up), V(x + 9.6, -2.4 + up), S(x + 10, 0.8 + up), V(x + 3, -0.4 + up), S(x - 4, 1.2 + up)], FLESH, tone)
	for k in 4:
		limb([V(x + 7 - k, -1.8 + up + k * 0.3), V(x + 10.4 - k * 1.5, -2 + up + k * 0.8), V(x + 13 - k * 2.0, 0.5 + up + k * 0.3)], 2.1, 1.4, FLESH, tone.lightened(0.05 * k))
		limb([V(x + 12.4 - k * 2.0, 0 + up + k * 0.3), V(x + 14 - k * 2.0, 1 + up + k * 0.3)], 1.2, 0.5, FLAT, SOOT, LINE)


## The bell's own tongue.
func _club() -> void:
	const W := "AimPivot/ClubPivot"
	part(W, "Haft")
	limb([V(-8, 0), V(40, -0.6), V(98, 0)], 4.6, 7.4, IRON, Color("5b5753"), {"tone2": RUST})
	_ring_end(Vector2(-11, 0))
	for k in 6:
		limb([V(21 + k * 3.2, -3.4), V(23 + k * 3.2, 3.2)], 1.8, 1.8, STRAW, Color("7a6c55"), {"fibre": 0.6, "ash": 0.0})
	part(W, "Clapper")
	shape([S(88, -5), V(95, -8), V(103, -14.6), V(113, -17.4), V(123, -14.6), V(130, -7), V(131.6, 0), V(130, 6.4), V(123, 14), S(116, 17), S(112, 13), S(107, 16), V(99, 10.6), S(88, 5)], IRON, Color("7a746c"), {"bulge": 10.0, "tone2": Color("33261f"), "stain": 0.8, "dent": 0.9, "crack": 0.7, "crack_freq": 0.08, "gloss": 0.3})
	limb([V(97.6, -10), V(99.6, 0), V(97.6, 10)], 2.4, 2.4, IRON, Color("8d867b"))
	limb([V(125.6, -10), V(127.6, 0), V(125.6, 9)], 1.4, 1.4, IRON, Color("a09a90"), LINE)
	shape([V(110, -6), V(118, -8), V(125, -2), V(122, 6), V(114, 4)], FLAT, Color(0.17, 0.05, 0.05, 0.75), {"shadow": 0.0, "fray": 2.0})
	part(W, "Fist")
	shape([S(3, -5), V(8, -7.4), V(15, -6.4), S(18, -2), V(17, 5), V(10, 7), S(3, 5)], FLESH, SKIN, {"bulge": 2.6})
	for k in 3:
		limb([V(7 + k * 3.4, -6), V(7.8 + k * 3.4, 4)], 0.9, 0.7, FLAT, Color("2f2926"), LINE)


func _ring_end(at: Vector2) -> void:
	var pts: Array = []
	for k in 9:
		pts.append(V(at.x + cos(TAU * k / 8.0) * 4.4, at.y + sin(TAU * k / 8.0) * 4.4))
	limb(pts, 2.2, 2.2, IRON, Color("5b5753"))
