extends "res://tools/paint/figure.gd"
## A throwing knife ground from bone and black iron (the Fox and the Hollow
## Ronin throw it; it flies like an arrow and is as long as one).

func paint() -> void:
	part("Visual", "Shaft")
	shape([S(-22, -1.6), S(-18, -3), V(-14, -1.4), V(-4, -1.6), S(-3, -3.4), S(-1, -3.4), S(-1, 3.4), S(-3, 3.4), V(-4, 1.6), V(-14, 1.4), S(-18, 3), S(-22, 1.6)], IRON, COAL)
	for x in [-13.0, -10.6, -8.2]:
		limb([V(x, -1.8), V(x + 1.0, 1.8)], 1.1, 1.1, CLOTH, Color("4d2321"), {"fold": 0.0})
	part("Visual", "Head")
	shape([S(-1, -2.6), V(8, -4), V(15, -3), S(22.6, 0.4), V(13, 2.2), S(-1, 2.6)], STEEL, Color("b4b6b8"), {"bulge": 2.0, "fray": 0.3})
