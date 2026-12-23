extends "res://tools/paint/figure.gd"
## THE VEILED FOX: something small and quick in a dead man's burial clothes.
## A fox skull for a face, one ear snapped, a mourning veil behind it, and
## where a tail should be: smoke, many of them, going out one by one.

const SHROUD := Color("6e6961")
const SHROUD_DARK := Color("4a4743")
const VEIL := Color("1b1b20")
const SKULL := Color("a79e8e")
const SMOKE := Color("1e1e24")


## A tail of smoke: thick in the middle, curling thin, breaking up.
func smoke(spine: Array, wide: float, color: Color, seed_: float) -> void:
	var line: PackedVector2Array = curve(spine, false)
	var a: Array = []
	var b: Array = []
	var n: int = line.size()
	for k in range(0, n, 2):
		var t: float = float(k) / (n - 1)
		var way: Vector2 = (line[mini(k + 1, n - 1)] - line[maxi(k - 1, 0)]).normalized().orthogonal()
		var w: float = wide * (0.22 + 1.1 * pow(sin(PI * pow(t, 0.75)), 0.8)) * (1.0 if t < 0.97 else 0.1)
		a.append(V(line[k].x + way.x * w * 0.5, line[k].y + way.y * w * 0.5))
		b.append(V(line[k].x - way.x * w * 0.5, line[k].y - way.y * w * 0.5))
	b.reverse()
	shape(a + b, CLOTH, color, {"seed": seed_, "fold": 0.7, "fold_freq": 0.22, "fray": 3.2, "fray_freq": 0.22, "grain_angle": (line[n - 1] - line[0]).angle(), "ash": 0.3, "ink": 0.0, "wear": 0.0, "fibre": 0.0, "low_dark": 0.0, "shadow": 0.0, "bulge": wide * 0.5, "depth": 0.45, "stain": 0.2})


func paint() -> void:
	size = 1.12
	# The tails of smoke, fanned out behind him.
	var fan: Array = [
		["TailA", [V(-6, -28), V(-19, -34), V(-31, -52), V(-31, -72), V(-22, -90)], 7.5, 3],
		["TailB", [V(-6, -25), V(-26, -26), V(-43, -41), V(-49, -60), V(-43, -78)], 8.5, 8],
		["TailC", [V(-6, -22), V(-27, -16), V(-48, -24), V(-61, -42), V(-60, -60)], 8.5, 12],
		["TailD", [V(-6, -19), V(-26, -6), V(-48, -8), V(-65, -20), V(-72, -36)], 7.0, 21],
		["TailE", [V(-6, -16), V(-20, -2), V(-38, 1), V(-54, -2), V(-66, -11)], 5.0, 31]]
	for t in fan:
		part("Visual", t[0], Vector2(-7, -24))
		smoke(t[1], t[2], Color(SMOKE, 0.94), t[3])
		smoke(t[1].map(func(p): return V(p.x + 1.2, p.y - 1.4)), t[2] * 0.34, Color(Color("4a4a51"), 0.45), t[3] + 9.0)
	# Legs: crouched, wound in grave linen.
	part("Visual", "BackFoot")
	limb([V(-5, -24), V(-11, -15), V(-8, -4)], 6.0, 3.0, CLOTH, SHROUD_DARK, {"fold": 0.4})
	for k in 3:
		limb([V(-12 + k * 0.6, -15 + k * 3.8), V(-6.4, -13.4 + k * 3.8)], 1.2, 1.0, CLOTH, SHROUD, {"fold": 0.0, "shadow": 0.4})
	shape([S(-10.4, -4.4), V(-6, -5), V(-2, -2), S(3, 0.4), S(-3, 0.8), S(-11, 0.8)], CLOTH, COAL, {"fold": 0.0})
	part("Visual", "FrontFoot")
	limb([V(5, -24), V(12, -16), V(9, -4)], 6.2, 3.0, CLOTH, SHROUD, {"fold": 0.4})
	for k in 4:
		limb([V(6.8 + k * 0.4, -17 + k * 3.4), V(13.4 - k * 0.5, -15 + k * 3.4)], 1.2, 1.0, CLOTH, Color("8f887b"), {"fold": 0.0, "shadow": 0.6})
	shape([S(6.6, -4.4), V(11, -5), V(15, -2), S(20, 0.4), S(14, 0.8), S(6, 0.8)], CLOTH, COAL, {"fold": 0.0})
	# Burial robes, crossed the wrong way: as they dress the dead.
	part("Visual", "Body")
	# (loose ends of the hem)
	limb([V(-9, -26), V(-12, -13), V(-15.4, -1)], 4.6, 1.1, CLOTH, SHROUD, {"fold": 0.5, "shadow": 0.3})
	limb([V(8, -26), V(11.6, -15), V(16, -6)], 4.2, 1.0, CLOTH, SHROUD, {"fold": 0.5, "shadow": 0.3})
	shape([S(-8, -57), V(0, -61), V(9, -57), V(11, -47), V(8, -35), V(9, -26), S(15.4, -8), V(10.6, -13), S(8.4, -5), S(4, -15), S(1, -7), S(-3, -14), S(-7, -3), V(-9.6, -11), S(-15.4, -2.4), V(-13, -18), V(-9, -33), V(-12, -47)], CLOTH, SHROUD, {"tear": 6.0, "tear_from": 0.5, "tear_freq": 0.6, "fold": 1.4, "bulge": 5.0, "tone2": Color("2b2119"), "stain": 0.75})
	shape([S(-1, -60), V(5, -59), S(8, -54), V(4, -46), S(1, -52)], FLAT, SOOT, {"shadow": 0.0})
	for k in 3:
		limb([V(1.4 + k * 0.6, -56 + k * 3), V(6.6 - k * 0.6, -56.6 + k * 3.2)], 1.2, 0.7, BONE, PALE, {"crack": 0.0})
	limb([V(9.6, -57), V(4, -46), V(-8.6, -33)], 3.2, 2.6, CLOTH, Color("8f887b"), {"fold": 0.3, "shadow": 0.8})
	limb([V(-7, -58), V(-1, -49), V(3, -44)], 2.8, 2.0, CLOTH, SHROUD_DARK, {"fold": 0.3})
	shape([V(-12, -22), V(-7, -25), V(-3, -20), V(-5, -13), V(-10, -13)], FLAT, Color(0.13, 0.05, 0.045, 0.65), {"shadow": 0.0, "ink": 0.0, "fray": 2.5, "bulge": 5.0})
	# Bound with a rope: the knot of a coffin.
	shape([S(-10, -36), V(0, -33.6), S(9, -36.6), S(8.8, -31), V(0, -28), S(-10, -30.6)], CLOTH, VEIL, {"fold": 0.6, "fold_freq": 0.8, "grain_angle": 0.05})
	limb([V(-10, -33.4), V(0, -31), V(9, -34)], 1.6, 1.6, STRAW, Color("7d6f58"), {"grain_angle": 0.7})
	part("Visual", "KnotTail", Vector2(5, -32))
	limb([V(5, -32), V(6.6, -26), V(5.4, -17)], 1.6, 1.2, STRAW, Color("7d6f58"), {"grain_angle": 0.9})
	limb([V(5, -32), V(3, -27), V(3.4, -21)], 1.5, 1.1, STRAW, Color("6b5f4b"), {"grain_angle": 0.9})
	shape([V(3.4, -33.6), V(6.6, -33.8), V(7, -30.6), V(3.6, -30)], STRAW, Color("8a7b62"))
	# The other arm, a long empty sleeve.
	part("Visual", "BackSleeve")
	shape([S(-6, -58), V(-13, -52), V(-17, -42), S(-20, -27), S(-15.6, -30), S(-13, -24.6), S(-10.4, -31), V(-8, -44)], CLOTH, SHROUD_DARK, {"tear": 4.0, "tear_from": 0.5, "fold": 1.0})
	# The veil, from the crown of the skull down his back.
	part("Visual", "VeilBack", Vector2(-2, -84))
	shape([S(2, -88), V(-6, -86), V(-13, -75), V(-17, -60), S(-26, -40), V(-19, -46), S(-18, -36), V(-13, -48), S(-10, -40), V(-6, -55), V(0, -64), V(4, -76)], CLOTH, VEIL, {"tear": 8.0, "tear_from": 0.4, "tear_freq": 0.6, "fold": 1.2, "ash": 0.45})
	# The far ear, whole.
	part("Visual", "HeadEarFar")
	shape([S(1, -84), V(1.6, -97), S(3.4, -113), V(7, -98), S(8, -84)], BONE, PALE, {"crack": 0.3})
	shape([S(3.4, -86), V(3.6, -97), S(4, -106), V(5.8, -97), S(6.4, -86)], FLAT, SOOT, {"shadow": 0.0})
	# The skull: narrow, a long thin muzzle.
	part("Visual", "Head")
	shape([S(5, -72), V(13, -70.6), S(24.6, -70.6), V(15, -67.4), S(6, -66.4), S(3, -69.6)], BONE, Color("6d665a"), {"crack": 0.2, "ash": 0.0})
	shape([V(-3.4, -83), V(1.6, -88.4), V(8, -86.6), V(12.6, -81), V(19, -76.8), S(28.4, -73), S(27.6, -70.8), V(20, -71.2), V(13.4, -70.8), S(9, -68.6), S(4.6, -70), V(-1.6, -72), V(-4.4, -77)], BONE, SKULL, {"bulge": 4.0, "crack": 0.8, "crack_freq": 0.14, "stain": 0.5, "ash": 0.0})
	shape([S(21.6, -71.6), S(23.2, -71.6), S(22, -67.8)], BONE, SKULL, {"bulge": 0.8, "crack": 0.0, "ash": 0.0})
	for k in 5:
		limb([V(13 + k * 1.7, -71.6), V(12.9 + k * 1.7, -69.8)], 0.5, 0.4, FLAT, SOOT, {"shadow": 0.0})
	# the eye is a slit in a hollow; the nose is gone
	shape([S(3.6, -79), V(8, -81.6), S(14.6, -77), V(10, -75.4), V(6, -76)], FLAT, Color("060607"), {"shadow": 0.0, "ink": 0.0})
	shape([S(24.4, -74), S(28.2, -72.8), S(27.2, -71.8), S(24.6, -72.4)], FLAT, SOOT, {"shadow": 0.0})
	# rites painted on it, long dried
	limb([V(3, -88), V(5, -83.6), V(4.6, -81)], 1.3, 0.6, FLAT, Color("3a1614"), {"shadow": 0.0})
	limb([V(0, -87), V(1.4, -83), V(0.6, -79)], 1.1, 0.5, FLAT, Color("3a1614"), {"shadow": 0.0})
	limb([V(14, -78.8), V(19, -75.4), V(24, -73.8)], 1.0, 0.4, FLAT, Color("3a1614"), {"shadow": 0.0})
	# The near ear: long, notched, its point snapped off.
	part("Visual", "HeadEar")
	shape([S(-4, -82), V(-7, -95), S(-9, -109), S(-6.6, -106.6), S(-5, -111), V(-0.6, -97), S(3.4, -85.6)], BONE, SKULL, {"crack": 0.6, "ash": 0.0})
	shape([S(-2.2, -85), V(-4.6, -95), S(-5.6, -103), V(-2, -95), S(1, -87)], FLAT, Color("171011"), {"shadow": 0.0})
	# Sheer black gauze over the skull; only the muzzle comes out of it.
	part("Visual", "VeilSheer")
	shape([S(-5, -84), V(0, -89), V(7, -88.4), V(12, -83), S(15, -78), V(14, -70), S(16.4, -60), S(11.6, -63), S(9, -57), V(4, -62), S(-3, -56), V(-7, -68)], CLOTH, Color(0.05, 0.05, 0.06, 0.68), {"fold": 1.0, "ink": 0.0, "shadow": 0.0, "ash": 0.2, "tear": 3.0, "tear_from": 0.6})
	limb([V(-5, -84), V(1, -87.4), V(8, -85.4), V(13.6, -80)], 1.5, 0.9, CLOTH, VEIL, {"fold": 0.0, "shadow": 0.2})
	part("Visual", "EyeEmber")
	shape([S(8, -78), V(9.8, -78.6), S(11.8, -77.1), V(9.8, -77.1)], EMBER, Color("d8722c"), {"bulge": 0.8, "fray": 0.1})
	# The veil across the brow, and at the throat.
	part("Visual", "Veil")
	shape([S(-7, -72), V(-3, -68), V(4, -65.4), V(9.6, -62), S(12.4, -53), S(8.4, -56), S(6, -49.6), S(1, -55), S(-5, -48), V(-8.6, -55), S(-14, -52), V(-10.6, -64)], CLOTH, VEIL, {"tear": 3.0, "tear_from": 0.5, "fold": 1.2, "ash": 0.5})
	# A paper seal tied to the ear, for the dead to be quiet.
	part("Visual", "HeadPaper", Vector2(-5, -86))
	shape([S(-8.4, -87), S(-3.8, -86.6), S(-5, -70), V(-7.6, -71.6), S(-10.6, -69)], CLOTH, PALE, {"fold": 0.2, "bulge": 1.0, "low_dark": 0.2})
	limb([V(-6.4, -84.6), V(-7.6, -74)], 1.1, 0.7, FLAT, OLD_BLOOD, {"shadow": 0.0})
	# His hand and the long knife.
	part("AimPivot/WeaponPivot", "Dagger")
	shape([V(-13, 1), V(-10, -2.4), V(-4, -2.6), S(1, -2.4), S(1, 2.6), V(-5, 4), V(-11, 3.6)], CLOTH, SHROUD_DARK, {"fold": 0.6, "bulge": 3.0, "grain_angle": 0.0})
	limb([V(-1, 0), V(12, 0)], 3.4, 3.2, LEATHER, COAL)
	for k in 4:
		limb([V(1.4 + k * 2.6, -1.8), V(2.8 + k * 2.6, 1.8)], 0.8, 0.8, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2})
	shape([V(1.6, -2.8), V(6, -3.2), V(7.6, 0), V(6, 3), V(1.6, 2.8)], FLESH, Color("5a544d"), {"bulge": 2.4, "ash": 0.0})
	shape([S(11, -4.6), S(14.2, -5.4), S(14.6, 4.6), S(11.6, 5.4)], IRON, RUST.lightened(0.2), {"bulge": 1.2})
	shape([S(14, -2.4), V(34, -4.0), V(54, -4.6), V(74, -3.4), S(90.4, 1.2), V(74, 2.0), S(62, 2.6), S(60.4, 1.2), S(58.6, 2.8), V(36, 2.6), S(14, 2.4)], STEEL, Color("9a9fa4"), {"bulge": 2.0, "fray": 0.25, "stain": 0.5})
	limb([V(17, -0.9), V(46, -1.8), V(68, -1.2)], 0.6, 0.3, FLAT, SOOT, {"shadow": 0.0})
