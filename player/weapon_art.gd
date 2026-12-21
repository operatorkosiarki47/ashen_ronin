extends Node2D
## How each weapon LOOKS in the hero's hand (the katana keeps its own drawing
## in player.tscn). Drawn along +x from the hand (0, 0) out to `reach`, the
## very same reach as the swing's hitbox: what you see is what hits.

var kind: String = "katana"
var reach: float = 108.0
var player: Node    # for live details (the talisman's embers)

const STEEL := Color(0.76, 0.8, 0.86)
const STEEL_DARK := Color(0.42, 0.45, 0.52)
const EDGE := Color(0.96, 0.98, 1.0, 0.9)
const GRIP := Color(0.07, 0.06, 0.08)
const WRAP := Color(0.45, 0.36, 0.26)
const BRASS := Color(0.68, 0.56, 0.33)
const WOOD := Color(0.32, 0.2, 0.12)


func _draw() -> void:
	match kind:
		"odachi":
			_odachi()
		"daggers":
			_daggers()
		"yari":
			_yari()
		"talisman":
			_talisman()
		"katana":
			_katana()
		"kusarigama":
			_kusarigama()
		"fists":
			_fists()
		"bow":
			_bow()


## (Only the Character menu draws the katana: in the game it has its own nodes.)
func _katana() -> void:
	draw_rect(Rect2(0, -2.4, 20, 4.8), GRIP)
	for x in range(1, 18, 4):
		draw_line(Vector2(x, -2.2), Vector2(x + 2, 2.2), WRAP, 0.8)
	draw_line(Vector2(21, -7), Vector2(21, 7), Color(0.3, 0.27, 0.24), 3.5)
	var r: float = reach
	var blade := PackedVector2Array([Vector2(23, -2.6), Vector2(r * 0.6, -4.0), Vector2(r * 0.92, -6.4), Vector2(r, -7.2), Vector2(r * 0.95, -4.0), Vector2(r * 0.6, 0.4), Vector2(23, 2.2)])
	draw_colored_polygon(blade, STEEL)
	draw_polyline(PackedVector2Array([Vector2(25, 0.6), Vector2(r * 0.6, -0.8), Vector2(r * 0.96, -5.6)]), EDGE, 1.0)
	draw_rect(Rect2(23, -2.8, 3.5, 5.2), BRASS)


## A blade taller than a man: a long two-hand grip, a heavy curved blade.
func _odachi() -> void:
	draw_rect(Rect2(-14, -2.8, 40, 5.6), GRIP)
	for x in range(-12, 24, 5):
		draw_line(Vector2(x, -2.6), Vector2(x + 2.5, 2.6), WRAP, 0.9)
	draw_rect(Rect2(-17, -3.2, 3.5, 6.4), BRASS)
	var g := PackedVector2Array([Vector2(26, -8), Vector2(29, -9), Vector2(31, 0), Vector2(29, 9), Vector2(26, 8), Vector2(25, 0)])
	draw_colored_polygon(g, Color(0.25, 0.22, 0.2))
	draw_polyline(g + PackedVector2Array([g[0]]), BRASS, 0.8)
	var r: float = reach
	var blade := PackedVector2Array([Vector2(31, -3.4), Vector2(r * 0.45, -4.6), Vector2(r * 0.75, -6.2), Vector2(r * 0.93, -7.6), Vector2(r, -8.6),
		Vector2(r * 0.96, -4.2), Vector2(r * 0.8, -1.0), Vector2(r * 0.5, 1.6), Vector2(31, 3.0)])
	draw_colored_polygon(blade, STEEL)
	draw_polyline(PackedVector2Array([Vector2(31, -3.4), Vector2(r * 0.45, -4.6), Vector2(r * 0.75, -6.2), Vector2(r, -8.6)]), STEEL_DARK, 1.0)
	draw_polyline(PackedVector2Array([Vector2(36, 0.8), Vector2(r * 0.5, 0.2), Vector2(r * 0.8, -2.4), Vector2(r * 0.97, -6.0)]), EDGE, 1.1)
	draw_rect(Rect2(31, -3.6, 4, 7), BRASS)


## Two short blades: one forward, one held backward along the forearm.
func _daggers() -> void:
	_dagger(Vector2.ZERO, 0.0, reach)
	_dagger(Vector2(-6, 9), PI - 0.35, reach * 0.62)


func _dagger(at: Vector2, angle: float, length: float) -> void:
	draw_set_transform(at, angle)
	draw_rect(Rect2(-2, -2, 14, 4), GRIP)
	draw_line(Vector2(0, -1.8), Vector2(10, 1.8), WRAP, 0.8)
	draw_line(Vector2(12.5, -6), Vector2(12.5, 6), BRASS, 2.2)
	var blade := PackedVector2Array([Vector2(14, -3.4), Vector2(length * 0.7, -3.0), Vector2(length, 0), Vector2(length * 0.7, 3.0), Vector2(14, 3.4)])
	draw_colored_polygon(blade, STEEL)
	draw_line(Vector2(15, 0), Vector2(length - 4, 0), EDGE, 0.9)
	draw_set_transform(Vector2.ZERO, 0.0)


## A long shaft, a cross-bladed spear head right at the hitbox's reach.
func _yari() -> void:
	var r: float = reach
	var head: float = r - 34.0
	draw_line(Vector2(-70, 0), Vector2(head, 0), WOOD, 4.4)
	draw_line(Vector2(-70, -1.2), Vector2(head, -1.2), Color(0.5, 0.34, 0.2), 1.0)
	for x in [-50.0, 10.0, head - 12.0]:
		draw_rect(Rect2(x, -2.8, 5, 5.6), BRASS)
	draw_line(Vector2(-72, 0), Vector2(-64, 0), Color(0.3, 0.3, 0.32), 5.0)
	# The head: a leaf blade and a short cross bar.
	var leaf := PackedVector2Array([Vector2(head, -3), Vector2(head + 16, -5.5), Vector2(r, 0), Vector2(head + 16, 5.5), Vector2(head, 3)])
	draw_colored_polygon(leaf, STEEL)
	draw_line(Vector2(head + 2, 0), Vector2(r - 3, 0), EDGE, 1.0)
	draw_line(Vector2(head + 4, -11), Vector2(head + 4, 11), STEEL_DARK, 3.0)
	draw_circle(Vector2(head + 4, -11), 1.8, STEEL)
	draw_circle(Vector2(head + 4, 11), 1.8, STEEL)
	# A red tassel under the head.
	var t: float = Time.get_ticks_msec() / 1000.0
	draw_line(Vector2(head - 4, 2), Vector2(head - 14, 9 + sin(t * 6.0) * 2.0), Color(0.75, 0.1, 0.1), 2.0)


## A short knife, paper charms tied to the hand, and an ember at the point
## that burns brighter the more embers you hold.
func _talisman() -> void:
	var r: float = reach
	draw_rect(Rect2(-2, -2.2, 16, 4.4), GRIP)
	draw_line(Vector2(15, -4.5), Vector2(15, 4.5), BRASS, 2.0)
	var blade := PackedVector2Array([Vector2(17, -2.8), Vector2(r * 0.8, -2.6), Vector2(r * 0.68, 2.4), Vector2(17, 2.6)])
	draw_colored_polygon(blade, STEEL)
	draw_line(Vector2(18, -1.5), Vector2(r * 0.76, -1.6), EDGE, 0.8)
	var t: float = Time.get_ticks_msec() / 1000.0
	for k in 3:
		var sway: float = sin(t * 3.0 + k * 1.3) * 3.0
		var top := Vector2(-2 + k * 5, 3)
		var paper := PackedVector2Array([top, top + Vector2(4, 0), top + Vector2(5 + sway, 22), top + Vector2(1 + sway, 22)])
		draw_colored_polygon(paper, Color(0.92, 0.86, 0.7))
		draw_line(top + Vector2(2, 5), top + Vector2(3 + sway * 0.6, 16), Color(0.7, 0.1, 0.08), 1.2)
	var e: float = 0.0
	if player != null and is_instance_valid(player) and player.max_embers > 0:
		e = player.embers / float(player.max_embers)
	var glow_at := Vector2(r * 0.82, 0)
	var flick: float = 1.0 + 0.15 * sin(t * 17.0)
	draw_circle(glow_at, (5.0 + 9.0 * e) * flick, Color(1.0, 0.45, 0.12, 0.25 + 0.35 * e))
	draw_circle(glow_at, (2.5 + 4.0 * e) * flick, Color(1.0, 0.8, 0.4, 0.5 + 0.5 * e))


## A sickle in the hand, and a chain that runs out to an iron weight
## at the swing's reach.
func _kusarigama() -> void:
	draw_rect(Rect2(-4, -2.6, 26, 5.2), WOOD)
	draw_line(Vector2(0, -2.4), Vector2(0, 2.4), BRASS, 1.5)
	var blade := PackedVector2Array([Vector2(22, -2), Vector2(26, -10), Vector2(30, -20), Vector2(28, -26), Vector2(24, -14), Vector2(20, -4)])
	draw_colored_polygon(blade, STEEL)
	draw_polyline(PackedVector2Array([Vector2(26, -10), Vector2(30, -20), Vector2(28, -26)]), EDGE, 1.0)
	# the chain: links in a gentle sag out to the weight
	var links: int = int(reach / 9.0)
	for i in links:
		var t: float = float(i) / links
		var p := Vector2(lerpf(-4.0, reach - 8.0, t), sin(t * PI) * 10.0)
		if i % 2 == 0:
			draw_arc(p, 3.0, 0.0, TAU, 8, STEEL_DARK, 1.4)
		else:
			draw_line(p - Vector2(3, 0), p + Vector2(3, 0), STEEL_DARK, 1.6)
	draw_circle(Vector2(reach - 4.0, 0), 6.5, Color(0.25, 0.25, 0.28))
	draw_circle(Vector2(reach - 5.5, -1.5), 2.2, STEEL)


## Iron bands over the knuckles: one fist forward, the other drawn back.
func _fists() -> void:
	_fist(Vector2(reach - 22.0, 0.0), 1.0)
	_fist(Vector2(6, 10), 0.75)


func _fist(at: Vector2, s: float) -> void:
	draw_set_transform(at, 0.0, Vector2(s, s))
	draw_rect(Rect2(-8, -9, 18, 18), Color(0.86, 0.68, 0.55))
	for k in 4:
		draw_circle(Vector2(10, -6.75 + k * 4.5), 2.6, Color(0.86, 0.68, 0.55))
	draw_rect(Rect2(6, -10, 6, 20), STEEL_DARK)
	for k in 4:
		draw_circle(Vector2(12.5, -7.5 + k * 5.0), 2.0, STEEL)
	draw_rect(Rect2(-12, -6, 5, 12), WRAP)
	draw_set_transform(Vector2.ZERO, 0.0)


## A tall longbow across the aim, the string pulled back, an arrow nocked.
func _bow() -> void:
	var top := Vector2(6, -48)
	var bottom := Vector2(6, 48)
	var pts := PackedVector2Array()
	for i in 13:
		var t: float = float(i) / 12.0
		pts.append(Vector2(6.0 + sin(t * PI) * 16.0, lerpf(-48.0, 48.0, t)))
	draw_polyline(pts, WOOD, 4.0)
	draw_polyline(pts, Color(0.5, 0.33, 0.2), 1.4)
	draw_rect(Rect2(18, -6, 6, 12), WRAP)
	draw_line(top, Vector2(-6, 0), Color(0.9, 0.9, 0.85, 0.8), 1.0)
	draw_line(bottom, Vector2(-6, 0), Color(0.9, 0.9, 0.85, 0.8), 1.0)
	draw_line(Vector2(-8, 0), Vector2(reach - 6.0, 0), Color(0.55, 0.4, 0.25), 2.0)
	draw_colored_polygon(PackedVector2Array([Vector2(reach + 4.0, 0), Vector2(reach - 6.0, -3.5), Vector2(reach - 6.0, 3.5)]), STEEL)
	draw_line(Vector2(-8, 0), Vector2(-2, -5), Color(0.9, 0.9, 0.85), 1.6)
	draw_line(Vector2(-8, 0), Vector2(-2, 5), Color(0.9, 0.9, 0.85), 1.6)
