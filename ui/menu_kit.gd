extends RefCounted
## THE MENU'S LOOK, shared by every screen: ink-black panels with a thin
## gold rim, red brush strokes, the serif and the brush (kanji) fonts, and
## the key-hint bar at the bottom.
## (Used through preload: const Kit = preload("res://ui/menu_kit.gd").)

const GOLD := Color(0.93, 0.78, 0.5)
const GOLD_DIM := Color(0.62, 0.5, 0.34)
const PAPER := Color(0.93, 0.89, 0.82)       # main text
const ASH := Color(0.62, 0.59, 0.56)         # secondary text
const DIM := Color(0.38, 0.36, 0.35)         # locked / disabled
const BLOOD := Color(0.74, 0.09, 0.07)
const BLOOD_HOT := Color(0.95, 0.22, 0.15)
const INK := Color(0.035, 0.03, 0.035)

static var _brush_font: SystemFont = null
static var _title_font: SystemFont = null


## Big kanji, brushed: a Japanese Mincho face (falls back to any CJK font).
static func brush_font() -> Font:
	if _brush_font == null:
		_brush_font = SystemFont.new()
		_brush_font.font_names = PackedStringArray(["Yu Mincho", "MS Mincho", "Yu Gothic", "Meiryo", "SimSun", "Noto Serif CJK JP", "Noto Sans CJK JP"])
		_brush_font.font_weight = 800
		_brush_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _brush_font


## The title face: the theme's serif, heavier.
static func title_font() -> Font:
	if _title_font == null:
		_title_font = SystemFont.new()
		_title_font.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "Serif"])
		_title_font.font_weight = 700
		_title_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _title_font


## A dark panel with a gold rim (and a red bar on the left when `accent`).
static func panel_style(accent: bool = false, alpha: float = 0.82) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.032, 0.034, alpha)
	s.border_color = Color(GOLD_DIM, 0.55)
	s.set_border_width_all(1)
	if accent:
		s.border_width_left = 4
		s.border_color = Color(GOLD_DIM, 0.55)
	s.set_content_margin_all(22)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 14
	return s


static func panel(accent: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_style(accent))
	return p


static func label(text: String, size: int = 20, color: Color = PAPER, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 4 if size < 30 else 8)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A red ink BRUSH STROKE filling `rect`: ragged ends, a dry, streaky tail.
## `seed` keeps the same stroke every frame; `grow` 0..1 paints it in from the left.
static func brush_stroke(ci: CanvasItem, rect: Rect2, color: Color, seed: int, grow: float = 1.0) -> void:
	if grow <= 0.01:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n: int = 18
	var top := PackedVector2Array()
	var bottom := PackedVector2Array()
	var length: float = rect.size.x * grow
	if length < 6.0:
		return
	var jit: float = minf(3.0, length / n * 0.4)
	for i in n + 1:
		var t: float = float(i) / n
		var x: float = rect.position.x + length * t
		# thick, loaded start; thinning, wavering tail
		var thick: float = rect.size.y * (0.5 - 0.18 * t) * (1.0 + rng.randf_range(-0.1, 0.1))
		if i == 0:
			thick *= 0.75
		var mid: float = rect.position.y + rect.size.y * 0.5 + sin(t * 3.0 + seed) * rect.size.y * 0.06
		top.append(Vector2(x + rng.randf_range(-jit, jit), mid - thick))
		bottom.append(Vector2(x + rng.randf_range(-jit, jit), mid + thick * (0.85 + rng.randf_range(0, 0.2))))
	var pts := top.duplicate()
	# a ragged, split tail
	pts.append(Vector2(rect.position.x + length + rng.randf_range(6, 18), rect.position.y + rect.size.y * 0.45))
	for i in range(n, -1, -1):
		pts.append(bottom[i])
	ci.draw_colored_polygon(pts, color)
	# dry streaks through the ink
	for k in 4:
		var y: float = rect.position.y + rect.size.y * rng.randf_range(0.25, 0.75)
		var x0: float = rect.position.x + length * rng.randf_range(0.35, 0.6)
		ci.draw_line(Vector2(x0, y), Vector2(rect.position.x + length * rng.randf_range(0.85, 1.0), y + rng.randf_range(-2, 2)), Color(0, 0, 0, 0.28), rng.randf_range(1.0, 2.2))
	# a few spatters
	for k in 5:
		var p := Vector2(rect.position.x + length * rng.randf_range(0.6, 1.08), rect.position.y + rect.size.y * rng.randf_range(-0.1, 1.1))
		ci.draw_circle(p, rng.randf_range(1.0, 3.0), Color(color, color.a * 0.8))


## A small diamond (filled or as an outline).
static func diamond(ci: CanvasItem, c: Vector2, r: float, color: Color, filled: bool = true, width: float = 1.5) -> void:
	var d := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if filled:
		ci.draw_colored_polygon(d, color)
	else:
		d.append(d[0])
		ci.draw_polyline(d, color, width, true)


## A thin gold rule with a red diamond in the middle.
static func ornament(ci: CanvasItem, from: Vector2, to: Vector2) -> void:
	var mid: Vector2 = (from + to) * 0.5
	ci.draw_line(from, mid - Vector2(14, 0), Color(GOLD_DIM, 0.8), 1.0)
	ci.draw_line(mid + Vector2(14, 0), to, Color(GOLD_DIM, 0.8), 1.0)
	diamond(ci, mid, 6.0, BLOOD)
	diamond(ci, mid, 6.0, GOLD_DIM, false, 1.0)


## A hand-drawn ENSŌ: the Zen ink circle, open at the top right.
static func enso(ci: CanvasItem, center: Vector2, radius: float, color: Color, width: float = 14.0) -> void:
	var start: float = -0.9
	var sweep: float = TAU * 0.88
	var steps: int = 64
	var prev := Vector2.ZERO
	for i in steps + 1:
		var t: float = float(i) / steps
		var a: float = start + sweep * t
		var r: float = radius * (1.0 + 0.04 * sin(t * 9.0))
		var p: Vector2 = center + Vector2(cos(a), sin(a)) * r
		if i > 0:
			var w: float = width * (0.35 + 0.9 * sin(t * PI * 0.92 + 0.08))
			ci.draw_line(prev, p, color, maxf(w, 1.5), true)
		prev = p


## The key-hint bar along the bottom: [["Enter", "Choose"], ["Esc", "Back"]].
static func hint_bar(hints: Array) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "Hints"
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 26)
	set_hints(bar, hints)
	return bar


static func set_hints(bar: HBoxContainer, hints: Array) -> void:
	for c in bar.get_children():
		c.queue_free()
	for h in hints:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 8)
		var key := Label.new()
		key.text = " %s " % h[0]
		key.add_theme_font_size_override("font_size", 17)
		key.add_theme_color_override("font_color", GOLD)
		key.add_theme_constant_override("outline_size", 0)
		key.add_theme_constant_override("shadow_outline_size", 0)
		var keybox := StyleBoxFlat.new()
		keybox.bg_color = Color(0.06, 0.04, 0.04, 0.9)
		keybox.border_color = Color(GOLD, 0.8)
		keybox.set_border_width_all(1)
		keybox.content_margin_top = 1
		keybox.content_margin_bottom = 1
		keybox.set_corner_radius_all(3)
		keybox.content_margin_left = 4
		keybox.content_margin_right = 4
		key.add_theme_stylebox_override("normal", keybox)
		pair.add_child(key)
		var what := Label.new()
		what.text = h[1]
		what.add_theme_font_size_override("font_size", 17)
		what.add_theme_color_override("font_color", ASH)
		pair.add_child(what)
		bar.add_child(pair)


## A screen's HEADER: its name big, a kanji behind it, a brush stroke under.
static func header(title: String, kanji: String, subtitle: String = "") -> Control:
	var h := Control.new()
	h.name = "Header"
	h.custom_minimum_size = Vector2(0, 118)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.draw.connect(func():
		var bf: Font = brush_font()
		h.draw_string(bf, Vector2(-6, 104), kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 108, Color(BLOOD, 0.22))
		brush_stroke(h, Rect2(0, 70, 380, 26), Color(BLOOD, 0.75), hash(title))
		var tf: Font = title_font()
		h.draw_string(tf, Vector2(4, 74), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(0, 0, 0, 0.7))
		h.draw_string(tf, Vector2(0, 70), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, PAPER)
		if subtitle != "":
			h.draw_string(title_font(), Vector2(2, 112), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, ASH))
	return h


static func play(node: Node, sound: String, volume: float = -8.0) -> void:
	var sfx: Node = node.get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("play") and sfx.sounds.has(sound):
		sfx.play(sound, volume, 0.03)
