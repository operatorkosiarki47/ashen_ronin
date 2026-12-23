extends "res://tools/paint/figure.gd"
## THE HOLLOW RONIN: the hero, burnt out. The same hat, half of it eaten by
## fire; the same cloak, turned to cinders; under it no man any more, only a
## charred skull and embers in the cracks. Swords stand in his back like
## graves: everyone who came to stop him, and the one who came to help.

const CHAR := Color("222125")
const CHAR_LIGHT := Color("3b393d")
const CINDER := Color("5a5755")
const BURNT_STRAW := Color("302b27")
const HOT := Color("b4501e")


## A crack with fire behind it.
func fissure(points: Array, wide: float = 0.9, end: float = 0.3) -> void:
	limb(points, wide, end, EMBER, HOT, {"fray": 0.7, "fray_freq": 0.9, "bulge": wide * 0.6})


## A sword planted in him: the grip end sticks out at (x, y) along `turn`.
func grave(x: float, y: float, turn: float, blade: float, look: int) -> void:
	var a: float = deg_to_rad(turn)
	var at := Vector2(x, y)
	shape(moved([S(-6, -1.5), S(blade, -1.7), S(blade, 1.7), S(-6, 1.5)], at, a), STEEL, Color("6d7176"), {"bulge": 1.4, "grain_angle": a, "stain": 0.8, "tone2": RUST})
	shape(moved([S(blade, -4.4), S(blade + 2, -5), S(blade + 2.2, 4.8), S(blade, 4.4)], at, a), IRON, [GREY, PALE, Color("5d5040")][look], {"bulge": 1.0})
	limb(moved([V(blade + 2, 0), V(blade + 14, 0)], at, a), 3.0, 2.8, LEATHER, COAL, {"grain_angle": a})
	for k in 3:
		limb(moved([V(blade + 3.6 + k * 3.4, -1.6), V(blade + 5 + k * 3.4, 1.6)], at, a), 0.9, 0.9, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2})


func paint() -> void:
	size = 1.22
	# Swords in his back.
	part("Visual", "Swords")
	grave(-6, -52, -152, 25, 0)
	grave(-4, -60, -127, 28, 1)
	grave(-8, -42, -176, 19, 2)
	# The cloak: cinders, more hole than cloth, glowing where it still burns.
	part("Visual", "Tail", Vector2(-3, -62))
	shape([S(-2, -65), V(6, -62), V(5, -40), V(3, -18), S(2, -2), V(-3, -8), S(-6, 2), V(-12, -9), S(-17, 2), V(-20, -10), S(-30, 0), V(-28, -10), S(-40, -7), V(-32, -17), S(-36, -25), V(-24, -34), V(-13, -57)], CLOTH, CHAR, {"tear": 6.0, "tear_from": 0.5, "tear_freq": 0.45, "fold": 1.5, "ash": 0.4})
	shape([V(-8, -61), V(-3, -44), V(-8, -20), S(-11, -7), V(-14, -15), S(-22, -6), V(-21, -16), S(-30, -13), V(-20, -34), V(-13, -54)], CLOTH, CHAR_LIGHT, {"tear": 5.0, "tear_from": 0.5, "tear_freq": 0.6, "fold": 1.4, "ash": 0.5})
	part("Visual", "TailEmbers", Vector2(-3, -62))
	fissure([V(-34, -10.6), V(-30, -12.4), V(-27, -11.4), V(-24, -14)], 0.8)
	fissure([V(-26, -6), V(-23, -9.4), V(-21, -14)], 0.8)
	fissure([V(-15.6, -6), V(-13, -11.4), V(-14, -16)], 0.7)
	fissure([V(-28, -26), V(-26, -21), V(-27.4, -17)], 0.6)
	part("Visual", "BackFoot")
	limb([V(-5.6, -26), V(-7, -14), V(-6, -3)], 5.4, 3.2, CLOTH, CHAR_LIGHT, {"fold": 0.4})
	shape([S(-9, -4), V(-4, -4.6), V(-1, -1.8), S(3, 0), S(3, 1), S(-9, 1)], CLOTH, COAL, {"fold": 0.0})
	part("Visual", "FrontFoot")
	# this shin is burnt to the bone
	limb([V(5, -26), V(6.8, -15), V(5.4, -3)], 5.2, 3.0, BONE, Color("6c665d"), {"crack": 0.9, "crack_freq": 0.25, "ash": 0.2})
	limb([V(6.2, -24), V(8.4, -14), V(6.6, -5)], 1.4, 1.0, BONE, PALE, {"crack": 0.0})
	for y in [-9.6, -6.6]:
		limb([V(3, y), V(8.2, y + 1.4)], 1.4, 1.2, CLOTH, CINDER, {"fold": 0.0, "shadow": 0.4})
	shape([S(2, -4), V(7, -4.4), V(10, -2), S(15.4, 0), S(15, 1), S(2, 1)], CLOTH, COAL, {"fold": 0.0})
	# The coat, and the furnace in his chest.
	part("Visual", "Body")
	# (loose ends of the hem)
	limb([V(-9, -26), V(-12, -13), V(-15, -1.5)], 4.6, 1.1, CLOTH, Color("4c4a50"), {"fold": 0.5, "shadow": 0.3})
	limb([V(8, -26), V(11.6, -15), V(15.4, -6)], 4.2, 1.0, CLOTH, Color("4c4a50"), {"fold": 0.5, "shadow": 0.3})
	shape([S(-7, -62), V(0, -65), V(8, -61), V(9.6, -52), V(7, -42), V(6.6, -34), V(9, -22), S(14.6, -7), V(9, -12), S(6.6, -5), V(2.6, -17), S(0, -8), V(-3, -13), S(-7, -3), S(-14.6, -6), V(-10.4, -20), V(-7.6, -34), V(-9, -46), V(-9.6, -55)], CLOTH, Color("4c4a50"), {"tear": 7.0, "tear_from": 0.5, "tear_freq": 0.6, "fold": 1.3, "bulge": 5.0, "tone2": Color("151315"), "stain": 0.8, "ash": 0.45})
	shape([S(-1, -61), V(6, -60), V(8.2, -52), V(5.6, -42), S(3, -38), V(-0.6, -44), V(-2.6, -53)], FLAT, Color("0b0a0b"), {"shadow": 0.0})
	part("Visual", "GlowHeart")
	shape([V(1.6, -55), V(5, -54), V(5.8, -49.6), V(3.6, -45), V(0.8, -48.6)], EMBER, Color("c4561f"), {"bulge": 3.0, "fray": 1.4})
	part("Visual", "Ribs")
	for k in 5:
		limb([V(-2 + k * 0.5, -58 + k * 4), V(3.6, -59.6 + k * 4.1), V(8 - k * 0.5, -56.6 + k * 3.7)], 1.9, 1.1, BONE, Color("7b746a"), {"crack": 0.3, "ash": 0.0, "shadow": 0.5})
	limb([V(3, -62), V(4.2, -50), V(3.8, -40)], 1.7, 1.0, BONE, Color("6a635a"), {"crack": 0.3, "ash": 0.0})
	shape([S(-8.4, -37), V(0, -35.2), S(7.6, -37.6), S(7.4, -31.4), V(0, -29.4), S(-8.4, -31.6)], LEATHER, SOOT)
	limb([V(-8.4, -34.6), V(0, -32.6), V(7.6, -35)], 1.2, 1.2, CLOTH, CINDER, {"fold": 0.0})
	shape([S(3.6, -33), S(7, -33.6), S(8, -22), V(6.8, -24), S(5.6, -20.6), S(4.6, -23)], CLOTH, Color("6d6455"), {"fold": 0.2, "bulge": 1.0, "tone2": SOOT, "stain": 1.0})
	part("Visual", "BodyCracks")
	fissure([V(-7.6, -50), V(-5, -46), V(-6.4, -42), V(-4, -39)], 0.9)
	fissure([V(-5, -46), V(-2.6, -44.6)], 0.6)
	fissure([V(-9, -24), V(-6.4, -20), V(-7.6, -15), V(-5, -10)], 1.0)
	fissure([V(6, -27), V(7.8, -21), V(7, -16), V(9.6, -11.6)], 0.9)
	fissure([V(4.4, -5 - 9), V(6.8, -8), V(6, -4)], 0.8)
	# What is left of the shoulder plate.
	part("Visual", "CapeMantle", Vector2(-1, -64))
	shape([S(-3, -67), V(5, -65), S(10, -59), S(8, -54), V(5.4, -58), S(2, -53.6), V(-1, -57), S(-3, -48), V(-6, -54), S(-9.6, -44), V(-11.6, -52), S(-18, -46), V(-15, -56), V(-10, -63)], CLOTH, CHAR, {"tear": 4.0, "tear_from": 0.3, "tear_freq": 0.7, "fold": 1.3, "ash": 0.8, "bulge": 4.0})
	part("Visual", "Pauldron")
	shape([S(-12.4, -56), V(-10, -62), V(-4.6, -64), S(-1.4, -60.4), S(-3.4, -58), S(-2.4, -54.6), S(-6, -51.6), S(-7.6, -54), S(-10, -50.6), S(-12.8, -52)], IRON, GREY, {"tone2": SOOT, "crack": 1.0, "crack_freq": 0.2})
	fissure([V(-9.4, -61), V(-7.6, -57.4), V(-8.4, -54.4)], 0.8)
	# The scarf: burnt to a rope, no red left in it.
	part("Visual", "ScarfTail", Vector2(-4, -64))
	shape([S(-3, -67), V(-12, -67), V(-21, -62.6), S(-31, -64), V(-27, -60.6), S(-34, -56), V(-24, -58.2), V(-13, -61.4), S(-3, -61)], CLOTH, Color("221515"), {"grain_angle": 0.1, "fray": 1.8, "fold": 1.1, "fold_freq": 0.45, "ash": 0.45})
	fissure([V(-33, -56.8), V(-29.6, -58.6), V(-27.6, -61), V(-30, -63.4)], 0.9)
	# The far side of the brim, in shadow.
	part("Visual", "HatBack")
	shape([V(-19, -73), V(-8, -78), V(4, -79), V(14, -76), V(20, -71.6), V(12, -69.4), V(0, -69), V(-13, -70)], STRAW, Color("0d0c0b"), {"ash": 0.0, "wear": 0.0})
	# The face at last: burnt down to the bone, looking out where the brim fell away.
	part("Visual", "Head")
	limb([V(0, -60), V(2, -69)], 5.0, 4.6, BONE, Color("2b2827"), {"crack": 0.2})
	shape([V(-3, -78), V(2, -82), V(8, -81.4), V(11, -77), S(13, -73.4), S(11.4, -72.4), S(10.8, -69.4), S(7, -69.4), V(3, -70.4), V(-2.6, -73)], BONE, Color("716a5f"), {"bulge": 3.6, "crack": 0.8, "crack_freq": 0.2, "tone2": Color("151212"), "stain": 1.0, "ash": 0.0})
	shape([S(3, -70.4), S(7, -68.6), S(10.6, -68.8), S(10, -65.2), V(6, -64), S(2, -66.4)], BONE, Color("544e47"), {"crack": 0.3, "tone2": SOOT, "stain": 0.9, "ash": 0.0})
	for k in 3:
		limb([V(5.8 + k * 1.6, -70.4), V(5.9 + k * 1.6, -67.4)], 0.5, 0.45, FLAT, SOOT, {"shadow": 0.0})
	shape([S(4.4, -76.4), V(7.6, -77.8), S(10.8, -75.6), V(8.8, -73), V(5.6, -73.4)], FLAT, Color("060505"), {"shadow": 0.0, "ink": 0.0})
	part("Visual", "EyeEmber")
	shape(oval(8, -75.3, 1.15, 0.85), EMBER, Color("e8803a"))
	part("Visual", "Scarf")
	shape([V(-7, -66), V(-3, -67), V(3, -64), V(9, -63.4), S(10.6, -60.6), V(6, -57), V(0, -57), V(-6, -59.6), S(-8, -63)], CLOTH, Color("221615"), {"grain_angle": 0.2, "fold": 1.3, "fold_freq": 0.5, "ash": 0.55})
	# The hat he never took off: a great bite burnt out of the front, the straw
	# hanging on around it.
	part("Visual/Hat", "Brim")
	shape([S(-35, -65.6), V(-24, -73.6), V(-12, -82.6), S(-3, -92), S(-1, -89.6), S(1.4, -93), V(8, -85.4), V(17, -78.6), S(28, -70), S(31, -65), S(25, -68), S(23, -65.4), S(20, -70.4), S(17, -71.6), S(16.4, -75.6), S(12, -77), S(11, -81), S(6.4, -79.6), S(3, -80.6), S(1.6, -76), S(-1.6, -75), S(-3, -70.6), S(-8, -70), S(-10, -65), S(-14, -69), S(-19, -63.4), S(-22.6, -67.6), S(-28, -62.6)], STRAW, BURNT_STRAW, {"grain_angle": 1.57, "fray": 1.1, "bulge": 5.0, "low_dark": 0.45, "tone2": Color("15110f"), "stain": 0.7, "ash": 0.75})
	limb([V(-26, -71), V(-15, -72.6), V(-4, -73.6)], 0.7, 0.5, STRAW, SOOT, {"shadow": 0.3, "ash": 0.0})
	limb([V(-15, -79.4), V(-6, -80.6), V(3, -83), V(12, -80.6)], 0.6, 0.5, STRAW, SOOT, {"shadow": 0.3, "ash": 0.0})
	shape([S(-15, -76.4), S(-11.6, -77.8), S(-10, -74.4), S(-13.4, -73.2)], FLAT, Color("070606"), {"shadow": 0.0, "fray": 0.8})
	for s in [[-32, -65, -38, -59], [-17, -66, -20, -58.6], [26, -67, 30, -60.6], [-26, -72.6, -32, -73]]:
		limb([V(s[0], s[1]), V((s[0] + s[2]) * 0.5 + 0.6, (s[1] + s[3]) * 0.5), V(s[2], s[3])], 0.9, 0.4, STRAW, BURNT_STRAW, {"shadow": 0.0})
	part("Visual/Hat", "HatEmbers")
	fissure([V(19.6, -71), V(17, -72.4), V(16.2, -76), V(12, -77.6), V(10.6, -81.2), V(6.4, -80.2), V(3, -81), V(1.2, -76.6), V(-1.8, -75.6), V(-3.2, -71.2)], 0.8, 0.6)
	fissure([V(-15, -76), V(-11.8, -77.6), V(-10.2, -74.6)], 0.6, 0.4)
	# The arm: bone and burnt bandage.
	# The sword: the hero's own, longer, black, never cleaned, still hot.
	part("AimPivot/WeaponPivot", "Blade")
	shape([V(-13, 1), V(-10, -2.6), V(-4, -2.8), S(1, -2.4), S(1, 2.6), V(-5, 4.2), V(-11, 3.8)], CLOTH, CHAR_LIGHT, {"fold": 0.6, "bulge": 3.0, "grain_angle": 0.0})
	limb([V(-3, 0), V(17, 0)], 3.6, 3.4, LEATHER, COAL)
	for k in 5:
		limb([V(-1 + k * 3.4, -1.9), V(0.6 + k * 3.4, 1.9)], 0.8, 0.8, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2})
	shape([V(1, -2.9), V(6.4, -3.3), V(8, 0), V(6.4, 3), V(1, 2.8)], BONE, Color("6d665b"), {"bulge": 2.2, "ash": 0.0, "crack": 0.0})
	for x in [2.8, 4.8]:
		limb([V(x, -2.8), V(x + 0.3, 2.8)], 0.5, 0.4, FLAT, SOOT, {"shadow": 0.0})
	shape([S(16.4, -5), V(18, -6.4), S(20, -5), S(19.4, -1), S(20.4, 1), S(18.6, 2.6), S(16.4, 2)], IRON, GREY, {"bulge": 1.4})
	shape([S(20, -2.1), V(40, -3.0), V(66, -3.8), V(92, -4.4), S(124.4, -4.2), V(108, -0.4), S(98, 0.8), S(96, -0.8), S(94, 1.2), V(80, 1.8), S(63, 2.0), S(61.6, 0.6), S(60, 2.1), V(40, 2.1), S(20, 1.9)], STEEL, Color("6b6c70"), {"bulge": 1.9, "fray": 0.3, "stain": 0.7, "tone2": Color("1b1512"), "wear": 1.0})
	fissure([V(24, -0.4), V(38, 0.4), V(47, -0.8), V(60, 0.2), V(72, -1.2), V(88, -0.8), V(104, -2.2)], 1.1, 0.3)
	fissure([V(47, -0.8), V(51, -2.8)], 0.7, 0.3)
	fissure([V(72, -1.2), V(76, 1.0)], 0.7, 0.3)
