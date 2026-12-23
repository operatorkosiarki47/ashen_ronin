extends "res://tools/paint/figure.gd"
## THE IRON WARDEN: a walking cathedral with nobody inside. Spires for
## shoulders, an arched window for a chest where one ember still smoulders,
## a broken crown of horns, and a tombstone for a sword.

const AIM := Vector2(0, -60)
const PLATE := Color("5b5a5e")
const PLATE_DARK := Color("37363a")
const CARVED := {"fold": 0.0, "shadow": 0.25, "ash": 0.0, "wear": 0.1}

func paint() -> void:
	part("Visual", "Cape", Vector2(-12, -120))
	shape([S(-30, -118), V(-12, -126), V(6, -120), V(6, -60), V(0, -14), S(-10, 0), S(-51, 1), V(-50, -22), V(-43, -60), V(-37, -96)], CLOTH, Color("232328"), {"tear": 13.0, "tear_from": 0.5, "tear_freq": 0.26, "fold": 1.6, "fold_freq": 0.22})
	shape([V(-33, -112), V(-20, -118), V(-16, -70), S(-20, -22), S(-40, -10), V(-39, -50), V(-35, -84)], CLOTH, Color("38363b"), {"tear": 22.0, "tear_from": 0.4, "tear_freq": 0.3, "fold": 1.5, "shadow": 0.3})
	part("Visual", "BackLeg")
	_leg(-17, -3, PLATE_DARK)
	part("Visual", "LegFront")
	_leg(11, 0, Color("545257"))
	part("Visual", "ArmBack")
	limb([V(-29, -112), V(-35, -98), V(-37, -86)], 9, 7, IRON, PLATE_DARK)
	limb([V(-37, -86), V(-24, -72), V(-3, -60)], 8, 5.5, IRON, PLATE_DARK)
	shape([S(-29, -88), V(-35, -94), S(-49, -91), V(-41, -83), S(-35, -78)], IRON, Color("4a484c"), {"bulge": 2.5})
	limb([V(-33, -80), V(-24, -73.5), V(-12, -66)], 1.1, 0.8, IRON, SOOT, CARVED)
	part("Visual", "Body")
	# Skirts of rag and mail, then the hip plates.
	shape([S(-17, -74), V(0, -72), S(17, -74), V(25, -50), V(35, -26), S(41, -8), S(-41, -6), V(-34, -28), V(-25, -50)], CLOTH, Color("3b393c"), {"tear": 20.0, "tear_from": 0.5, "tear_freq": 0.34, "fold": 1.5})
	_hip([S(-17, -73), V(-5, -70), V(-8, -48), S(-15, -30), V(-23, -33), S(-31, -41), V(-25, -58)], -1.0)
	_hip([S(18, -73), V(7, -70), V(10, -46), S(18, -26), V(25, -30), S(32, -38), V(26, -57)], 1.0)
	# The breastplate: wide above, starved below.
	shape([S(-30, -117), V(-17, -124), V(0, -127), V(17, -124), S(30, -117), V(28, -104), V(20, -88), V(15, -73), V(0, -67), V(-14, -73), V(-20, -88), V(-28, -104)], IRON, PLATE, {"bulge": 8.0, "tone2": RUST, "crack": 0.5, "crack_freq": 0.07})
	for f in [[-13, -76, -24, -110], [-11, -73, -17, -114], [15, -75, 25, -109], [13, -72, 20, -113]]:
		limb([V(f[0], f[1]), V((f[0] + f[2]) * 0.52, (f[1] + f[3]) * 0.5), V(f[2], f[3])], 0.7, 1.7, IRON, SOOT, CARVED)
	# The window in his chest: an arch, and nothing behind it.
	shape([S(2, -123), V(12, -110), V(15, -96), S(12.5, -77), S(-8.5, -77), V(-11, -96), V(-8, -110)], IRON, Color("7d7a78"), {"bulge": 1.8, "tone2": RUST})
	shape([S(2, -118.5), V(9.5, -108), V(12, -95), S(10, -80), S(-6, -80), V(-8, -95), V(-5.5, -108)], FLAT, Color("0b0a0b"), {"shadow": 0.0})
	for k in 5:   # blind arcades along his belly
		if k != 2:
			limb([V(-10.4 + k * 5.4, -74.6 + absf(k - 2) * -0.7), V(-10.4 + k * 5.4, -70)], 1.6, 1.2, FLAT, SOOT, {"shadow": 0.0})
	part("Visual", "GlowHeart")
	shape(oval(2, -86, 9.5, 9), EMBER, Color(0.5, 0.17, 0.06, 0.7), {"tone2": Color("1a0906"), "bulge": 9.0})
	for c in [[-4.6, -80.6, 2.6], [0, -80, 3.2], [5, -80.2, 2.8], [8.8, -81.4, 2.0], [-2, -83.4, 2.4], [3.4, -83.8, 2.6]]:   # a bed of coals
		shape(oval(c[0], c[1], c[2] * 1.2, c[2], c[0]), EMBER, Color("b8501f") if c[2] < 2.7 else Color("e07a34"), {"tone2": Color("3a1409"), "bulge": 1.8, "fray": 0.8})
	shape([S(3.4, -101), V(4.0, -94), V(5.8, -88), V(3.4, -83), V(0.4, -84), V(-0.8, -88), V(1.8, -93)], EMBER, Color("f2a050"), {"tone2": Color("a8481c"), "bulge": 2.6})
	shape(oval(2.6, -86.4, 1.5, 2.6), EMBER, Color("ffdca0"), {"tone2": Color("f2a050"), "bulge": 1.4})
	for c in [[-3.6, -96], [6.6, -104], [0.4, -108]]:
		shape(oval(c[0], c[1], 0.7, 0.8), EMBER, Color("e88a3c"), {"bulge": 0.6})
	part("Visual", "RibCage")
	for k in 4:
		var y: float = -109.0 + k * 8.0
		var w: float = [6.5, 8.6, 9.4, 8.4][k]
		limb([V(2, y - 1), V(2 - w * 0.6, y - 0.4), V(2 - w, y + 4.5)], 2.6, 1.3, BONE, PALE, {"ash": 0.0})
		if k == 2:   # one is snapped
			limb([V(2, y - 1), V(5.5, y - 0.6)], 2.6, 2.0, BONE, PALE, {"ash": 0.0})
		else:
			limb([V(2, y - 1), V(2 + w * 0.6, y - 0.4), V(2 + w, y + 4.5)], 2.6, 1.3, BONE, PALE, {"ash": 0.0})
	limb([V(2, -119), V(2.6, -100), V(1.6, -78)], 2.8, 2.4, BONE, PALE, {"ash": 0.0})
	# The banner of a faith nobody keeps.
	part("Visual", "Tabard", Vector2(1, -72))
	shape([S(-8, -73), S(10, -73), V(11, -48), V(13, -26), S(12, -4), S(-10, -6), V(-8, -28), V(-7, -50)], CLOTH, Color("381819"), {"tear": 17.0, "tear_from": 0.5, "tear_freq": 0.4, "fold": 1.0, "ash": 0.35})
	shape(oval(1.8, -48, 5.6, 6.2), CLOTH, Color("8a8071"), {"fold": 0.2, "shadow": 0.0, "ink": 0.2, "bulge": 1.0})
	shape(oval(1.8, -48, 3.9, 4.5), CLOTH, Color("1a1113"), {"fold": 0.2, "shadow": 0.0, "bulge": 1.0})
	for a in 8:   # the black sun
		var d := Vector2.from_angle(a * TAU / 8.0 + 0.2)
		limb([V(1.8 + d.x * 6.5, -48 + d.y * 7.2), V(1.8 + d.x * 9.0, -48 + d.y * (10.5 if a % 2 else 9.0))], 1.1, 0.4, CLOTH, Color("8a8071"), {"fold": 0.0, "shadow": 0.0, "ash": 0.0})
	part("Visual", "TattersVow", Vector2(20, -64))
	shape([S(17, -64), S(22.6, -65), S(24.4, -38), S(21, -40), S(18.6, -36)], CLOTH, Color("a2977f"), {"fold": 0.4, "tear": 3.0, "bulge": 1.2, "ash": 0.1})
	for k in 5:
		limb([V(19.6 + k * 0.25, -60 + k * 3.8), V(21.6 + k * 0.25, -59.6 + k * 3.8)], 1.5, 1.0, FLAT, OLD_BLOOD, {"shadow": 0.0})
	shape(oval(20, -63.4, 1.3, 1.3), IRON, PALE, {"bulge": 1.0})
	part("Visual", "Belt")
	shape([S(-17, -75), V(0, -71), S(17, -76), S(17.5, -70), V(0, -65), S(-17.5, -69)], LEATHER, Color("1d1a1a"))
	_chain(Vector2(-18, -70), Vector2(18, -72), 9.0, 2.5, Color("6a6664"))
	_chain(Vector2(-17, -69), Vector2(-24, -34), 0.0, 2.3, Color("5a5655"))
	part("Visual", "ArmFront")
	limb([V(30, -112), V(35, -98), V(36, -86)], 10, 8, IRON, PLATE)
	limb([V(36, -86), V(24, -71), V(4, -60)], 9.5, 6.0, IRON, PLATE)
	limb([V(33, -80), V(24, -72), V(12, -64.5)], 1.2, 0.8, IRON, SOOT, CARVED)
	shape([S(28, -88), V(34, -93), S(47, -90), V(40, -83), S(35, -78)], IRON, Color("6d6a69"), {"bulge": 2.5})
	# Shoulders like two broken towers.
	part("Visual", "SpiresBack")
	_spire(-46, -112, 28, -0.22, PLATE_DARK)
	_spire(-38, -118, 46, -0.12, PLATE)
	_spire(-28, -121, 31, -0.03, PLATE_DARK)
	part("Visual", "PauldronBack")
	_shoulder(-1.0, PLATE_DARK)
	part("Visual", "SpiresFront")
	_spire(44, -112, 18, 0.25, PLATE)
	limb([V(31, -118), V(33, -130), V(34, -136)], 6, 4.6, IRON, PLATE_DARK)   # broken off
	shape([S(31.5, -135), S(33, -138), S(34, -136), S(36, -141), S(36.5, -134)], IRON, PLATE_DARK, {"bulge": 1.5})
	part("Visual", "PauldronFront")
	_shoulder(1.0, PLATE)
	# Candles somebody once lit on him.
	shape([S(17, -114), V(21, -120), V(29, -121.6), V(37, -119), S(43, -112), V(41, -106), S(39.6, -110), S(37, -101), V(35, -111), S(31, -107), V(29, -112), S(25, -98), V(23.4, -110), S(20, -106)], BONE, Color("857c6c"), {"crack": 0.0, "bulge": 2.0, "stain": 0.35})
	for c in [[20.5, -117, 9, 3.4, -0.6], [25.4, -119, 5, 4.4, 0.0], [31, -119.6, 10.5, 3.6, 0.6], [35.4, -118, 3, 4.6, 0.0], [39.6, -115, 7, 3.0, 2.0]]:
		limb([V(c[0], c[1] + 1.5), V(c[0] + c[4], c[1] - c[2])], c[3] + 0.8, c[3], BONE, Color("a89f8b"), {"crack": 0.0, "stain": 0.3})
		limb([V(c[0] - c[3] * 0.4, c[1] - c[2] + 0.6), V(c[0] - c[3] * 0.45, c[1] - c[2] * 0.4)], 1.2, 0.8, BONE, Color("c0b7a2"), {"crack": 0.0, "ash": 0.0})
		limb([V(c[0] + c[4], c[1] - c[2]), V(c[0] + c[4] + 0.6, c[1] - c[2] - 2.2)], 0.8, 0.5, FLAT, SOOT, {"shadow": 0.0})
	# Head: a narrow empty helm under the broken crown.
	part("Visual", "HornBack")
	limb([V(-5, -146), V(-17, -153), V(-25, -168), V(-22, -188)], 7.5, 0.7, BONE, Color("8f8676"))
	limb([V(-2, -150), V(-9, -163), V(-8, -178)], 5.0, 0.6, BONE, Color("786f62"))
	limb([V(6, -152), V(9, -164), V(7, -174)], 4.4, 0.6, BONE, Color("786f62"))
	part("Visual", "Helm")
	limb([V(1, -120), V(2, -130)], 12, 11, IRON, SOOT)
	shape([S(-9, -125), V(-11, -138), V(-8, -149), S(3, -159), V(11, -150), V(14, -139), S(13.5, -128), S(7, -119), V(-2, -121)], IRON, Color("67656a"), {"bulge": 5.0, "tone2": RUST})
	shape([S(4, -157), V(11.5, -149), V(14.6, -138), S(13.6, -128), S(7, -119), V(5.6, -136)], IRON, Color("77757a"), {"bulge": 2.5, "shadow": 0.3})
	shape([S(-1, -142.5), V(6, -141.5), S(14.2, -143), S(14.4, -138.6), V(6, -137.4), S(0, -139)], FLAT, Color("070607"), {"shadow": 0.0})
	limb([V(7.4, -148), V(7.8, -124)], 1.7, 1.1, FLAT, Color("070607"), {"shadow": 0.0})
	for k in 3:
		shape(oval(11, -133.4 + k * 3.2, 0.8, 0.9), FLAT, SOOT, {"shadow": 0.0})
	shape([S(-8.6, -139), S(-4, -142), S(-5.4, -136), S(-1.6, -132), S(-6, -130), S(-7.4, -126), S(-9.6, -131)], FLAT, Color("070607"), {"shadow": 0.0, "fray": 0.6})
	limb([V(-3, -133), V(0.5, -129), V(-1, -123)], 0.7, 0.3, FLAT, Color("070607"), {"shadow": 0.0})
	limb([V(-10.4, -146), V(0, -148), V(12.4, -147)], 2.6, 2.2, IRON, Color("7d7a78"), {"tone2": RUST})
	part("Visual", "GlowVisor")
	shape([S(7.6, -141.2), S(12.8, -141.6), S(12.6, -139.2), S(8, -139)], EMBER, Color("f0934a"), {"tone2": Color("8a3416"), "bulge": 1.0})
	part("Visual", "HornFront")
	limb([V(9, -147), V(19, -151), V(26, -160)], 7.0, 4.6, BONE, BONES)      # snapped
	shape([S(22.6, -157), S(26, -166), S(26.4, -162), S(29, -164), S(28.6, -157)], BONE, BONES, {"bulge": 1.5})
	limb([V(-8, -145), V(-19, -142), V(-26, -133), V(-25, -127)], 4.6, 0.6, BONE, Color("8f8676"))
	_sword()
	_grow()


## Pulled up like a candle: from the waist on he is longer than any man.
func _grow() -> void:
	for pic in pictures:
		if not (pic.parent as String).begins_with("Visual"):
			continue
		pic["at"] = _taller(pic["at"])
		for s in pic["shapes"]:
			var line: PackedVector2Array = s["points"]
			for k in line.size():
				line[k] = _taller(line[k])
			s["points"] = line


static func _taller(p: Vector2) -> Vector2:
	return Vector2(p.x * (1.0 - 0.06 * smoothstep(-70.0, -118.0, p.y)), p.y - 8.0 * clampf((-p.y - 68.0) / 50.0, 0.0, 1.0))


func _leg(x: float, up: float, tone: Color) -> void:
	var a := Vector2(0, up)
	limb([V(x - 1, -62), V(x + 2, -36), V(x - 1, -8 + up)], 13, 6.5, IRON, tone, {"tone2": RUST})
	limb([V(x + 4, -34), V(x + 1.6, -10 + up)], 1.0, 0.7, IRON, SOOT, CARVED)
	limb([V(x - 1.6, -32), V(x - 2.4, -10 + up)], 0.8, 0.7, IRON, SOOT, CARVED)
	shape(moved([S(x - 6, -36), V(x + 2, -42), S(x + 12, -40), V(x + 7, -33), S(x + 4, -27), V(x, -28), S(x - 5, -31)], a), IRON, tone.lightened(0.12), {"bulge": 2.2})
	shape(moved([S(x - 7, -10), V(x - 1, -12), V(x + 5, -9), V(x + 12, -4.4), S(x + 25, 0), S(x + 21, 1.6), S(x + 2, 1.6), V(x, 0), S(x - 2, 1.6), S(x - 9, 1.6)], a), IRON, tone.lightened(0.05), {"bulge": 2.5})
	for k in 3:
		limb(moved([V(x + 3 + k * 5, -9 + k * 2.6), V(x + 1.4 + k * 5, 1)], a), 0.9, 0.7, IRON, SOOT, CARVED)



func _hip(points: Array, side: float) -> void:
	shape(points, IRON, Color("504e52") if side < 0.0 else Color("626064"), {"bulge": 3.0, "tone2": RUST, "crack": 0.4})
	for k in 3:
		var y: float = -62.0 + k * 9.0
		limb([V(side * (6.5 + k), y + 1), V(side * (15 + k), y + 3.4), V(side * (24 + k * 1.5), y)], 1.2, 1.2, IRON, SOOT, CARVED)


## One tower: a pinnacle with thorns up its sides.
func _spire(x: float, y: float, h: float, lean: float, tone: Color) -> void:
	var up := Vector2(sin(lean), -cos(lean))
	var side := Vector2(-up.y, up.x)
	var at := Vector2(x, y)
	var tip: Vector2 = at + up * h
	limb([V(x, y), V(at.x + up.x * h * 0.45, at.y + up.y * h * 0.45)], 6.5, 5.5, IRON, tone)
	shape([_p(at + up * h * 0.4 - side * 4.4, 1), _p(at + up * h * 0.5 - side * 2.6), _p(tip, 1), _p(at + up * h * 0.5 + side * 2.6), _p(at + up * h * 0.4 + side * 4.4, 1)], IRON, tone.lightened(0.1), {"bulge": 2.0})
	limb([_p(at + up * h * 0.08), _p(at + up * h * 0.34)], 1.7, 1.2, FLAT, SOOT, {"shadow": 0.0})
	for k in 3:
		var c: Vector2 = at + up * h * (0.55 + k * 0.13)
		var s: float = 1.0 if k % 2 == 0 else -1.0
		limb([_p(c), _p(c + side * s * (4.0 - k * 0.7) + up * 2.4)], 1.7, 0.4, IRON, tone.lightened(0.1))


static func _p(v: Vector2, sharp: float = 0.0) -> Vector3:
	return Vector3(v.x, v.y, sharp)


func _shoulder(s: float, tone: Color) -> void:
	for k in range(2, -1, -1):
		var d: float = k * 7.0
		shape([S(s * 15, -119 + d * 0.8), V(s * 26, -126 + d), V(s * 39, -121 + d), S(s * (51 - k * 2), -106 + d), V(s * 44, -101 + d), V(s * 36, -103 + d), S(s * 23, -98 + d * 0.9), V(s * 18, -108 + d * 0.8)], IRON, tone.lightened(0.1 - k * 0.05), {"bulge": 3.2, "tone2": RUST, "crack": 0.4})
		for r in 3:
			shape(oval(s * (25 + r * 9 - k), -105.4 + d + (2.0 if r == 0 else 0.0), 1.0, 1.0), IRON, PALE, {"bulge": 1.0, "ash": 0.0})


func _chain(a: Vector2, b: Vector2, sag: float, big: float, tone: Color) -> void:
	var n: int = maxi(int((a.distance_to(b) + sag * 0.6) / (big * 1.45)), 2)
	for k in n + 1:
		var t: float = float(k) / n
		var p: Vector2 = a.lerp(b, t) + Vector2(0, sag * 4.0 * t * (1.0 - t))
		var way: Vector2 = (b - a + Vector2(0, sag * 4.0 * (1.0 - 2.0 * t))).normalized()
		if k % 2 == 0:
			shape(oval(p.x, p.y, big, big * 0.68, way.angle()), IRON, tone, {"bulge": 0.9, "ash": 0.1})
			shape(oval(p.x, p.y, big * 0.5, big * 0.24, way.angle()), FLAT, SOOT, {"shadow": 0.0})
		else:
			limb([_p(p - way * big * 0.95), _p(p + way * big * 0.95)], big * 0.5, big * 0.5, IRON, tone.darkened(0.2))


## The slab off somebody's grave, bolted to a hilt.
func _sword() -> void:
	const W := "AimPivot/WeaponPivot/Weapon"
	part(W, "Grip")
	limb([V(-8, 0), V(38, 0)], 5.0, 5.4, LEATHER, Color("2a2322"))
	for k in 8:
		limb([V(12 + k * 3.0, -2.6), V(13.6 + k * 3.0, 2.6)], 0.8, 0.8, CLOTH, PALE, {"fold": 0.0, "shadow": 0.2, "ash": 0.0})
	shape([S(-8, -3), S(-13, -4), S(-16, 0), S(-13, 4), S(-8, 3)], IRON, GREY, {"bulge": 2.0})
	part(W, "Blade")
	shape([S(42, -13), V(74, -14), S(90, -14.6), S(94, -11), S(98, -14.6), V(140, -14.5), V(166, -14), V(184, -8.5), S(195.4, 0), V(185, 8), V(168, 13), S(152, 13.6), S(147, 9.6), S(141, 13.8), V(100, 14), V(70, 13), S(42, 12.6)], STONE, Color("8b8884"), {"bulge": 3.4, "fray": 0.5, "crack": 1.0, "crack_freq": 0.06, "ash": 0.15, "low_dark": 0.45, "stain": 0.5, "tone2": Color("3b2f2a")})
	# Carved: an arch, a sleeper's cross, worn-away names.
	shape([S(62, -7.5), V(150, -8.5), V(170, -6), S(182, 0), V(170, 5.6), V(150, 7.8), S(62, 7.2)], STONE, Color("696662"), {"bulge": 1.4, "depth": 0.7, "crack": 0.9, "crack_freq": 0.06, "shadow": 0.0, "ash": 0.0, "fray": 0.4, "tone2": Color("3b2f2a")})
	limb([V(116, 0), V(172, 0)], 2.4, 1.8, STONE, Color("a5a19a"), {"crack": 0.3, "ash": 0.0})
	limb([V(156, -5.4), V(156, 5.2)], 2.2, 2.0, STONE, Color("a5a19a"), {"crack": 0.3, "ash": 0.0})
	for k in 7:
		var x: float = 70.0 + k * 5.6
		limb([V(x, -5 + (k % 3)), V(x + 0.4, 5 - (k % 2) * 3.0)], 1.0, 0.8, FLAT, Color("2b2826"), {"shadow": 0.0})
	part(W, "Guard")
	shape([S(34, -20), S(38, -25), V(40, -17), S(45, -14), S(48, 0), S(45, 14), V(40, 16), S(38, 23), S(34, 18), V(35, 0)], IRON, Color("4b494d"), {"bulge": 2.4, "tone2": RUST})
	for y in [-9.0, 0.0, 9.0]:
		shape(oval(42.5, y, 1.5, 1.5), IRON, PALE, {"bulge": 1.2, "ash": 0.0})
	part(W, "Fist")
	shape([S(3, -6), V(9, -8), V(17, -6.5), S(19, -2), S(18, 5), V(11, 7.5), S(3, 6)], IRON, Color("626064"), {"bulge": 2.5})
	for k in 3:
		limb([V(7.5 + k * 3.8, -6), V(8 + k * 3.8, 5.6)], 0.9, 0.8, IRON, SOOT, CARVED)
