extends "res://tools/arena_kit.gd"
## Dead trees, charred posts, crows, roots.

func paint() -> void:
	for k in 3:   # trunk foot 34 wide, about 230 high
		begin("Tree%d" % k, 80 + k * 3)
		_tree(230, 34, [-0.7, 0.9, 0.2][k])
	# A burnt post wrapped in prayers. 46 wide, 172 high.
	begin("Post", 91)
	block(-28, -14, 56, 18, STONE_2, {"ash": 0.9})
	shape([S(-17, -10), V(-18, -60), V(-16, -120), S(-17, -160), S(-11, -148), S(-6, -174), S(-1, -152), S(5, -166), S(9, -145), S(16, -156), V(17, -100), V(16, -50), S(18, -10)], WOOD, TIMBER, {"bulge": 14.0, "fibre": 1.4, "crack": 0.7})
	for y in [-136.0, -132.0, -128.0, -84.0, -80.0, -76.0]:
		limb([V(-19, y), V(0, y + 4), V(19, y - 1)], 4.4, 4.4, STRAW, Color("5f5546"), {"fibre": 0.8})
	for y in [-124.0, -72.0]:
		for k in 8:
			paper(lerpf(-17, 16, k / 7.0) + r(-1, 1), y + r(-2, 2), r(18, 40))
	rubble(4, -34, 34, 4, 5.0, STONE_3)
	begin("Crow", 95)
	crow(0, 0, 22)
	begin("CrowB", 96)
	crow(0, 0, 20, -1.0)
	for k in 2:
		begin("Roots%d" % k, 97 + k)
		for i in 7:
			root(Vector2(r(-14, 14), r(-3, 3)), r(0, TAU), r(60, 110), r(5, 9), TIMBER, 1, 0.45)
	begin("Papers", 99)   # a string of prayers, 150 wide
	var line: Array = []
	for k in 9:
		line.append(V(lerpf(-75, 75, k / 8.0), 26.0 * sin(PI * k / 8.0)))
	limb(line, 1.6, 1.6, WOOD, Color("5a5145"))
	for k in 17:
		var t: float = (k + 0.5) / 17.0
		if rng.randf() < 0.85:
			paper(lerpf(-75, 75, t), 26.0 * sin(PI * t), r(16, 36))


func _tree(h: float, w: float, bend: float) -> void:
	var bark := Color("3d3a38")
	for k in 9:
		var a: float = PI * (k + 0.5) / 9.0
		root(Vector2(cos(a) * w * 0.34, -5 + sin(a) * 4), a, r(34, 70), 8.5, bark.darkened(0.15), 1, 0.36)
	var spine: Array = []
	for k in 8:
		var t: float = k / 7.0
		spine.append(Vector2(sin(t * 3.4 + bend * 2.0) * w * 0.34 * t + bend * w * 0.55 * t * t, -h * 0.72 * t))
	var top: Vector2 = spine[7]
	branch(top, -PI * 0.5 - 0.5, h * 0.36, w * 0.3, 4, bark.darkened(0.1))
	branch(top, -PI * 0.5 + 0.45, h * 0.32, w * 0.28, 4, bark.darkened(0.1))
	branch(spine[5], -PI * 0.5 + 1.15, h * 0.32, w * 0.2, 3, bark.darkened(0.1))
	branch(spine[4], -PI + 0.5, h * 0.34, w * 0.2, 3, bark.darkened(0.1))
	var left: Array = []
	var right: Array = []
	for k in 8:
		var half: float = lerpf(w * 0.56, w * 0.18, pow(k / 7.0, 0.55))
		left.append(V(spine[k].x - half + r(-2, 2), spine[k].y))
		right.append(V(spine[k].x + half + r(-2, 2), spine[k].y))
	right.reverse()
	shape(left + right + [V(0, 7)], WOOD, bark, {"bulge": w * 0.4, "fibre": 1.6, "fibre_freq": 0.7, "crack": 0.6, "dent": 0.8})
	for k in 7:   # strands of the trunk, twisted round one another
		var line: Array = []
		for i in 8:
			var p: Vector2 = spine[i]
			var half: float = lerpf(w * 0.5, w * 0.16, pow(i / 7.0, 0.55))
			line.append(V(p.x + half * 0.85 * sin(i * 0.75 + k * 0.95), p.y))
		line[7].y -= r(0, 14)
		limb(line, w * 0.2, w * 0.05, WOOD, bark.lightened(0.05 * (k % 3)).darkened(0.12 * (k % 2)), {"fibre": 1.2, "shadow": 0.8})
	var c: Vector2 = spine[3]
	shape([V(c.x - 5, c.y + 4), V(c.x - 3, c.y - 12), V(c.x + 3, c.y - 10), V(c.x + 6, c.y + 6), V(c.x + 1, c.y + 16)], HOLE, NIGHT)
	limb([V(c.x - 7, c.y + 8), V(c.x - 6, c.y - 12), V(c.x + 2, c.y - 16), V(c.x + 8, c.y - 4), V(c.x + 7, c.y + 14)], 3.6, 2.4, WOOD, bark.lightened(0.1))
	# What was hung here.
	var arm: Vector2 = spine[4] + Vector2(-h * 0.2, -h * 0.1)
	limb([V(arm.x, arm.y - 12), V(arm.x, arm.y + 12)], 1.4, 1.4, WOOD, Color("5a5145"))
	shape([V(arm.x - 5, arm.y + 10), V(arm.x, arm.y + 6), V(arm.x + 5, arm.y + 10), V(arm.x + 7, arm.y + 34), S(arm.x + 9, arm.y + 66), S(arm.x + 3, arm.y + 56), S(arm.x, arm.y + 72), S(arm.x - 5, arm.y + 54), S(arm.x - 9, arm.y + 62), V(arm.x - 7, arm.y + 32)], CLOTH, Color("55524f"), {"tear": 7.0, "tear_from": 0.5, "bulge": 4.0})
	for k in 4:
		var p: Vector2 = spine[5] + Vector2(r(-0.02, 0.3) * h, r(-0.14, 0.02) * h)
		limb([V(p.x, p.y - 14), V(p.x, p.y)], 0.8, 0.8, WOOD, Color("5a5145"))
		paper(p.x, p.y, r(14, 24))
	crow(top.x + 2, top.y - 6, 20.0, 1.0 if bend < 0.0 else -1.0)
