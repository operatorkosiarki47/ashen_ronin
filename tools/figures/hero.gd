extends "res://tools/paint/figure.gd"
## THE ASHEN RONIN: tall, thin, bent. A broken straw hat hides him, a torn
## cloak sheds ash, the faded scarf is the only colour he has left.
## The sword arm (ArmUpper, ArmFore, Hand) is laid along the bones worked out
## every frame by player.gd: each piece starts at (0, 0) and runs along +x.

const SCARF := Color("351a19")
const COAT := Color("716c65")
const CLOAK := Color("302f35")
const PAPER := Color("6f685b")
const STRAW_DARK := Color("7a7263")

func paint() -> void:
	size = 1.14
	keep = ["AimPivot/SwordPivot/Sword/DeflectGlow", "Visual/Eye/EyeHalo", "Visual/Eye/EyeGlow"]

	# ---- The cloak: from the shoulders to the ground and out behind him, in rags.
	part("Visual", "Tail", Vector2(-3, -62))
	shape([S(-2, -65), V(6, -62), V(5, -40), V(3, -18), S(1, -1), V(-3, -7), S(-7, 2), V(-12, -7), S(-18, 3), V(-21, -6), S(-30, 2), V(-29, -8), S(-39, -3), V(-32, -15), V(-22, -36), V(-13, -57)], CLOTH, CLOAK, {"tear": 9.0, "tear_from": 0.45, "tear_freq": 0.4, "fold": 1.5, "ash": 0.45})
	shape([V(-8, -61), V(-3, -44), V(-8, -20), S(-11, -6), V(-14, -12), S(-21, -5), V(-22, -13), S(-29, -9), V(-20, -34), V(-13, -54)], CLOTH, Color("504e52"), {"tear": 8.0, "tear_from": 0.35, "tear_freq": 0.55, "fold": 1.4, "shadow": 0.5, "ash": 0.4})
	limb([V(-15, -44), V(-22, -24), V(-31, -8)], 1.6, 0.5, CLOTH, GREY, {"fold": 0.0, "shadow": 0.4})

	# ---- The sheath of a sword he no longer puts away.
	part("Visual", "Scabbard")
	limb([V(6, -34), V(-11, -27), V(-32, -13)], 3.6, 2.4, LEATHER, COAL, {"gloss": 0.35, "wear": 0.8})
	limb([V(-26, -17.4), V(-32.5, -12.6)], 3.8, 2.6, IRON, PALE)
	limb([V(-12, -26.5), V(-14, -23.5)], 4.6, 4.6, CLOTH, PALE, {"fold": 0.0})
	limb([V(-13, -25), V(-15, -19), V(-13, -14)], 1.1, 0.6, CLOTH, SCARF, {"fold": 0.0})

	part("Visual", "BackFoot")
	shape([V(-9, -19), V(-3.5, -19), V(-4, -4), S(1, -1.5), S(1.4, 1), S(-9, 1), V(-8, -6)], CLOTH, ASH, {"grain_angle": 0.2, "fold": 0.5})
	for y in [-14.0, -10.5, -7.0]:
		limb([V(-8.6, y), V(-4, y + 1.2)], 0.9, 0.9, CLOTH, GREY, {"fold": 0.0, "shadow": 0.3, "ash": 0.0})
	part("Visual", "FrontFoot")
	shape([V(2.4, -20), V(7.6, -20), V(6.8, -4), S(12, -1.6), S(12.6, 1), S(2, 1), V(3, -6)], CLOTH, GREY, {"grain_angle": 0.2, "fold": 0.4})
	for y in [-16.0, -12.6, -9.2, -5.8]:
		limb([V(2.8, y), V(7.4, y + 1.6)], 1.3, 1.1, CLOTH, PALE, {"fold": 0.0, "shadow": 0.45, "ash": 0.0})
	shape([S(2, -0.6), S(12.8, -0.6), S(12.6, 1.4), S(1.8, 1.4)], WOOD, SOOT)

	# ---- The long coat: narrow shoulders, a hollow chest, skirts split over the knee.
	part("Visual", "Body")
	shape([S(-5, -62), V(1, -65), V(7, -61), V(8.4, -53), V(6, -43), V(5.6, -34), V(8, -22), S(12.5, -9), V(8, -12), S(6, -7), V(2.6, -17), S(0, -9), V(-3, -12), S(-7, -5), S(-12, -8), V(-9.4, -20), V(-6.6, -34), V(-7.6, -46), V(-8, -55)], CLOTH, COAT, {"tear": 4.0, "tear_from": 0.6, "tear_freq": 0.6, "fold": 1.3, "bulge": 5.0, "tone2": Color("241c18")})
	# ...open over old bandages
	shape([S(1.4, -63), V(6, -60), V(6.6, -51), V(4.6, -39), S(3, -36), V(2, -47), S(0.4, -57)], CLOTH, PALE, {"fold": 0.0, "ash": 0.0, "bulge": 3.0})
	for k in 5:
		limb([V(0.8 + k * 0.4, -58.0 + k * 4.4), V(6.6 - k * 0.4, -60.0 + k * 4.4)], 0.9, 0.7, FLAT, SOOT, {"shadow": 0.0})
	shape([S(3.4, -52), V(5.6, -52.6), V(5.4, -47), S(3.8, -48)], FLAT, OLD_BLOOD, {"shadow": 0.0})
	limb([V(0, -63), V(1.4, -52), V(3.4, -38)], 2.4, 1.6, CLOTH, ASH, {"fold": 0.0, "shadow": 0.7})
	# the split of the skirts is black
	shape([S(1.6, -29), V(3.4, -20), S(3.6, -10), V(1.4, -17), S(0.6, -26)], FLAT, SOOT, {"shadow": 0.0})
	# The belt, prayer papers.
	shape([S(-7.4, -37), V(0, -35.2), S(7.2, -37.6), S(7, -31.4), V(0, -29.4), S(-7.4, -31.6)], LEATHER, SOOT)
	limb([V(-7.6, -34.6), V(0, -32.6), V(7.4, -35)], 1.2, 1.2, CLOTH, PALE, {"fold": 0.0, "ash": 0.0})
	shape([S(4.6, -33), S(8, -33.6), S(9.4, -19), V(7.4, -20.6), S(5.8, -18)], CLOTH, PAPER, {"fold": 0.2, "tear": 1.0, "bulge": 1.0})
	limb([V(6.4, -30.5), V(7.4, -22.6)], 0.9, 0.7, FLAT, OLD_BLOOD, {"shadow": 0.0})
	shape([S(-1.8, -32), S(1.2, -32), S(1, -24), S(-1.2, -23)], CLOTH, PALE, {"fold": 0.2, "bulge": 1.0})
	limb([V(-0.4, -30), V(-0.2, -25)], 0.8, 0.6, FLAT, SOOT, {"shadow": 0.0})

	# ---- A gourd on a cord at the back of the hip.
	part("Visual", "KnotTail", Vector2(-6, -34))
	limb([V(-6, -34), V(-8, -29), V(-9, -26)], 0.8, 0.8, CLOTH, PALE, {"fold": 0.0})
	shape([V(-9.6, -26.5), V(-7.6, -26.5), V(-7.4, -23.4), V(-5.2, -20), V(-5.8, -15.6), V(-9, -14), V(-12.4, -16), V(-12.6, -20.4), V(-10, -23.4)], WOOD, Color("4a3a2a"), {"fibre": 0.2, "crack": 0.8, "crack_freq": 0.3, "gloss": 0.25})

	# ---- The mantle: a second skin of rags over the shoulders.
	part("Visual", "CapeMantle", Vector2(-1, -64))
	shape([S(-3, -67), V(5, -65), S(10, -59), S(9.6, -53), V(6.4, -56), S(4.6, -49), V(1, -54), S(-1.6, -45), V(-4.8, -52), S(-8.6, -42), V(-11, -50), S(-17.5, -44), V(-14.6, -54), V(-10, -63)], CLOTH, Color("46444a"), {"tear": 3.0, "tear_from": 0.4, "tear_freq": 0.7, "fold": 1.4, "ash": 0.7, "bulge": 4.0})
	part("Visual", "Pauldron")
	# An iron shoulder plate: the rest of the armour is long gone.
	shape([S(-12, -56), V(-10, -62), V(-4.6, -64), S(-1.4, -60), V(-2, -55), S(-4, -51.4), V(-8, -51), S(-12.4, -52)], IRON, PALE, {"tone2": RUST, "crack": 0.6, "crack_freq": 0.2})
	limb([V(-12, -55.4), V(-7, -54.6), V(-2, -56.6)], 0.9, 0.9, CLOTH, SOOT, {"fold": 0.0, "shadow": 0.2})
	limb([V(-11, -59.2), V(-7, -58.6), V(-2.4, -60.4)], 0.8, 0.8, CLOTH, SOOT, {"fold": 0.0, "shadow": 0.2})

	# ---- The scarf, long gone brown, in two ragged ends.
	part("Visual", "ScarfTail", Vector2(-4, -64))
	shape([S(-3, -67), V(-12, -66.4), V(-23, -61.6), V(-34, -62.6), S(-47, -56), V(-39, -56.6), S(-41.4, -51), V(-31, -57.6), V(-21, -57.2), V(-11, -61), S(-2, -62)], CLOTH, SCARF, {"grain_angle": 0.1, "fray": 1.4, "fold": 1.1, "fold_freq": 0.45, "ash": 0.2, "low_dark": 0.1})
	shape([S(-4, -64), V(-13, -61), V(-21, -53.6), S(-31, -51), V(-25.4, -50), S(-27, -45.6), V(-18, -49), V(-9, -57.6), S(-3, -60)], CLOTH, SCARF.darkened(0.35), {"grain_angle": 0.5, "fray": 1.4, "fold": 1.0, "ash": 0.15})

	# ---- The far side of the brim, behind the head.
	part("Visual", "HatBack")
	shape([V(-19, -73), V(-8, -76.6), V(4, -77), V(15, -75), V(20, -71.6), V(12, -69.4), V(0, -69), V(-13, -70)], STRAW, Color("15120f"), {"ash": 0.0, "wear": 0.0})
	# ---- A face nobody has seen: wrapped, and dark.
	part("Visual", "Head")
	shape([V(-4, -76), V(2, -79), V(7.6, -76), V(9, -70), V(8, -64), V(2.4, -61), V(-3, -64.4), V(-4.6, -70)], FLESH, Color("0e0e11"), {"ash": 0.0, "wear": 0.0})
	part("Visual", "Scarf")
	shape([V(-7, -66), V(-3, -66.4), V(2, -64), V(8, -63.4), S(10, -61), V(7, -57.6), V(0, -57), V(-6, -59.6), S(-8, -63)], CLOTH, SCARF, {"grain_angle": 0.2, "fold": 1.3, "fold_freq": 0.5, "ash": 0.3})
	part("Visual/Eye", "EyeHalo2")
	shape(oval(0, 0, 0.5, 0.5), FLAT, SOOT)

	# ---- The hat: wide, sagging, burnt on one side, a bite out of the brim.
	part("Visual/Hat", "Feather", Vector2(-20, -73))
	limb([V(-20, -73), V(-20.6, -68)], 0.7, 0.7, CLOTH, PALE, {"fold": 0.0})
	shape([S(-22.6, -68.6), S(-18.8, -68.2), S(-18.6, -56), V(-20.4, -57.6), S(-22.8, -55)], CLOTH, PAPER, {"fold": 0.2, "bulge": 1.0, "tear": 1.5})
	limb([V(-20.7, -66.6), V(-20.7, -59.4)], 0.9, 0.7, FLAT, OLD_BLOOD, {"shadow": 0.0})
	part("Visual/Hat", "Brim")
	shape([S(-31, -69), V(-21, -75.4), V(-10, -83), S(-2, -92), S(0, -93.4), S(1.6, -91.6), V(8, -84), V(16, -77.4), S(22, -73.6), S(20.6, -71.6), S(25.4, -70.2), S(29.6, -65.6), S(23.6, -67.8), S(21, -65), S(17, -68.8), V(9, -69.6), V(0, -70.4), S(-7, -69.4), S(-10, -66.4), S(-13.4, -69.4), S(-18, -67.2), S(-21, -69.4), S(-25.6, -67)], STRAW, STRAW_DARK, {"grain_angle": 1.57, "fray": 1.0, "bulge": 5.0, "low_dark": 0.55, "tone2": Color("17120e"), "stain": 0.8, "ash": 0.6})
	# rows of the weave, coming apart
	limb([V(-22, -73.4), V(-11, -73.4), V(1, -73.2), V(12, -73), V(20, -72.2)], 0.7, 0.7, STRAW, Color("1c1712"), {"shadow": 0.3, "fibre": 0.2, "ash": 0.0})
	limb([V(-12.4, -80.4), V(-6, -78.6), V(2, -78.2), V(10.6, -80)], 0.6, 0.6, STRAW, Color("1c1712"), {"shadow": 0.3, "fibre": 0.2, "ash": 0.0})
	# a split in the straw, and what is left of the binding at the top
	shape([S(7, -83), V(9.4, -78), S(13.4, -72), V(9, -76), S(6, -80.6)], FLAT, SOOT, {"shadow": 0.0})
	limb([V(-3, -88.6), V(0, -87.4), V(3.4, -88.6)], 2.0, 2.0, CLOTH, SCARF, {"fold": 0.0})
	# loose straws
	for s in [[-28, -68.6, -34, -65], [-15, -68.6, -17, -63], [23, -68.4, 27, -62.6], [14, -69.4, 15.4, -65], [-24, -72.4, -29, -73.4]]:
		limb([V(s[0], s[1]), V((s[0] + s[2]) * 0.5 + 0.6, (s[1] + s[3]) * 0.5), V(s[2], s[3])], 0.9, 0.4, STRAW, STRAW_DARK, {"shadow": 0.0})

	# ---- The gourd he drinks from: cracked, sealed with a paper.
	# (Its node hangs at (10, -40) and is drawn 1.5 times larger.)
	var g := Vector2(10, -40) / size
	part("Visual/Flask", "Glass", g)
	shape(moved([V(-2.4, -11), V(2.4, -11), V(2.2, -7.4), V(4.6, -4), V(2.6, -1.4), V(6.6, 2.6), V(5.8, 8), V(0, 10.4), V(-6, 8), V(-6.6, 2.4), V(-2.8, -1.4), V(-4.4, -4.4), V(-2.2, -7.4)], g), WOOD, Color("6a543b"), {"fibre": 0.2, "crack": 1.0, "crack_freq": 0.22, "gloss": 0.3, "dent": 0.3})
	limb(moved([V(-3, -1.6), V(0, -0.6), V(3, -1.6)], g), 1.6, 1.6, CLOTH, SCARF, {"fold": 0.0})
	shape(moved([S(-1.6, 0), S(2.2, 0), S(2.6, 6.6), S(-1.2, 7)], g), CLOTH, PAPER, {"fold": 0.1, "bulge": 1.0})
	limb(moved([V(0.4, 1.4), V(0.7, 5.4)], g), 1.0, 0.8, FLAT, OLD_BLOOD, {"shadow": 0.0})
	part("Visual/Flask", "Cork", g)
	shape(moved([S(-1.6, -13.6), S(1.8, -13.8), S(2, -10.4), S(-2, -10.4)], g), WOOD, COAL)

	# ---- The sword: long, thin, nicked by everything it has met.
	part("AimPivot/SwordPivot/Sword", "Blade")
	shape([S(20, -1.9), V(34, -2.4), V(50, -3.2), V(66, -4.6), S(82, -7), V(75, -2.8), S(68, -0.8), S(66.6, -1.8), S(65.4, -0.4), V(56, 0.7), S(48, 1.2), S(47, 0.2), S(45.6, 1.3), V(34, 1.6), S(20, 1.7)], STEEL, Color("83898f"), {"bulge": 1.7, "fray": 0.2, "stain": 0.5, "gloss": 0.45, "tone2": Color("33302f")})
	limb([V(22, -0.9), V(44, -1.3), V(60, -2.6)], 0.5, 0.3, FLAT, SOOT, {"shadow": 0.0})
	part("AimPivot/SwordPivot/Sword", "Grip")
	limb([V(1, 0), V(17, 0)], 3.6, 3.4, LEATHER, COAL)
	for x in [2.6, 5.8, 9.0, 12.2]:
		limb([V(x, -1.9), V(x + 1.8, 1.9)], 0.7, 0.7, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2, "ash": 0.0})
	limb([V(0, -0.6), V(-3, 1.6), V(-8, 2)], 1.2, 0.5, CLOTH, SCARF, {"fold": 0.0})
	part("AimPivot/SwordPivot/Sword", "Guard")
	shape([S(16.4, -4.6), V(18, -6), S(19.8, -4.6), S(19.4, -1), S(20.3, 1), S(19.4, 3), S(19.8, 5), V(18, 5.6), S(16.4, 4.2)], IRON, GREY, {"bulge": 1.4})
	shape([S(19.6, -2.5), S(23, -2.4), S(23, 2), S(19.6, 2)], IRON, Color("5d5040"))

	# ---- The arm that holds it: a torn sleeve, bandages, bare knuckles.
	part("AimPivot", "ArmUpper")
	shape([V(-3.8, 0), V(-2, -3.4), V(2, -4.2), V(8, -3.8), V(16, -3.6), V(21, -3), V(23, 0), V(20.6, 3.6), V(12, 4.2), V(3, 4), V(-2, 3.4)], CLOTH, Color("4c494a"), {"grain_angle": 0.15, "fibre": 0.08, "fold": 0.8, "fold_freq": 0.35, "bulge": 4.0, "low_dark": 0.2, "ash": 0.45})
	part("AimPivot", "ArmFore")
	limb([V(-1, 0), V(10, 0.2), V(20, 0)], 4.4, 3.0, FLESH, PALE, {"ash": 0.0})
	for x in [5.6, 8.0, 10.4, 12.8, 15.2, 17.4]:
		limb([V(x, -2.2), V(x + 1.4, 2.2)], 1.8, 1.6, CLOTH, Color("8a8274"), {"fold": 0.0, "shadow": 0.6, "ash": 0.0})
	limb([V(14.6, 1.6), V(13.4, 4.6), V(14.6, 7.6)], 1.0, 0.5, CLOTH, PALE, {"fold": 0.0})
	shape([V(-3.6, 0), V(-2.4, -3.2), V(1.4, -4.4), S(6.8, -4), S(9.6, -1.6), S(7, -0.4), S(9, 3), V(5.4, 3), S(6.6, 6.8), V(2, 4.4), V(-2.4, 3.2)], CLOTH, Color("545052"), {"grain_angle": 0.1, "fibre": 0.08, "fold": 0.8, "fold_freq": 0.35, "bulge": 4.0, "ash": 0.35})
	part("AimPivot", "Hand")
	shape([S(-3, -2.6), V(0, -3.2), V(3, -2.6), V(3.4, 1), V(2.6, 3), V(-2, 3), V(-3.4, 1)], FLESH, Color("7d7468"), {"bulge": 2.0, "ash": 0.0})
	for x in [-1.6, 0.3, 2.2]:
		limb([V(x, -2.6), V(x + 0.2, 2.8)], 0.5, 0.4, FLAT, SOOT, {"shadow": 0.0})
