extends "res://tools/arena_kit.gd"
## Saints on plinths, petrified mourners, someone frozen in ice.

func paint() -> void:
	var n: int = 0
	for kind in ["veiled", "headless", "angel", "thorns"]:
		n += 1
		begin("Saint_" + kind, 40 + n)
		_plinth(28)
		saint(0, -27, 128, kind)
		if kind == "headless":   # her head lies at her feet
			skull(29, 2, 7.0, 0.7, STONE_1)
		if kind == "veiled" or kind == "angel":
			for k in 6:
				candle(-30 + k * 4.5 + r(-1, 1), 5 + r(-2, 3), r(6, 17), r(4, 6))
			candle(-25, 10, 14, 6)   # (this one burns: levels/prop.gd)
		rubble(6, -36, 38, 4, 6.0, STONE_2)
	begin("Mourner", 51)
	mourner(0, 0, 58)
	rubble(4, -34, 34, 3, 4.0, STONE_3)
	begin("MournerB", 52)
	mourner(0, 0, 66, 1.0, STONE_3)
	begin("Mourners", 53)   # a row of them
	for s in [[-62, -7, 50, 1.0], [54, -8, 54, -1.0], [-22, -2, 62, 1.0], [24, 1, 56, -1.0]]:
		mourner(s[0], s[1], s[2], s[3], STONE_2.darkened(r(0, 0.25)))
	# Frozen mid-prayer. 56 wide, 160 high.
	begin("Frozen", 55)
	for s in [[-20, 17, 96, -10], [21, 18, 116, 12], [-9, 20, 158, -5], [12, 19, 144, 8]]:
		_shard(s[0], s[1], s[2], s[3], Color("5c6065"))
	saint(0, 2, 118, "veiled", Color("5d6064"))
	for s in [[-27, 12, 66, -12], [27, 13, 78, 13], [1, 21, 42, 2], [-14, 11, 34, -5], [16, 10, 30, 6]]:
		_shard(s[0], s[1], s[2], s[3], Color("8c9196"))
	for k in 9:
		var x: float = lerpf(-38, 38, k / 8.0)
		shape(oval(x, 5 + r(-2, 2), r(9, 14), r(4, 6)), ROCK, Color("8d9297"), {"bulge": 5.0, "crack": 0.0, "stain": 0.1, "dent": 0.6})
	begin("Shards", 57)
	for s in [[-26, 13, 52, -14], [22, 14, 64, 12], [0, 16, 84, 2], [-12, 12, 40, -4], [12, 11, 36, 7]]:
		_shard(s[0], s[1], s[2], s[3], Color("7e8388"))
	for k in 7:
		shape(oval(lerpf(-36, 36, k / 6.0), 4 + r(-2, 2), r(9, 14), r(4, 6)), ROCK, Color("8d9297"), {"bulge": 5.0, "crack": 0.0, "stain": 0.1, "dent": 0.6})


func _shard(x: float, w: float, h: float, lean: float, color: Color) -> void:
	shape([S(x - w * 0.5, 4), S(x - w * 0.46 + lean * 0.7, -h * 0.72), S(x + lean, -h), S(x + w * 0.4 + lean * 0.8, -h * 0.8), S(x + w * 0.5, 4)], GLASS_ICE, color, {"bulge": w * 0.24, "tone2": Color("2c333b")})
	shape([S(x + w * 0.1, 3), S(x + w * 0.06 + lean * 0.75, -h * 0.76), S(x + lean, -h * 0.97), S(x + w * 0.37 + lean * 0.8, -h * 0.79), S(x + w * 0.46, 3)], GLASS_ICE, color.darkened(0.5), {"bulge": w * 0.12, "shadow": 0.0, "ash": 0.0})


func _plinth(w: float) -> void:
	shape([S(-w - 2, -3), S(-w + 2, -7), S(w - 2, -7), S(w + 2, -3), S(w + 1, 4), S(-w - 1, 4)], STONE, STONE_1, {"ash": 0.9})
	block(-w + 3, -22, w * 2 - 6, 17, STONE_2)
	for k in 3:
		var x: float = lerpf(-w * 0.55, w * 0.55, k / 2.0)
		shape([S(x - 4, -8), S(x - 4, -14), S(x, -19), S(x + 4, -14), S(x + 4, -8)], HOLE, SOOT)
	shape([S(-w, -23), S(-w + 3, -28), S(w - 4, -28), S(w, -23), S(w - 1, -19), S(-w + 1, -19)], STONE, STONE_1, {"ash": 0.9})
