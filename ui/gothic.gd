extends RefCounted
## THE LOOK OF EVERYTHING ON SCREEN DURING A FIGHT (docs/ART_DIRECTION.md):
## soot, bone lettering, tarnished hairlines, thorns, pointed arches and the
## black sun. (Used through preload: const Gothic = preload("res://ui/gothic.gd").)

const SOOT := Color(0.031, 0.031, 0.039)
const COAL := Color(0.075, 0.073, 0.078)
const IRON := Color(0.22, 0.215, 0.22)
const TARNISH := Color(0.47, 0.42, 0.35)      # hairlines, frames
const ASH := Color(0.63, 0.605, 0.565)        # secondary text
const BONE := Color(0.84, 0.81, 0.75)         # main text
const PALE := Color(0.95, 0.93, 0.89)
const DIM := Color(0.42, 0.41, 0.4)           # spent, locked
const BLOOD_DEEP := Color(0.165, 0.035, 0.04)
const BLOOD := Color(0.48, 0.1, 0.1)
const BLOOD_WET := Color(0.63, 0.15, 0.13)
const EMBER := Color(0.66, 0.29, 0.12)
const EMBER_HOT := Color(0.91, 0.55, 0.25)

static var _fonts: Dictionary = {}


## The serif, `spaced` letters apart (carved into a tomb).
static func font(spaced: int = 0, italic: bool = false) -> Font:
	var key: String = "%d%s" % [spaced, italic]
	if not _fonts.has(key):
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "Serif"])
		base.font_weight = 600 if italic else 700
		base.font_italic = italic
		base.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		var f := FontVariation.new()
		f.base_font = base
		f.spacing_glyph = spaced
		_fonts[key] = f
	return _fonts[key]


static func brush() -> Font:
	if not _fonts.has("brush"):
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Yu Mincho", "MS Mincho", "Yu Gothic", "Meiryo", "SimSun", "Noto Serif CJK JP"])
		f.font_weight = 800
		f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_fonts["brush"] = f
	return _fonts["brush"]


## The boss's kanji by arena path (the menu keeps the list).
static func kanji_for(arena: String) -> String:
	var menu: GDScript = load("res://ui/main_menu.gd")
	return str(menu.get_script_constant_map().get("LORE", {}).get(arena, ["灰", ""])[0])


## Dress a label.
static func letter(l: Label, size: int, color: Color, spaced: int = 0, italic: bool = false) -> void:
	l.add_theme_font_override("font", font(spaced, italic))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(SOOT, 0.85))
	l.add_theme_constant_override("outline_size", maxi(3, size / 7))


## Text drawn straight onto a canvas. `align`: 0 = from the left, 0.5 = centred, 1 = to the right.
static func text(ci: CanvasItem, at: Vector2, t: String, size: int, color: Color, align: float = 0.0, spaced: int = 0) -> void:
	var f: Font = font(spaced)
	var p := at - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * align, 0)
	ci.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 5), Color(SOOT, 0.85 * color.a))
	ci.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func _shader_rect(path: String, params: Dictionary) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	r.material = m
	r.resized.connect(func(): m.set_shader_parameter("px", r.size))
	return r


## A smear of soot with ragged, slowly crawling edges: what text sits on
## instead of a box.
static func soot(rect: Rect2, alpha: float = 0.8, soft: Vector2 = Vector2(40, 18), color: Color = SOOT) -> ColorRect:
	var r := _shader_rect("res://ui/soot.gdshader", {"tint": Color(color, alpha), "soft": soft, "px": rect.size})
	r.position = rect.position
	r.size = rect.size
	return r


## THE BLACK SUN: a dead disc with a torn, smouldering corona.
static func eclipse(at: Vector2, radius: float, glow: Color = TARNISH, strength: float = 1.0) -> ColorRect:
	var half: float = radius * 2.2
	var r := _shader_rect("res://ui/eclipse.gdshader", {"glow": glow, "strength": strength})
	r.position = at - Vector2(half, half)
	r.size = Vector2(half, half) * 2.0
	return r


## Everything behind a menu: the fight, drained and blurred, with falling ash.
static func veil(tint: Color, dark: float) -> ColorRect:
	var r := _shader_rect("res://ui/veil.gdshader", {"tint": tint, "dark": dark})
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return r


## A worn hairline: fades out at its ends, thin and thick by turns.
static func hairline(ci: CanvasItem, a: Vector2, b: Vector2, color: Color = TARNISH, width: float = 1.2, fade_a: bool = true, fade_b: bool = true) -> void:
	var n: int = maxi(6, int(a.distance_to(b) / 9.0))
	var side := (b - a).orthogonal().normalized()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n + 1:
		var t: float = float(i) / n
		var wear: float = _h(i * 1.7 + a.x + a.y * 3.1)
		var al: float = 0.55 + 0.45 * wear
		if fade_a:
			al *= smoothstep(0.0, 0.35, t)
		if fade_b:
			al *= smoothstep(1.0, 0.65, t)
		pts.append(a.lerp(b, t) + side * (wear - 0.5) * 0.9)
		cols.append(Color(color, color.a * al))
	ci.draw_polyline_colors(pts, cols, width, true)


## A bramble from `a` to `b`: a crooked stem with hooked thorns, thinning out.
static func thorns(ci: CanvasItem, a: Vector2, b: Vector2, size: float, color: Color, seed_: float = 1.0, wave: float = 1.0) -> void:
	var length: float = a.distance_to(b)
	var d := (b - a) / maxf(length, 0.01)
	var side := d.orthogonal()
	var n: int = maxi(4, int(length / (size * 1.5)))
	var pts := PackedVector2Array()
	for i in n + 1:
		var t: float = float(i) / n
		pts.append(a + d * length * t + side * (sin(t * length / (size * 4.2) + seed_) * size * 0.32 * wave + (_h(i + seed_ * 9.0) - 0.5) * size * 0.25))
	for pass_ in 2:
		var c: Color = Color(SOOT, 0.8 * color.a) if pass_ == 0 else color
		var grow: float = 1.1 if pass_ == 0 else 0.0
		for i in n:
			var t: float = float(i) / n
			var w: float = size * lerpf(0.2, 0.06, t)
			ci.draw_line(pts[i], pts[i + 1], c, w + grow * 2.0, true)
			if i == 0:
				continue
			var s: float = 1.0 if (i % 2 == 0) else -1.0
			var tall: float = size * lerpf(0.75, 0.25, t) * (0.6 + 0.6 * _h(i * 3.3 + seed_))
			var foot: float = size * 0.16 + grow
			_tri(ci, pts[i] - d * foot, pts[i] + d * foot, pts[i] + side * s * (tall + grow) - d * tall * 0.55, c)


static func _tri(ci: CanvasItem, a: Vector2, b: Vector2, c: Vector2, color: Color) -> void:
	if absf((b - a).cross(c - a)) > 0.05:
		ci.draw_colored_polygon(PackedVector2Array([a, b, c]), color)


## A pointed arch (a lancet window) standing in `r`.
static func arch(r: Rect2, inset: float = 0.0) -> PackedVector2Array:
	r = r.grow(-inset)
	var pts := PackedVector2Array([Vector2(r.position.x, r.end.y)])
	var spring: float = minf(r.size.x * 0.78, r.size.y * 0.62)
	for i in 9:   # up the left side to the point
		var t: float = i / 8.0
		pts.append(Vector2(r.position.x + r.size.x * 0.5 * (1.0 - cos(t * 1.15)) / (1.0 - cos(1.15)), r.position.y + spring * (1.0 - sin(t * 1.15) / sin(1.15))))
	for i in range(7, -1, -1):
		var p: Vector2 = pts[i + 1]
		pts.append(Vector2(r.position.x + r.end.x - p.x, p.y))
	pts.append(r.end)
	return pts


## A niche in a wall: a dark lancet, worn iron rim, a sill with a drip of wax.
static func niche(ci: CanvasItem, r: Rect2, lit: float = 0.0) -> void:
	ci.draw_colored_polygon(arch(r, -2.5), Color(SOOT, 0.9))
	var inner := arch(r)
	var cols := PackedColorArray()
	for p in inner:
		var t: float = clampf((p.y - r.position.y) / r.size.y, 0.0, 1.0)
		cols.append(Color(0.05, 0.05, 0.055, 0.95).lerp(Color(0.15, 0.14, 0.14, 0.95), t * t * 0.8))
	ci.draw_polygon(inner, cols)
	var rim := TARNISH.lerp(BONE, lit)
	for i in inner.size() - 1:
		var wear: float = _h(i * 2.1 + r.position.x)
		ci.draw_line(inner[i], inner[i + 1], Color(rim, (0.45 + 0.45 * wear) * (1.0 if inner[i].x < r.get_center().x else 0.7)), 1.3, true)
	# the finial and the sill
	var top := Vector2(r.get_center().x, r.position.y)
	_tri(ci, top + Vector2(-2.4, 1), top + Vector2(2.4, 1), top + Vector2(0, -8), rim)
	ci.draw_line(top + Vector2(-3.5, -3), top + Vector2(3.5, -3), rim, 1.1, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 4, r.end.y - 1), Vector2(r.end.x + 4, r.end.y - 1), Vector2(r.end.x + 1.5, r.end.y + 3.5), Vector2(r.position.x - 1.5, r.end.y + 3.5)]), IRON)
	ci.draw_line(Vector2(r.position.x - 4, r.end.y - 1), Vector2(r.end.x + 4, r.end.y - 1), rim, 1.1, true)


## A thin sword lying along `dir`, its point at `at`.
static func sword(ci: CanvasItem, at: Vector2, dir: Vector2, length: float, color: Color) -> void:
	var s := dir.orthogonal()
	var guard: Vector2 = at - dir * length * 0.72
	var w: float = maxf(length * 0.032, 1.0)
	ci.draw_colored_polygon(PackedVector2Array([at, guard + s * w + dir * 0.5, guard - s * w * 0.8]), color)
	ci.draw_line(guard - s * length * 0.1, guard + s * length * 0.1, color, 1.4, true)
	ci.draw_line(guard, at - dir * length, color, 1.6, true)
	ci.draw_circle(at - dir * length, 1.7, color)


## A torn stroke of dried blood from x0 to x1 around y.
static func stroke(ci: CanvasItem, x0: float, x1: float, y: float, h: float, color: Color, seed_: float = 0.0) -> void:
	var n: int = 26
	var up := PackedVector2Array()
	var down := PackedVector2Array()
	for i in n + 1:
		var t: float = float(i) / n
		var fat: float = pow(sin(clampf(t * 0.93 + 0.05, 0.0, 1.0) * PI), 0.45)
		up.append(Vector2(lerpf(x0, x1, t), y - h * 0.5 * fat * (0.75 + 0.35 * _h(i * 1.3 + seed_))))
		down.append(Vector2(lerpf(x0, x1, t), y + h * 0.5 * fat * (0.7 + 0.45 * _h(i * 2.9 + seed_ + 7.0))))
	for i in n:
		var t0: float = float(i) / n
		var c0 := Color(color, color.a * pow(sin(t0 * PI), 0.6) * (0.75 + 0.25 * _h(i + seed_)))
		var c1 := Color(color, color.a * pow(sin((t0 + 1.0 / n) * PI), 0.6) * (0.75 + 0.25 * _h(i + 1 + seed_)))
		var quad := PackedVector2Array([up[i], up[i + 1], down[i + 1], down[i]])
		if up[i].distance_to(down[i]) > 0.3 and up[i + 1].distance_to(down[i + 1]) > 0.3:
			ci.draw_polygon(quad, PackedColorArray([c0, c1, c1, c0]))


static func _h(x: float) -> float:
	x = fposmod(x * 0.1031, 1.0)
	x *= x + 33.33
	x *= x + x
	return fposmod(x, 1.0)
