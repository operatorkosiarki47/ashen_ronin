extends "res://tools/paint/figure.gd"
## THE STONE RHINO: a graveyard that got up. Headstones for a spine, a cracked
## skull for a face, ribs around an empty chest where something still glows.

const AIM := Vector2(0, -56)
const HIDE := Color("5e5b58")
const HIDE_DARK := Color("393736")
const MOSS := Color("35362f")
const LINE := {"shadow": 0.2, "ash": 0.0, "wear": 0.0, "bulge": 0.8}
const HOLE := Color("080708")

func paint() -> void:
	part("Visual", "TailBones", Vector2(-58, -80))
	for k in 7:
		var p := Vector2(-59 - k * 3.1, -80 + k * 6.6 - k * k * 0.12)
		shape(moved([S(-3.6 + k * 0.3, -3), S(0, -4.6), S(3.8 - k * 0.3, -2.6), V(2, 0), S(3.2 - k * 0.3, 3), S(-3 + k * 0.3, 3), V(-1.8, 0)], p, 0.35), BONE, Color("857c6d"), {"bulge": 1.6})
	part("Visual", "LegBackL")
	_leg(-40, -3, HIDE_DARK, 0.9)
	part("Visual", "LegFrontL")
	_leg(36, -3, HIDE_DARK, 0.9)
	part("Visual", "Graves")
	_stone(Vector2(-55, -74), 14, 24, -0.75, Color("464442"), 2)
	_stone(Vector2(-44, -88), 17, 31, -0.42, Color("5c5956"), 0)
	_blade_grave(Vector2(-31, -94), 52, -0.2)
	_stone(Vector2(-19, -96), 24, 44, -0.13, Color("6b6865"), 1)
	_cross(Vector2(2, -97), 47, 0.07, Color("5c5956"))
	_stone(Vector2(19, -95), 19, 33, 0.2, Color("5c5956"), 2)
	_stone(Vector2(35, -88), 14, 21, 0.45, Color("464442"), 0)
	part("Visual", "Body")
	shape([V(-61, -58), V(-60, -78), V(-50, -92), V(-34, -100), V(-12, -102), V(12, -101), V(32, -97), V(48, -88), V(58, -74), V(58, -58), V(50, -44), S(44, -30), S(34, -20), V(16, -24), V(-6, -22), S(-24, -17), S(-46, -18), V(-56, -36)], STONE, HIDE, {"bulge": 15.0, "crack": 1.0, "crack_freq": 0.055, "ash": 0.6, "tone2": Color("35302c"), "low_dark": 0.55})
	# Courses of masonry showing through the hide.
	for m in [[-57, -66, -42, -64, -27, -67], [-55, -48, -42, -46, -30, -48], [-46, -66, -46, -57, -45, -47], [-36, -84, -34, -75, -35, -66], [-51, -82, -36, -83, -22, -87], [34, -84, 44, -76, 54, -72], [40, -62, 48, -58, 55, -58], [44, -77, 43, -68, 41, -61]]:
		limb([V(m[0], m[1]), V(m[2], m[3]), V(m[4], m[5])], 1.5, 0.9, STONE, Color("1d1b1b"), {"shadow": 0.0, "ash": 0.0, "crack": 0.0, "fray": 0.7})
	# The empty chest.
	shape([V(-25, -58), V(-19, -76), V(-4, -85), V(14, -85), V(28, -76), V(32, -60), V(28, -42), S(18, -31), V(2, -28), S(-16, -31), V(-24, -44)], STONE, Color("2c2a2a"), {"bulge": 3.0, "ash": 0.0, "fray": 1.6, "crack": 0.0})
	shape([V(-21, -58), V(-16, -73), V(-3, -81), V(13, -81), V(24, -73), V(28, -59), V(24, -44), S(15, -35), V(2, -32), S(-13, -35), V(-20, -46)], FLAT, HOLE, {"shadow": 0.0, "fray": 1.6})
	part("Visual", "GlowCore")
	shape(oval(5, -50, 15, 12), EMBER, Color(0.42, 0.15, 0.06, 0.6), {"tone2": Color("140807"), "bulge": 12.0})
	shape([V(-2, -50), V(3, -57), V(9, -56), V(13, -49), V(9, -43), V(2, -42)], EMBER, Color("c25c26"), {"tone2": Color("4a1c0c"), "bulge": 5.0, "fray": 1.2})
	shape([V(3, -51), V(7, -53), V(9, -48), V(5, -46)], EMBER, Color("f5b264"), {"tone2": Color("c25c26"), "bulge": 2.0})
	limb([V(6, -55), V(4, -64), V(8, -72)], 1.6, 0.3, EMBER, Color("a8481c"), {"tone2": Color("4a1c0c")})
	part("Visual", "RibCage")
	limb([V(-24, -76), V(-4, -86), V(14, -86), V(30, -76)], 6.0, 5.0, BONE, Color("857c6d"))
	for k in 6:
		var x: float = -17.0 + k * 8.2
		var high: float = -82.0 + absf(k - 2.6) * 1.9
		var low: float = -33.0 + absf(k - 2.4) * 1.6
		var tone: Color = Color("8f8676") if k % 2 else Color("7a7264")
		shape(oval(x + 1, high, 4.4, 3.4), BONE, tone)
		if k == 3:      # broken short
			limb([V(x + 1, -82), V(x + 5, -72), V(x + 5.6, -62)], 4.4, 2.6, BONE, tone, {"ash": 0.0})
		else:
			limb([V(x + 1, high), V(x + 5, -66), V(x + 4, -48), V(x - 2, low)], 4.6, 1.8, BONE, tone, {"ash": 0.0, "shadow": 0.8})
	part("Visual", "LegBackR")
	_leg(-37, 1, HIDE, 1.0)
	part("Visual", "LegFrontR")
	_leg(27, 1, HIDE, 1.0)
	# Shoulder and haunch: slabs off a tomb.
	part("Visual", "Slabs")
	shape([S(-60, -74), V(-52, -88), S(-38, -93), S(-24, -84), V(-22, -68), S(-27, -52), V(-42, -45), S(-56, -53), V(-61, -64)], STONE, Color("6d6a66"), {"bulge": 3.6, "crack": 1.0, "crack_freq": 0.07})
	shape([V(-52, -74), V(-41, -83), V(-30, -74), S(-31, -58), V(-41, -54), S(-52, -58)], STONE, Color("4f4c4a"), {"bulge": 1.4, "shadow": 0.0, "crack": 0.8, "crack_freq": 0.07})
	limb([V(-41, -79), V(-41, -58)], 3.0, 2.6, STONE, Color("8a8680"), {"crack": 0.0})
	limb([V(-47.6, -71.6), V(-34.4, -71.6)], 2.8, 2.6, STONE, Color("8a8680"), {"crack": 0.0})
	shape([S(16, -90), V(27, -96), S(42, -92), V(50, -80), S(49, -64), V(41, -52), S(26, -50), S(17, -60), V(20, -74)], STONE, Color("6d6a66"), {"bulge": 3.6, "crack": 1.0, "crack_freq": 0.065})
	for k in 5:   # somebody's name
		limb([V(25 + (k % 2) * 1.4, -84 + k * 5.6), V(33, -84.6 + k * 5.6), V(42 - (k % 3) * 2.6, -83.4 + k * 5.6)], 1.3, 1.0, FLAT, Color("282625"), {"shadow": 0.0, "fray": 0.9})
	part("Visual", "TattersMoss", Vector2(-10, -100))
	shape([V(-52, -90), V(-36, -101), V(-14, -105), V(6, -104), V(24, -99), V(38, -94), S(36, -89), S(31, -86), S(28, -93), S(22, -84), S(18, -94), V(8, -97), S(3, -86), S(-1, -97), V(-12, -98), S(-17, -84), S(-20, -76), S(-22, -95), S(-30, -88), S(-33, -93), S(-40, -80), S(-43, -90), S(-49, -76)], CLOTH, MOSS, {"fray": 2.2, "fray_freq": 0.8, "fibre": 1.6, "fibre_freq": 1.8, "bulge": 2.6, "fold": 0.6, "ash": 0.5, "tone2": Color("1d1f1a")})
	for m in [[-46, -86, 22], [-37, -88, 14], [-19, -90, 26], [2, -92, 13], [21, -90, 18], [33, -88, 11]]:
		limb([V(m[0], m[1]), V(m[0] - 1.4, m[1] + m[2] * 0.5), V(m[0] + 0.6, m[1] + m[2])], 2.8, 0.4, CLOTH, MOSS.lightened(0.05), {"fibre": 1.4, "ash": 0.2, "fray": 1.0})
	# The skull.
	part("Visual", "HeadNeck")
	shape([V(34, -92), V(46, -88), V(54, -70), V(50, -50), V(42, -44), V(33, -52), V(30, -72)], STONE, Color("2e2c2c"), {"bulge": 5.0, "ash": 0.1})
	part("Visual", "Jaw")
	shape([V(36, -64), V(41, -55), V(50, -48.6), V(62, -46), V(73, -46), S(81, -49), S(79, -42.6), V(70, -38.6), V(56, -38), V(44, -42), V(36, -51)], BONE, Color("8a8172"), {"bulge": 3.0, "tone2": Color("3d332b"), "crack": 0.8})
	for k in 5:
		limb([V(53 + k * 5.0, -46), V(53.4 + k * 5.0, -50.4 + (k % 2) * 1.6)], 3.0, 2.0, BONE, PALE, {"ash": 0.0, "crack": 0.0})
	part("Visual", "Skull")
	shape([V(44, -60), V(56, -58), V(72, -58), V(76, -52), V(62, -47), V(48, -50)], FLAT, HOLE, {"shadow": 0.0})
	shape([S(32, -98), V(38, -104), S(45, -101), V(50, -94), V(58, -88), V(65, -78), V(72, -73), V(80, -70), S(86, -62), S(83, -54), S(79, -57), V(72, -56.6), V(63, -54), V(54, -54.6), V(47, -60), S(41, -61), V(36, -70), V(33, -84)], BONE, Color("a39a88"), {"bulge": 8.0, "crack": 1.0, "crack_freq": 0.075, "tone2": Color("44392f"), "stain": 0.75, "ash": 0.35})
	shape([V(49, -80), V(55, -83.6), S(62, -78.6), V(61, -72.6), V(55, -69.6), V(49.6, -73)], FLAT, HOLE, {"shadow": 0.0, "fray": 0.9})
	shape([V(39, -80), V(44, -84), V(47, -76), V(45, -68), V(40, -70)], FLAT, Color("1a1614"), {"shadow": 0.0, "fray": 0.8})   # temple
	limb([V(43, -64), V(52, -65), V(62, -67)], 3.6, 2.4, BONE, Color("b5ac98"), {"ash": 0.1})      # cheekbone
	limb([V(48, -85), V(56, -87), V(63, -80)], 2.6, 1.8, BONE, Color("bab19d"), {"ash": 0.3})      # brow
	shape([V(74, -66), V(79, -66.4), V(80, -61.6), V(75, -61)], FLAT, HOLE, {"shadow": 0.0})
	for c in [[45, -99, 50, -90, 47, -82], [66, -77, 67, -69, 63, -61], [50, -90, 57, -86, 60, -88]]:
		limb([V(c[0], c[1]), V(c[2], c[3]), V(c[4], c[5])], 1.7, 0.4, FLAT, HOLE, {"shadow": 0.0, "fray": 0.8})
	for k in 5:
		if k != 2:
			limb([V(52 + k * 5.4, -56), V(52.4 + k * 5.4, -51.4 - (k % 2))], 3.4, 2.2, BONE, BONES, {"ash": 0.0, "crack": 0.0})
	part("Visual", "HornStub")
	shape([S(58, -86), V(61, -96), S(64, -106), S(65.4, -101), S(68, -104), V(69, -92), S(70, -77), V(64, -79)], BONE, Color("8a8172"), {"bulge": 3.4, "crack": 0.9, "crack_freq": 0.12, "tone2": Color("3d332b")})
	for k in 3:
		limb([V(60 + k * 0.4, -84 - k * 4.6), V(65, -82 - k * 4.8), V(69.4, -80 - k * 5.4)], 1.0, 0.8, FLAT, Color("2a241f"), LINE)
	part("Visual", "EyeGlow")
	shape(oval(56.4, -76, 2.5, 2.1), EMBER, Color("f0a050"), {"tone2": Color("8a3416"), "bulge": 1.6})
	_lower_the_head()
	_horn()


## Head down, always: the horn grows out of the nose, right where it aims.
func _lower_the_head() -> void:
	for pic in pictures:
		if not pic["name"] in ["HeadNeck", "Jaw", "Skull", "HornStub", "EyeGlow"]:
			continue
		var nod := Transform2D(0.13 if pic["name"] != "Jaw" else 0.3, Vector2(40, -78)) * Transform2D(0.0, Vector2(-40, 82))
		if pic["name"] == "Jaw":
			nod = nod * Transform2D(0.0, Vector2(0.88, 1.0), 0.0, Vector2(4, 0))
		for s in pic["shapes"]:
			s["points"] = nod * (s["points"] as PackedVector2Array)


func _horn() -> void:
	const W := "AimPivot/Horn"
	part(W, "Spike")
	shape([S(62, -10), V(76, -11.4), V(92, -9), V(107, -5), S(117.6, -0.6), V(106, 1.6), S(99, 3.6), S(97, 2.4), V(88, 7), V(76, 10), S(62, 9.6)], BONE, Color("b9b09c"), {"bulge": 6.0, "crack": 1.0, "crack_freq": 0.1, "tone2": Color("4a3a30"), "stain": 0.7, "ash": 0.1})
	for k in 6:
		var x: float = 70.0 + k * 6.0
		var h: float = 9.6 - k * 1.25
		limb([V(x, -h), V(x + 2.6, 0), V(x, h * 0.86)], 1.1, 0.8, FLAT, Color("40362e"), {"shadow": 0.2, "fray": 0.6})
	shape([S(112, -2.4), V(100, -4.6), V(90, -4), S(98, -1)], FLAT, Color(0.2, 0.05, 0.05, 0.55), {"shadow": 0.0, "fray": 1.2})
	part(W, "Root")
	shape([S(56, -9), V(61, -13.4), V(69, -13), S(73, -8), V(70.6, 0), S(73, 8), V(67, 12), V(60, 12), S(55, 7), V(57, 0)], BONE, Color("7f7667"), {"bulge": 3.4, "crack": 0.8, "crack_freq": 0.12, "dent": 0.9})


func _leg(x: float, up: float, tone: Color, big: float) -> void:
	var at := Vector2(x, up)
	var far: float = 0.0 if big >= 1.0 else 0.35
	shape(moved([V(-13, -50), V(0, -56), V(12, -48), V(13, -34), V(9, -22), V(10, -8), S(13, 1), S(-12, 1.4), V(-9, -10), V(-9, -24), V(-14, -36)], at, 0.0, big), STONE, tone, {"bulge": 6.5, "crack": 1.0, "crack_freq": 0.075, "tone2": Color("35302c")})
	limb(moved([V(1, -47), V(3, -34), V(0, -24)], at, 0.0, big), 5.0, 3.6, BONE, Color("7a7264").darkened(far), {"ash": 0.0, "shadow": 0.8})   # bone in the masonry
	shape(moved(oval(0.6, -22, 6.0, 4.4), at, 0.0, big), BONE, Color("7f7667").darkened(far), {"ash": 0.2})
	limb(moved([V(-8, -13), V(0, -11), V(9, -13)], at, 0.0, big), 1.4, 1.2, FLAT, Color("1d1b1b"), LINE)
	for k in 3:   # hooves: three worn stones
		shape(moved([S(-11 + k * 8, -1), V(-10 + k * 8, -7), V(-6 + k * 8, -9), S(-2.4 + k * 8, -6), S(-1.6 + k * 8, 2.4), S(-11.6 + k * 8, 2.4)], at, 0.0, big), STONE, tone.lightened(0.1), {"bulge": 2.0, "crack": 0.0})


static func _way(at: Vector2, lean: float, points: Array) -> Array:
	return moved(points, at, lean)


## A headstone. kind 0: round top, 1: pointed with a skull, 2: snapped.
func _stone(at: Vector2, w: float, h: float, lean: float, tone: Color, kind: int) -> void:
	var r: float = w * 0.5
	var outline: Array
	match kind:
		0: outline = [S(-r, 10), S(-r, -h * 0.66), V(-r * 0.7, -h * 0.9), V(0, -h), V(r * 0.7, -h * 0.9), S(r, -h * 0.66), S(r, 10)]
		1: outline = [S(-r, 10), S(-r, -h * 0.6), S(-r * 1.16, -h * 0.62), V(-r * 0.66, -h * 0.84), S(0, -h), V(r * 0.66, -h * 0.84), S(r * 1.16, -h * 0.62), S(r, -h * 0.6), S(r, 10)]
		_: outline = [S(-r, 10), S(-r, -h * 0.9), S(-r * 0.5, -h), S(-r * 0.2, -h * 0.78), S(r * 0.3, -h * 0.72), S(r * 0.5, -h * 0.5), S(r, -h * 0.46), S(r, 10)]
	shape(_way(at + Vector2(3.0, 1.0), lean, outline), STONE, tone.darkened(0.5), {"bulge": 1.5, "crack": 0.0})   # its thickness
	shape(_way(at, lean, outline), STONE, tone, {"bulge": 2.2, "crack": 1.0, "crack_freq": 0.08})
	if kind == 1:
		var c := Vector2(0, -h * 0.66)
		shape(_way(at, lean, oval(c.x, c.y, 4.6, 5.0)), STONE, tone.lightened(0.2), {"bulge": 2.2, "crack": 0.0})
		for s in [-1.7, 1.9]:
			shape(_way(at, lean, oval(c.x + s, c.y + 0.4, 1.2, 1.5)), FLAT, Color("1d1b1b"), {"shadow": 0.0})
		limb(_way(at, lean, [V(-1.6, c.y + 5), V(1.8, c.y + 5)]), 2.6, 2.4, STONE, tone.lightened(0.15), {"crack": 0.0})
	for k in 3:
		var y: float = -h * 0.36 + k * 5.0
		limb(_way(at, lean, [V(-r * 0.6, y), V(r * (0.6 - 0.25 * (k % 2)), y + 0.4)]), 1.2, 1.0, FLAT, Color("282625"), {"shadow": 0.0, "fray": 0.8})


func _cross(at: Vector2, h: float, lean: float, tone: Color) -> void:
	shape(_way(at, lean, [S(-3.6, 10), S(-3.0, -h * 0.52), S(-13, -h * 0.54), S(-13.6, -h * 0.7), S(-3.0, -h * 0.7), S(-3.4, -h), S(0, -h * 1.04), S(3.4, -h * 0.98), S(3.0, -h * 0.7), S(12, -h * 0.71), S(13.4, -h * 0.6), S(11.4, -h * 0.53), S(3.0, -h * 0.52), S(3.8, 10)]), STONE, tone, {"bulge": 2.0, "crack": 1.0, "crack_freq": 0.1})
	var pts: Array = []
	for k in 8:   # ringed, as they did it long ago; a piece is gone
		var a: float = -0.4 + k * 0.76
		pts.append(V(cos(a) * 7.0, -h * 0.62 + sin(a) * 7.0))
	limb(_way(at, lean, pts), 1.5, 1.3, STONE, tone.lightened(0.08), {"crack": 0.0})


## A sword somebody left in him.
func _blade_grave(at: Vector2, h: float, lean: float) -> void:
	shape(_way(at, lean, [S(-2.2, 8), S(-1.9, -h * 0.66), S(1.9, -h * 0.66), S(2.2, 8)]), STEEL, Color("84868a"), {"grain_angle": 1.57, "stain": 0.7, "tone2": RUST})
	limb(_way(at, lean, [V(-8, -h * 0.64), V(0, -h * 0.68), V(8, -h * 0.63)]), 2.6, 2.4, IRON, Color("55524f"))
	limb(_way(at, lean, [V(0, -h * 0.68), V(0.4, -h * 0.94)]), 2.8, 2.4, LEATHER, Color("2a2322"))
	shape(_way(at, lean, oval(0.4, -h * 0.97, 2.4, 2.4)), IRON, Color("55524f"))
	shape(_way(at, lean, [S(-1.6, -h * 0.7), V(-6, -h * 0.6), V(-7, -h * 0.4), S(-10, -h * 0.24), S(-6, -h * 0.3), V(-3.6, -h * 0.44), S(1.4, -h * 0.64)]), CLOTH, Color("3a1a1b"), {"bulge": 1.4, "fray": 1.0})
