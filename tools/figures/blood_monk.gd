extends "res://tools/paint/figure.gd"
## THE BLOOD MONK: he flayed himself to be heard, and nobody answered. A starved
## body in old bandages, a wreath of thorns standing behind his head like a halo,
## prayer papers nailed to him. One hand still prays. The other one kills.

const AIM := Vector2(14, -50)
const SKIN := Color("664840")
const MEAT := Color("43292a")
const ROBE := Color("371f20")
const WRAP := Color("958a78")
const THORN := Color("6d6052")


func paint() -> void:
	size = 1.1
	# The wreath of thorns.
	part("Visual", "CrownThorns")
	_wreath(20.0, 2.6, 0.0, THORN)
	_wreath(18.2, 1.9, 1.9, Color("4a4038"))
	for a in [-2.95, -2.6, -2.2, -1.85, -1.5, -1.2, -0.8, -0.45, -0.1, 0.35, 2.75, 3.3]:
		_thorn(a, 19.5, 7.0 + 4.0 * absf(sin(a * 5.3)))
	for a in [-2.4, -1.65, -0.95, -0.3, 3.0]:
		_thorn(a, 18.0, -5.0)
	for p in [[-14.5, -93.0, 0.12, 13.0], [-16.5, -78.0, 0.2, 15.0], [19.0, -96.0, -0.08, 9.0]]:
		_paper(p[0], p[1], 4.2, p[3], p[2])
	# The same wreath, smouldering: only when he meditates.
	part("Visual", "Halo")
	var ring: Array = []
	for k in 15:
		ring.append(_on_ring(-PI * 1.18 + k * TAU * 0.86 / 14.0, 19.4))
	limb(ring, 2.2, 1.0, EMBER, Color("f0a050"), {"tone2": Color("7a2c10"), "bulge": 1.1, "fray": 0.9})
	for a in [-2.6, -1.85, -1.2, -0.45, 0.2, 3.0]:
		limb([_on_ring(a, 19.0), _on_ring(a + 0.16, 27.0)], 1.7, 0.2, EMBER, Color("d8702c"), {"bulge": 0.8})
	# What is left of his robe, dragging behind.
	part("Visual", "Sash")
	shape([V(-6, -40), V(0, -38), V(-6, -24), V(-10, -10), S(-14, 1), S(-20, 0), S(-24, 2), S(-31, 0), V(-24, -12), V(-15, -26)], CLOTH, Color("2c1416"), {"tear": 10.0, "tear_from": 0.45, "tear_freq": 0.5, "fold": 1.4})
	limb([V(-8, -36), V(-15, -24), V(-20, -12), V(-28, -6)], 2.6, 1.6, CLOTH, WRAP, {"fold": 0.3, "stain": 0.8})
	# Bare feet, bone thin.
	part("Visual", "BackFoot")
	limb([V(-6, -26), V(-8.5, -15), V(-7.5, -3)], 5.0, 2.8, FLESH, MEAT, {"fibre": 0.6})
	shape([V(-9.5, -5), V(-6, -5), V(-3, -2), S(1, -0.6), S(0.6, 1), S(-10, 1)], FLESH, MEAT)
	limb([V(-10, -12), V(-6, -10.5)], 2.0, 2.0, CLOTH, PALE, {"fold": 0.0})
	limb([V(-10, -9), V(-5.6, -8)], 2.0, 2.0, CLOTH, PALE, {"fold": 0.0})
	part("Visual", "FrontFoot")
	limb([V(5, -28), V(10, -16), V(8.6, -3)], 5.4, 3.0, FLESH, SKIN, {"fibre": 0.7})
	shape([V(6.6, -5), V(10, -5.4), V(13.5, -2.4), S(18.5, -0.8), S(18, 1), S(6.4, 1)], FLESH, SKIN)
	for x in [13.6, 15.4]:
		limb([V(x, -1.6), V(x + 2.6, 0.2)], 0.6, 0.4, FLAT, SOOT, {"shadow": 0.0})
	for y in [-14.0, -11.2, -8.4]:
		limb([V(6.2, y + 1), V(9, y + 0.6), V(12, y - 0.8)], 2.4, 2.1, CLOTH, WRAP, {"fold": 0.0, "stain": 0.8})
	# The body: a cage with skin hung on it.
	part("Visual", "Body")
	shape([V(-8, -40), V(0, -41), V(7, -40), V(9.6, -31), V(13, -23), S(16.4, -14), S(11, -18), S(9.4, -11), S(4, -19), S(1, -13), S(-4, -17), S(-7, -7), S(-10, -15), S(-16, -12), V(-12.4, -24), V(-9.6, -32)], CLOTH, ROBE, {"tear": 6.0, "tear_from": 0.45, "tear_freq": 0.55, "fold": 1.5})
	shape([V(-2, -37), V(6, -37), V(8, -26), S(9, -14), S(5.6, -17), S(3.4, -11), S(0, -15)], CLOTH, Color("4e2d2c"), {"fold": 1.0, "tear": 4.0})
	shape([V(-12, -55), V(-9, -61), V(-3, -64.5), V(4, -64), V(10, -60), V(12.5, -54), V(10.5, -47), V(6, -41), V(7, -35), V(-7, -35), V(-6, -42), V(-10.5, -48)], FLESH, SKIN, {"fibre": 0.9, "fibre_freq": 1.6, "grain_angle": 0.7, "bulge": 5.0, "low_dark": 0.45})
	# Flayed: the ribs stand in the open.
	shape([V(0, -60), V(6, -60), V(10.5, -55), V(9.6, -48), V(5.5, -43), V(1, -46), V(-1.4, -53)], FLESH, OLD_BLOOD, {"ash": 0.0, "bulge": 2.0})
	for k in 5:
		var y: float = -57.6 + k * 3.1
		var out: float = [9.6, 11.2, 11.0, 9.4, 7.0][k]
		limb([V(-0.6, y - 1.6), V(4.5, y - 0.4), V(out, y + 1.8)], 1.5, 0.9, BONE, Color("8d7f6b"), {"crack": 0.0, "stain": 0.8})
	limb([V(-1, -60.5), V(-0.8, -52), V(0.6, -44.5)], 2.0, 1.2, BONE, Color("7d705f"), {"crack": 0.0})
	limb([V(-8.5, -60), V(-3, -61.8), V(5, -61), V(10, -58.6)], 1.7, 1.2, BONE, Color("85786a"), {"crack": 0.0})
	# Bandages around the hollow belly.
	for b in [[-6.8, -45.0, 6.6, -43.0], [-6.6, -41.4, 6.4, -42.6], [-7.6, -40.0, 7.2, -38.6]]:
		limb([V(b[0], b[1]), V(0, (b[1] + b[3]) * 0.5 + 1.0), V(b[2], b[3])], 2.9, 2.5, CLOTH, WRAP, {"fold": 0.15, "stain": 0.9, "tone2": MEAT})
	limb([V(-10.5, -58), V(-4, -50), V(2, -42.6)], 2.7, 2.4, CLOTH, Color("857b6b"), {"fold": 0.1, "stain": 0.9, "tone2": MEAT})
	# Papers nailed to him: prayers nobody read.
	part("Visual", "TabardPapers", Vector2(-2, -37))
	_paper(-6.6, -39.0, 5.0, 15.0, 0.16)
	_paper(3.4, -38.4, 5.2, 24.0, -0.1)
	_paper(-1.8, -38.4, 4.6, 11.0, 0.03)
	part("Visual", "Papers")
	_paper(-9.6, -58.5, 5.0, 12.5, 0.24)
	limb([V(-13.4, -60.4), V(-8.6, -57.6)], 1.5, 0.8, IRON, PALE)
	# The arm that prays, beads still wound around it.
	part("Visual", "PrayerArm")
	limb([V(8.6, -58), V(12.6, -52), V(13.4, -45.5)], 4.2, 3.0, FLESH, SKIN, {"fibre": 0.6})
	limb([V(13.6, -45), V(15.4, -53), V(15.0, -61)], 3.4, 2.4, FLESH, Color("735046"), {"fibre": 0.6})
	limb([V(12.6, -49.8), V(16.8, -48.8)], 2.2, 2.2, CLOTH, WRAP, {"fold": 0.0, "stain": 0.8})
	limb([V(13.0, -53), V(17.2, -52)], 2.2, 2.2, CLOTH, WRAP, {"fold": 0.0, "stain": 0.8})
	for f in [[14.2, -60, 14.0, -69.4], [15.4, -60, 15.8, -70.2], [16.4, -60, 17.4, -68.4]]:
		limb([V(f[0], f[1]), V((f[0] + f[2]) * 0.5 + 0.3, -65), V(f[2], f[3])], 1.7, 0.9, FLESH, Color("7f5c50"), {"ash": 0.0})
	for k in 9:
		var t: float = k / 8.0
		shape(oval(lerpf(17.2, 12.6, t) + sin(t * PI) * 3.0, -58.0 + sin(t * PI) * 12.0, 1.25, 1.25), WOOD, Color("2e2622"), {"gloss": 0.35, "bulge": 1.2})
	# The arm that kills: only the shoulder, the rest strikes.
	part("Visual", "Shoulder")
	limb([V(-8.6, -58.6), V(-7.6, -52), V(-2, -47.6)], 5.2, 4.2, FLESH, Color("735046"), {"fibre": 0.8})
	limb([V(-11.2, -55.6), V(-5.0, -54)], 2.6, 2.4, CLOTH, WRAP, {"fold": 0.0, "stain": 0.9, "tone2": MEAT})
	# Loose ends of the bandage over his eyes.
	part("Visual", "TailBind", Vector2(1, -77))
	limb([V(2, -77), V(-6, -76), V(-13, -72), V(-20, -73.6)], 3.0, 1.5, CLOTH, WRAP, {"fold": 0.3, "stain": 0.9, "tone2": MEAT})
	limb([V(2, -76), V(-4, -72), V(-8, -65), V(-13, -61)], 2.6, 1.2, CLOTH, Color("7a7061"), {"fold": 0.3, "stain": 0.9})
	part("Visual", "Head")
	limb([V(-1, -61), V(2.4, -66), V(6.5, -71)], 6.4, 4.6, FLESH, MEAT, {"fibre": 0.9})
	limb([V(1.6, -61.4), V(6.6, -66.4)], 0.9, 0.7, FLESH, SKIN, {"shadow": 0.3})
	shape([V(0.4, -76), V(1.4, -83), V(6.4, -87), V(11.6, -85), V(14.4, -79.6), S(15.2, -75.6), V(13.4, -74), S(13.8, -70.4), V(11, -66), V(7.6, -66.6), V(6, -71), V(2.6, -72)], FLESH, SKIN, {"fibre": 0.5, "grain_angle": 0.4, "bulge": 4.0})
	shape([V(8.6, -73.4), S(13.8, -73.2), S(13.2, -69.4), V(10.6, -68), V(8.8, -70)], FLESH, SOOT, {"ash": 0.0, "bulge": 1.0})
	for x in [10.0, 11.5, 13.0]:
		limb([V(x, -73.2), V(x + 0.2, -71.6)], 0.9, 0.5, BONE, BONES, {"crack": 0.0, "shadow": 0.0})
	limb([V(0.2, -80.4), V(7, -78.6), V(14.8, -79.4)], 3.3, 3.1, CLOTH, Color("a3998a"), {"fold": 0.1, "stain": 0.4})
	limb([V(0.4, -76.6), V(7, -77.4), V(14.9, -76.8)], 3.0, 2.6, CLOTH, WRAP, {"fold": 0.1, "stain": 0.5})
	shape([V(9, -79.6), V(13.6, -79.4), V(13.4, -76), S(12.4, -71.4), S(11.6, -75.6), S(10.4, -73.4)], FLAT, Color("241012"), {"shadow": 0.0, "stain": 0.6})
	# Thorns driven through the brow.
	for t in [[3.0, -84, -1.0, -91], [7.4, -86, 6.6, -94], [11.6, -84, 15.4, -91], [13.6, -80.6, 19.4, -83.4]]:
		limb([V(t[0], t[1]), V(t[2], t[3])], 1.8, 0.2, WOOD, THORN)
	part("Visual", "EyeEmber")
	shape(oval(12.0, -77.8, 1.0, 0.8), EMBER, FIRE, {"bulge": 0.8})
	# The fist.
	part("AimPivot/FistPivot", "Fist")
	limb([V(-17, 1.6), V(-8, 0.6), V(3, 0)], 6.0, 5.4, FLESH, Color("553832"), {"fibre": 1.0, "ash": 0.0})
	for x in [-10.0, -6.8, -3.6, -0.4]:
		limb([V(x, -3.7), V(x + 1.9, 3.7)], 2.6, 2.6, CLOTH, Color("7f7565"), {"fold": 0.0, "stain": 0.8, "tone2": MEAT, "ash": 0.0})
	shape([V(1.5, -5), V(5, -7), V(11, -6.8), S(14.6, -4.4), V(14.4, 0), S(14.8, 4), V(11, 6.8), V(5, 6.6), V(2, 4)], FLESH, Color("634239"), {"ash": 0.0})
	for y in [-3.4, 0.1, 3.5]:
		limb([V(8, y), V(14.4, y * 0.95)], 0.8, 0.6, FLAT, OLD_BLOOD, {"shadow": 0.0})
	limb([V(5.4, -7), V(7.4, 0), V(6, 6.8)], 3.4, 3.2, CLOTH, Color("8c8271"), {"fold": 0.0, "stain": 0.8, "tone2": MEAT, "ash": 0.0})
	for y in [-4.6, -1.6, 1.8, 4.8]:
		limb([V(12.6, y), V(16, y * 1.1)], 1.7, 0.3, IRON, Color("8d8a84"), {"ash": 0.0})


func _on_ring(a: float, r: float) -> Vector3:
	var w: float = r * (1.0 + 0.045 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 7.0))
	return V(4.0 + cos(a) * w, -80.0 + sin(a) * w * 1.04)


func _wreath(r: float, wide: float, phase: float, color: Color) -> void:
	var line: Array = []
	for k in 17:
		var a: float = -PI * 1.22 + k * TAU * 0.9 / 16.0
		line.append(_on_ring(a, r + 1.7 * sin(a * 5.0 + phase)))
	limb(line, wide, wide * 0.6, WOOD, color, {"fray": 0.5})


func _thorn(a: float, r: float, long: float) -> void:
	limb([_on_ring(a, r), _on_ring(a + 0.05 + 0.02 * long, r + long)], 2.0, 0.2, WOOD, THORN)


## A strip of prayer paper hanging from (x, y), with faded brush marks.
func _paper(x: float, y: float, w: float, h: float, turn: float) -> void:
	var to := Vector2(x, y)
	shape(moved([S(-w * 0.5, 0), S(w * 0.5, -0.4), V(w * 0.55, h * 0.5), S(w * 0.42, h), S(w * 0.1, h * 0.9), S(-w * 0.3, h * 1.02), V(-w * 0.44, h * 0.5)], to, turn), CLOTH, Color("a0947f"), {"fold": 0.25, "stain": 0.6, "bulge": 1.0, "ash": 0.1})
	limb(moved([V(0.2, h * 0.14), V(-0.3, h * 0.4), V(0.3, h * 0.78)], to, turn), 0.9, 0.5, FLAT, Color("3a1413"), {"shadow": 0.0, "fray": 0.5})
	for k in 3:
		var yy: float = h * (0.24 + 0.2 * k)
		limb(moved([V(-w * 0.28, yy), V(w * 0.3, yy - 0.5)], to, turn), 0.7, 0.5, FLAT, Color("3a1413"), {"shadow": 0.0})
