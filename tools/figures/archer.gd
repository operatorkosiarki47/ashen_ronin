extends "res://tools/paint/figure.gd"
## THE WIND ARCHER: a starved man wearing a carrion bird. A great hunched ruff
## of black feathers, a bare pale head bent forward out of it, eyes bound shut
## with a rag that still smoulders. His bow was somebody's ribs.

const CROW := Color("24252b")
const CROW_LIGHT := Color("3d3e46")
const CROW_PALE := Color("5a5a60")


## One feather from its root (x, y), `turn` in degrees (0 = right, 90 = down).
func feather(x: float, y: float, turn: float, long: float, wide: float, color: Color, more: Dictionary = {}) -> void:
	var a: float = deg_to_rad(turn)
	var at := Vector2(x, y)
	var vane: Array = [S(0, -0.5), V(long * 0.25, -wide * 0.45), V(long * 0.7, -wide * 0.5), S(long, wide * 0.1),
		V(long * 0.82, wide * 0.42), S(long * 0.66, wide * 0.5), S(long * 0.6, wide * 0.18), S(long * 0.52, wide * 0.52), V(long * 0.22, wide * 0.42), S(0, 0.5)]
	var look: Dictionary = {"grain_angle": a + 0.55, "low_dark": 0.15}
	look.merge(more, true)
	shape(moved(vane, at, a), FEATHER, color, look)
	limb(moved([V(0, 0), V(long * 0.5, -wide * 0.06), V(long * 0.93, wide * 0.04)], at, a), 0.9, 0.35, BONE, Color("6d6860"), {"shadow": 0.0, "ink": 0.2, "ash": 0.0})


func paint() -> void:
	size = 1.12
	keep = ["AimPivot/Bow/String"]
	# The quiver: a rib cage on his back, black shafts standing out of it.
	part("Visual", "Quiver")
	for a in [[-19, -66, -112, 27], [-16, -67, -101, 31], [-22, -63, -124, 24], [-13, -67, -92, 25]]:
		var tip: Vector2 = Vector2(a[0], a[1]) + Vector2.from_angle(deg_to_rad(a[2])) * a[3]
		limb([V(a[0], a[1] + 8), V(tip.x, tip.y)], 1.3, 1.1, WOOD, SOOT)
		feather(tip.x + 1.0, tip.y, a[2] + 172.0, 11, 4.4, CROW_LIGHT)
	shape([S(-24, -66), S(-11, -68), V(-7, -48), S(-9, -32), S(-16, -31), V(-21, -48)], LEATHER, COAL)
	for k in 5:
		var y: float = -63.0 + k * 6.5
		limb([V(-23 + k * 1.6, y + 1), V(-17 + k, y - 2.5), V(-9.6 + k * 0.2, y + 0.5)], 1.7, 1.2, BONE, PALE)
	# Bird's legs, bound in rags.
	part("Visual", "BackFoot")
	limb([V(-5, -34), V(-8.5, -20), V(-5.5, -4)], 5.4, 3.0, CLOTH, ASH, {"fold": 0.3})
	for k in 3:
		limb([V(-9.6 + k * 0.8, -16 + k * 4.4), V(-4.4 + k * 0.4, -14 + k * 4.4)], 1.1, 0.9, CLOTH, PALE, {"fold": 0.0, "shadow": 0.3})
	shape([S(-8, -4.5), V(-4, -5), V(1, -1.8), S(5, 0.4), S(0, 0.6), S(-3, 0), S(-8, 1), S(-11, 0.4)], LEATHER, COAL)
	# A long robe, open over the ribs.
	part("Visual", "Body")
	# (loose ends of the hem)
	limb([V(-9, -26), V(-12, -13), V(-15.6, -1)], 4.6, 1.1, CLOTH, Color("45444a"), {"fold": 0.5, "shadow": 0.3})
	limb([V(8, -26), V(11.6, -15), V(16.2, -7)], 4.2, 1.0, CLOTH, Color("45444a"), {"fold": 0.5, "shadow": 0.3})
	shape([S(-8, -61), V(0, -65), V(8, -61), V(10, -50), V(7, -37), V(9, -24), S(15, -9), S(8, -12), S(5, -5), S(1, -14), S(-4, -3), S(-9, -10), S(-15, -2), V(-12, -20), V(-8, -36), V(-11, -50)], CLOTH, Color("45444a"), {"tear": 7.0, "tear_from": 0.55, "tear_freq": 0.55, "fold": 1.3})
	shape([V(-1, -60), V(6, -60), V(8.6, -51), V(6.4, -41), S(4, -36), V(0, -42), V(-2, -52)], FLESH, Color("6f6a64"), {"bulge": 4.0, "ash": 0.0})
	for k in 5:
		limb([V(-1.4 + k * 0.3, -56 + k * 3.7), V(3.4, -57.2 + k * 3.8), V(7.9 - k * 0.3, -54.4 + k * 3.5)], 1.5, 0.9, BONE, BONES, {"crack": 0.0, "shadow": 0.9})
	limb([V(2, -61), V(3.2, -50), V(4, -41)], 1.5, 0.8, BONE, PALE, {"crack": 0.0})
	limb([V(-8, -58), V(0, -48), V(8.4, -38)], 2.4, 2.2, LEATHER, SOOT)
	shape([S(-9, -38), V(0, -36), S(8.4, -38.6), S(8.2, -33.6), V(0, -31.4), S(-8.6, -33)], LEATHER, COAL)
	limb([V(-8.6, -35.4), V(0, -33.6), V(8, -36)], 0.9, 0.9, CLOTH, PALE, {"fold": 0.0, "ash": 0.0})
	# Dead crows' heads and a strip of prayer paper hang at the belt.
	shape([S(3.4, -34), S(6.4, -34.4), S(7.2, -20), S(5.6, -21.4), S(4, -19.4)], CLOTH, BONES, {"fold": 0.2, "bulge": 1.0, "low_dark": 0.2})
	limb([V(5, -31), V(5.4, -24)], 0.8, 0.5, FLAT, OLD_BLOOD, {"shadow": 0.0})
	limb([V(-3, -33), V(-3.6, -27)], 0.7, 0.7, CLOTH, PALE, {"fold": 0.0})
	shape([V(-6, -27), V(-3.4, -28.4), V(-1.4, -26), S(-2.4, -23.6), S(-3.4, -16.8), S(-4.6, -23.2), V(-6.2, -24.6)], BONE, BONES, {"crack": 0.2})
	shape(oval(-3.4, -25.6, 0.9, 0.9), FLAT, SOOT, {"shadow": 0.0})
	part("Visual", "FrontFoot")
	limb([V(3.5, -26), V(8.5, -16), V(5.4, -4)], 5.0, 2.9, CLOTH, Color("3c3b40"), {"fold": 0.3})
	for k in 4:
		limb([V(3.8 + sin(k) * 0.5, -17 + k * 3.7), V(9.2 - k * 0.7, -15.4 + k * 3.6)], 1.2, 0.9, CLOTH, Color("857f76"), {"fold": 0.0, "shadow": 0.4})
	shape([S(2.4, -4.5), V(6.6, -5), V(11, -2), S(17, 0.6), S(11, 0.6), S(9, 0.1), S(3, 1), S(-0.6, 0.6)], LEATHER, ASH)
	# The cloak: carrion feathers in ragged rows, down his back.
	part("Visual", "Cloak", Vector2(-8, -64))
	shape([S(-4, -66), V(-15, -60), V(-25, -42), V(-27, -22), S(-29, -7), S(-22, -12), S(-17, -5), S(-12, -16), V(-8, -36), S(-3, -58)], CLOTH, SOOT, {"tear": 7.0, "tear_from": 0.5, "fold": 0.8})
	for k in 5:
		feather(-25 + k * 3.6, -32 + absf(k - 2.0), 104.0 - k * 5.0, 31 - absf(k - 1.5) * 3.4, 6.4, [CROW, CROW_LIGHT][k % 2])
	for k in 5:
		feather(-23.5 + k * 3.7, -46 - k * 0.8, 112.0 - k * 7.0, 23 - (k % 3) * 2.5, 6.8, [CROW_LIGHT, CROW, CROW_PALE, CROW, CROW_LIGHT][k])
	for k in 5:
		feather(-19 + k * 3.6, -58 - k * 1.2, 124.0 - k * 9.0, 19 - (k % 2) * 3.0, 6.8, [CROW, CROW_PALE, CROW, CROW_LIGHT, CROW][k])
	# The ruff behind his head: long quills like a broken black sun.
	part("Visual", "FeatherRuff", Vector2(-3, -64))
	var fan := [[-168, 24, 0], [-154, 30, 1], [-141, 27, 0], [-128, 36, 2], [-116, 30, 0], [-104, 38, 1], [-91, 29, 0], [-79, 24, 1]]
	for f in fan:
		feather(-5, -62, f[0], f[1], 7.4, [CROW, CROW_LIGHT, CROW_PALE][f[2]])
	# The head: bald, pale, bent forward, the mouth sewn.
	part("Visual", "Head")
	limb([V(-3, -62), V(2, -69), V(6, -74)], 7.0, 5.0, FLESH, Color("6a655f"), {"ash": 0.0})
	shape([V(1, -86), V(7, -88.4), V(13, -85.6), V(14.6, -80), S(17.4, -75.6), S(15.2, -74.6), V(15.2, -71), V(12, -66.4), V(8, -68.6), V(4.4, -73), V(0.4, -78)], FLESH, Color("928a7d"), {"bulge": 4.6, "crack": 0.35, "ash": 0.0})
	shape([V(6.6, -74.6), V(10, -75), V(11.4, -71.8), V(9.6, -69.4), V(7, -71)], FLAT, Color("4b4640"), {"shadow": 0.0, "ink": 0.0, "bulge": 2.0})
	limb([V(10.8, -70.6), V(13.2, -71.4), V(15.4, -71.4)], 0.8, 0.6, FLAT, SOOT, {"shadow": 0.0})
	for k in 3:
		limb([V(11.6 + k * 1.4, -72.4), V(11.8 + k * 1.4, -69.8)], 0.45, 0.45, FLAT, SOOT, {"shadow": 0.0})
	part("Visual", "MaskRag", Vector2(1, -80))
	shape([S(3, -83), V(-6, -83), V(-13, -87), S(-23, -85), S(-19, -82.6), S(-21, -80), V(-11, -81), V(-5, -78.6), S(2, -78)], CLOTH, Color("37302b"), {"grain_angle": 0.1, "fold": 0.6, "ash": 0.1})
	shape([V(0, -83.4), V(7, -83.2), S(15.4, -82.6), S(15.8, -77), V(8, -76.8), V(0.6, -77.8)], CLOTH, Color("453d36"), {"tone2": Color("220d0c"), "stain": 0.8, "grain_angle": 0.06, "fold": 0.7, "fold_freq": 0.6, "ash": 0.1, "bulge": 2.4})
	shape([S(9.6, -80), S(13.6, -80), S(12.8, -72), S(12, -66.6), S(11.2, -72)], FLAT, Color("1d090a"), {"shadow": 0.0, "ink": 0.0})
	part("Visual", "EyeEmber")
	shape(oval(12, -80, 1.9, 1.1), EMBER, Color("c8602a"))
	# The mantle over his shoulders, falling on his chest.
	part("Visual", "Mantle")
	for f in [[-12, -62, 116, 19, 1], [-7, -63, 104, 18, 0], [-2, -63, 92, 16, 2], [3, -63, 78, 15, 0], [6, -63, 62, 15, 1], [-9, -65, 128, 15, 2], [-4, -65.5, 106, 12, 1], [1, -66, 86, 11, 0], [5, -66, 60, 10.5, 2]]:
		feather(f[0], f[1], f[2], f[3], 6.0, [CROW, CROW_LIGHT, CROW_PALE][f[4]])
	# The bow: two great ribs, lashed to a jaw's worth of sinew.
	part("AimPivot/Bow", "Ribs")
	limb([V(20, 3), V(20.5, -8), V(17, -20), V(10, -31), V(3, -37)], 5.4, 1.9, BONE, Color("b3aa98"), {"crack": 0.8})
	limb([V(20, -3), V(20.5, 8), V(17, 20), V(10, 31), V(3, 37)], 5.4, 1.9, BONE, Color("a69d8c"), {"crack": 0.8})
	for s in [-1.0, 1.0]:
		shape([S(19, s * 12), S(23.5, s * 13), S(27, s * 19.5), S(20, s * 17)], BONE, BONES, {"crack": 0.0})
		shape([S(14, s * 23), S(17.6, s * 23.5), S(19.5, s * 29.5), S(13, s * 27)], BONE, BONES, {"crack": 0.0})
		limb([V(5.6, s * 32.6), V(8.8, s * 34.4)], 1.4, 1.2, CLOTH, SOOT, {"fold": 0.0})
	shape([S(17, -7), S(23.4, -7), V(24, 0), S(23.4, 7), S(17, 7), V(16.6, 0)], LEATHER, COAL)
	for k in 5:
		limb([V(16.8, -5.6 + k * 2.7), V(23.6, -4.4 + k * 2.7)], 0.9, 0.9, CLOTH, PALE, {"fold": 0.0, "shadow": 0.3})
	shape(oval(20, 0, 3.2, 3.0), FLESH, Color("938b7f"), {"bulge": 2.4, "ash": 0.0})
	part("AimPivot/Bow/NockedArrow", "Shaft")
	limb([V(0, 0), V(34, 0)], 1.8, 1.6, WOOD, COAL)
	shape([S(-1, 0), S(-3, -4.6), V(5, -4), S(10, -0.6), S(10, 0.6), V(5, 4), S(-3, 4.6)], FEATHER, CROW_LIGHT)
	shape([S(31, -1.2), S(29.4, -4.4), V(36, -2.8), S(43, 0), V(36, 2.8), S(29.4, 4.4), S(31, 1.2)], BONE, WHITE_BONE, {"crack": 0.2})
	# The knife: a sharpened thigh bone.
	part("AimPivot/KnifePivot", "Knife")
	shape([V(-3, -3), V(0, -2), V(8, -2), V(15, -2.4), V(24, -4.4), V(40, -5.6), V(58, -4.4), S(76, 0.4), V(56, 2.2), V(38, 3.2), V(20, 2.8), V(8, 2), V(0, 2.2), V(-3, 3.6), V(-5.4, 1.6), V(-4, 0), V(-5.2, -1.6)], BONE, Color("bdb4a2"), {"bulge": 2.4})
	for k in 5:
		limb([V(2 + k * 2.4, -2.4), V(3.4 + k * 2.4, 2.4)], 1.4, 1.3, CLOTH, OLD_BLOOD, {"fold": 0.0, "shadow": 0.3})
	limb([V(24, -1), V(44, -1.6), V(62, -0.8)], 0.8, 0.4, FLAT, Color("4a4036"), {"shadow": 0.0})
