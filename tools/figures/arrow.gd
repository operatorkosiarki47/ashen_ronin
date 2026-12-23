extends "res://tools/paint/figure.gd"
## A black arrow: charred wood, crow feathers, a splinter of bone for a head.
## (enemies/arrow.gd wears it. Exactly as long as its hit area: -22 .. 22.)

func paint() -> void:
	part("Visual", "Shaft")
	limb([V(-20, 0), V(-6, 0.3), V(14, 0)], 2.1, 1.8, WOOD, COAL)
	shape([S(-8, -0.8), V(-14, -3), S(-22, -6.2), S(-20, -3.6), S(-21.6, -2.6), S(-19, -0.4)], FEATHER, Color("3a3b43"), {"grain_angle": 0.5})
	shape([S(-8, 0.8), V(-14, 3), S(-22, 6.2), S(-19.6, 3.4), S(-21.2, 2.4), S(-19, 0.4)], FEATHER, Color("2b2c33"), {"grain_angle": -0.5})
	for x in [9.0, 10.8]:
		limb([V(x, -1.6), V(x + 0.7, 1.6)], 0.9, 0.9, CLOTH, PALE, {"fold": 0.0})
	part("Visual", "Head")
	shape([S(12, -1), S(9.8, -4.6), V(16, -3.2), S(22.6, 0), V(16, 3.2), S(9.8, 4.6), S(12, 1)], BONE, WHITE_BONE, {"crack": 0.2, "ash": 0.0})
