extends "res://tools/paint/figure.gd"
## THE MENU'S SCULPTED PIECES (ui/menu_kit.gd: draw_prop): the armory's altar,
## the thorn branch, grave swords, the signs of the three challenges, a relic
## for every charm. Each part stands on its own (0, 0): the middle of its
## foot, or its centre.

const WAX := Color("8b806c")

func paint() -> void:
	_furniture()
	_graves()
	_signs()
	_charms()


func _thorn(at: Vector2, way: float, long: float, thick: float, color: Color) -> void:
	var d := Vector2.from_angle(way)
	limb([V(at.x, at.y), V(at.x + d.x * long * 0.5, at.y + d.y * long * 0.5 + 0.2), V(at.x + d.x * long, at.y + d.y * long)], thick, 0.25, BONE, color, {"shadow": 0.3, "ash": 0.0})


func _candle(x: float, y: float, h: float, w: float) -> void:
	shape([S(x - w * 1.5, y), V(x - w * 0.9, y - h * 0.25), S(x - w * 0.6, y - h), S(x - w * 0.1, y - h + 1.0), S(x + w * 0.6, y - h - 0.6), V(x + w * 0.8, y - h * 0.3), S(x + w * 1.7, y)], BONE, WAX, {"crack": 0.0, "bulge": 2.0, "ash": 0.0, "wear": 0.2, "stain": 0.35})


func _furniture() -> void:
	part("Prop", "Sill")
	shape([S(-20, -1.6), S(-7, -2.1), S(8, -1.7), S(20, -1.5), S(19.5, 1.2), S(6, 1.7), S(-9, 1.3), S(-19.4, 1.6)], STONE, Color("5b5856"), {"bulge": 1.0, "ash": 0.7})
	part("Prop", "Ledge")          # the same, long: under the great arches
	shape([S(-62, -2.6), S(-41, -3.4), S(-15, -2.8), S(9, -3.6), S(37, -2.9), S(62, -2.7), S(61, 2.4), S(33, 3.2), S(6, 2.6), S(-22, 3.3), S(-47, 2.5), S(-61, 2.9)], STONE, Color("5b5856"), {"bulge": 1.6, "ash": 0.8})
	part("Prop", "Thorns")
	limb([V(-70, 1), V(-52, -1), V(-34, 1.2), V(-16, -0.8), V(0, 0.6), V(16, -1), V(34, 1), V(52, -0.6), V(70, 0.6)], 1.7, 1.2, WOOD, Color("6a655d"), {"ash": 0.3})
	limb([V(-60, 0), V(-40, 2.6), V(-18, -2), V(6, 2.4), V(30, -2), V(48, 2), V(62, 0)], 0.9, 0.7, WOOD, Color("57534d"), {"ash": 0.2})
	for i in 19:
		var x: float = -64.0 + i * 7.1
		_thorn(Vector2(x, 0), (-1.57 if i % 2 == 0 else 1.57) + sin(i * 2.3) * 0.7, 3.6 + 1.6 * absf(sin(i * 1.7)), 1.5, Color("8a857b"))
	# THE ALTAR: a slab on carved arches, black cloth, wax, a skull.
	part("Prop", "Altar")
	shape([S(-88, 0), S(-86, -7), S(-20, -8), S(40, -7.4), S(87, -7), S(88, 0)], STONE, Color("353437"), {"bulge": 2.0})
	shape([S(-78, -7), S(-77, -40), S(77, -40), S(78, -7)], STONE, Color("2f2e31"), {"bulge": 2.5, "ash": 0.0})
	for i in 7:
		var x: float = -66.0 + i * 22.0
		shape([S(x - 8, -8), S(x - 8, -24), V(x - 5, -32), S(x, -37), V(x + 5, -32), S(x + 8, -24), S(x + 8, -8)], STONE, Color("49474a"), {"bulge": 1.6, "ash": 0.0})
		shape([S(x - 5.4, -8), S(x - 5.4, -23), V(x - 3.4, -29), S(x, -33), V(x + 3.4, -29), S(x + 5.4, -23), S(x + 5.4, -8)], STONE, Color("0e0e11"), {"bulge": 1.5, "ash": 0.0, "wear": 0.0, "shadow": 0.0})
	for x in [-66.0, 66.0]:   # saints with no heads
		shape([V(x - 3, -25), V(x, -26.5), V(x + 3, -25), V(x + 3.6, -16), S(x + 4, -8), S(x - 4, -8), V(x - 3.6, -16)], STONE, Color("5d5a59"), {"bulge": 1.8, "fold": 0.8, "fold_freq": 0.9})
	shape([S(-86, -39), S(-87, -49), S(-30, -50), S(-24, -48.6), S(30, -50), S(86, -49), S(87, -40), S(20, -39), S(12, -40.5)], STONE, Color("5e5b59"), {"bulge": 1.8, "ash": 0.9, "wear": 0.8})
	shape([S(-40, -50), V(-10, -51), V(15, -50.6), S(42, -50), V(43, -36), S(41, -17), S(30, -20), S(20, -12), S(8, -18), S(-6, -10), S(-18, -17), S(-30, -13), S(-41, -21), V(-41.5, -38)], CLOTH, Color("242327"), {"tear": 7.0, "tear_from": 0.6, "fold": 1.8, "fold_freq": 0.28, "bulge": 5.0, "ash": 0.5})
	shape([S(-40, -40), V(0, -39), S(42.6, -40), S(42.4, -36.6), V(0, -35.4), S(-41, -36.6)], CLOTH, Color("3f1c1c"), {"fold": 1.5, "fold_freq": 0.28, "bulge": 1.2, "ash": 0.2})
	for c in [[-79, 15, 4.4], [-70, 10, 4.0], [-61, 6.5, 3.6], [79, 13, 4.2], [69.5, 8, 4.0]]:
		_candle(c[0], -48.4, c[1], c[2])
	shape([V(52, -58), V(56, -62), V(62, -61), V(64.5, -56), S(63, -52), S(61.6, -48.6), S(55, -48.6), S(54, -52)], BONE, BONES, {"bulge": 3.0})
	shape(oval(56.6, -55.6, 1.7, 1.9), FLAT, SOOT, {"shadow": 0.0})
	shape(oval(61.4, -55.2, 1.5, 1.8), FLAT, SOOT, {"shadow": 0.0})


func _graves() -> void:
	for k in 2:
		part("Prop", "Grave%s" % ["A", "B"][k])
		var h: float = 66.0 - k * 12.0
		shape([S(-1.6, 2), V(-2.6, -h * 0.3), S(-3.0, -h * 0.68), S(3.0, -h * 0.68), V(2.4, -h * 0.4), S(1.0, 2)], STEEL, Color("75777b"), {"grain_angle": 1.57, "fray": 0.7, "bulge": 1.8, "stain": 0.8})
		shape([S(-12, -h * 0.665), V(-6, -h * 0.7), V(0, -h * 0.705), V(6, -h * 0.7), S(12.5, -h * 0.68), S(11, -h * 0.655), V(0, -h * 0.67), S(-10, -h * 0.64)], IRON, GREY, {"bulge": 1.4})
		limb([V(0, -h * 0.7), V(0.4, -h * 0.94)], 2.8, 2.4, LEATHER, COAL)
		shape(oval(0.4, -h * 0.965, 2.5, 2.5), IRON, PALE)
		shape([S(-4, -h * 0.7), S(4, -h * 0.71), V(9, -h * 0.56), S(8, -h * 0.4), S(5.6, -h * 0.46), S(4, -h * 0.34), V(0, -h * 0.5)], CLOTH, Color("3a3033"), {"tear": 4.0, "tear_from": 0.5, "bulge": 2.0})
		shape([S(-14, 4), V(-6, -1.5), V(2, -2.4), V(8, -1), S(15, 4)], STONE, ASH, {"ash": 1.0, "crack": 0.0})


func _signs() -> void:
	# HARD MODE: a crowned skull with a sword through it.
	part("Prop", "SignHard")
	shape([S(-2.6, -76), S(2.6, -76), V(3.2, -30), S(0, 2), V(-3.2, -30)], STEEL, STEEL_GREY, {"grain_angle": 1.57, "bulge": 2.0})
	shape([V(-17, -44), V(-15, -58), V(-6, -66), V(6, -66), V(15, -58), V(17, -44), V(12, -36), S(10, -27), V(5, -23), V(-5, -23), S(-10, -27), V(-12, -36)], BONE, BONES, {"bulge": 8.0})
	shape([V(-12, -43), V(-7, -47), V(-3, -43), V(-4.6, -36), V(-10, -35.6)], FLAT, SOOT, {"shadow": 0.0})
	shape([V(12, -43), V(7, -47), V(3, -43), V(4.6, -36), V(10, -35.6)], FLAT, SOOT, {"shadow": 0.0})
	shape([S(0, -36), S(2.6, -30), S(-2.6, -30)], FLAT, SOOT, {"shadow": 0.0})
	for x in [-6.4, -3.2, 0.0, 3.2, 6.4]:
		limb([V(x, -28.4), V(x * 0.95, -23.6)], 0.7, 0.5, FLAT, SOOT, {"shadow": 0.0})
	limb([V(-17, -55), V(-8, -59.5), V(0, -58.6), V(9, -59.8), V(17, -54)], 2.6, 2.4, WOOD, Color("4a4238"))
	for i in 9:
		_thorn(Vector2(-16 + i * 4.0, -57.6 - 2.0 * sin(i / 8.0 * PI)), -1.57 + (i - 4) * 0.22, 8.0 + 3.0 * absf(sin(i * 2.1)), 1.9, PALE)
	shape([S(-12, -75), V(0, -78), S(12, -75), S(11, -72.4), V(0, -74.6), S(-11, -72.4)], IRON, GREY)
	limb([V(0, -77), V(0, -90)], 3.4, 3.0, LEATHER, COAL)
	shape(oval(0, -92, 3.0, 3.0), IRON, PALE)
	# BOSS RUSH: eleven candles on an iron wheel, hung by chains.
	part("Prop", "SignRush")
	for s in [-1.0, 1.0]:
		limb([V(0, -92), V(s * 14, -66), V(s * 27, -42)], 1.4, 1.4, IRON, GREY, {"dent": 1.5})
	limb([V(0, -96), V(0, -60)], 1.4, 1.4, IRON, GREY, {"dent": 1.5})
	for i in 5:
		_candle(-18.0 + i * 9.0, -44.0 - 1.4 * (2 - absf(i - 2)), 9.0 + (i * 7 % 5), 2.6)
	shape([V(-32, -38), V(-20, -45), V(0, -47.5), V(20, -45), V(32, -38), V(20, -31), V(0, -28.6), V(-20, -31)], IRON, Color("3a393c"), {"bulge": 2.0})
	shape([V(-26, -38), V(-16, -42.4), V(0, -44), V(16, -42.4), V(26, -38), V(16, -34), V(0, -32.4), V(-16, -34)], FLAT, SOOT, {"shadow": 0.0})
	for i in 6:
		var a: float = PI * (0.06 + 0.176 * i)
		_candle(cos(a) * 29.0, -37.0 + sin(a) * 8.6, 11.0 + (i * 5 % 4) * 1.6, 3.0)
	for x in [-24.0, -9.0, 8.0, 23.0]:
		_thorn(Vector2(x, -36.0 + (1.0 - x * x / 1024.0) * 6.0), 1.57, 9.0, 2.4, GREY)
	# TWO GRAVES: two headstones leaning on each other, a sword in each.
	part("Prop", "SignDuo")
	for g in [[-15.0, -0.1, Color("4d4b4c")], [15.0, 0.13, Color("5c595a")]]:
		var at := Vector2(g[0], 0)
		limb(moved([V(0, -40), V(0, -86)], at, g[1]), 3.4, 2.8, STEEL, STEEL_GREY, {"grain_angle": 1.57, "stain": 0.7})
		shape(moved([S(-9, -73), V(0, -75.4), S(9, -73), S(8, -70.6), V(0, -72.4), S(-8, -70.6)], at, g[1]), IRON, GREY)
		limb(moved([V(0, -75), V(0, -88)], at, g[1]), 3.2, 2.8, LEATHER, COAL)
		shape(oval(at.x + sin(g[1]) * 90.0, -90.0, 2.8, 2.8), IRON, PALE)
		shape(moved([S(-13, 2), V(-14, -26), V(-12, -42), V(0, -54), V(12, -42), V(14, -26), S(13, 2)], at, g[1]), STONE, g[2], {"bulge": 5.0, "crack": 0.8, "ash": 0.7})
		shape(moved([V(-8.4, -8), V(-9, -28), V(-7, -38), V(0, -45), V(7, -38), V(9, -28), V(8.4, -8)], at, g[1]), STONE, Color("302f31"), {"bulge": -1.0, "crack": 0.4, "ash": 0.0, "shadow": 0.6})
		limb(moved([V(0, -38), V(0, -14)], at, g[1]), 2.2, 2.2, STONE, ASH, {"ash": 0.3})
		limb(moved([V(-5, -30), V(5, -30)], at, g[1]), 2.2, 2.2, STONE, ASH, {"ash": 0.3})
	limb([V(-27, -30), V(-12, -21), V(4, -25), V(18, -17), V(29, -24)], 2.0, 1.6, IRON, GREY, {"dent": 1.4})
	for i in 7:
		_thorn(Vector2(-24 + i * 8.0, -23.6 + 3.0 * sin(i * 1.7)), -1.57 + sin(i * 2.3) * 0.8, 8.0, 2.0, PALE)
	shape([S(-34, 5), V(-22, -3), V(-6, -5), V(8, -4), V(24, -3), S(34, 5)], STONE, ASH, {"ash": 1.0, "crack": 0.0})
	# MODIFIERS: a crown of thorns, nails driven through it.
	part("Prop", "SignCurse")
	limb([V(-27, -44), V(-20, -54), V(0, -59), V(20, -54), V(27, -44)], 4.0, 4.0, WOOD, Color("393430"))
	for i in 9:
		_thorn(Vector2(-22 + i * 5.5, -57.0 + absf(i - 4) * 1.7), -1.57 + (i - 4) * 0.3, 11.0 + 4.0 * absf(sin(i * 1.9)), 2.4, Color("6b655b"))
	limb([V(-27, -44), V(-22, -33), V(0, -26), V(22, -33), V(27, -44)], 5.0, 5.0, WOOD, Color("5a5148"))
	limb([V(-27, -40), V(-16, -36), V(-2, -24), V(14, -34), V(28, -46)], 3.0, 2.6, WOOD, Color("6a6055"))
	limb([V(-28, -47), V(-12, -28), V(6, -30), V(20, -30), V(28, -40)], 2.6, 2.4, WOOD, Color("4b443c"))
	for i in 10:
		var u: float = i / 9.0
		_thorn(Vector2(-26 + 52 * u, -42 + sin(u * PI) * 15.0), (1.4 if i % 2 == 0 else -1.2) + (u - 0.5) * -1.6, 10.0 + 4.0 * absf(sin(i * 2.7)), 2.5, PALE)
	for n in [[-13.0, -31.0, 2.2], [15.0, -31.0, 1.0]]:
		limb([V(n[0] + cos(n[2]) * 14, n[1] - sin(n[2]) * 14), V(n[0] - cos(n[2]) * 14, n[1] + sin(n[2]) * 14)], 2.8, 0.6, IRON, STEEL_GREY)
	limb([V(-4, -24), V(-4.6, -14), V(-4, -6)], 1.6, 0.6, FLESH, BLOOD, {"gloss": 0.4, "ash": 0.0})
	limb([V(9, -27), V(9.4, -20)], 1.3, 0.5, FLESH, BLOOD, {"gloss": 0.4, "ash": 0.0})


## A relic for every charm, about 40 units across, centred on (0, 0).
func _charms() -> void:
	part("Prop", "Charm_blood_pact")          # a chalice, running over
	shape([S(-12, -17), V(0, -15), S(12, -17), V(10, -5), V(3, 2), S(2.4, 10), S(9, 16), S(-9, 16), S(-2.4, 10), V(-3, 2), V(-10, -5)], IRON, PALE, {"bulge": 4.0})
	shape([V(-10.6, -16.6), V(0, -18.4), V(10.6, -16.6), V(0, -14.6)], FLESH, BLOOD, {"gloss": 0.6, "ash": 0.0, "shadow": 0.0})
	limb([V(7, -15), V(8.6, -6), V(7.6, 2)], 2.6, 1.0, FLESH, BLOOD, {"gloss": 0.5, "ash": 0.0})
	part("Prop", "Charm_iron_root")           # a root grown round a nail
	limb([V(0, -19), V(0, 18)], 4.4, 0.8, IRON, STEEL_GREY)
	shape([S(-6, -20), S(6, -20), S(5, -16.6), S(-5, -16.6)], IRON, PALE)
	limb([V(-13, 15), V(-7, 6), V(5, 2), V(6, -5), V(-5, -8), V(-6, -13), V(3, -15)], 4.6, 1.2, WOOD, Color("6a5a49"))
	limb([V(13, 16), V(8, 9), V(-3, 8), V(-9, 0)], 3.4, 0.8, WOOD, Color("5b4e41"))
	part("Prop", "Charm_feather_step")        # a crow's feather
	shape([S(11, -20), V(15, -10), V(9, 4), V(-2, 12), S(-7, 13), S(-6, 8), S(-9, 7), V(-6, -4), S(-3, -7), S(-1, -5), V(3, -14)], FEATHER, Color("66656b"), {"grain_angle": 2.4, "bulge": 4.0})
	limb([V(11, -19), V(3, 0), V(-14, 19)], 0.8, 1.8, BONE, WHITE_BONE, {"ash": 0.0})
	part("Prop", "Charm_quickdraw")           # a short blade leaving its sheath
	limb([V(-18, 17), V(-4, 3)], 6.4, 7.4, LEATHER, COAL, {"gloss": 0.4})
	shape([S(-5.6, 0.6), S(-0.6, 5.6), V(12, -8), S(19, -20), V(7, -12)], STEEL, STEEL_GREY, {"grain_angle": -0.8, "bulge": 2.6})
	limb([V(-8, -1), V(1, 8)], 3.0, 3.0, IRON, PALE)
	part("Prop", "Charm_leech_seal")          # a leech curled on a wax seal
	shape([V(-16, -8), V(-8, -16), V(4, -17), V(14, -11), V(17, 1), V(12, 13), V(1, 17), V(-11, 14), V(-17, 4)], FLESH, Color("5a2022"), {"bulge": 3.0, "gloss": 0.2, "dent": 1.0, "ash": 0.2})
	limb([V(-8, 6), V(-9, -4), V(-1, -9), V(7, -4), V(5, 4), V(-1, 4)], 5.6, 2.0, FLESH, Color("1b181b"), {"gloss": 0.6, "dent": 1.2, "ash": 0.0})
	part("Prop", "Charm_second_wind")         # a gourd
	shape([S(-3, -19), S(3, -19), V(3, -13), V(7, -8), V(4, -2), V(12, 4), V(12, 14), V(0, 19), V(-12, 14), V(-12, 4), V(-4, -2), V(-7, -8), V(-3, -13)], LEATHER, Color("7b6750"), {"bulge": 7.0, "gloss": 0.2})
	limb([V(-6, -3), V(0, -1), V(6, -3)], 2.2, 2.2, CLOTH, BLOOD, {"fold": 0.2})
	limb([V(4, -2), V(11, 4), V(13, 14)], 1.4, 0.8, CLOTH, BLOOD, {"fold": 0.0})
	limb([V(0, -18), V(0, -22)], 5.0, 4.4, WOOD, Color("3a2f26"))
	part("Prop", "Charm_ghost_lantern")       # an iron lantern, a cold light in it
	limb([V(-6, -15), V(0, -22), V(6, -15)], 1.6, 1.6, IRON, GREY)
	shape([S(-9, -9), S(-5, -15), S(5, -15), S(9, -9), S(8, 14), S(-8, 14)], IRON, Color("39383b"), {"bulge": 2.0})
	shape([S(-5.6, -7), S(5.6, -7), S(5, 11), S(-5, 11)], EMBER, Color("b4bec4"))
	limb([V(0, -9), V(0, 13)], 1.4, 1.4, IRON, ASH, {"shadow": 0.0})
	shape([S(-11, 13), S(11, 13), S(12, 18), S(-12, 18)], IRON, GREY)
	part("Prop", "Charm_kindling")            # a bundle of sticks, one still burning
	for k in 5:
		limb([V(-13 + k * 5.6, 19), V(-1 + k * 0.7, 3), V(11 - k * 5.4, -15 - (k % 2) * 4)], 3.4, 2.4, WOOD, [Color("4b4038"), Color("5d5044"), Color("42382f"), Color("64564a"), Color("4b4038")][k])
	shape([V(-6, 1), V(0, 3), V(6, 1), V(6, 6), V(0, 8), V(-6, 6)], CLOTH, PALE, {"fold": 0.5})
	shape([S(11, -21), V(14, -15), V(10, -9), V(6.6, -13)], EMBER, FIRE)
	part("Prop", "Charm_hunters_mark")        # an eye scratched into bone
	shape([V(-14, -14), V(0, -19), V(14, -14), V(16, 2), V(8, 15), S(0, 20), V(-8, 15), V(-16, 2)], BONE, BONES, {"bulge": 5.0})
	shape([S(-11, 0), V(0, -7), S(11, 0), V(0, 7)], FLAT, SOOT, {"shadow": 0.0})
	shape(oval(0, 0, 3.4, 4.6), BONE, Color("7a2a22"), {"shadow": 0.0})
	for k in 3:
		limb([V(-7 + k * 7, -17), V(-5 + k * 6, -8)], 1.2, 0.5, FLAT, OLD_BLOOD, {"shadow": 0.0})
	part("Prop", "Charm_reapers_due")         # a small scythe and a coin
	limb([V(-9, 20), V(-3, 0), V(-2, -18)], 2.6, 2.2, WOOD, Color("5d5044"))
	shape([S(-5, -17), V(6, -20), V(15, -13), S(19, -1), V(12, -9), V(4, -13), S(-4, -12)], STEEL, STEEL_GREY, {"grain_angle": 0.5, "bulge": 2.0})
	shape(oval(9, 11, 6.4, 6.4), IRON, Color("7d6a48"))
	shape(oval(9, 11, 2.2, 2.2), FLAT, SOOT, {"shadow": 0.0})
	part("Prop", "Charm_stone_stance")        # the foot of a broken statue
	shape([S(-8, -18), S(-2, -20), S(3, -16), S(7, -19), V(7, -6), V(9, 2), V(18, 7), S(19, 13), S(-9, 13), V(-10, 0)], STONE, PALE, {"bulge": 5.0})
	shape([S(-15, 13), S(20, 12.6), S(21, 19), S(-16, 19)], STONE, GREY, {"bulge": 1.6})
	for k in 3:
		limb([V(12 + k * 2.4, 8), V(13.4 + k * 2.2, 12.6)], 0.8, 0.6, FLAT, SOOT, {"shadow": 0.0})
