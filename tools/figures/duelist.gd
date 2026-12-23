extends "res://tools/paint/figure.gd"
## THE MIRROR DUELIST: a courtier rotted inside his court coat. A great ruff
## like a plate with a cracked china face served on it, half of the face gone
## and nothing behind it. His sword is a looking glass, broken and bound again.

const COAT := Color("3a343c")
const COAT_DARK := Color("222026")
const LACE := Color("857d70")
const CHINA := Color("aaa498")
const BRAID := Color("4b4439")
const GLASS := Color("a9b6c0")


func paint() -> void:
	size = 1.1
	# Coat tails: three long rotten points standing off behind him.
	part("Visual", "Coattail", Vector2(-6, -42))
	shape([S(-2, -46), V(-10, -42), V(-19, -29), V(-29, -14), S(-43, -3), V(-32, -5), S(-30, 0), V(-22, -9), S(-19, 2), V(-12, -12), S(-7, -4), V(-3, -22)], CLOTH, COAT_DARK, {"tear": 5.0, "tear_from": 0.4, "fold": 1.2})
	shape([S(-4, -44), V(-12, -36), V(-19, -22), S(-29, -7), V(-20, -11), S(-17, -3), V(-10, -17), V(-5, -30)], CLOTH, COAT, {"tear": 5.0, "tear_from": 0.45, "fold": 1.1, "shadow": 0.8})
	limb([V(-8, -40), V(-17, -23), V(-28, -8.5)], 1.5, 0.7, CLOTH, BRAID, {"fold": 0.0, "shadow": 0.3})
	# Stockings and heeled shoes, standing like a dancer.
	part("Visual", "BackFoot")
	limb([V(-5, -28), V(-7.6, -15), V(-7, -4)], 5.6, 2.7, CLOTH, Color("6f6a62"), {"fold": 0.3})
	shape([S(-10, -6), V(-6, -6.6), V(-2, -3), S(4, -0.6), S(4, 0.8), S(-3, 0.6), S(-7, -2.4), S(-8.4, 1), S(-10, 1)], LEATHER, SOOT, {"gloss": 0.3})
	part("Visual", "FrontFoot")
	limb([V(5, -28), V(8.6, -16), V(6.6, -4)], 5.8, 2.7, CLOTH, LACE, {"fold": 0.3, "stain": 0.9})
	limb([V(4.6, -19.6), V(10.4, -18.4)], 1.6, 1.4, CLOTH, BLOOD, {"fold": 0.0})
	shape([S(3.4, -6), V(8, -6.8), V(12, -3.2), S(19, -0.8), S(18.6, 0.8), S(11, 0.6), S(6.6, -2.4), S(5.4, 1), S(3.6, 1)], LEATHER, COAL, {"gloss": 0.35})
	shape([S(7.6, -6.8), S(11.4, -7.4), S(11.8, -3.8), S(8.2, -3.6)], IRON, BONES)
	# The court coat: wasp waist, skirts in rags.
	part("Visual", "Body")
	# (loose ends of the hem)
	limb([V(-9, -26), V(-12, -13), V(-16.6, -1)], 4.6, 1.1, CLOTH, COAT, {"fold": 0.5, "shadow": 0.3})
	limb([V(8, -26), V(11.6, -15), V(17, -6)], 4.2, 1.0, CLOTH, COAT, {"fold": 0.5, "shadow": 0.3})
	shape([S(-7, -67), V(0, -70), V(8, -67), V(12, -58), V(8, -47), V(5.6, -39), V(9, -28), S(16.4, -9), V(11, -12), S(8, -6), V(4, -17), S(0, -8), V(-4, -15), S(-9, -4), V(-10, -12), S(-15.6, -3), V(-13, -22), V(-7, -39), V(-10, -52), V(-11, -61)], CLOTH, COAT, {"tear": 5.0, "tear_from": 0.6, "tear_freq": 0.6, "fold": 1.2, "bulge": 5.0, "tone2": Color("1c1613")})
	# waistcoat gone, ribs and dried blood under the jabot
	shape([S(0, -67), V(6.6, -65), V(8.6, -57), V(5, -46), S(3.6, -39), V(1.4, -47), V(-1, -58)], CLOTH, Color("4c4038"), {"fold": 0.4, "stain": 0.9})
	for k in 4:
		shape(oval(2.6 + k * 0.5, -53 + k * 4.2, 0.9, 0.9), IRON, BONES, {"bulge": 0.9})
	shape([S(-1, -68), V(5, -67), S(9, -61), S(6.4, -60.6), S(7.4, -53), S(4.6, -55), S(3.2, -48), S(1.2, -55), S(-1.4, -58)], CLOTH, LACE, {"fold": 0.9, "fold_freq": 0.7, "fray": 1.0})
	shape([S(2, -60), V(4.6, -58), S(4.6, -49.5), S(3, -53)], FLAT, OLD_BLOOD, {"shadow": 0.0, "ink": 0.0})
	# braid down the open edges, buttons hanging by a thread
	limb([V(-3, -66), V(-0.4, -52), V(1.6, -40), V(1, -28), V(-1.6, -13)], 1.9, 1.2, CLOTH, BRAID, {"fold": 0.0, "shadow": 0.5})
	limb([V(9.4, -62), V(7.2, -48), V(5.6, -39), V(9, -26), V(13.6, -12)], 1.7, 1.0, CLOTH, BRAID, {"fold": 0.0, "shadow": 0.4})
	for k in 4:
		limb([V(-8.6 + k * 1.0, -57 + k * 5), V(-3 + k * 0.9, -56 + k * 5)], 1.0, 0.8, CLOTH, BRAID, {"fold": 0.0, "shadow": 0.3})
	shape([S(-7.6, -41), V(-1, -39), S(6, -41), S(6.2, -37), V(0, -34.6), S(-8, -36.4)], CLOTH, BLOOD, {"fold": 0.8, "fold_freq": 0.7, "grain_angle": 0.05})
	part("Visual", "SashEnd", Vector2(-5, -38))
	shape([S(-7, -39), S(-3, -38), V(-3.4, -27), S(-5, -15), S(-6.6, -19), S(-9.4, -13), V(-8.4, -27)], CLOTH, Color("3d1214"), {"tear": 3.0, "fold": 0.7})
	# The arm behind his back, as fencers stand; the cuff is empty lace.
	part("Visual", "BackSleeve")
	limb([V(-7, -62), V(-15, -53), V(-16.5, -45), V(-10, -40)], 7.4, 4.8, CLOTH, Color("443d46"), {"fold": 0.8, "bulge": 3.4})
	shape([S(-13, -45), S(-7.6, -44.6), S(-3.6, -39), S(-6.4, -39.4), S(-7, -34.6), S(-9.6, -37.6), S(-12, -35), S(-12.6, -39)], CLOTH, LACE, {"fold": 0.7, "fold_freq": 0.8})
	# Behind his head, like a saint's glory: the frame of the great mirror he
	# looked into, a few teeth of glass still in it, a piece of the ring gone.
	part("Visual", "CrownMirror", Vector2(1, -80))
	for s in [[-150, 21, 13.0, 6.0], [-124, 21, 9.0, 5.0], [-98, 21, 12.0, 6.4], [-70, 21, 8.0, 5.0], [-176, 21, 9.0, 5.0], [-46, 21, 11.0, 5.0], [156, 21, 7.0, 4.4]]:
		var out: Vector2 = Vector2.from_angle(deg_to_rad(s[0]))
		var at: Vector2 = Vector2(0, -86) + out * s[1]
		var side: Vector2 = out.orthogonal() * s[3]
		var tip: Vector2 = at - out * s[2] + side * 0.3
		shape([S(at.x + side.x, at.y + side.y), S(tip.x, tip.y), S(at.x - side.x, at.y - side.y)], STEEL, GLASS.darkened(0.3), {"bulge": 1.4, "gloss": 0.7, "stain": 0.5, "grain_angle": out.angle()})
	var ring: Array = []
	for k in 21:
		var a: float = deg_to_rad(150.0 + k * 11.6)
		ring.append(V(cos(a) * 20.6, -86 + sin(a) * 21.6))
	limb(ring, 3.6, 2.6, IRON, BRAID, {"fray": 0.8, "bulge": 1.6, "gloss": 0.3})
	for a in [-172, -146, -119, -90, -62, -38]:
		var o: Vector2 = Vector2.from_angle(deg_to_rad(a))
		var long: float = [5.0, 9.0, 6.0, 13.0, 7.0, 4.0][[-172, -146, -119, -90, -62, -38].find(a)]
		shape(moved([S(-1, -2.2), V(long * 0.4, -1.3), S(long, 0.2), V(long * 0.4, 1.4), S(-1, 2.2)], Vector2(o.x * 21.4, -86 + o.y * 22.4), deg_to_rad(a)), IRON, BRAID, {"bulge": 1.0})
	# Mirror splinters grown through the shoulder.
	part("Visual", "PauldronShards")
	for s in [[-11, -61, -118, 21, 5.0], [-8, -64, -101, 17, 4.4], [-13, -57, -141, 19, 5.0], [-14, -52, -163, 13, 4.0]]:
		_splinter(s[0], s[1], s[2], s[3], s[4])
	# The ruff.
	part("Visual", "HeadRuff")
	shape([S(-17, -72.5), V(-9, -76), V(2, -77.4), V(12, -76), S(19, -72), S(17.6, -69.6), V(9, -66.4), V(1, -65.4), V(-8, -66.6), S(-16, -69.4)], CLOTH, LACE, {"fold": 0.0, "stain": 0.9, "tone2": Color("3a2f26"), "bulge": 3.0, "fray": 1.1, "fray_freq": 0.7})
	for k in 12:
		var x: float = -14.6 + k * 2.8
		limb([V(x * 0.55 + 0.6, -73.4), V(x, -69.8 + absf(x) * -0.05), V(x * 1.03, -67.2 + absf(x - 1.0) * -0.13)], 0.7, 1.5, FLAT, Color("2c2824"), {"shadow": 0.0})
	shape([S(10, -70), S(12, -65), S(14.4, -58), S(15, -65), S(16, -69)], CLOTH, LACE.darkened(0.2), {"fold": 0.3})
	shape([V(3, -71), V(8, -71.6), S(9.4, -67), S(6, -65.8), S(3.6, -67)], FLAT, OLD_BLOOD, {"shadow": 0.0, "ink": 0.0})
	# The face: china. The back of it is missing, and so is he.
	part("Visual", "Head")
	shape([V(-4, -90), V(2, -93), V(8, -91), V(9.4, -82), V(7, -73), V(1, -71.6), V(-4, -76), V(-5.6, -83)], FLESH, SOOT, {"ash": 0.0})
	part("Visual", "Mask")
	shape([S(-0.6, -92), V(5, -93.4), V(10.2, -90), V(11.4, -84.6), S(14.2, -80.8), S(12.2, -79.6), V(12, -76), V(9, -71.4), V(5.4, -71.6), S(3.4, -75.4), S(5, -78.2), S(1.4, -80), S(2.6, -84.4), S(-1.4, -87)], BONE, CHINA, {"bulge": 3.6, "crack": 0.0, "dent": 0.0, "gloss": 0.35, "stain": 0.25, "ash": 0.0})
	shape([S(5.4, -86.2), V(8.4, -87), S(11, -85), V(8.6, -83.2)], FLAT, Color("060607"), {"shadow": 0.0, "ink": 0.0})
	limb([V(7.6, -83.2), V(7, -79), V(7.8, -74.4)], 1.1, 0.4, FLAT, Color("3a1212"), {"shadow": 0.0})
	limb([V(9.6, -75.6), V(11.8, -76.4)], 0.9, 0.6, FLAT, Color("3a1212"), {"shadow": 0.0})
	limb([V(4, -93), V(5.6, -89.6), V(4, -87.4)], 0.55, 0.4, FLAT, SOOT, {"shadow": 0.0})
	limb([V(10.6, -88), V(8.8, -90), V(9.4, -92)], 0.5, 0.35, FLAT, SOOT, {"shadow": 0.0})
	limb([V(2.6, -80), V(6, -80.6), V(7.4, -78)], 0.5, 0.35, FLAT, SOOT, {"shadow": 0.0})
	part("Visual", "EyeGlint")
	shape(oval(8.7, -85, 1.1, 0.8), EMBER, Color("b7cbd8"), {"tone2": Color("4c5a66")})
	# Dead hair, combed for a ball nobody came to.
	part("Visual", "HeadHair")
	shape([S(9, -91.6), V(4, -96.4), V(-5, -95), V(-10, -88), V(-11, -78), V(-14, -66), S(-21, -50), V(-14.6, -55), S(-14, -44), V(-9, -56), S(-6, -50), V(-2, -64), S(2.4, -58), V(2.2, -70), V(1.4, -78), V(1.4, -85), V(4, -90)], CLOTH, Color("29272b"), {"fibre": 1.3, "fibre_freq": 1.3, "fold": 0.7, "grain_angle": 1.75, "tear": 3.0, "ash": 0.5})
	limb([V(5, -92.6), V(-1, -90), V(-4.6, -80), V(-6, -66), V(-10, -53)], 1.1, 0.5, CLOTH, GREY, {"fold": 0.0, "shadow": 0.4})
	limb([V(3, -94.6), V(-5, -91), V(-8.6, -80), V(-11, -65), V(-16, -53)], 1.0, 0.4, CLOTH, PALE, {"fold": 0.0, "shadow": 0.3})
	shape([S(-12, -73), S(-7.6, -75), S(-4.4, -72), S(-8, -71), S(-9.6, -63), S(-11, -70), S(-15, -67)], CLOTH, OLD_BLOOD, {"fold": 0.3})

	# The hand and its lace.
	# The sword: the frame of a hand mirror for a hilt, its glass for a blade.
	part("AimPivot/WeaponPivot", "Blade")
	shape([V(-13, 1), V(-10, -2.6), V(-4, -3.2), S(1, -3.4), S(1, 3.4), V(-5, 4.6), V(-11, 4)], CLOTH, Color("443d46"), {"fold": 0.6, "bulge": 3.2, "grain_angle": 0.0})
	shape([S(-4, -3.6), S(1.4, -4.6), S(0.4, -2.4), S(3.4, -1.2), S(1, 0.6), S(3.6, 3), S(0.4, 3.6), S(0, 6), S(-3.4, 4.6), S(-4.6, 3)], CLOTH, LACE, {"fold": 0.6, "fold_freq": 0.8})
	limb([V(0, 0), V(11, 0)], 2.8, 2.6, IRON, BRAID, {"gloss": 0.5})
	shape(oval(15, 0, 6.2, 8.6), IRON, BRAID, {"bulge": 1.6, "gloss": 0.5, "fray": 0.5})
	cut(oval(15, 0, 3.6, 5.8))
	shape([S(12, -4.6), S(17, -5), S(18.6, 1), S(13.4, 4.6), S(11.6, 1)], STEEL, GLASS, {"bulge": 1.2, "gloss": 0.8})
	for s in [-1.0, 1.0]:
		shape([S(14, s * 8), S(18, s * 7.6), S(23, s * 12.4), S(16.4, s * 11)], IRON, BRAID)
	limb([V(19, 0), V(60, 0.2), V(112, 0)], 2.0, 1.0, IRON, COAL)
	# one long blade of leaded glass, its panes knocked out of line
	var cold: Array = [Color("8f9ca6"), Color("59646f"), Color("b4c0c8"), Color("6f7d8a"), Color("a3b0ba"), Color("4f5963"), Color("b9c4cb"), Color("7c8a96")]
	var x: float = 20.0
	for k in 7:
		var wide: float = lerpf(4.3, 2.2, k / 6.0)
		var y: float = [0.0, 0.15, 0.0, -0.2, 0.1, 0.0, 0.1, 0.0][k]
		var nick: float = [0.0, 0.0, 0.34, 0.0, 0.0, 0.5, 0.0, 0.0][k]
		shape([S(x, y - wide * 0.96), S(x + 12.6, y - wide * (0.93 - nick)), S(x + 16.4, y + wide * 0.93), S(x + 3.8, y + wide * 0.96)], STEEL, cold[k], {"bulge": 1.5, "gloss": 0.9, "stain": 0.12, "fray": 0.06, "shadow": 0.5, "ink": 0.7})
		x += 12.4
	shape([S(105, -2.3), S(114, -1.9), S(124.6, 0.6), S(110, 2.2)], STEEL, Color("b9c4cb"), {"bulge": 1.2, "gloss": 0.9})
	for y in [24.0, 45.6, 70.6]:
		limb([V(y, -4.2 + y * 0.02), V(y + 1.6, 4.2 - y * 0.02)], 1.2, 1.2, CLOTH, Color("30191a"), {"fold": 0.0})



## A shard of mirror standing up from (x, y).
func _splinter(x: float, y: float, turn: float, long: float, wide: float) -> void:
	var a: float = deg_to_rad(turn)
	shape(moved([S(-3, -wide * 0.4), S(long * 0.4, -wide * 0.5), S(long, 0), S(long * 0.55, wide * 0.4), S(-3, wide * 0.45)], Vector2(x, y), a), STEEL, GLASS.darkened(0.15), {"bulge": 1.8, "gloss": 0.8, "grain_angle": a, "stain": 0.3})
