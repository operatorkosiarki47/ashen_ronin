extends "res://tools/paint/figure.gd"
## THE FROST WIDOW: a bride buried in the wrong dress. Mourning veil to the
## ground, a crown of icicles, a black dead bouquet, frozen mid-funeral.

const AIM := Vector2(0, -54)
const ICE := {"bulge": 1.6, "depth": 1.0, "fray": 0.2, "fray_freq": 0.8, "dent": 0.2, "crack": 0.0, "stain": 0.25, "wear": 0.9, "gloss": 0.7, "ash": 0.0, "low_dark": 0.0, "ink": 0.4}
const FROST := Color("93a2ad")
const GOWN := Color("787f87")
const MOURN := Color("26282f")
const DEAD := Color("9aa0a3")


func paint() -> void:
	size = 1.07
	# The mourning veil: her whole back is one long black fall of cloth.
	part("Visual", "TrainVeil", Vector2(0, -100))
	shape([V(-3, -104), V(4, -104), V(9, -96), V(9, -78), V(8, -50), V(10, -24), S(12, -6), S(-4, -1), S(-16, 2), S(-34, 1), V(-30, -14), V(-22, -36), V(-16, -62), V(-11, -88)], CLOTH, MOURN, {"tear": 10.0, "tear_from": 0.6, "tear_freq": 0.4, "fold": 1.7, "fold_freq": 0.22, "ash": 0.45})
	limb([V(-8, -92), V(-14, -64), V(-20, -38), V(-29, -12)], 1.6, 1.0, CLOTH, Color("484c55"), {"fold": 0.0, "fray": 1.2})
	limb([V(-3, -90), V(-8, -60), V(-13, -34), V(-19, -8)], 1.2, 0.8, CLOTH, Color("3b3e47"), {"fold": 0.0, "fray": 1.0})
	part("Visual", "Train")
	shape([V(-5, -44), V(2, -40), V(-2, -16), S(-4, 0), S(-14, 3), S(-38, 3), S(-30, -3), V(-20, -10), V(-11, -26)], CLOTH, Color("565c64"), {"tear": 5.0, "tear_from": 0.6, "tear_freq": 0.5, "fold": 1.5, "ash": 0.4})
	for i in [[-34, 1, 5.0, 2.0, 1.2], [-27, 0, 7.0, 2.4, 1.35], [-20, 0, 5.0, 2.0, 1.5]]:
		_ice(i[0], i[1] - 3.0, i[2], i[3], i[4])
	# The gown.
	part("Visual", "Body")
	shape([V(-6, -73), V(0, -76), V(6, -74), V(8, -65), V(5.6, -54), V(5, -47), V(8.4, -34), V(13, -18), S(16.6, -5), S(12, -7), S(8, -5), S(3, -8), S(-1, -5.4), S(-7, -7.5), S(-11, -5), S(-16.6, -5.6), V(-12.4, -22), V(-7, -38), V(-5, -48), V(-7, -58), V(-8.2, -67)], CLOTH, GOWN, {"tear": 4.0, "tear_from": 0.75, "tear_freq": 0.6, "fold": 1.7, "fold_freq": 0.34, "low_dark": 0.4})
	shape([V(-1, -45), V(3, -45), V(6, -28), S(9.6, -7), S(5, -10), S(2, -7), V(0, -26)], CLOTH, Color("3a3e46"), {"fold": 1.2, "tear": 3.0, "ash": 0.1})
	shape([V(3, -46), V(5.4, -45), V(9.6, -30), V(14, -15), S(15.4, -7), S(11.4, -9), V(8, -26)], CLOTH, Color("969da4"), {"fold": 1.0, "tear": 3.0})
	shape([V(-5, -46), V(-2, -45), V(-5, -28), S(-7, -9), S(-11, -7.4), V(-9.4, -26)], CLOTH, Color("8b9299"), {"fold": 1.2, "tear": 3.0})
	# Black stays, laced too tight, over ribs.
	shape([S(-7.4, -66), V(-3, -64), V(0, -61.6), V(4, -64.4), S(7.6, -67), V(6, -56), V(5, -46.6), S(0, -43), V(-5, -46.4), V(-6.6, -56)], LEATHER, Color("25272d"), {"gloss": 0.2, "bulge": 3.0})
	for y in [-60.0, -57.0, -54.0, -51.0, -48.0]:
		limb([V(-1.0, y - 1.3), V(3.2, y + 0.9)], 0.7, 0.7, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2, "ash": 0.0})
		limb([V(3.2, y - 1.3), V(-1.0, y + 0.9)], 0.7, 0.7, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2, "ash": 0.0})
	shape([S(-7.2, -47.4), V(0, -44.8), S(6.4, -47.6), S(6.8, -44.8), V(0, -41.8), S(-7.4, -44.4)], CLOTH, Color("4b4f57"), {"fold": 0.3})
	# A dead woman's collarbones.
	shape([V(-6, -73), V(0, -76), V(6, -74), V(7, -68), V(3.6, -65), V(0, -62.6), V(-3, -65), V(-6.8, -67)], FLESH, DEAD, {"ash": 0.0, "bulge": 2.0})
	limb([V(-5.4, -71), V(-1, -70), V(0.6, -68.6)], 0.8, 0.5, FLAT, Color("4b5158"), {"shadow": 0.0})
	limb([V(6, -72), V(2.6, -70.6), V(1.4, -68.6)], 0.8, 0.5, FLAT, Color("4b5158"), {"shadow": 0.0})
	# Ice along the hem.
	part("Visual", "HemIce")
	for i in [[-15.4, -9, 11.0, 2.6, 1.75], [-13, -9, 5.0, 1.8, 1.65], [-7.4, -10, 8.0, 2.2, 1.62], [-5.6, -10, 13.0, 2.6, 1.6], [2.4, -11, 6.0, 1.8, 1.5], [4.8, -11, 12.0, 2.6, 1.52], [12.6, -10, 6.0, 1.8, 1.46], [14.6, -9.5, 11.0, 2.4, 1.36]]:
		_ice(i[0], i[1], i[2], i[3], i[4])
	# A torn sleeve and the arm that holds the flowers.
	part("Visual", "TatterSleeve")
	shape([V(4, -73), V(8, -72), V(11, -64), V(13, -56), S(15, -45), S(12, -48), S(10, -42), S(8, -50), V(6, -60)], CLOTH, Color("6a7078"), {"tear": 5.0, "tear_from": 0.5, "fold": 1.2})
	part("Visual", "Bouquet")
	for s in [[8, -58, 3, -46], [9, -58, 6.4, -44], [10, -58, 9.4, -46]]:
		limb([V(s[0], s[1]), V(s[2], s[3])], 1.0, 0.6, WOOD, Color("3f3a35"))
	for r in [[7.4, -64.5, 3.0], [11.6, -66.6, 3.2], [15.0, -63.0, 2.7], [11.0, -61.4, 3.2]]:
		shape(oval(r[0], r[1], r[2], r[2] * 0.86, 0.4), CLOTH, Color("3b1a1f"), {"fold": 0.6, "fold_freq": 0.9, "bulge": 2.0, "ash": 0.35, "fray": 0.9})
		limb([V(r[0] - r[2] * 0.5, r[1] - 0.4), V(r[0], r[1] + r[2] * 0.4), V(r[0] + r[2] * 0.55, r[1] - 0.6)], 0.6, 0.4, FLAT, Color("130a0c"), {"shadow": 0.0})
	limb([V(16.4, -61), V(19.4, -58), V(19.0, -54)], 0.8, 0.4, WOOD, Color("3f3a35"))
	limb([V(6, -71.4), V(10.6, -64), V(12.4, -57)], 3.2, 2.2, FLESH, Color("7f868a"), {"ash": 0.0})
	limb([V(12.6, -56.6), V(8, -56), V(4.4, -57.4)], 2.4, 1.8, FLESH, DEAD, {"ash": 0.0})
	for f in [[5.4, -58.6], [6.6, -57.2], [7.6, -55.8]]:
		limb([V(f[0] + 2.4, f[1] + 0.6), V(f[0] - 0.8, f[1])], 1.0, 0.7, FLESH, Color("aab0b2"), {"ash": 0.0})
	# The face under the veil.
	part("Visual", "Head")
	limb([V(0, -74), V(1.4, -84)], 4.4, 3.6, FLESH, Color("747b80"), {"ash": 0.0})
	shape([V(-2.6, -91), V(-1.4, -96.4), V(2.6, -98.4), V(6.6, -96), V(7.6, -92), S(8.8, -88.8), S(7.4, -87.4), V(6.8, -83), V(4.6, -80.4), V(1.6, -82), V(-0.8, -86)], FLESH, Color("bfc3c1"), {"ash": 0.0, "bulge": 3.0})
	shape([V(2.6, -87), V(5, -86.4), V(4.4, -82.6), V(2.2, -83.6)], FLAT, Color("5b6266"), {"shadow": 0.0})   # sunken cheek
	shape([V(3.0, -92), S(5.4, -93.6), S(7.6, -92.2), V(6.8, -89.8), V(4.6, -89)], FLAT, Color("0c0d10"), {"shadow": 0.0})
	limb([V(5.6, -89.6), V(5.8, -86), V(5.4, -81.4)], 1.1, 0.5, FLAT, Color("15171b"), {"shadow": 0.0})   # what she wept froze black
	limb([V(5.6, -84.6), V(8.0, -84.9)], 0.8, 0.5, FLAT, Color("15171b"), {"shadow": 0.0})
	limb([V(-2.0, -95), V(-4.6, -86), V(-6, -75), V(-5, -64)], 4.6, 1.4, STRAW, Color("565a60"), {"ash": 0.0})
	limb([V(0.4, -97.4), V(0.2, -90), V(-1.6, -80), V(-1, -70)], 1.8, 0.8, STRAW, Color("6a6e73"), {"ash": 0.0})
	part("Visual", "EyeGlow")
	shape(oval(5.9, -91.2, 0.75, 0.6), EMBER, Color("cfe2ec"), {"tone2": Color("3f5563"), "bulge": 0.6})
	part("Visual", "Veil")
	shape([V(-7, -95), V(-3, -101.6), V(3, -103), V(9, -99), V(11.4, -91), V(12, -82), V(13.4, -74), S(14.6, -66), S(11.4, -69), S(9.6, -62), S(6.4, -68), S(3, -61), S(-1, -68), S(-10, -58), V(-10.6, -76), V(-9.4, -88)], FLAT, Color(0.1, 0.105, 0.13, 0.34), {"tear": 2.0, "tear_from": 0.8, "shadow": 0.1, "stain": 0.0, "ink": 0.0})
	for k in 4:   # its folds
		limb([V(1.0 + k * 2.6, -101.0 + k), V(2.4 + k * 2.6, -84.0), V(1.4 + k * 3.0, -66.0)], 0.9, 1.3, FLAT, Color(0.06, 0.06, 0.08, 0.4), {"shadow": 0.0})
	limb([V(8.6, -98), V(11.2, -90), V(12, -81), V(13.8, -70)], 1.5, 1.0, CLOTH, Color("5e636c"), {"fold": 0.0, "fray": 0.9, "shadow": 0.1})
	limb([V(14.4, -67), V(10, -64.6), V(5.6, -66), V(1, -63.6)], 1.2, 1.0, CLOTH, Color(0.36, 0.38, 0.42, 0.8), {"fold": 0.0, "fray": 1.3, "shadow": 0.1})
	shape([V(-7.6, -94), V(-4, -101.4), V(2, -102.8), V(0, -98), V(-2.6, -90), V(-4, -80), V(-4.6, -70), S(-8.4, -58), V(-10.4, -76)], CLOTH, MOURN, {"fold": 1.3, "ash": 0.4})
	# The crown: what froze when they lowered her.
	part("Visual", "Crown")
	for i in [[-7.2, -97.6, 16.0, 2.8, -2.62], [-5.4, -99.8, 9.0, 2.2, -2.3], [-3.6, -100.8, 20.0, 3.2, -1.98], [-1.0, -101.8, 11.0, 2.4, -1.75], [1.0, -102.2, 25.0, 3.6, -1.6], [3.6, -102, 12.0, 2.4, -1.3], [5.8, -101, 15.0, 3.0, -1.1], [8.4, -99.2, 7.0, 2.4, -0.75]]:
		_ice(i[0], i[1], i[2], i[3], i[4])
	limb([V(-8, -96.6), V(-3, -100), V(2, -101.2), V(6.4, -99.8), V(10, -96.4)], 2.4, 2.0, IRON, Color("3b3e44"), {"gloss": 0.5})
	for t in [[-5, -99, -7, -102], [0, -101, 0.6, -104.6], [5, -100.4, 7.4, -103.4]]:
		limb([V(t[0], t[1]), V(t[2], t[3])], 1.2, 0.2, IRON, Color("5a5e64"))
	# Her armour: a coffin of ice (only while it holds).
	part("Visual", "IceShell")
	for s in [[-20, 2, -33, -44, 9.0], [-13, 3, -25, -82, 11.0], [-3, 3, -9, -116, 12.0], [10, 3, 19, -98, 12.0], [18, 3, 32, -58, 10.0], [4, 4, 6, -64, 11.0], [-26, 2, -42, -20, 7.0], [25, 3, 40, -24, 7.0]]:
		_crystal(Vector2(s[0], s[1]), Vector2(s[2], s[3]), s[4])
	# The spear: a funeral cross on a pole, ice where the point was.
	part("AimPivot/SpearPivot", "Blade")
	limb([V(82, 1), V(80, 7), V(84, 12), V(81, 19)], 3.0, 1.2, CLOTH, MOURN, {"fold": 0.5, "ash": 0.0})
	limb([V(-34, 0), V(40, 0.4), V(112, 0)], 2.7, 2.9, IRON, Color("4c5157"), {"ash": 0.0, "bulge": 1.3})
	limb([V(-36, 0), V(-30, 0)], 4.2, 3.4, IRON, Color("6b7076"), {"ash": 0.0})
	for x in [-20.0, 24.0, 30.0, 58.0, 84.0]:
		limb([V(x, -1.8), V(x + 3, 1.8)], 1.8, 1.8, CLOTH, MOURN, {"fold": 0.0, "ash": 0.0})
	limb([V(97, -10), V(98, 0), V(97, 7)], 3.0, 2.4, IRON, Color("5b6066"), {"ash": 0.0})
	limb([V(94.6, -10.6), V(99.6, -10.4)], 2.2, 1.6, IRON, Color("6b7076"), {"ash": 0.0})
	shape([S(101, -2), S(107, -7.4), S(113, -4.4), S(126, -4), S(150, 0), S(128, 3), S(117, 6.4), S(112, 3.4), S(105, 7.6), S(102, 2)], ICE, Color("9fb1bc"), {"bevel_blade": 1.0, "bulge": 3.2, "ink": 0.3})
	limb([V(104, 0.4), V(124, -0.4), V(143, 0)], 1.2, 0.4, ICE, Color("d3dfe5"), {"shadow": 0.0})
	for i in [[90, 1, 7.0, 1.8, 1.75], [103, 3, 6.0, 1.8, 1.9]]:
		_ice(i[0], i[1], i[2], i[3], i[4])
	part("AimPivot/SpearPivot", "Hand")
	shape([V(4, -2.6), V(8, -3.6), V(12.6, -2.8), V(13, 2.4), V(9, 3.6), V(4.6, 2.8)], FLESH, Color("868d91"), {"ash": 0.0, "bulge": 2.0})
	for x in [6.4, 8.6, 10.8]:
		limb([V(x, -3.2), V(x + 0.4, 3)], 0.6, 0.5, FLAT, Color("3b4046"), {"shadow": 0.0})


## An icicle from (x, y), `long` in the direction `a`.
func _ice(x: float, y: float, long: float, wide: float, a: float) -> void:
	var d := Vector2.from_angle(a)
	limb([V(x, y), V(x + d.x * long * 0.5 + d.y * 0.4, y + d.y * long * 0.5), V(x + d.x * long, y + d.y * long)], wide, 0.2, ICE, FROST, {"shadow": 0.3})


## A plate of clear ice from the ground up.
func _crystal(foot: Vector2, top: Vector2, wide: float) -> void:
	var up: Vector2 = top - foot
	var side: Vector2 = up.normalized().orthogonal() * wide * 0.5
	var at := func(t: float, s: float) -> Vector3:
		var p: Vector2 = foot + up * t + side * s
		return S(p.x, p.y)
	shape([at.call(0.0, -0.6), at.call(0.32, -1.1), at.call(0.74, -0.62), at.call(1.0, 0.1), at.call(0.7, 0.72), at.call(0.36, 1.05), at.call(0.0, 0.5)], ICE, Color(0.5, 0.6, 0.68, 0.26), {"bulge": 4.0, "crack": 0.8, "crack_freq": 0.07, "ink": 0.0, "shadow": 0.0})
	shape([at.call(0.02, 0.0), at.call(0.34, -0.15), at.call(1.0, 0.1), at.call(0.7, 0.72), at.call(0.36, 1.05)], ICE, Color(0.72, 0.82, 0.88, 0.26), {"ink": 0.0, "shadow": 0.0})
	limb([at.call(0.02, -0.55), at.call(0.32, -1.05), at.call(0.74, -0.58), at.call(1.0, 0.1)], 1.0, 0.5, ICE, Color(0.86, 0.93, 0.97, 0.8), {"shadow": 0.0})
