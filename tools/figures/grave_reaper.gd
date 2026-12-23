extends "res://tools/paint/figure.gd"
## THE GRAVE REAPER: far too tall, and there is no one in the hood. A burial
## shroud, open ribs, a priest's faded stole. His scythe is somebody's spine.

const AIM := Vector2(0, -60)
const SHROUD := Color("45454a")
const RAG := Color("2b2b30")
const LINEN := Color("6e695f")
const GHOST := Color("b9cfc4")


func paint() -> void:
	size = 1.06
	# Shreds that trail behind him.
	part("Visual", "Tatters")
	shape([V(-8, -96), V(-2, -92), V(-6, -60), V(-4, -30), S(-8, 0), S(-16, -8), S(-21, 2), S(-27, -8), S(-37, 1), V(-31, -20), V(-24, -44), V(-17, -72)], CLOTH, RAG, {"tear": 18.0, "tear_from": 0.45, "tear_freq": 0.42, "fold": 1.7})
	limb([V(-13, -78), V(-22, -50), V(-26, -28), V(-35, -12)], 3.6, 0.8, CLOTH, Color("3a3a3f"), {"fold": 0.4, "fray": 1.2})
	limb([V(-11, -64), V(-16, -36), V(-15, -16), V(-21, -2)], 3.2, 0.8, CLOTH, LINEN, {"fold": 0.4, "fray": 1.2, "stain": 0.8})
	# One arm, much too long, carries a grave lantern.
	part("Visual", "LongArm")
	limb([V(-11, -93), V(-19, -84), V(-21.6, -71)], 3.0, 2.2, BONE, Color("8d8372"), {"crack": 0.0, "stain": 0.8})
	shape(oval(-21.6, -70, 2.3, 2.1), BONE, Color("a99f8c"), {"crack": 0.0})
	limb([V(-22.4, -69), V(-23.4, -57), V(-21.2, -45)], 1.7, 1.4, BONE, Color("a99f8c"), {"crack": 0.0})
	limb([V(-20.6, -69), V(-20.4, -57), V(-19.8, -45)], 1.4, 1.2, BONE, Color("7e7464"), {"crack": 0.0})
	for f in [[-22.4, -44, -24.6, -38, -22.6, -32], [-21.2, -44, -21.8, -37, -20.2, -31], [-20, -44, -19.2, -37, -18.6, -32], [-19, -45, -16.4, -40, -17, -35]]:
		limb([V(f[0], f[1]), V(f[2], f[3]), V(f[4], f[5])], 1.4, 0.5, BONE, Color("a99f8c"), {"crack": 0.0})
	shape([V(-8, -98), V(-14, -94), V(-20, -84), S(-26, -72), S(-22, -75), S(-21, -66), S(-17, -74), S(-14, -64), V(-10, -80)], CLOTH, Color("3c3c41"), {"tear": 6.0, "tear_from": 0.45, "fold": 1.4})
	part("Visual", "GlowLantern", Vector2(-20.4, -34))
	for k in 3:
		shape(oval(-20.4 + 0.3 * k, -32.4 + k * 2.5, 0.9, 1.5, 0.4 * (k % 2)), IRON, Color("57524c"), {"bulge": 0.6, "ash": 0.0})
	shape([V(-24.6, -19), V(-20, -24.6), V(-15.4, -19), V(-15.2, -7.6), V(-24.8, -7.6)], EMBER, Color(0.6, 0.73, 0.67, 1.0), {"tone2": Color("35453f"), "bulge": 3.5})
	shape([S(-20.2, -21), V(-17.4, -14.6), V(-18.2, -9), V(-21.8, -9), V(-22.6, -14)], EMBER, Color("d3e4db"), {"tone2": Color("7d978b"), "bulge": 1.8, "fray": 1.0})
	for x in [-24.9, -20.6, -15.1]:
		limb([V(-20.2, -25), V(lerpf(-20.0, x, 0.85), -20), V(x, -7)], 1.0, 1.1, IRON, Color("2b2826"), {"ash": 0.0, "shadow": 0.0})
	limb([V(-26, -7), V(-14, -7)], 2.6, 2.6, IRON, Color("3d3834"), {"ash": 0.0, "shadow": 0.0})
	limb([V(-24.6, -19.4), V(-20.2, -26), V(-15.4, -19.4)], 1.7, 1.7, IRON, Color("3d3834"), {"ash": 0.0, "shadow": 0.0})
	# The shroud.
	part("Visual", "Body")
	shape([V(-9, -98), V(-2, -103.6), V(6, -103), V(12, -98), V(15, -86), V(12.6, -70), V(10.4, -56), V(14, -38), V(19, -20), S(19.6, -5), S(14, -12), S(11, -5), S(6, -14), S(2, -5), S(-4, -13), S(-9, -5), S(-14, -12), S(-19.6, -5), V(-17, -26), V(-10.6, -52), V(-11, -70), V(-13.6, -86)], CLOTH, SHROUD, {"tear": 13.0, "tear_from": 0.6, "tear_freq": 0.4, "fold": 1.9, "fold_freq": 0.24, "bulge": 6.0})
	# Open: nothing in there but the cage.
	shape([V(1, -99), V(7, -98), V(12, -88), V(12.4, -74), V(9.6, -62), V(8, -50), S(6.4, -40), V(4, -52), V(0.6, -64), V(-1.4, -82)], FLESH, Color("0d0d10"), {"ash": 0.0, "bulge": 2.0})
	limb([V(2.6, -98), V(1.8, -84), V(2.8, -68), V(5.2, -54), V(6.2, -44)], 2.9, 2.2, BONE, Color("7e7464"), {"crack": 0.0, "dent": 1.2, "dent_freq": 0.9})
	for k in 7:
		var y: float = -94.0 + k * 4.5
		var out: float = [9.6, 11.8, 12.8, 13.0, 12.6, 11.4, 9.6][k]
		var end: float = 3.2 if k != 4 else 1.0
		limb([V(1.8 + k * 0.2, y - 1.4), V(6.6, y - 2.2), V(out * (1.0 if k != 4 else 0.72), y + end)], 2.1, 1.0, BONE, Color("a99f8c") if k % 3 != 1 else Color("938975"), {"crack": 0.0, "stain": 0.7})
	limb([V(10.4, -92), V(11.8, -82), V(11.0, -74)], 1.7, 1.0, BONE, Color("938975"), {"crack": 0.0})
	# The edges of the shroud fall back over it.
	shape([V(9, -101), V(13, -97), V(16, -85), V(13.4, -68), V(10.6, -55), S(13.4, -35), V(10.6, -50), V(11, -64), V(13, -78), V(11.4, -92)], CLOTH, Color("56555a"), {"fold": 1.0, "tear": 4.0})
	shape([V(-6, -101), V(0, -102), V(-1.4, -86), V(-0.6, -68), V(3, -52), S(4, -34), V(-4, -48), V(-8, -72), V(-9.4, -90)], CLOTH, Color("515055"), {"fold": 1.3, "tear": 4.0})
	# The stole of a priest: he used to bless them first.
	part("Visual", "TabardStole", Vector2(-3, -98))
	shape([V(-7.6, -98), V(-2.6, -100), V(-2.2, -82), V(-3.4, -62), V(-1.6, -42), S(-1.4, -21), S(-3.6, -25), S(-5.4, -19), S(-7.6, -24), V(-8, -44), V(-8.8, -66)], CLOTH, Color("857d6f"), {"fold": 0.7, "tear": 4.0, "tear_from": 0.7, "stain": 0.9, "tone2": Color("3a2a22")})
	for c in [[-5.4, -84.0], [-6.0, -58.0], [-4.8, -34.0]]:
		limb([V(c[0], c[1] - 4), V(c[0] + 0.2, c[1] + 4.6)], 1.0, 0.9, FLAT, Color("3a1517"), {"shadow": 0.0, "fray": 0.6})
		limb([V(c[0] - 2.2, c[1] - 1.2), V(c[0] + 2.2, c[1] - 1.6)], 1.0, 0.9, FLAT, Color("3a1517"), {"shadow": 0.0, "fray": 0.6})
	# A rope, the kind that lowers coffins.
	part("Visual", "Rope")
	limb([V(-11, -57), V(-5, -54), V(3, -54.4), V(11.4, -58)], 2.4, 2.2, STRAW, Color("6b5e49"), {"grain_angle": 0.9, "fibre_freq": 1.0})
	limb([V(-11, -54), V(-4, -51.4), V(4, -52), V(11, -55)], 2.0, 1.9, STRAW, Color("5a4f3e"), {"grain_angle": 0.9, "fibre_freq": 1.0})
	part("Visual", "TailRope", Vector2(6, -52))
	limb([V(5.4, -52), V(8, -42), V(6.6, -30), V(8.6, -19)], 2.0, 1.6, STRAW, Color("6b5e49"), {"grain_angle": 0.8})
	limb([V(8.6, -20), V(6.6, -13)], 0.8, 0.4, STRAW, Color("6b5e49"))
	limb([V(8.6, -20), V(10.4, -13)], 0.8, 0.4, STRAW, Color("6b5e49"))
	# The sleeve his arm comes out of.
	part("Visual", "TatterSleeve")
	shape([V(-7, -98), V(-1, -98), V(3, -88), V(5, -76), V(9, -66), S(13, -57), S(7, -59), S(5, -49), S(1, -57), S(-2, -48), S(-4, -58), V(-6, -70), V(-8, -84)], CLOTH, Color("4e4d52"), {"tear": 8.0, "tear_from": 0.5, "tear_freq": 0.5, "fold": 1.5})
	# A cowl of older cloth over the shoulders: he wears several shrouds.
	part("Visual", "CloakCowl")
	shape([V(-4, -104), V(-13, -99), S(-19, -90), S(-15.6, -88), S(-15, -77), S(-10, -85), S(-6, -73), S(-3, -84), V(1, -90), S(5, -82), S(8, -90), S(13, -79), S(13.6, -88), S(18.4, -87), V(14, -98), V(6, -104)], CLOTH, Color("67635c"), {"fold": 1.5, "tear": 6.0, "tear_from": 0.45, "tear_freq": 0.5, "stain": 0.9, "ash": 0.5})
	# The hood, and nobody.
	part("Visual", "Head")
	shape([S(-12, -96), V(-10.6, -108), V(-11.4, -120), V(-10.6, -129), V(-15, -134.6), S(-23, -134), S(-18, -139.6), V(-8, -141.6), V(1, -137.6), V(10, -130.6), S(20.6, -120), V(16.4, -113), V(13.4, -104), S(15.6, -95), S(10, -98), S(6, -90), S(1, -96), S(-5, -89), S(-7, -95)], CLOTH, Color("4a4a4f"), {"fold": 1.6, "bulge": 6.0, "grain_angle": 2.0, "ash": 0.45})
	shape([V(4.6, -127), V(11, -125), S(17.4, -119.4), V(14.2, -111), V(11.4, -102.6), V(7, -99), V(3, -106), V(1.6, -117)], FLAT, Color("050507"), {"shadow": 0.6, "stain": 0.0})
	limb([V(2.6, -129.4), V(10.6, -127), V(20, -119.6)], 3.2, 1.6, CLOTH, Color("6e6b69"), {"fold": 0.0, "fray": 1.0})
	limb([V(18.6, -118.4), V(15.6, -110.6), V(12.6, -101.6)], 1.7, 1.5, CLOTH, Color("5c5a5a"), {"fold": 0.0, "fray": 1.0})
	limb([V(3.4, -128), V(0.4, -117), V(2.4, -105), V(7, -98)], 2.2, 1.6, CLOTH, Color("37373c"), {"fold": 0.0, "fray": 0.8})
	limb([V(-6, -138), V(-7, -126), V(-6.4, -110)], 1.4, 0.8, CLOTH, Color("29292e"), {"fold": 0.0, "shadow": 0.0})
	# Coffin nails keep it shut on the emptiness.
	for t in [[-9.6, -124, -15.4, -126.0], [-1.6, -136.4, -3.4, -143.0], [-10, -114, -15.6, -113.6]]:
		limb([V(t[0], t[1]), V(t[2], t[3])], 1.5, 1.0, IRON, Color("85807a"), {"tone2": RUST})
	part("Visual", "EyeGhost")
	shape(oval(10.6, -113.6, 0.7, 1.0), EMBER, Color("9db5aa"), {"tone2": Color("2c3a35"), "bulge": 0.8})
	_scythe("AimPivot/ScythePivot", "Blade", false)
	_scythe("EchoPivot/Ghost", "GlowBlade", true)


## A spine for a shaft, a long tooth of worn iron for a blade (same reach always).
func _scythe(parent: String, called: String, ghost: bool) -> void:
	part(parent, called)
	var bone: Dictionary = BONE.merged({"crack": 0.0, "ash": 0.0, "stain": 0.7, "bulge": 2.0, "shadow": 0.5}, true)
	var iron: Dictionary = STEEL
	var tones: Array = [Color("93897a"), Color("7d7365"), Color("a39f97")]
	if ghost:   # only the memory of it
		bone = EMBER.merged({"tone2": Color(0.22, 0.31, 0.28), "bulge": 2.4}, true)
		iron = bone.merged({"bulge": 7.0}, true)
		tones = [Color(0.56, 0.68, 0.62, 0.62), Color(0.42, 0.54, 0.49, 0.5), Color(0.72, 0.84, 0.78, 0.7)]
	limb([V(-22, 0), V(60, 0.6), V(146, 0)], 2.0, 2.2, WOOD if not ghost else bone, Color("2a2420") if not ghost else tones[1], {"ash": 0.0})
	for k in 21:
		var x: float = -20.0 + k * 7.9
		var r: float = lerpf(2.0, 3.5, k / 20.0) * (1.0 + 0.08 * sin(k * 2.7))
		var lean: float = 0.12 * sin(k * 1.9)
		if k != 13:   # one is missing
			limb([V(x + 0.6, -r * 0.4), V(x - 1.6, -r - lerpf(1.6, 4.4, k / 20.0) * (0.7 + 0.3 * sin(k * 5.1)))], r * 0.85, 0.5, bone, tones[1])
		shape(moved([V(-3.3, -r * 0.86), V(0, -r * 0.62), V(3.3, -r), V(3.6, r * 0.8), V(0, r * 0.6), V(-3.4, r)], Vector2(x, 0.0), lean), bone, tones[0] if k % 4 != 2 else tones[1])
	# The blade.
	shape([S(139, -7), V(150, -5), V(159.4, 5), V(164.4, 22), V(161.6, 44), S(153, 64), S(154, 53), S(151.6, 50), V(152.4, 36), S(150, 30), V(148, 18), V(143, 9), S(137, 7)], iron, tones[2], {"bulge": 4.4, "fray": 0.5})
	if ghost:
		return
	limb([V(142, 1), V(151, 9), V(156.4, 24), V(155.6, 42)], 1.0, 0.5, FLAT, Color("4b4743"), {"shadow": 0.0})
	for b in [[136, -6, 139, 7], [140, -7, 143, 8], [144, -6, 146, 7]]:
		limb([V(b[0], b[1]), V(b[2], b[3])], 2.2, 2.2, STRAW, Color("5a4c3a"), {"ash": 0.0})
	limb([V(138, 6), V(135, 14), V(138, 21)], 1.8, 0.8, CLOTH, Color("3c1a1b"), {"fold": 0.2, "ash": 0.0})
	# Long hands of bone.
	for h in [13.0, -9.0]:
		for x in [h - 3.0, h - 1.0, h + 1.0, h + 3.0]:
			limb([V(x + 1.4, -4.6), V(x, 0), V(x - 0.6, 4.4)], 1.6, 1.0, BONE, Color("a99f8c"), {"crack": 0.0, "ash": 0.0})
		limb([V(h - 4, -4.4), V(h + 4.4, -4.8)], 2.4, 2.0, BONE, Color("938975"), {"crack": 0.0, "ash": 0.0})
