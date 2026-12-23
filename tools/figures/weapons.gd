extends "res://tools/paint/figure.gd"
## EVERYTHING HE CAN CARRY: found on the dead, mended with cord and cloth.
## Not a body: each part is one weapon (or a piece of one), drawn along +x from
## the hand at (0, 0) out to its reach. player/weapon_art.gd puts them together
## (kind + reach), and the knives and bolts use them too.

const BLADE := Color("858b91")
const DARK_STEEL := Color("5a5e63")
const DIRT := Color("302a27")
const RAG := Color("351a19")
const PAPER := Color("978d7b")
const SHAFT := Color("3d3128")
const CORD := Color("6b6458")

const EDGE := {"stain": 0.55, "gloss": 0.45, "tone2": DIRT, "fray": 0.25}


func paint() -> void:
	_katana()
	_odachi()
	_daggers()
	_yari()
	_talisman()
	_kusarigama()
	_fist()
	_bow()
	_thrown()


## Cord wound around a grip from x0 to x1.
func _wrap(x0: float, x1: float, half: float, step: float, color: Color = CORD, wide: float = 1.0) -> void:
	var x: float = x0
	while x < x1:
		limb([V(x, -half), V(x + step * 0.55, half)], wide, wide * 0.8, CLOTH, color, {"fold": 0.0, "shadow": 0.35, "ash": 0.0})
		x += step


## The dark groove along a blade.
func _groove(points: Array, wide: float = 0.8) -> void:
	limb(points, wide, wide * 0.4, FLAT, SOOT, {"shadow": 0.0})


# (The menus show it; in a fight the katana is part of hero.gd.)
func _katana() -> void:
	part("Weapon", "Katana")
	limb([V(-2, 0), V(22, 0)], 5.0, 4.6, LEATHER, COAL)
	_wrap(0, 20, 2.5, 4.2)
	limb([V(0, 0), V(-5, 2.6), V(-13, 2)], 1.6, 0.6, CLOTH, RAG, {"fold": 0.0})
	shape([S(27, -2.6), V(46, -3), V(68, -4), V(90, -5.8), S(108, -8.6), V(99, -3.2), S(90, -1), S(88.4, -2.2), S(86.8, -0.4), V(74, 0.9), S(64, 1.5), S(62.4, 0.2), S(60.6, 1.6), V(44, 2), S(27, 2.2)], STEEL, BLADE, EDGE)
	_groove([V(29, -1), V(60, -1.6), V(82, -3.2)], 0.7)
	shape([S(21.4, -5.6), V(23.8, -7.4), S(26.2, -5.6), S(25.8, -1), S(26.8, 1), S(25.8, 3.4), S(26.2, 6), V(23.8, 7), S(21.4, 5.2)], IRON, GREY, {"bulge": 1.6})


## A dead giant's sword: chipped like a saw, the long grip bound in rags.
func _odachi() -> void:
	part("Weapon", "Odachi")
	limb([V(-15, 0), V(27, 0)], 5.6, 5.4, LEATHER, COAL)
	_wrap(-13, 6, 2.9, 4.6)
	for x in [8.0, 12.0, 16.0, 20.0]:
		limb([V(x, -3.1), V(x + 2.4, 3.1)], 3.4, 3.0, CLOTH, PALE, {"fold": 0.2, "shadow": 0.5})
	shape([S(-19, -3), S(-15.4, -3.6), S(-15.4, 3.6), S(-19, 2.6), V(-20, 0)], IRON, GREY)
	limb([V(-17, 2), V(-21, 6), V(-29, 6.4), V(-35, 10)], 2.2, 0.7, CLOTH, RAG, {"fold": 0.4})
	limb([V(-17, 1), V(-25, 2), V(-31, 0.6)], 1.8, 0.6, CLOTH, RAG, {"fold": 0.4})
	shape([S(31, -4), V(52, -4.6), V(80, -5.8), V(112, -8), S(150, -13), V(143, -7.4), V(134, -3.6), S(126, -1.6), S(123.6, -4), S(120.4, -0.8), V(106, 1.2), S(98, 2), S(95.8, -0.2), S(94, 1.4), S(92.4, 0.4), S(89, 2.6), V(70, 3.6), S(58, 4), S(56, 1.8), S(53.4, 4), S(31, 3.8)], STEEL, BLADE, EDGE.merged({"bulge": 3.0}, true))
	_groove([V(35, -1.6), V(76, -2.6), V(116, -5)], 1.2)
	for c in [[66, -5.2, 70, 0.6], [103, -7.2, 100, -2]]:
		limb([V(c[0], c[1]), V((c[0] + c[2]) * 0.5 + 1.2, (c[1] + c[3]) * 0.5), V(c[2], c[3])], 0.7, 0.3, FLAT, SOOT, {"shadow": 0.0})
	shape([S(40, 3.6), V(47, 1.4), V(56, 2.6), V(50, 0.2), S(43, -0.6), S(36, 1)], FLAT, OLD_BLOOD, {"shadow": 0.0, "fray": 0.8})
	shape([S(26, -8), S(28.6, -10.4), S(31.4, -8), S(30.4, -3), S(32, 0), S(30.6, 4), S(31.4, 9), S(28.4, 10.6), S(26, 7.6), V(25, 0)], IRON, GREY, {"bulge": 2.0, "crack": 0.8, "crack_freq": 0.2})


## Two fangs: thin black daggers with a barbed back.
func _daggers() -> void:
	for d in [["Dagger", 84.0], ["DaggerBack", 52.0]]:
		var r: float = d[1]
		part("Weapon", d[0])
		limb([V(-4, 0), V(12, 0)], 4.2, 3.8, LEATHER, SOOT)
		_wrap(-2, 10, 2.1, 3.4, CORD, 0.9)
		shape([S(-8, 0), V(-6, -2.6), V(-3.6, 0), V(-6, 2.6)], BONE, BONES)
		shape([S(14, -3.4), V(24, -4), S(31, -4.4), S(27.4, -6.8), S(36, -4.6), V(r * 0.68, -4.4), S(r, 0), V(r * 0.72, 1.8), S(r * 0.6, 2.8), S(r * 0.57, 1.4), S(r * 0.54, 3), V(28, 3.4), S(14, 3)], STEEL, BLADE, EDGE.merged({"bulge": 2.2}, true))
		_groove([V(16, -0.4), V(r * 0.5, -0.8), V(r * 0.82, -0.6)], 1.0)
		shape([S(10.8, -4), S(9, -8.6), S(13.4, -5.6), S(14.6, 0), S(13.4, 5.6), S(9, 8.4), S(10.8, 4)], IRON, GREY, {"bulge": 1.4})
		limb([V(-6, 1), V(-10, 4), V(-15, 3.4)], 1.4, 0.5, CLOTH, RAG, {"fold": 0.0})


## A spear of old wood: the shaft split and bound, the head like a grave cross.
func _yari() -> void:
	part("Weapon", "Yari")
	limb([V(-72, 0.6), V(-30, -0.4), V(20, 0.5), V(80, -0.4), V(153, 0)], 4.6, 3.8, WOOD, SHAFT, {"fray": 0.4, "crack": 0.4, "crack_freq": 0.2})
	for x in [-52.0, 6.0, 74.0]:
		_wrap(x, x + 13, 2.6, 2.6, CORD, 1.6)
	limb([V(-74, 0.6), V(-63, 0.4)], 5.4, 5.0, IRON, GREY)
	shape([S(-73, -2.2), S(-82, 0.4), S(-73, 3)], IRON, GREY)
	_wrap(134, 150, 2.6, 3.0, PALE, 2.2)
	shape([S(151, -2.6), V(158, -4.6), V(166, -5), S(185, 0), V(172, 3.6), S(167, 4.4), S(165.4, 2.8), S(163.6, 4.8), V(156, 4), S(151, 2.6)], STEEL, Color("989da2"), EDGE.merged({"bulge": 3.0}, true))
	_groove([V(153, -0.2), V(166, -0.4), V(177, -0.2)], 1.0)
	shape([S(151.6, -3), S(153, -9), S(149.4, -16.4), S(156.4, -10), S(156.6, -2), S(156.4, 3), S(155.6, 8), S(158, 12.4), S(152.4, 9), S(151.4, 3)], IRON, DARK_STEEL, {"bulge": 1.8, "wear": 1.0})
	# The rag that hangs under the head moves: weapon_art.gd sways it.
	part("Weapon", "Rag")
	shape([S(-2, 0), S(3, 0), V(3.6, 9), V(2.4, 18), S(4.2, 27), S(1.4, 22), S(-1, 30), V(-2.4, 18), V(-3, 8)], CLOTH, RAG, {"tear": 4.0, "tear_freq": 0.8, "fold": 0.9, "bulge": 2.0})


## A ritual knife burnt black; the ember at its point is alive (weapon_art.gd).
func _talisman() -> void:
	part("Weapon", "Talisman")
	limb([V(-4, 0), V(15, 0)], 4.6, 4.2, BONE, BONES, {"crack": 1.0, "crack_freq": 0.25})
	_wrap(-1, 12, 2.4, 3.6, RAG, 1.4)
	shape([S(-8, -1.6), V(-5, -3.2), V(-3, 0), V(-5, 3.2), S(-8, 1.4)], BONE, PALE)
	shape([S(17, -3), V(30, -3.8), V(46, -3.8), S(58, -4.6), S(63, -2.4), S(60, -0.6), S(66, 0.8), S(59, 2.2), S(56, 4), V(42, 3.4), S(33, 3.2), S(31.6, 1.4), S(29.6, 3.2), S(17, 3)], STEEL, Color("6d6b6b"), {"stain": 0.9, "gloss": 0.25, "tone2": SOOT, "bulge": 2.4})
	for x in [23.0, 31.0, 39.0]:   # signs cut into it, still warm
		limb([V(x, -1.8), V(x + 2.6, 0), V(x + 0.6, 1.8)], 0.9, 0.6, EMBER, COALS, {"tone2": OLD_BLOOD})
	shape([S(14.4, -5), V(16, -6), S(17.8, -4.4), S(17.4, 0), S(17.8, 4.6), V(16, 5.8), S(14.4, 4.6)], IRON, GREY, {"bulge": 1.3})
	part("Weapon", "Paper")
	shape([S(-2.8, 0), S(2.8, -0.4), S(3, 18), V(1.2, 21.4), S(-0.4, 18.6), S(-3, 22.4)], CLOTH, PAPER, {"fold": 0.15, "bulge": 1.0, "fray": 0.5, "tone2": Color("2a1c14"), "stain": 0.7})
	limb([V(0, 3), V(0.4, 9), V(-0.4, 16)], 1.1, 0.8, FLAT, OLD_BLOOD, {"shadow": 0.0})
	limb([V(-1.8, 5.6), V(1.8, 5)], 0.9, 0.7, FLAT, OLD_BLOOD, {"shadow": 0.0})
	limb([V(-1.8, 10.8), V(1.9, 11.4)], 0.9, 0.7, FLAT, OLD_BLOOD, {"shadow": 0.0})


func _kusarigama() -> void:
	part("Weapon", "Sickle")
	limb([V(-8, 0.6), V(10, -0.4), V(25, 0)], 5.0, 5.4, WOOD, SHAFT)
	_wrap(-5, 9, 2.7, 3.4)
	shape([S(19, 2.6), S(20, -5), V(24, -13), V(27, -22), V(25, -32), S(17, -42), V(29, -36), V(34.6, -25), V(33.6, -12), V(29, -2), S(27, 3)], STEEL, BLADE, EDGE.merged({"bulge": 2.6, "fray": 0.5, "grain_angle": 1.4}, true))
	limb([V(19, -3.6), V(24.6, 2.4)], 2.0, 1.8, CLOTH, CORD, {"fold": 0.0})
	limb([V(19, 1.6), V(25, -3.6)], 2.0, 1.8, CLOTH, CORD, {"fold": 0.0})
	# The chain: a link seen flat, a link seen from its edge.
	part("Weapon", "LinkFlat")
	shape(oval(0, 0, 6.4, 3.9), IRON, DARK_STEEL, {"bulge": 1.2, "wear": 1.0})
	cut(oval(0, 0, 3.5, 1.5))
	part("Weapon", "LinkEdge")
	limb([V(-5.6, 0), V(5.6, 0)], 2.4, 2.4, IRON, DARK_STEEL, {"wear": 1.0})
	# The weight: a clump of iron with spikes; its far point is at x = 0.
	part("Weapon", "Weight")
	shape([S(-15, -2), V(-13, -5.6), S(-10, -6), S(-8.6, -9.4), S(-6.4, -5.8), V(-3, -4), S(0, 0), V(-3, 3.8), S(-6, 5.6), S(-8, 9.4), S(-10.4, 5.8), V(-13.4, 5), S(-15, 2)], IRON, GREY, {"wear": 1.0, "bulge": 4.0, "crack": 0.7, "crack_freq": 0.2})


## A bandaged fist in rusted iron. The knuckles are at x = 0.
func _fist() -> void:
	part("Weapon", "Fist")
	shape([S(-38, -5), V(-28, -6), V(-18, -7.6), V(-18, 7.6), V(-28, 6.4), S(-38, 5)], CLOTH, PALE, {"fold": 0.0})
	for x in [-36.0, -32.0, -28.0, -24.0]:
		limb([V(x, -6.4), V(x + 3, 6.6)], 3.0, 2.8, CLOTH, CORD, {"fold": 0.1, "shadow": 0.6, "ash": 0.1})
	limb([V(-33, 5), V(-37, 10), V(-44, 11)], 2.0, 0.7, CLOTH, PALE, {"fold": 0.3})
	shape([V(-21, -8), V(-12, -9.6), S(-5, -9), V(-3, 0), S(-5, 9), V(-12, 9.4), V(-21, 8)], FLESH, Color("6f675c"))
	for k in 4:
		limb([V(-13, -6.6 + k * 4.4), V(-4, -6.8 + k * 4.5)], 4.2, 4.4, FLESH, Color("7a7165"), {"shadow": 0.8, "ash": 0.0})
	shape([S(-11.6, -10.6), S(-6, -11), V(-5, 0), S(-6, 10.8), S(-11.6, 10.4), V(-10.6, 0)], IRON, DARK_STEEL, {"tone2": RUST, "stain": 0.8, "bulge": 2.0})
	for k in 4:
		var y: float = -7.4 + k * 4.9
		shape([S(-7, y - 2.1), V(-3.4, y - 1.6), S(0, y + 0.2), V(-3.4, y + 1.7), S(-7, y + 2.1)], IRON, STEEL_GREY, {"bulge": 1.5, "wear": 1.0})


## A bow of black wood and rib bones; the string is live (weapon_art.gd).
func _bow() -> void:
	part("Weapon", "Bow")
	var wood := {"grain_angle": 1.57, "bulge": 1.8}
	limb([V(20, 4), V(21, -10), V(19, -25), V(13, -38), V(5, -48), V(1.6, -56)], 5.0, 2.4, WOOD, SHAFT, wood)
	limb([V(20, -4), V(21, 10), V(19, 25), V(13, 38), V(5, 48), V(3, 54)], 5.0, 2.4, WOOD, SHAFT, wood)
	limb([V(24, -10), V(23.4, -24), V(17, -37)], 2.6, 1.4, BONE, BONES, {"shadow": 0.8})
	limb([V(24, 10), V(23.4, 24), V(17, 37)], 2.6, 1.4, BONE, BONES, {"shadow": 0.8})
	for y in [-34.0, -25.0, -15.0, 14.0, 24.0, 33.0]:
		var x: float = 21.6 - absf(y) * absf(y) * 0.0052
		limb([V(x - 3.6, y), V(x + 4, y + 1.2)], 1.8, 1.6, CLOTH, CORD, {"fold": 0.0, "shadow": 0.5})
	limb([V(20.6, -7.4), V(20.8, 7.4)], 7.0, 6.6, LEATHER, COAL)
	for y in [-6.0, -2.6, 0.8, 4.2]:
		limb([V(17.4, y), V(24.2, y + 1.6)], 1.0, 1.0, CLOTH, CORD, {"fold": 0.0, "shadow": 0.3})
	limb([V(14, 36), V(11, 44), V(13, 52)], 1.6, 0.5, CLOTH, RAG, {"fold": 0.3})
	# An arrow 60 long, its point at x = 0.
	part("Weapon", "Arrow")
	limb([V(-58, 0), V(-7, 0)], 1.7, 1.5, WOOD, Color("5a4a3b"), {"bulge": 0.8})
	for s in [-1.0, 1.0]:
		shape([S(-43, s * 0.5), S(-48, s * 4.0), S(-52, s * 3.0), S(-54, s * 4.6), S(-60, s * 3.6), S(-57, s * 0.5)], FEATHER, GREY, {"grain_angle": 0.5 * s, "bulge": 1.0})
	limb([V(-12, 0), V(-7, 0)], 2.6, 2.4, CLOTH, CORD, {"fold": 0.0})
	shape([S(0, 0), S(-9, -3.6), S(-7, -1), S(-7, 1), S(-9, 3.6)], STEEL, Color("9ba0a5"), {"bulge": 1.8})


func _thrown() -> void:
	part("Weapon", "Knife")
	limb([V(-12, 0), V(-2, 0)], 3.8, 3.4, LEATHER, COAL)
	_wrap(-11, -3, 1.9, 2.8, CORD, 0.9)
	shape(oval(-15, 0, 3.4, 3.2), IRON, GREY, {"bulge": 1.0})
	cut(oval(-15, 0, 1.7, 1.6))
	shape([S(-2, -2.8), V(6, -3.4), V(14, -2.8), S(22, 0), V(15, 1.8), S(9, 2.6), S(8, 1.4), S(6.8, 2.8), S(-2, 2.6)], STEEL, Color("989da2"), EDGE)
	_groove([V(0, -0.4), V(14, -0.4)], 0.8)
	shape([S(-3.4, -4.4), S(-1.4, -4.6), S(-1, 4.4), S(-3.2, 4.6)], IRON, GREY, {"bulge": 1.0})
	limb([V(-17.6, 0.6), V(-23, 3), V(-30, 1.6)], 1.8, 0.6, CLOTH, RAG, {"fold": 0.0})
	# A burning clinker, 10 around: the talisman's bolt.
	part("Weapon", "Coal")
	shape([S(12, 0), V(7, -6), S(1, -9.6), V(-5, -7), S(-10, -3), V(-9, 4), S(-3, 9), V(5, 7)], EMBER, FIRE, {"bulge": 6.0, "fray": 1.2, "tone2": COALS})
	shape([S(3, -8.6), V(-3, -6.6), S(-9, -2.4), V(-5, -1), S(-2, -4), V(2, -4)], STONE, SOOT, {"ash": 0.2, "shadow": 0.0})
	shape([S(-7, 3), V(-2, 3), S(3, 5.6), V(-2, 8), S(-6, 6)], STONE, SOOT, {"ash": 0.2, "shadow": 0.0})
	shape([S(2, 0), S(6, -3), S(8, 1), S(4, 3)], STONE, SOOT, {"ash": 0.1, "shadow": 0.0})
