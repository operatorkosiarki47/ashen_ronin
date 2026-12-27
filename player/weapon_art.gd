extends Node2D
## How each weapon LOOKS in the hero's hand (the katana keeps its own drawing
## in player.tscn). Drawn along +x from the hand (0, 0) out to `reach`, the
## very same reach as the swing's hitbox: what you see is what hits.
## The pictures are painted in tools/figures/weapons.gd (art/weapons.res);
## embers, chain, papers and bowstring are put together live.

const SKIN := "res://art/weapons.res"
## How far each painting reaches (tools/figures/weapons.gd).
const PAINTED := {"katana": 108.0, "odachi": 150.0, "daggers": 84.0, "yari": 185.0, "talisman": 82.0}

const ASH := Color(0.42, 0.41, 0.4)
const STEEL := Color(0.55, 0.57, 0.6)
const DARK := Color(0.12, 0.115, 0.12)
const STRING := Color(0.62, 0.59, 0.54, 0.85)

var kind: String = "katana"
var reach: float = 108.0
var player: Node    # for live details (the talisman's embers)


func _ready() -> void:
	material = preload("res://effects/figure_skin.gd")._lit()
	light_mask = 0      # (lit by the light map)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


# ================= THE PAINTINGS =================
static var _pieces: Dictionary = {}    # name -> [texture, where it lies (Rect2)]
static var _looked: bool = false

static func _piece(called: String) -> Array:
	if not _looked:
		_looked = true
		if ResourceLoader.exists(SKIN):
			var skin: Resource = load(SKIN)
			for p in skin.parts:
				_pieces[p.name] = [skin._picture(p), _place(p)]
	return _pieces.get(called, [])


## Where the whole picture lies, worked out from its outline (each point is
## known both in the picture and in the game).
static func _place(p: Dictionary) -> Rect2:
	var a := Vector2i.ZERO    # the outline points farthest left / top...
	var b := Vector2i.ZERO    # ...and right / bottom
	var uv: PackedVector2Array = p.uv
	for i in uv.size():
		if uv[i].x < uv[a.x].x: a.x = i
		if uv[i].x > uv[b.x].x: b.x = i
		if uv[i].y < uv[a.y].y: a.y = i
		if uv[i].y > uv[b.y].y: b.y = i
	var pts: PackedVector2Array = p.polygon
	var k := Vector2((pts[b.x].x - pts[a.x].x) / (uv[b.x].x - uv[a.x].x), (pts[b.y].y - pts[a.y].y) / (uv[b.y].y - uv[a.y].y))
	return Rect2(Vector2(pts[a.x].x - uv[a.x].x * k.x, pts[a.y].y - uv[a.y].y * k.y), p.color.get_size() * k)


## Draws one painting on `ci`; false when there is none (then draw it by hand).
static func paint(ci: CanvasItem, called: String, at: Vector2 = Vector2.ZERO, angle: float = 0.0, size: Vector2 = Vector2.ONE, tint: Color = Color.WHITE) -> bool:
	var piece: Array = _piece(called)
	if piece.is_empty():
		return false
	ci.draw_set_transform(at, angle, size)
	ci.draw_texture_rect(piece[0], piece[1], false, tint)
	ci.draw_set_transform(Vector2.ZERO)
	return true


## A plain blade, for when the paintings are missing.
func _plain(from: float, half: float) -> void:
	draw_rect(Rect2(-6, -2.4, 20, 4.8), DARK)
	draw_line(Vector2(14, 0), Vector2(from, 0), DARK, 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(from, -half), Vector2(reach * 0.85, -half), Vector2(reach, 0), Vector2(from, half)]), STEEL)


func _draw() -> void:
	match kind:
		"odachi":
			_whole("Odachi", 31.0, 4.0)
		"daggers":
			_daggers()
		"yari":
			_yari()
		"talisman":
			_talisman()
		"katana":   # (only the menus: in the game it has its own nodes)
			_whole("Katana", 23.0, 3.0)
		"kusarigama":
			_kusarigama()
		"fists":
			_fists()
		"bow":
			_bow()


func _fit() -> Vector2:
	return Vector2(reach / PAINTED[kind], 1.0)


func _whole(called: String, from: float, half: float) -> void:
	if not paint(self, called, Vector2.ZERO, 0.0, _fit()):
		_plain(from, half)


## Two short blades: one forward, one held backward along the forearm.
func _daggers() -> void:
	paint(self, "DaggerBack", Vector2(-6, 9), PI - 0.35, _fit())
	_whole("Dagger", 14.0, 3.0)


## A long shaft, a cross-bladed head right at the hitbox's reach, and a rag
## under it that never hangs still.
func _yari() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	# (The rag hangs toward the real floor, however the spear is held.)
	var down: float = -global_rotation if is_inside_tree() else 0.0
	paint(self, "Rag", Vector2(reach - 41.0, 1.0), down + sin(t * 2.2) * 0.16 + sin(t * 5.3) * 0.05, Vector2(1.0, 1.0))
	_whole("Yari", reach - 34.0, 4.0)


## A burnt ritual knife, prayer papers tied to the hand, and an ember at the
## point that burns brighter the more embers you hold.
func _talisman() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var down: float = -global_rotation if is_inside_tree() else 0.0
	for k in 3:
		paint(self, "Paper", Vector2(-1 + k * 5, 2), down + sin(t * 2.0 + k * 1.3) * 0.18 + (k - 1) * 0.22, Vector2(0.95, 0.9 + 0.12 * (k % 2)))
	_whole("Talisman", 17.0, 2.6)
	var e: float = 0.0
	if player != null and is_instance_valid(player) and player.max_embers > 0:
		e = player.embers / float(player.max_embers)
	var at := Vector2(reach * 0.8, 0)
	var flick: float = 1.0 + 0.12 * sin(t * 17.0) + 0.08 * sin(t * 29.0)
	glow(self, at, (12.0 + 13.0 * e) * flick, Color(0.82, 0.3, 0.08, 0.25 + 0.3 * e))
	glow(self, at + Vector2(2, 0), (4.0 + 6.0 * e) * flick, Color(1.0, 0.72, 0.4, 0.4 + 0.6 * e))
	# ...and sparks that crawl off it.
	for k in int(1 + 4 * e):
		var life: float = fposmod(t * 0.9 + k * 0.27, 1.0)
		var off: Vector2 = Vector2(sin(k * 9.1 + t * 2.0) * 5.0, -life * 20.0).rotated(down)
		draw_circle(at + off, 1.1 * (1.0 - life), Color(1.0, 0.55, 0.22, 0.9 * (1.0 - life)))


## A soft spot of light.
static func glow(ci: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	ci.draw_texture_rect(FlickerLight.soft_texture(), Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## A sickle in the hand, and a chain that runs out to an iron weight
## at the swing's reach.
func _kusarigama() -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	var links: int = maxi(int((reach - 12.0) / 9.0), 2)
	var before := Vector2(-6, 2)
	for i in range(1, links + 1):
		var s: float = float(i) / links
		var p := Vector2(lerpf(-6.0, reach - 14.0, s), 2.0 * (1.0 - s) + sin(s * PI) * (10.0 + 1.5 * sin(t * 3.0)) + sin(s * 11.0 + t * 5.0) * 1.1 * sin(s * PI))
		var way: float = (p - before).angle()
		var mid: Vector2 = (p + before) * 0.5
		if not paint(self, "LinkFlat" if i % 2 == 0 else "LinkEdge", mid, way, Vector2.ONE, Color(0.72, 0.7, 0.7)):
			draw_line(before, p, STEEL.darkened(0.4), 1.8)
		before = p
	if not paint(self, "Weight", Vector2(reach, 0)):
		draw_circle(Vector2(reach - 7.0, 0), 7.0, DARK.lightened(0.15))
	if not paint(self, "Sickle"):
		draw_rect(Rect2(-4, -2.6, 26, 5.2), DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(22, -2), Vector2(26, -10), Vector2(30, -20), Vector2(28, -26), Vector2(24, -14), Vector2(20, -4)]), STEEL)


## Iron bands over the knuckles: one fist forward, the other drawn back.
## At rest he keeps his guard close; a blow reaches all the way out.
func _fists() -> void:
	for f in [[Vector2(12, 12), 0.62, Color(0.72, 0.72, 0.75)], [Vector2(_fist_out(), 0), 0.8, Color.WHITE]]:
		if not paint(self, "Fist", f[0], 0.0, Vector2.ONE * f[1], f[2]):
			draw_rect(Rect2(f[0] - Vector2(20, 8), Vector2(20, 16)), ASH)


func _fist_out() -> float:
	if player == null or not is_instance_valid(player) or not "state" in player:
		return reach
	var hitting: bool = int(player.state) in [player.State.ATTACK, player.State.CRITICAL]
	return reach if hitting else 42.0


## Where the arm ends (the wrist of the front fist), in this node's space.
func wrist() -> Vector2:
	return Vector2(_fist_out() - 27.0, 0)


## A tall longbow across the aim, the string pulled back, an arrow nocked.
func _bow() -> void:
	var nock := Vector2(-6, 0)
	draw_line(Vector2(3, -53), nock, STRING, 0.9, true)
	draw_line(Vector2(4, 51), nock, STRING, 0.9, true)
	if not paint(self, "Bow"):
		var pts := PackedVector2Array()
		for i in 13:
			var s: float = float(i) / 12.0
			pts.append(Vector2(6.0 + sin(s * PI) * 16.0, lerpf(-48.0, 48.0, s)))
		draw_polyline(pts, DARK.lightened(0.1), 4.0)
	if not paint(self, "Arrow", Vector2(reach, 0), 0.0, Vector2((reach + 7.0) / 60.0, 1.0)):
		draw_line(nock, Vector2(reach, 0), ASH, 2.0)
