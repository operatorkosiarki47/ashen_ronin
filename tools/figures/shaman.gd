extends "res://tools/paint/figure.gd"
## THE STORM SHAMAN: the forest is dead and he is wearing it. A stag's skull, a
## cloak of roots and bones that hangs without touching the ground, charms that
## stopped working. A last cold light where a heart would be.
## (He floats: his Visual hangs 14 above the ground.)

const AIM := Vector2(0, -42)
const BARK := Color("51473c")
const ROOT := Color("73634f")
const PEAT := Color("2a2624")
const SKULL := Color("b0a591")
const COLD := Color("bcd0dc")


func paint() -> void:
	size = 1.07
	# Roots hanging down, torn out of the earth.
	part("Visual", "Tatters")
	shape([V(-18, -34), V(18, -34), V(19, -12), S(17, -1), S(11, -6), S(6, 2), S(0, -5), S(-7, 3), S(-12, -4), S(-20, 0), V(-20, -16)], CLOTH, PEAT, {"tear": 7.0, "fold": 1.2})
	for r in [[-17, -14, -23, 0, -20, 11, 3.0], [-12, -12, -13, 4, -17, 15, 3.4], [-6, -12, -9, 2, -5, 12, 2.8], [0, -12, 3, 3, -1, 14, 3.4], [6, -12, 5, 2, 9, 11, 2.6], [12, -12, 15, 2, 12, 13, 3.2], [17, -14, 22, -2, 21, 8, 2.6]]:
		limb([V(r[0], r[1]), V(r[2], r[3]), V(r[4], r[5])], r[6], 0.3, WOOD, BARK)
		limb([V(r[2], r[3]), V(r[2] * 0.6 + r[4] * 0.4 + 3, r[3] + 4), V(r[4] + 4.5, r[5] - 2)], r[6] * 0.45, 0.2, WOOD, ROOT)
	# The back: a hill of peat and dead branches.
	part("Visual", "CloakBack")
	shape([V(-4, -84), V(-14, -82), V(-23, -72), V(-29, -54), V(-31, -34), S(-36, -10), S(-29, -14), S(-27, -2), S(-20, -8), S(-12, -2), V(-4, -30)], CLOTH, Color("25242a"), {"tear": 8.0, "tear_from": 0.6, "fold": 1.6, "ash": 0.5})
	for b in [[-18, -72, -28, -80, -31, -91, 2.6], [-22, -62, -34, -66, -41, -75, 2.4], [-24, -48, -35, -49, -43, -55, 2.0]]:
		limb([V(b[0], b[1]), V(b[2], b[3]), V(b[4], b[5])], b[6], 0.3, WOOD, BARK)
		limb([V(b[2], b[3]), V(b[2] - 5, b[3] + 1), V(b[4] - 3, b[5] + 8)], b[6] * 0.5, 0.2, WOOD, BARK)
	part("Visual", "Body")
	shape([V(-10, -76), V(0, -79), V(9, -77), V(15, -68), V(17.6, -50), V(19, -30), V(19.6, -12), S(20.4, -1), S(14, -6), S(10, 0), S(4, -5), S(-2, 0), S(-9, -6), S(-14, 0), S(-20.4, -2), V(-19, -24), V(-18, -48), V(-15.6, -66)], WOOD, Color("453d35"), {"tear": 4.0, "tear_from": 0.7, "bulge": 7.0, "fold": 1.2, "fibre": 1.0, "fibre_freq": 0.8, "ash": 0.35})
	# The hollow: ribs, and something that is still a little alive.
	shape([V(3, -70), V(9, -69), V(13.6, -60), V(13, -48), V(9, -39), V(4, -37), V(0.6, -46), V(0, -60)], FLESH, SOOT, {"ash": 0.0, "bulge": 2.0})
	# Roots that grew over him.
	for r in [[[-12, -74], [-16, -56], [-13, -34], [-17, -4], 4.4], [[-6, -76], [-9, -58], [-6, -36], [-8, -6], 4.0], [[-2, -76], [-3, -60], [0, -42], [-2, -22], [1, -4], 3.8], [[12, -70], [16, -54], [14, -36], [17, -6], 4.2], [[8, -38], [6, -26], [10, -14], [8, -2], 3.4], [[-14, -44], [-6, -38], [4, -36], [14, -41], 3.2], [[-16, -26], [-8, -20], [3, -23], [16, -18], 2.4]]:
		var line: Array = []
		for k in r.size() - 1:
			line.append(V(r[k][0], r[k][1]))
		limb(line, r[-1], r[-1] * 0.45, WOOD, ROOT if int(r[0][0]) % 4 == 0 else Color("5f5344"), {"fibre": 1.0})
	part("Visual", "GlowHeart")
	shape(oval(6.4, -54.6, 4.4, 5.6), EMBER, Color(0.33, 0.43, 0.5, 0.6), {"tone2": Color("10161b"), "bulge": 4.5, "fray": 1.2})
	shape([S(6.4, -61), S(7.4, -56), S(10, -54.6), S(7.2, -53.4), S(6.2, -48.4), S(5.4, -53.6), S(3.4, -55), S(5.6, -56.4)], EMBER, COLD, {"tone2": Color("4c6472"), "bulge": 0.9, "fray": 0.7})
	part("Visual", "Ribs")
	for k in 5:
		var y: float = -65.0 + k * 5.0
		var out: float = [12.0, 13.6, 13.4, 12.0, 9.6][k]
		limb([V(0.4, y - 2.0), V(5.6, y - 1.4), V(out, y + 1.8)], 1.9, 1.0, BONE, Color("8f836f"), {"crack": 0.0, "stain": 0.8})
	# A mantle of dead leaves, feathers and small bones.
	part("Visual", "CloakMantle")
	for f in [[-15, -70, 2.0, 15], [-11, -73, 1.8, 17], [-7, -75, 1.62, 15], [-2, -76, 1.55, 13], [12, -72, 1.1, 14], [8, -74, 1.35, 12], [15, -68, 0.9, 13], [-18, -66, 2.2, 14]]:
		_feather(Vector2(f[0], f[1]), f[2], f[3], Color("36343a") if int(f[3]) % 2 == 0 else Color("4d4743"))
	limb([V(-15, -72), V(-6, -77), V(3, -77.6), V(13, -73)], 5.0, 4.2, CLOTH, Color("5b5248"), {"fray": 1.6, "fray_freq": 1.0, "fibre": 1.2, "fold": 0.4, "ash": 0.6})
	# The charms: they never helped.
	part("Visual", "KeysCharms", Vector2(-4, -38))
	for c in [[-10, -40, 14], [-4.6, -38, 21], [2, -37, 12], [8, -38, 18]]:
		limb([V(c[0], c[1]), V(c[0] - 0.6, c[1] + c[2])], 0.7, 0.6, CLOTH, PALE, {"fold": 0.0, "ash": 0.0})
	_small_skull(Vector2(-10.6, -24.0), 3.4)
	shape(moved([S(-1.8, 0), S(1.8, 0), S(1.6, 9), S(0, 8), S(-1.6, 9.4)], Vector2(-5.2, -18)), CLOTH, Color("8f8471"), {"fold": 0.2, "bulge": 0.9})
	limb([V(-5.3, -16.6), V(-5.0, -11)], 0.8, 0.6, FLAT, OLD_BLOOD, {"shadow": 0.0})
	shape(oval(1.4, -23.4, 2.6, 2.8), IRON, Color("6d6458"), {"bulge": 1.0})
	shape(oval(1.4, -23.2, 1.1, 1.2), FLAT, SOOT, {"shadow": 0.0})
	limb([V(7.2, -21), V(8.4, -14.6), V(6.8, -11)], 1.9, 1.2, BONE, BONES, {"crack": 0.0})
	limb([V(4.6, -19.6), V(9.6, -20.8)], 1.5, 1.2, BONE, BONES, {"crack": 0.0})
	# The arm that is not a branch.
	part("Visual", "OldArm")
	limb([V(13, -68), V(19, -58), V(21, -47)], 4.4, 2.6, WOOD, BARK)
	limb([V(20.6, -48), V(25, -42), V(27, -35)], 2.4, 1.6, BONE, BONES, {"crack": 0.0})
	for f in [[26, -36, 30.5, -31, 31, -25], [26.6, -35.4, 28, -29, 27, -22.6], [26, -35.6, 25, -30, 23, -26]]:
		limb([V(f[0], f[1]), V(f[2], f[3]), V(f[4], f[5])], 1.3, 0.3, BONE, BONES, {"crack": 0.0})
	# Antlers: one whole, one broken.
	part("Visual", "Antler")
	limb([V(-1, -95), V(-8, -104), V(-19, -108), V(-27, -117), V(-27, -129)], 4.2, 0.6, BONE, Color("8d806b"), {"crack": 0.3})
	for t in [[-6, -102, -8, -112, -5, -121, 2.6], [-15, -107, -17, -117, -14, -126, 2.6], [-22, -111, -32, -112, -39, -118, 2.4], [-27, -119, -34, -124, -36, -131, 1.8], [-12, -106, -20, -101, -27, -102, 2.0]]:
		limb([V(t[0], t[1]), V(t[2], t[3]), V(t[4], t[5])], t[6], 0.3, BONE, Color("8d806b"), {"crack": 0.2})
	limb([V(-29, -112.5), V(-29.6, -98)], 0.6, 0.6, CLOTH, PALE, {"fold": 0.0})
	shape([S(-31.4, -99), S(-27.6, -99), V(-26.6, -92), S(-28, -88), S(-31, -88.6), V(-32.4, -93)], IRON, Color("6d6458"), {"tone2": RUST})
	limb([V(-20, -102), V(-20.4, -92)], 0.6, 0.6, CLOTH, PALE, {"fold": 0.0})
	_feather(Vector2(-20.4, -93), 1.6, 12.0, Color("4d4a4e"))
	part("Visual", "Antler2")
	limb([V(5, -96), V(11, -106), V(21, -110), S(26, -117)], 4.0, 2.6, BONE, Color("a2957e"), {"crack": 0.4})
	limb([V(9, -103), V(9, -112), V(13, -121)], 2.6, 0.3, BONE, Color("a2957e"), {"crack": 0.2})
	limb([V(17, -108.6), V(26, -107), V(33, -111)], 2.4, 0.3, BONE, Color("a2957e"), {"crack": 0.2})
	limb([V(22, -108), V(22.6, -98)], 0.6, 0.6, CLOTH, PALE, {"fold": 0.0})
	shape(moved([S(-1.7, 0), S(1.7, 0), S(1.5, 8), S(0, 7), S(-1.4, 8.4)], Vector2(22.6, -98.6), -0.1), CLOTH, Color("8f8471"), {"fold": 0.2, "bulge": 0.9})
	# The stag.
	part("Visual", "Head")
	shape([V(-8, -80), V(-7, -92), V(0, -96), V(7, -92), V(9, -82), V(8, -74), V(0, -71), V(-7, -73)], CLOTH, PEAT, {"fold": 1.0, "ash": 0.4})
	part("Visual", "Jaw")
	limb([V(3, -80), V(10, -75), V(19, -71.4), V(23, -72.4)], 3.0, 1.2, BONE, Color("877a66"), {"crack": 0.3})
	for x in [12.0, 14.4, 16.8]:
		limb([V(x, -73.6), V(x + 0.3, -76)], 1.2, 0.7, BONE, SKULL, {"crack": 0.0, "shadow": 0.2})
	part("Visual", "Skull")
	shape([V(-6, -88), V(-4.6, -95.6), V(1.6, -99.4), V(8, -97.4), V(12, -92), V(18, -87.4), V(24, -83), S(28.6, -79), S(27.6, -76.4), V(22, -76.4), V(16, -78.6), V(10, -79.4), S(8, -77), V(4, -79), V(-1.6, -81), V(-5, -84)], BONE, SKULL, {"bulge": 4.0, "crack": 0.9, "crack_freq": 0.11, "stain": 0.6})
	limb([V(9, -84), V(16, -82), V(22, -79)], 1.6, 0.8, FLAT, Color("5a4f42"), {"shadow": 0.0})
	shape([V(18.6, -84), V(22, -82.6), S(26.4, -79.4), V(22.6, -79.6), V(19.4, -81.4)], FLAT, SOOT, {"shadow": 0.0})
	shape([S(2.6, -91.4), S(6.4, -92.6), S(10.4, -90), V(9.4, -87), V(6.8, -85.6), V(4.2, -87.6)], FLAT, SOOT, {"shadow": 0.0})
	shape([V(4.4, -86.6), V(7.4, -84.8), S(9.8, -80.4), V(6.6, -82.6)], FLAT, Color("4a4036"), {"shadow": 0.0})
	limb([V(1.4, -92.8), V(6, -94.0), V(11.4, -90.4)], 2.2, 1.2, BONE, WHITE_BONE, {"crack": 0.0, "shadow": 0.3})
	for x in [12.0, 14.0, 16.0, 18.0]:
		limb([V(x, -79.4), V(x + 0.4, -76.6)], 1.3, 0.8, BONE, SKULL, {"crack": 0.0, "shadow": 0.2})
	shape([S(-3, -98), S(-1.8, -93), S(-3.6, -90.4), S(-1.2, -91.4), S(1, -87.6), S(-0.2, -92.6), S(1.2, -95)], FLAT, Color("2a241f"), {"shadow": 0.0})
	part("Visual", "EyeGlow")
	shape(oval(7.4, -89.0, 0.85, 0.7), EMBER, COLD, {"tone2": Color("3c5260"), "bulge": 1.0})
	# The staff: a root pulled out of a grave.
	part("AimPivot/Staff", "Shaft")
	limb([V(-22, 1), V(-6, -1.2), V(14, 1.2), V(36, -1), V(58, 1.4), V(78, -0.6), V(86, 0)], 3.4, 5.0, WOOD, Color("5a4d3e"), {"ash": 0.0})
	limb([V(20, -1.6), V(32, 2.2), V(46, -2.4), V(62, 2.4), V(76, -2.6)], 1.6, 1.4, WOOD, Color("796852"), {"ash": 0.0})
	for t in [[74, -1, 82, -10, 93, -11.5, 101, -6, 3.2], [76, 1, 83, 10, 94, 10.5, 100.4, 5, 3.0], [70, 1, 72, 8, 80, 14, 87, 15, 2.0], [66, -2, 68, -8, 74, -13, 78, -13, 1.8]]:
		limb([V(t[0], t[1]), V(t[2], t[3]), V(t[4], t[5]), V(t[6], t[7])], t[8], 0.3, WOOD, Color("6b5c49"), {"ash": 0.0})
	limb([V(-20, 0), V(-26, 3), V(-29, 1)], 2.4, 0.3, WOOD, Color("5a4d3e"), {"ash": 0.0})
	for x in [48.0, 51.0, 54.0]:
		limb([V(x, -2.8), V(x + 1.0, 3.2)], 1.8, 1.8, CLOTH, Color("4a2422"), {"fold": 0.0, "ash": 0.0})
	limb([V(52, 2), V(54, 9), V(51, 15)], 1.5, 0.8, CLOTH, Color("4a2422"), {"fold": 0.0, "ash": 0.0})
	shape([V(-3, -2.6), V(1, -3.8), V(6, -3), V(6.6, 2.6), V(2, 3.8), V(-2.6, 3)], BONE, Color("8d806b"), {"crack": 0.0, "ash": 0.0})
	for x in [-0.6, 1.6, 3.8]:
		limb([V(x, -3.6), V(x + 0.4, 3.4)], 0.6, 0.5, FLAT, Color("2a241f"), {"shadow": 0.0})
	part("AimPivot/Staff", "Gem")
	shape([S(80, 0), V(84, -5), V(91, -6.4), S(102, 0), V(92, 6), V(85, 5)], EMBER, Color("5d7482"), {"tone2": Color("18222a"), "bulge": 5.0, "fray": 1.0})
	shape([S(83, 0), S(88, -2), S(90, -5.4), S(92, -1.6), S(99, 0), S(92, 1.4), S(89.6, 5), S(87.6, 1.6)], EMBER, Color("d3e2ea"), {"tone2": Color("6d8796"), "bulge": 1.2, "fray": 0.6})


func _feather(at: Vector2, a: float, long: float, color: Color) -> void:
	var w: float = long * 0.17
	shape(moved([S(0, -0.5), V(long * 0.3, -w), V(long * 0.7, -w * 0.9), S(long, 0.4), S(long * 0.76, w * 0.6), S(long * 0.6, w * 0.4), V(long * 0.3, w), S(0, 0.5)], at, a), FEATHER, color, {"grain_angle": a + 0.5})
	limb(moved([V(0, 0), V(long * 0.85, 0.2)], at, a), 0.6, 0.3, FEATHER, PALE, {"shadow": 0.0, "fibre": 0.0})


func _small_skull(at: Vector2, r: float) -> void:
	shape(moved([V(-1, -0.2), V(-0.6, -1), V(0.4, -1.05), V(1, -0.3), S(0.8, 0.5), S(0.5, 1.2), S(-0.4, 1.2), S(-0.7, 0.5)], at, 0.0, r), BONE, BONES, {"bulge": 1.6, "crack": 0.0})
	shape(oval(at.x - r * 0.3, at.y, r * 0.27, r * 0.3), FLAT, SOOT, {"shadow": 0.0})
	shape(oval(at.x + r * 0.42, at.y, r * 0.25, r * 0.3), FLAT, SOOT, {"shadow": 0.0})
