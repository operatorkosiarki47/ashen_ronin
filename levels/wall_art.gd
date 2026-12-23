extends Node2D
## ONE BACK WALL of an arena: gothic bays (levels/pieces.gd) set side by side,
## or rock, ice, dead trees, standing stones. `wall` comes from ArenaDecor.walls.

const Pieces = preload("res://levels/pieces.gd")
const Flame = preload("res://levels/flame.gd")

## theme -> [great piece for the middle of the main wall, bays, corner pier]
const SETS := {
	"keep": ["Gate", ["BayFurnace", "BaySaint", "BayOpen", "BayFurnace"], true],
	"ruins": ["", ["BayRuin", "BayStump", "BayOpen", "BayRuin", "BayOpenB", "BayStump"], false],
	"cathedral": ["Rose", ["BayOpen", "BaySaint", "BayOpenB", "BayHeadless"], true],
	"oubliette": ["", ["BayCell", "BayCellB", "BayCell"], true],
	"crypt": ["", ["BaySkulls", "BayHeadless", "BaySkulls", "BaySaint"], true],
	"belfry": ["", ["BayBell", "BayOpen", "BayBell", "BayRuin", "BayOpenB"], true],
	"yard": ["", ["BayStump", "BayRuin", "BayOpen"], false],
	"quarry": ["", ["Rock0", "Rock1"], false],
	"glacier": ["", ["Ice0", "Ice1"], false],
}

var decor: Node2D
var wall: Dictionary
var index: int = 0
var room: float = 330.0        # how high it may rise before it covers another floor
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = hash(decor.theme) + index * 31
	for x in [-0.95, -0.5, 0.0, 0.5, 0.95]:
		var from: Vector2 = wall.mid + Vector2(x * wall.half, x * wall.half * wall.slope - 3.0)
		for i in decor.outline.size():
			var hit = Geometry2D.segment_intersects_segment(from, from - Vector2(0, 420), decor.outline[i], decor.outline[(i + 1) % decor.outline.size()])
			if hit != null:
				room = minf(room, from.y - hit.y - 6.0)
	match decor.theme:
		"forest": _wood()
		"henge": _stones()
		"peak", "eclipse": _graves()
		"shrine":
			if wall.flat and wall.half > 200.0:
				add_child(Pieces.make("ShrineGate", Vector2(0, -14), Vector2(1.3, 1.25)))
		_: _bays()


func _bays() -> void:
	var kit: Array = SETS.get(decor.theme, SETS.yard)
	var half: float = wall.half
	if room < 150.0:   # a floor behind it: only a low wall
		var n: int = maxi(1, roundi(half * 2.0 / 150.0))
		for i in n:
			add_child(Pieces.make("Parapet%d" % (i % 2), Vector2(-half + (i + 0.5) * half * 2.0 / n, 2), Vector2(half * 2.0 / n / 148.0, clampf(room / 62.0, 0.7, 1.7))))
		return
	var natural: float = 220.0 if (kit[1][0] as String).left(3) in ["Roc", "Ice"] else 150.0
	var up: float = room / 330.0 if natural < 200.0 else minf(room / 215.0, 1.45)
	var spans: Array = [[-half, half]]
	if kit[0] != "" and wall.flat and half > 200.0:
		var wide: float = 250.0 * (1.22 if half > 210.0 else 1.0)
		spans = [[-half, -wide * 0.5], [wide * 0.5, half]]
	var k: int = index * 2 + (rng.randi() % 3)
	for span in spans:
		var long: float = span[1] - span[0]
		if long < 24.0:
			continue
		var n: int = maxi(1, roundi(long / natural))
		for i in n:
			var called: String = kit[1][k % kit[1].size()]
			k += 1
			add_child(Pieces.make(called, Vector2(span[0] + (i + 0.5) * long / n, 0), Vector2(long / n / (natural - 2.0), up * rng.randf_range(0.97, 1.05))))
	if spans.size() > 1:
		add_child(Pieces.make(kit[0], Vector2(0, 2), Vector2((spans[1][0] - spans[0][1]) / 248.0, up * 1.04)))
	if kit[2]:
		for s in [-1.0, 1.0]:
			add_child(Pieces.make("Pier", Vector2(s * half, 5), Vector2(0.85, up * 1.72)))
	_hang(half, up)


## Chains, cages and lights on it, things left at its foot.
func _hang(half: float, up: float) -> void:
	match decor.theme:
		"oubliette", "keep", "belfry":
			var n: int = int(half / 130.0)
			for i in n:
				var x: float = -half + (i + 0.5 + rng.randf_range(-0.12, 0.12)) * half * 2.0 / n
				if absf(x) < 160.0 and decor.theme == "keep" and wall.flat:
					continue
				var what: String = ["Chain", "ChainHook", "CageHang", "CageHangB"][(i + index) % (4 if decor.theme == "oubliette" else 2)]
				if what.begins_with("Cage"):
					add_child(Pieces.make(what, Vector2(x, -128 * up), Vector2.ONE))
				else:
					add_child(Pieces.make(what, Vector2(x, -rng.randf_range(286, 304) * up), Vector2.ONE))


## The wood closes in: trunk behind trunk, paler and paler.
func _wood() -> void:
	for row in 3:
		var x: float = -wall.half + rng.randf_range(0, 40)
		while x < wall.half:
			var s: float = rng.randf_range(0.95, 1.35) + (2 - row) * 0.12
			var dark: float = [0.42, 0.62, 0.85][row]
			add_child(Pieces.make("Tree%d" % rng.randi_range(0, 2), Vector2(x, -58 + row * 28 + rng.randf_range(-6, 6)), Vector2(s, s), Color(dark, dark, dark * 1.04)))
			x += rng.randf_range(75, 140)


func _stones() -> void:
	for row in 2:
		var x: float = -wall.half + rng.randf_range(0, 50)
		while x < wall.half:
			var s: float = rng.randf_range(0.7, 1.15) if row else rng.randf_range(1.2, 1.7)
			var dark: float = 0.85 if row else 0.5
			add_child(Pieces.make(["Menhir", "MenhirBroken", "Rubble0", "MenhirBroken"][rng.randi() % (4 if row else 2)], Vector2(x, -10.0 if row else -46.0), Vector2(s, s), Color(dark, dark, dark)))
			x += rng.randf_range(70, 150)


func _graves() -> void:
	var x: float = -wall.half + 30.0
	while x < wall.half - 20.0:
		var s: float = rng.randf_range(0.9, 1.3)
		add_child(Pieces.make(["SwordGraves", "SwordGrave", "Rubble2", "SwordGraves", "Mourner"][rng.randi() % 5], Vector2(x, rng.randf_range(-6, 6)), Vector2(s, s), Color(0.8, 0.8, 0.8)))
		x += rng.randf_range(60, 130)
