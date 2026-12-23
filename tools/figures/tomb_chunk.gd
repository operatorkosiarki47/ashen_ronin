extends "res://tools/paint/figure.gd"
## What the Stone Rhino throws (enemies/arrow.tscn wears it, see rhino.gd): a
## corner of a headstone, half a cross still on it. Flies along +x.

func paint() -> void:
	part("Visual", "Chunk")
	shape([S(-12, -5), V(-6, -13), S(3, -13), S(10, -11), S(16, -2), S(11, 6), S(9, 12), S(0, 11), S(-7, 13), S(-14, 6)], STONE, Color("4a4745"), {"bulge": 3.0, "crack": 0.4, "crack_freq": 0.12})      # its broken thickness
	shape([S(-15, -5), V(-11, -12), V(-4, -14.6), S(4, -13), S(6, -8), S(10, -6.4), S(12, 0), S(7, 3), S(7.6, 8), S(0, 8), S(-4, 10.6), S(-13, 7)], STONE, Color("a5a099"), {"bulge": 2.4, "crack": 1.0, "crack_freq": 0.12, "ash": 0.1, "tone2": Color("4a4039")})
	limb([V(-3, -11), V(-4, 6)], 3.4, 3.0, STONE, Color("55504c"), {"crack": 0.0, "ash": 0.0, "shadow": 0.0})
	limb([V(-11, -4.4), V(6, -4)], 3.0, 3.0, STONE, Color("55504c"), {"crack": 0.0, "ash": 0.0, "shadow": 0.0})
	limb([V(-2.4, -11), V(-3.4, 6)], 1.2, 1.0, STONE, Color("c9c3b8"), {"crack": 0.0, "ash": 0.0, "shadow": 0.0})
	limb([V(1, 1.6), V(6, 1.8)], 1.1, 0.8, FLAT, Color("2b2826"), {"shadow": 0.0})
	limb([V(0.6, 5), V(4.6, 5)], 1.1, 0.8, FLAT, Color("2b2826"), {"shadow": 0.0})
