extends "res://tools/paint/figure.gd"
## A splinter of grave ice (the Frost Widow throws them; enemies/arrow.gd wears it).

const ICE := {"bulge": 2.2, "depth": 1.0, "fray": 0.2, "dent": 0.5, "dent_freq": 0.5, "crack": 0.5, "crack_freq": 0.3, "gloss": 0.9, "wear": 1.0, "stain": 0.3, "ash": 0.0, "ink": 0.35, "low_dark": 0.0, "bevel_blade": 1.0}

func paint() -> void:
	part("Visual", "Shaft")
	shape([S(-22, 0.5), S(-13, -3.4), S(-9, -2), S(-4, -4.4), S(6, -3.2), S(2, 2.6), S(-8, 3.8), S(-14, 2.2)], ICE, Color("7f93a0"), {"tone2": Color("35424d")})
	shape([S(-17, -2.4), S(-21, -6.2), S(-10, -3)], ICE, Color("93a5b0"), {"bulge": 1.0})
	part("Visual", "Head")
	shape([S(-3, -3.6), S(8, -4.6), S(22.6, 0), S(9, 3.4), S(-2, 3)], ICE, Color("c3d2da"), {"tone2": Color("6a7e8b")})
