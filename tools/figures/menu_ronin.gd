extends "res://tools/paint/figure.gd"
## THE RONIN OF THE MENU: on his knees with his back to us, the hat bowed, the
## cloak spread on the ash, his sword planted like one more grave. The loose
## cloth and the scarf's tails are drawn live by ui/menu_backdrop.gd.
## (0, 0) = under his knees.

func paint() -> void:
	part("Hero", "Sword")
	shape([S(28, 5), V(26.9, -10), S(26.4, -31), S(30.0, -31), V(30.2, -14)], STEEL, Color("8f9296"), {"grain_angle": 1.57, "bulge": 1.5, "fray": 0.35})
	limb([V(28.2, -33), V(28.6, -41), V(28.3, -50)], 2.6, 2.3, LEATHER, COAL)
	for y in [-46.5, -49.0]:
		limb([V(27.0, y + 0.8), V(29.8, y - 0.8)], 0.6, 0.6, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2, "ash": 0.0})
	shape([S(22.6, -31.6), V(25, -33.6), V(28.2, -34), V(32, -33.4), S(34.2, -31.4), V(31, -30.4), V(26, -30.4)], IRON, GREY, {"bulge": 1.3})
	part("Hero", "Body")
	# the soles of his feet, tucked under him
	limb([V(-9, 1), V(-10, 4.4)], 5.0, 3.6, LEATHER, Color("4c4338"))
	limb([V(6, 1), V(8, 4.6)], 5.0, 3.6, LEATHER, Color("463e34"))
	# the cloak pooled on the ash around him
	shape([V(-17, -12), V(0, -16), V(17, -12), V(25, -5), S(36, 2), S(27, 3.6), S(16, 3), V(9, 1.6), V(0, 2.4), V(-8, 1.4), S(-18, 3.4), S(-34, 4.4), S(-52, 3.6), V(-38, -1.4), V(-26, -5)], CLOTH, Color("2f2e33"), {"tear": 4.0, "tear_from": 0.7, "tear_freq": 0.5, "fold": 1.5, "fold_freq": 0.3, "bulge": 4.0, "ash": 0.8})
	# he sits on his heels: wide hips, a narrow waist, a bent back
	shape([V(-12, -27), V(0, -29), V(12, -27), V(18, -15), V(20, -5), S(17, 0), V(8, -1.4), V(0, 0.4), V(-9, -1.4), S(-18, 0.4), V(-20, -6), V(-18, -15)], CLOTH, Color("3b3a3f"), {"fold": 1.7, "fold_freq": 0.34, "bulge": 8.0, "ash": 0.5, "tear": 2.0, "tear_from": 0.8})
	shape([V(-13, -45), V(-5, -50), V(6, -50), V(14, -44), V(14.5, -34), V(11, -24), V(0, -22.6), V(-11, -24), V(-15, -34)], CLOTH, Color("47464b"), {"fold": 1.3, "fold_freq": 0.26, "bulge": 8.0, "ash": 0.35})
	limb([V(-12.4, -26), V(0, -24), V(12, -26)], 2.6, 2.6, CLOTH, Color("1c1b1f"), {"fold": 0.6})
	limb([V(-3, -25), V(-6, -17), S(-5, -9)], 2.4, 1.6, CLOTH, Color("232226"), {"fold": 0.4})
	# the empty scabbard at his hip
	limb([V(-7, -23), V(-22, -13), V(-38, -7)], 2.6, 2.0, LEATHER, Color("1a191c"), {"gloss": 0.5, "ash": 0.3})
	# one hand hangs, the other holds on to the sword
	limb([V(-12, -43), V(-19, -31), V(-17, -17)], 8.0, 6.4, CLOTH, Color("3f3e43"), {"fold": 1.2, "ash": 0.4})
	limb([V(-17, -16), V(-16, -10)], 3.2, 2.4, FLESH, Color("7a6a5c"))
	limb([V(12, -43), V(21, -34), V(27, -39)], 8.0, 5.0, CLOTH, Color("515055"), {"fold": 1.2, "ash": 0.5})
	limb([V(26, -38.6), V(29.4, -41), V(28.6, -43.4)], 4.0, 3.4, FLESH, Color("857465"))
	# a torn mantle over the shoulders
	shape([S(-17, -34), V(-16, -44), V(-7, -51), V(7, -51.5), V(16, -44), S(18.5, -36), S(13, -33), S(9.5, -37), S(4, -29), S(-1, -35), S(-5, -28), S(-10, -35)], CLOTH, Color("55545a"), {"tear": 4.0, "tear_from": 0.6, "fold": 1.2, "bulge": 6.0, "ash": 0.7})
	part("Hero", "Scarf")
	shape([V(-8, -50), V(-4, -54.5), V(4, -55), V(9, -51), V(8.5, -46), V(1, -43), V(-6, -45)], CLOTH, Color("4e2220"), {"grain_angle": 0.2, "fold": 1.2, "fold_freq": 0.5, "ash": 0.3})
	part("Hero", "Hat")
	shape([S(-26, -46.6), V(-17, -53), V(-7, -60), S(2.4, -65.6), S(4.4, -65), V(13, -58), V(21, -50.6), S(28, -43), S(20.6, -43.6), S(18, -41.2), S(13.6, -43.4), V(1, -43.6), S(-8, -44.6), S(-12, -48), S(-16, -44.6), S(-20.6, -46.8)], STRAW, Color("776c59"), {"grain_angle": 1.57, "fray": 1.0, "bulge": 5.0, "low_dark": 0.55, "ash": 0.55})
	limb([V(-14, -54.6), V(-4, -53), V(6, -52.4), V(18, -52.6)], 0.8, 0.8, STRAW, Color("2a241c"), {"shadow": 0.2, "fibre": 0.2})
	limb([V(-6, -60), V(2, -58.8), V(12, -58.8)], 0.7, 0.7, STRAW, Color("2a241c"), {"shadow": 0.2, "fibre": 0.2})
