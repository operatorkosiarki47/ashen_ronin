extends "res://tools/paint/figure.gd"
## THE BLACK SUN: the robe of a dead saint, twice the height of a man, with
## nobody in it. Where a face should be hangs the sun itself: a black disc in a
## thin burning ring. Behind it the halo they carved for him, broken in three.
## Two withered arms still pray; the third holds the hand of a great sundial.

const ROBE := Color("5a585c")
const ROBE_DARK := Color("2b2a2f")
const LINEN := Color("85806f")
const HALO := Color("77716a")
const OLD_GOLD := Color("6f5f42")
const HOT := Color("e07a34")
const SUN := Vector2(2, -139)      # the middle of the disc


## A crescent of carved stone around the sun, from angle a to b, with teeth.
func halo_piece(a: float, b: float, near: float, far: float, teeth: int, color: Color) -> void:
	var out: Array = []
	var n: int = 12
	for k in n + 1:
		var t: float = lerpf(a, b, float(k) / n)
		out.append(S(SUN.x + cos(t) * far, SUN.y + sin(t) * far) if k == 0 or k == n else V(SUN.x + cos(t) * far, SUN.y + sin(t) * far))
	for k in range(n, -1, -1):
		var t: float = lerpf(a, b, float(k) / n)
		out.append(S(SUN.x + cos(t) * near, SUN.y + sin(t) * near) if k == 0 or k == n else V(SUN.x + cos(t) * near, SUN.y + sin(t) * near))
	for k in teeth:      # the rays, under the ring
		var t: float = lerpf(a, b, (k + 0.5) / teeth)
		var long: float = 15.0 if k % 2 == 0 else 8.0
		var c := Vector2(cos(t), sin(t))
		var s: Vector2 = c.orthogonal() * 2.9
		var root: Vector2 = SUN + c * (far - 2.0)
		shape([S(root.x + s.x, root.y + s.y), S(root.x + c.x * long, root.y + c.y * long), S(root.x - s.x, root.y - s.y)], STONE, color.darkened(0.12), {"grain_angle": t, "crack": 0.3, "bulge": 2.0})
	shape(out, STONE, color, {"bulge": 3.0, "crack": 0.8, "ash": 0.4})
	for k in teeth * 2:  # letters nobody reads
		var t: float = lerpf(a, b, (k + 0.6) / (teeth * 2.0))
		var m: float = (near + far) * 0.5
		limb([V(SUN.x + cos(t) * (m - 2.2), SUN.y + sin(t) * (m - 2.2)), V(SUN.x + cos(t + 0.03) * (m + 2.2), SUN.y + sin(t + 0.03) * (m + 2.2))], 1.0, 0.8, FLAT, SOOT, {"shadow": 0.0})


func hand(x: float, y: float, turn: float, color: Color) -> void:
	for k in 4:
		var a: float = turn + (k - 1.5) * 0.17
		limb([V(x, y), V(x + cos(a) * 5.0, y + sin(a) * 5.0), V(x + cos(a + 0.12) * (10.0 - absf(k - 1.4)), y + sin(a + 0.12) * (10.0 - absf(k - 1.4)))], 1.5, 0.6, BONE, color, {"crack": 0.0})
	shape(oval(x, y, 2.6, 2.2, turn), BONE, color, {"crack": 0.0})


func paint() -> void:
	size = 1.12
	# The halo, broken in three.
	part("Visual", "HaloRing")
	halo_piece(2.3, 4.05, 27.0, 36.0, 7, HALO.darkened(0.1))
	part("Visual", "HaloShardA")
	halo_piece(4.2, 5.35, 28.0, 37.0, 5, HALO)
	part("Visual", "HaloShardB")
	halo_piece(5.5, 6.95, 27.0, 36.0, 5, HALO.darkened(0.05))
	# What hangs behind.
	part("Visual", "Tatters", Vector2(-4, -108))
	shape([V(-10, -110), V(2, -112), V(2, -60), V(-4, -24), S(-9, 6), S(-15, -6), S(-20, 8), S(-26, -7), S(-36, 7), S(-37, -8), S(-48, -1), V(-37, -26), V(-26, -58), V(-17, -88)], CLOTH, ROBE_DARK, {"tear": 16.0, "tear_from": 0.45, "tear_freq": 0.42, "fold": 1.7, "ash": 0.4})
	limb([V(-14, -92), V(-25, -56), V(-32, -28), V(-45, -9)], 4.0, 0.9, CLOTH, Color("47454b"), {"fold": 0.4, "fray": 1.2})
	# Two old arms, still praying.
	part("Visual", "ArmsBack")
	limb([V(-10, -104), V(-22, -95), V(-27, -80)], 6.6, 4.4, CLOTH, ROBE_DARK, {"fold": 1.0})
	shape([S(-31, -86), V(-24, -88), V(-19, -80), S(-17, -64), S(-22, -70), S(-25, -58), S(-28, -70), S(-34, -62), V(-33, -76)], CLOTH, Color("434147"), {"tear": 7.0, "tear_from": 0.5, "fold": 1.2})
	limb([V(-26, -80), V(-24, -92), V(-19, -103)], 2.6, 1.9, BONE, BONES, {"crack": 0.0, "stain": 0.8})
	hand(-18.4, -104.6, -1.1, BONES)
	# The robe.
	part("Visual", "Body")
	shape([V(-10, -113), V(0, -117), V(11, -113), V(17, -100), V(15, -80), V(12, -62), V(17, -40), V(24, -18), S(27, 4), S(20, -6), S(15, 7), S(9, -5), S(3, 8), S(-4, -5), S(-10, 7), S(-16, -5), S(-25, 5), V(-22, -20), V(-14, -52), V(-13, -76), V(-17, -98)], CLOTH, ROBE, {"tear": 13.0, "tear_from": 0.66, "tear_freq": 0.42, "fold": 2.0, "fold_freq": 0.22, "bulge": 7.0, "ash": 0.35, "tone2": Color("1d1c20")})
	limb([V(12, -60), V(16, -36), V(21, -12), V(24, 1)], 2.6, 1.6, CLOTH, Color("6e6b6a"), {"fold": 0.2, "shadow": 0.4})
	limb([V(-11, -60), V(-15, -36), V(-20, -12), V(-23, 1)], 2.2, 1.4, CLOTH, Color("3a383d"), {"fold": 0.2, "shadow": 0.3})
	# Open over the breast: a hollow, and a coal in it.
	shape([V(1, -110), V(9, -106), V(13, -94), V(12, -80), V(8, -70), S(5, -62), V(1, -72), V(-2, -88)], FLAT, Color("09090b"), {"shadow": 0.7})
	part("Visual", "GlowHeart")
	shape([V(4.6, -97), V(9.4, -93), V(9.6, -85), V(6, -79), V(2.4, -86)], EMBER, HOT, {"bulge": 3.0, "fray": 1.6})
	part("Visual", "Ribs")
	for k in 6:
		var y: float = -106.0 + k * 6.0
		var out: float = [9.0, 11.6, 12.8, 12.6, 11.0, 8.6][k]
		limb([V(0.4 + k * 0.2, y), V(6.0, y - 1.8), V(out, y + 3.0)], 2.2, 1.1, BONE, Color("8f8573") if k % 2 == 0 else Color("7b7263"), {"crack": 0.0, "stain": 0.7})
	limb([V(1.6, -110), V(0.6, -92), V(2.8, -74), V(5, -64)], 2.8, 2.0, BONE, Color("756c5d"), {"crack": 0.0, "dent": 1.2})
	# Its stole: the sun they used to pray to, sewn on over and over.
	part("Visual", "TabardStole", Vector2(-4, -112))
	shape([V(-10.4, -112), V(-3.6, -114), V(-3.4, -90), V(-5, -64), V(-3.6, -38), S(-3, -14), S(-6, -19), S(-8.4, -11), S(-11.6, -17), V(-11.4, -42), V(-11.8, -70)], CLOTH, LINEN, {"fold": 0.6, "tear": 5.0, "tear_from": 0.7, "stain": 0.9, "tone2": Color("3a2a22")})
	for y in [-98.0, -74.0, -50.0, -29.0]:
		shape(oval(-7.4, y, 2.5, 2.5), FLAT, Color("1a1012"), {"shadow": 0.0})
		for j in 8:
			var a: float = TAU * j / 8.0
			limb([V(-7.4 + cos(a) * 3.0, y + sin(a) * 3.0), V(-7.4 + cos(a) * 4.7, y + sin(a) * 4.7)], 0.7, 0.4, FLAT, Color("401416"), {"shadow": 0.0})
	part("Visual", "Rope")
	limb([V(-14, -62), V(-6, -58.4), V(4, -58.6), V(13, -62.6)], 2.8, 2.6, IRON, OLD_GOLD, {"dent": 1.6, "dent_freq": 0.8})
	# The sleeve of the arm that kills.
	part("Visual", "TatterSleeve")
	shape([V(-6, -110), V(2, -110), V(7, -98), V(10, -84), V(15, -72), S(21, -62), S(13, -64), S(11, -51), S(6, -61), S(1, -49), S(-1, -62), V(-4, -78), V(-8, -96)], CLOTH, Color("4c4a4f"), {"tear": 9.0, "tear_from": 0.5, "tear_freq": 0.5, "fold": 1.6})
	# The mantle: vestments of all who served it.
	part("Visual", "CloakMantle", Vector2(0, -112))
	shape([V(-4, -117), V(-15, -112), S(-24, -100), S(-19, -99), S(-20, -86), S(-13, -94), S(-9, -80), S(-4, -92), V(2, -98), S(8, -88), S(11, -98), S(18, -86), S(18, -97), S(25, -95), V(17, -110), V(6, -117)], CLOTH, Color("6d6760"), {"fold": 1.5, "tear": 6.0, "tear_from": 0.45, "tear_freq": 0.5, "stain": 0.9, "ash": 0.6})
	for x in [-13.0, -6.0, 1.5, 9.0, 15.0]:
		limb([V(x, -111 + absf(x) * 0.16), V(x + 0.6, -104 + absf(x) * 0.2)], 1.2, 0.8, IRON, OLD_GOLD, {"ash": 0.0})
	# The neck is a candle stump, still dripping.
	part("Visual", "HeadStump")
	shape([S(-4, -112), V(-4.6, -118), S(-3.4, -124), V(2, -126), S(7, -124), V(8, -117), S(7.6, -112), V(4, -109), S(1, -113), V(-1, -108.6)], BONE, Color("8a8170"), {"crack": 0.0, "dent": 0.8, "bulge": 3.0, "stain": 0.7})
	# The rays: nails of black iron, driven in from every side.
	part("Visual", "CrownRays", SUN)
	for k in 15:
		var a: float = TAU * k / 15.0 + 0.11
		var long: float = [16.0, 9.0, 12.0][k % 3]
		var c := Vector2(cos(a), sin(a))
		var s: Vector2 = c.orthogonal() * 1.6
		var root: Vector2 = SUN + c * 15.0
		var tip: Vector2 = SUN + c * (18.0 + long)
		shape([S(root.x + s.x, root.y + s.y), S(tip.x, tip.y), S(root.x - s.x, root.y - s.y)], IRON, Color("56524e"), {"grain_angle": a, "bulge": 1.5, "ash": 0.0, "tone2": RUST})
	# The ring of fire, and the dark in it.
	part("Visual", "GlowCorona", SUN)
	shape(oval(SUN.x, SUN.y, 19.4, 19.4), EMBER, Color("c96f3a"), {"bulge": 3.0, "fray": 1.6, "fray_freq": 0.5, "tone2": Color("7a2a10")})
	part("Visual", "Head")
	shape(oval(SUN.x, SUN.y, 17.6, 17.6), FLAT, Color("050506"), {"fray": 0.5, "shadow": 0.0, "stain": 0.0, "ink": 0.0})
	# (closed until its second life: enemies/black_sun.gd opens it)
	part("Visual", "EyeSun", SUN + Vector2(1.5, 0))
	var e: Vector2 = SUN + Vector2(1.5, 0)
	shape([S(e.x - 13, e.y), V(e.x - 6, e.y - 5.6), V(e.x + 1, e.y - 7), V(e.x + 8, e.y - 4.8), S(e.x + 13, e.y), V(e.x + 7, e.y + 5), V(e.x, e.y + 6.4), V(e.x - 7, e.y + 4.6)], EMBER, Color("cfc3aa"), {"bulge": 3.0, "tone2": Color("5b3a28"), "fray": 0.5})
	for t in [[-6.0, 4.4, 5.0], [-1.0, 6.0, 9.0], [4.6, 5.4, 6.0]]:      # it weeps
		limb([V(e.x + t[0], e.y + t[1] - 1.5), V(e.x + t[0] + 0.4, e.y + t[1] + t[2])], 1.5, 0.5, EMBER, Color("a89a80"), {"tone2": Color("4a2c1e")})
	shape(oval(e.x + 1.4, e.y - 0.4, 5.6, 5.6), EMBER, Color("8a3a18"), {"tone2": Color("3a1208"), "bulge": 2.0, "fray": 0.7})
	shape(oval(e.x + 1.4, e.y - 0.4, 4.2, 4.2), FLAT, Color("040304"), {"shadow": 0.0, "ink": 0.0})
	# The hand of a sundial, as long as two men.
	part("AimPivot/WeaponPivot", "Blade")
	shape([V(-18, 2), V(-12, -3.4), V(-4, -3.8), S(3, -3), S(3, 3.4), V(-6, 5.4), V(-14, 4.8)], CLOTH, Color("4c4a4f"), {"fold": 0.7, "bulge": 3.0, "grain_angle": 0.0})
	limb([V(-12, 0), V(20, 0)], 3.4, 3.4, IRON, OLD_GOLD, {"dent": 1.0, "ash": 0.0})
	hand(4, 0, 0.1, BONES)
	for r in [[24.0, 10.5], [24.0, 7.4]]:      # the dial it was torn from
		pass
	var ring: Array = []
	for k in 13:
		var a: float = 0.6 + (TAU - 1.2) * k / 12.0
		ring.append(V(28 + cos(a) * 9.6, sin(a) * 9.6))
	limb(ring, 3.0, 2.4, IRON, Color("7d7364"), {"dent": 0.8, "ash": 0.0, "tone2": RUST})
	for k in 7:
		var a: float = 0.9 + (TAU - 1.8) * k / 6.0
		limb([V(28 + cos(a) * 10.4, sin(a) * 10.4), V(28 + cos(a) * 15.5, sin(a) * 15.5)], 2.2, 0.5, IRON, Color("8b8170"), {"ash": 0.0})
	shape([S(20, -2.6), V(52, -4.4), V(96, -3.6), V(136, -2.0), S(168, 0.2), V(134, 1.6), V(94, 3.4), V(52, 4.2), S(20, 2.8)], STEEL, Color("8f8e8c"), {"bulge": 2.6, "fray": 0.3, "stain": 0.5, "wear": 1.0, "tone2": Color("2a211c")})
	limb([V(30, 0), V(80, -0.2), V(140, 0)], 1.1, 0.4, EMBER, Color("c4561f"), {"fray": 0.7})
