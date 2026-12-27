extends RefCounted
## THE MENU'S LOOK, shared by every screen (docs/ART_DIRECTION.md): soot black,
## bone-coloured words, hairlines of tarnished silver, niches of weathered
## stone, candles. Nothing shines but an ember.
## (Used through preload: const Kit = preload("res://ui/menu_kit.gd").)

const GothicArt = preload("res://ui/gothic.gd")   # (shared with the fight screens)

const GOLD := Color(0.8, 0.72, 0.57)         # old gold: numbers, names of things
const GOLD_DIM := Color(0.6, 0.55, 0.46)     # tarnished: small captions, hairlines
const PAPER := Color(0.9, 0.87, 0.81)        # bone: main text
const ASH := Color(0.7, 0.675, 0.635)        # secondary text
const DIM := Color(0.47, 0.455, 0.435)       # locked / disabled
const BLOOD := Color(0.4, 0.085, 0.075)      # old blood
const BLOOD_HOT := Color(0.76, 0.3, 0.2)     # warnings, danger
const INK := Color(0.03, 0.03, 0.035)
const EMBER := Color(0.78, 0.34, 0.13)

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


## Titles: thin, wide-set capitals, like an inscription.
static var _display: FontVariation = null

static func display_font() -> Font:
	if _display == null:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Garamond", "Georgia", "Times New Roman", "Serif"])
		base.font_weight = 400
		base.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_display = FontVariation.new()
		_display.base_font = base
		_display.spacing_glyph = 5
	return _display


## A dark panel with a gold rim (and a red bar on the left when `accent`).
static func panel_style(accent: bool = false, alpha: float = 0.82) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.032, 0.032, 0.037, alpha)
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
	var length: float = rect.size.x * grow
	if grow <= 0.01 or length < 6.0:
		return
	var n: int = 14
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var row: float = float(absi(seed) % BRUSH_ROWS)
	var bend: float = float(absi(seed / 7) % 100) / 100.0 * TAU
	length *= 1.04   # (the dry tail fades out inside the texture)
	for i in n + 1:
		var t: float = float(i) / n
		var mid: float = rect.position.y + rect.size.y * (0.5 + sin(t * 3.0 + bend) * 0.05)
		var half: float = rect.size.y * 0.68 * (1.0 - 0.12 * t)
		pts.append(Vector2(rect.position.x + length * t, mid - half))
		pts.append(Vector2(rect.position.x + length * t, mid + half))
		uvs.append(Vector2(t, (row + 0.02) / BRUSH_ROWS))
		uvs.append(Vector2(t, (row + 0.98) / BRUSH_ROWS))
	_strip(ci, pts, uvs, color)


## A textured ribbon: points and texture places in pairs (upper, lower).
static func _strip(ci: CanvasItem, pts: PackedVector2Array, uvs: PackedVector2Array, color: Color) -> void:
	var index := PackedInt32Array()
	for i in pts.size() / 2 - 1:
		index.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), index, pts, PackedColorArray([color]), uvs,
		PackedInt32Array(), PackedFloat32Array(), brush_texture().get_rid())


## THE BRUSH: a few strokes of ink, painted once into a texture. Wet and full
## at the start, then the bristles run dry and the paper shows between them.
const BRUSH_ROWS: int = 4
static var _brush_tex: ImageTexture = null

static func brush_texture() -> Texture2D:
	if _brush_tex != null:
		return _brush_tex
	var w: int = 384
	var h: int = 48
	var img := Image.create(w, h * BRUSH_ROWS, false, Image.FORMAT_RGBA8)
	var bristle := FastNoiseLite.new()
	bristle.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bristle.frequency = 1.0
	bristle.fractal_octaves = 2
	for r in BRUSH_ROWS:
		bristle.seed = 40 + r * 9
		for y in h:
			var v: float = (y + 0.5) / h * 2.0 - 1.0
			for x in w:
				var u: float = (x + 0.5) / w
				var streak: float = bristle.get_noise_2d(u * 3.2, y * 0.23) * 0.5 + 0.5          # long, along the stroke
				var fine: float = bristle.get_noise_2d(u * 9.0 + 50.0, y * 0.6) * 0.5 + 0.5
				var ragged: float = bristle.get_noise_2d(u * 14.0, v * 0.7 + 90.0)
				var ink: float = streak * 0.62 + fine * 0.38
				# how dry it is: wet until the middle, nearly gone at the end
				var dry: float = smoothstep(0.35, 1.0, u) * 0.78
				var a: float = smoothstep(dry - 0.1, dry + 0.12, ink + 0.06)
				var half: float = 0.7 + ragged * 0.12 - 0.2 * smoothstep(0.6, 1.0, u)
				a *= 1.0 - smoothstep(half - 0.1, half + 0.05, absf(v))
				a *= smoothstep(0.0, 0.03, u - 0.025 - 0.03 * v * v - ragged * 0.02)
				a *= 1.0 - smoothstep(0.93, 1.0, u)
				var tone: float = 0.74 + 0.4 * fine - 0.12 * absf(v)
				img.set_pixel(x, r * h + y, Color(minf(tone, 1.0), minf(tone, 1.0), minf(tone, 1.0), clampf(a, 0.0, 1.0)))
	img.generate_mipmaps()
	_brush_tex = ImageTexture.create_from_image(img)
	return _brush_tex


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
	var n: int = 12
	for k in n:   # fading toward both ends
		var a: float = float(k) / n
		var b: float = float(k + 1) / n
		var c := Color(GOLD_DIM, 0.75 * sin((a + 0.5 / n) * PI))
		ci.draw_line(from.lerp(to, a), from.lerp(to, b), c, 1.2, true)
	ci.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -9), mid + Vector2(4, 0), mid + Vector2(0, 9), mid + Vector2(-4, 0)]), GOLD_DIM)
	for s in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([mid + Vector2(s * 8, 0), mid + Vector2(s * 14, -2.5), mid + Vector2(s * 26, 0), mid + Vector2(s * 14, 2.5)]), GOLD_DIM)


## A hand-drawn ENSŌ: the Zen ink circle, open at the top right.
static func enso(ci: CanvasItem, center: Vector2, radius: float, color: Color, width: float = 14.0) -> void:
	for layer in 2:   # one loaded sweep, and a drier, thinner one just inside it
		var steps: int = 72
		var start: float = -0.95 + layer * 0.12
		var sweep: float = TAU * (0.93 - layer * 0.1)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for i in steps + 1:
			var t: float = float(i) / steps
			var a: float = start + sweep * t
			var dir := Vector2(cos(a), sin(a))
			var r: float = radius * (1.0 + 0.025 * sin(t * 5.0 + 1.0) - 0.035 * t - layer * 0.07)
			var half: float = width * (0.75 + 0.45 * sin(t * PI)) * (1.0 if layer == 0 else 0.4)
			pts.append(center + dir * (r + half))
			pts.append(center + dir * (r - half))
			uvs.append(Vector2(t, (layer + 1.02) / BRUSH_ROWS))
			uvs.append(Vector2(t, (layer + 1.98) / BRUSH_ROWS))
		_strip(ci, pts, uvs, color if layer == 0 else Color(color.darkened(0.25), color.a * 0.8))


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
		key.add_theme_font_size_override("font_size", 22)
		key.add_theme_color_override("font_color", GOLD)
		key.add_theme_constant_override("outline_size", 0)
		key.add_theme_constant_override("shadow_outline_size", 0)
		var keybox := StyleBoxFlat.new()
		keybox.bg_color = Color(0.05, 0.05, 0.056, 0.85)
		keybox.border_color = Color(GOLD_DIM, 0.6)
		keybox.set_border_width_all(1)
		keybox.content_margin_top = 1
		keybox.content_margin_bottom = 1
		keybox.set_corner_radius_all(5)
		keybox.border_width_bottom = 3
		keybox.content_margin_left = 4
		keybox.content_margin_right = 4
		key.add_theme_stylebox_override("normal", keybox)
		pair.add_child(key)
		var what := Label.new()
		what.text = h[1]
		what.add_theme_font_size_override("font_size", 22)
		what.add_theme_color_override("font_color", PAPER)
		pair.add_child(what)
		bar.add_child(pair)


## A screen's HEADER: its name big, a kanji behind it, a brush stroke under.
static func header(title: String, _kanji: String, subtitle: String = "") -> Control:
	var h := Control.new()
	h.name = "Header"
	h.custom_minimum_size = Vector2(0, 118)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.draw.connect(func():
		var f: Font = display_font()
		var tw: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
		h.draw_string(f, Vector2(3, 63), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, Color(0, 0, 0, 0.8))
		var n: int = 24
		for k in n:
			var a: float = float(k) / n
			h.draw_line(Vector2(a * (tw + 260), 82), Vector2((a + 1.0 / n) * (tw + 260), 82), Color(GOLD_DIM, 0.8 * (1.0 - a)), 1.4)
		h.draw_colored_polygon(PackedVector2Array([Vector2(-12, 82), Vector2(-3, 78.5), Vector2(10, 82), Vector2(-3, 85.5)]), GOLD_DIM)
		if subtitle != "":
			h.draw_string_outline(title_font(), Vector2(2, 114), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, 0.8))
			h.draw_string(title_font(), Vector2(2, 114), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ASH))
	h.add_child(gold_text(title, 58, Vector2(0, 60)))
	return h


## Big CARVED LETTERS (ui/menu_letters.gdshader). `at` = where the line stands.
static func gold_text(text: String, size: int, at: Vector2, glint: float = 1.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://ui/menu_letters.gdshader")
	mat.set_shader_parameter("top", at.y - size * 0.72)
	mat.set_shader_parameter("height", size * 0.75)
	mat.set_shader_parameter("glint", glint)
	c.material = mat
	c.set_meta("text", text)
	c.draw.connect(func(): c.draw_string(display_font(), at, c.get_meta("text"), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE))
	return c


## STONEWORK behind a control (ui/menu_frame.gdshader); it follows its size.
## Options: shape (0 veil of soot, 1 pointed arch, 2 inscription for buttons),
## fill, metal, stone, ember (colours), wall, sharp, lines, seed.
## `frame_hot(node, 0..1)` lights it up.
static func frame(on: Control, options: Dictionary = {}) -> Node2D:
	var f := Node2D.new()
	f.name = "Frame"
	f.show_behind_parent = true
	var mat := ShaderMaterial.new()
	mat.shader = load("res://ui/menu_frame.gdshader")
	mat.set_shader_parameter("noise_tex", load("res://ui/menu_backdrop.gd").noise_texture())
	for key in options:
		mat.set_shader_parameter(key, options[key])
	f.material = mat
	f.draw.connect(func(): f.draw_rect(Rect2(Vector2.ZERO, on.size), Color.WHITE))
	var fit := func():
		mat.set_shader_parameter("size", on.size)
		f.queue_redraw()
	on.resized.connect(fit)
	on.add_child(f, false, Node.INTERNAL_MODE_FRONT)
	fit.call()
	return f


static func frame_hot(f: Node2D, amount: float) -> void:
	(f.material as ShaderMaterial).set_shader_parameter("hot", amount)


## A framed panel (a PanelContainer whose picture is the engraved frame).
static func framed_panel(margin: float = 30.0, options: Dictionary = {}) -> PanelContainer:
	var p := PanelContainer.new()
	var empty := StyleBoxEmpty.new()
	empty.set_content_margin_all(margin)
	p.add_theme_stylebox_override("panel", empty)
	frame(p, options)
	return p


## DRESS an ordinary Button as an inscription; it lights up when chosen
## (focus or mouse) and stays lit while pressed in (toggle buttons).
static func dress(b: Button, font_size: int = 24, options: Dictionary = {}) -> Node2D:
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 18
		e.content_margin_right = 18
		b.add_theme_stylebox_override(s, e)
	b.add_theme_font_override("font", display_font())
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.8, 0.775, 0.73))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.87))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.87))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.87))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.95, 0.87))
	b.add_theme_color_override("font_disabled_color", DIM.lightened(0.1))
	var opts := {"shape": 2, "seed": float(absi(hash(b.name)) % 97) / 97.0}
	opts.merge(options, true)
	var f: Node2D = frame(b, opts)
	var light := func():
		if not is_instance_valid(f) or not b.is_inside_tree():
			return
		var target: float = 1.0 if (b.has_focus() or b.is_hovered()) and not b.disabled else (0.75 if b.button_pressed and b.toggle_mode else 0.0)
		if is_equal_approx(b.get_meta("hot_to", -1.0), target):
			return
		b.set_meta("hot_to", target)
		var from: float = b.get_meta("hot", 0.0)
		b.create_tween().tween_method(func(v: float):
			b.set_meta("hot", v)
			frame_hot(f, v), from, target, 0.14)
	b.draw.connect(light)   # (a button redraws itself on every change of state)
	b.focus_entered.connect(b.queue_redraw)
	b.focus_exited.connect(b.queue_redraw)
	return f


## A string centred on `at.x`, standing on `at.y`, with a dark edge.
static func text_centered(ci: CanvasItem, font: Font, text: String, at: Vector2, size: int, color: Color, outline: int = 6) -> void:
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(at.x - w * 0.5, at.y)
	if outline > 0:
		ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0.02, 0.0, 0.0, 0.8 * color.a))
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## A round MEDALLION: a gold ring, a dark bowl, small notches around it.
static func medallion(ci: CanvasItem, c: Vector2, r: float, fill: Color, edge: Color, hot: float = 0.0) -> void:
	ci.draw_circle(c + Vector2(0, r * 0.07), r * 1.04, Color(0, 0, 0, 0.5), true, -1.0, true)
	if hot > 0.01:
		for i in 5:
			ci.draw_circle(c, r * (1.06 + i * 0.07), Color(BLOOD_HOT, 0.09 * hot), true, -1.0, true)
	ci.draw_circle(c, r, edge.darkened(0.62), true, -1.0, true)
	ci.draw_circle(c, r * 0.85, fill, true, -1.0, true)
	ci.draw_circle(c + Vector2(0, r * 0.12), r * 0.68, fill.lightened(0.07), true, -1.0, true)
	ci.draw_arc(c, r, 0.0, TAU, 48, edge, maxf(1.5, r * 0.055), true)
	ci.draw_arc(c, r * 0.84, 0.0, TAU, 48, Color(edge, edge.a * 0.75), maxf(1.0, r * 0.025), true)
	ci.draw_arc(c, r * 0.92, PI * 1.05, PI * 1.6, 20, Color(1, 0.95, 0.8, 0.5 * edge.a), maxf(1.0, r * 0.05), true)
	for i in 12:
		var d := Vector2.from_angle(TAU * i / 12.0)
		ci.draw_line(c + d * r * 0.87, c + d * r * 0.97, Color(edge, edge.a * 0.7), maxf(1.0, r * 0.03), true)


## A CANDLE standing on `at`, `h` tall: burning, or snuffed with a thread of smoke.
static func candle(ci: CanvasItem, at: Vector2, h: float, lit: bool, t: float, seed: float = 0.0, glow: float = 1.0) -> void:
	var w: float = maxf(h * 0.2, 3.0)
	var wax := Color(0.5, 0.465, 0.405) if lit else Color(0.3, 0.29, 0.275)
	var heap := PackedVector2Array([at + Vector2(-w * 2.1, 1), at + Vector2(-w * 1.2, -w * 0.6), at + Vector2(-w, -h * 0.3), at + Vector2(-w * 0.92, -h), at + Vector2(-w * 0.2, -h * 0.94), at + Vector2(w * 0.85, -h * 0.985), at + Vector2(w * 1.02, -h * 0.45), at + Vector2(w * 1.3, -w * 0.7), at + Vector2(w * 2.3, 1)])
	ci.draw_polygon(heap, PackedColorArray([wax.darkened(0.6), wax.darkened(0.45), wax.darkened(0.15), wax.lightened(0.12), wax, wax.darkened(0.2), wax.darkened(0.45), wax.darkened(0.6), wax.darkened(0.7)]))
	ci.draw_line(at + Vector2(w * 0.35, -h * 0.95), at + Vector2(w * 0.4, -h * 0.5), wax.lightened(0.15), w * 0.3, true)
	var wick: Vector2 = at + Vector2(-w * 0.05, -h * 0.97)
	ci.draw_line(wick, wick + Vector2(0.4, -w * 0.9), Color(0.05, 0.045, 0.045), maxf(w * 0.22, 1.0), true)
	if lit:
		var f: float = 0.86 + 0.09 * sin(t * 7.1 + seed * 9.0) + 0.07 * sin(t * 16.3 + seed * 5.0)
		var c: Vector2 = wick + Vector2(sin(t * 2.7 + seed * 6.0) * w * 0.12, -w * 1.3)
		var soft: Texture2D = FlickerLight.soft_texture()
		var r: float = h * 1.5 * f * glow
		ci.draw_texture_rect(soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.72, 0.33, 0.13, 0.34))
		var s: float = w * 0.62
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.8, s * 0.9), c + Vector2(-s * 0.75, -s * 0.1), c + Vector2(s * 0.12, -s * 3.0 * f), c + Vector2(s * 0.75, -s * 0.1), c + Vector2(s * 0.7, s * 0.9), c + Vector2(0, s * 1.4)]), Color(0.9, 0.5, 0.2))
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.4, s * 0.8), c + Vector2(0, -s * 1.5 * f), c + Vector2(s * 0.4, s * 0.8)]), Color(1.0, 0.86, 0.6))
	else:
		var smoke := PackedVector2Array()
		for i in 12:
			var u: float = i / 11.0
			smoke.append(wick + Vector2(sin(t * 0.9 + u * 5.0 + seed * 8.0) * h * 0.16 * u, -w - u * h * 1.5))
		for i in 11:
			ci.draw_line(smoke[i], smoke[i + 1], Color(0.55, 0.54, 0.52, 0.3 * (1.0 - i / 11.0)), 1.0 + i * 0.22, true)


## A THORN: marks how dangerous something is (filled) or could be (faint).
static func thorn(ci: CanvasItem, c: Vector2, s: float, filled: bool, color: Color = BLOOD_HOT) -> void:
	var pts := PackedVector2Array([c + Vector2(-s * 0.42, s * 0.7), c + Vector2(-s * 0.2, -s * 0.1), c + Vector2(s * 0.3, -s), c + Vector2(s * 0.34, -s * 0.05), c + Vector2(s * 0.46, s * 0.7), c + Vector2(0, s * 0.45)])
	if filled:
		ci.draw_colored_polygon(pts, color)
		ci.draw_line(pts[2], c + Vector2(s * 0.02, s * 0.4), color.lightened(0.3), 1.0, true)
	else:
		pts.append(pts[0])
		ci.draw_polyline(pts, Color(0.42, 0.4, 0.38), 1.0, true)


## An ember glowing softly at `c`.
static func ember_glow(ci: CanvasItem, c: Vector2, radii: Vector2, alpha: float) -> void:
	ci.draw_texture_rect(FlickerLight.soft_texture(), Rect2(c - radii, radii * 2.0), false, Color(0.7, 0.28, 0.1, alpha))


## A padlock, `s` = half its height.
static func padlock(ci: CanvasItem, c: Vector2, s: float, color: Color) -> void:
	ci.draw_arc(c + Vector2(0, -s * 0.2), s * 0.5, PI, TAU, 14, color, s * 0.2, true)
	ci.draw_rect(Rect2(c + Vector2(-s * 0.75, -s * 0.2), Vector2(s * 1.5, s * 1.15)), color)
	ci.draw_circle(c + Vector2(0, s * 0.25), s * 0.18, Color(0.05, 0.03, 0.03), true, -1.0, true)
	ci.draw_rect(Rect2(c + Vector2(-s * 0.07, s * 0.25), Vector2(s * 0.14, s * 0.4)), Color(0.05, 0.03, 0.03))


static func play(node: Node, sound: String, volume: float = -8.0) -> void:
	var sfx: Node = node.get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("play") and sfx.sounds.has(sound):
		sfx.play(sound, volume, 0.03)


## PAINT A PICTURE once: `painter(ci)` draws it, `size` in pixels. Shown by a
## TextureRect with `figure_material()`. (Without a screen, in tests: nothing.)
static func picture(host: Node, size: Vector2, painter: Callable) -> Dictionary:
	var out := {"canvas": null, "texture": null, "art": null}
	if DisplayServer.get_name() == "headless":
		return out
	var canvas := SubViewport.new()
	canvas.size = Vector2i(size.ceil())
	canvas.transparent_bg = true
	canvas.disable_3d = true
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":   # (OpenGL has none; the baked pictures do)
		canvas.msaa_2d = Viewport.MSAA_4X
	canvas.gui_disable_input = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	var art := Node2D.new()
	art.draw.connect(func(): painter.call(art))
	canvas.add_child(art)
	host.add_child(canvas)
	out.canvas = canvas
	out.texture = canvas.get_texture()
	out.art = art
	return out


## The paint for such a picture: grain, torn edges, thin light (menu_figure.gdshader).
static func figure_material(options: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://ui/menu_figure.gdshader")
	for key in options:
		m.set_shader_parameter(key, options[key])
	return m


## SCULPTED PIECES (tools/figures/menu_props.gd -> art/menu_props.res): the
## altar, swords, stones, relics. {texture, polygon, uv, at} or {} if not baked.
static var _props: Dictionary = {}

static func prop(called: String) -> Dictionary:
	if _props.is_empty() and ResourceLoader.exists("res://art/menu_props.res"):
		for p in load("res://art/menu_props.res").parts:
			_props[p.name] = p
	return _props.get(called, {})


## Draw one: its own (0, 0) at `at`, `scale` pixels per unit.
static func draw_prop(ci: CanvasItem, called: String, at: Vector2, scale: float, tint: Color = Color.WHITE, turn: float = 0.0) -> bool:
	var p: Dictionary = prop(called)
	if p.is_empty():
		return false
	draw_part(ci, p, at, scale, tint, turn)
	return true


## Any baked piece (a part of art/<who>.res).
static func draw_part(ci: CanvasItem, p: Dictionary, at: Vector2, scale: float, tint: Color = Color.WHITE, turn: float = 0.0) -> void:
	ci.draw_set_transform(at, turn, Vector2(scale, scale))
	var pts: PackedVector2Array = p.polygon
	var uv: PackedVector2Array = p.uv
	var full: Vector2 = p.color.get_size()
	var unit := PackedVector2Array()
	for v in uv:
		unit.append(v / full)
	ci.draw_polygon(pts, PackedColorArray([tint]), unit, p.color)
	ci.draw_set_transform(Vector2.ZERO)


## An ordinary CheckBox as a row with a CANDLE at its end: lit = on.
static func dress_check(b: CheckBox, font_size: int, height: float) -> void:
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 0
		b.add_theme_stylebox_override(s, e)
	for i in ["checked", "unchecked", "checked_disabled", "unchecked_disabled", "radio_checked", "radio_unchecked", "radio_checked_disabled", "radio_unchecked_disabled"]:
		b.add_theme_icon_override(i, _nothing())
	b.add_theme_constant_override("h_separation", 0)
	b.add_theme_constant_override("outline_size", 5)
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", ASH.lightened(0.12))
	for c in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, Color(1.0, 0.96, 0.9))
	b.add_theme_color_override("font_pressed_color", PAPER)
	b.custom_minimum_size.y = height
	b.set_meta("hot", 0.0)
	b.draw.connect(func():
		row_mark(b, b.has_focus()))
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.draw.connect(func():
		var on: bool = b.button_pressed
		var x: float = b.size.x - height * 0.42
		candle(art, Vector2(x, b.size.y * 0.5 + height * 0.3), height * 0.42, on, Time.get_ticks_msec() / 1000.0, float(b.get_index()) * 0.37, 0.8)
		var word: String = "on" if on else "off"
		var w: float = title_font().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		art.draw_string(title_font(), Vector2(x - height * 0.55 - w, b.size.y * 0.5 + font_size * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, GOLD if on else DIM.lightened(0.12))
		art.get_tree().process_frame.connect(art.queue_redraw, CONNECT_ONE_SHOT))   # (the flame moves)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func(): play(b, "ui_move", -14.0))


## A slider as a thorn-thin line with a nail-like marker and a soft ember on it.
static func dress_slider(s: HSlider, height: float) -> void:
	for st in ["slider", "grabber_area", "grabber_area_highlight", "focus"]:
		s.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	for i in ["grabber", "grabber_highlight", "grabber_disabled", "tick"]:
		s.add_theme_icon_override(i, _nothing())
	s.custom_minimum_size.y = height
	s.size_flags_vertical = Control.SIZE_FILL
	s.draw.connect(func():
		var y: float = s.size.y * 0.5
		var x: float = clampf(s.ratio, 0.0, 1.0) * s.size.x
		var hot: float = 1.0 if s.has_focus() else 0.0
		var k: float = height / 38.0
		for i in 11:   # notches cut in the stone
			var nx: float = s.size.x * i / 10.0
			var tall: float = (6.0 if i % 5 == 0 else 3.5) * k
			s.draw_line(Vector2(nx, y - tall), Vector2(nx, y + tall), Color(GOLD_DIM, 0.75 if nx <= x + 1.0 else 0.35), 1.2, true)
		s.draw_line(Vector2(0, y), Vector2(s.size.x, y), Color(0.02, 0.02, 0.024, 0.9), 5.0 * k, true)
		s.draw_line(Vector2(0, y), Vector2(s.size.x, y), Color(0.33, 0.32, 0.31), 1.6 * k, true)
		var fill: Color = Color(0.64, 0.58, 0.49).lerp(Color(0.84, 0.47, 0.23), hot)
		s.draw_line(Vector2(0, y), Vector2(x, y), fill, 3.0 * k, true)
		if hot > 0.0:
			ember_glow(s, Vector2(x, y), Vector2(46, 34) * k, 0.55)
		var c: Color = Color(0.82, 0.79, 0.73).lerp(Color(1.0, 0.93, 0.83), hot)
		var nail := PackedVector2Array([Vector2(x, y - 13 * k), Vector2(x + 5.5 * k, y), Vector2(x, y + 13 * k), Vector2(x - 5.5 * k, y)])
		var edge := PackedVector2Array([Vector2(x, y - 17 * k), Vector2(x + 8 * k, y), Vector2(x, y + 17 * k), Vector2(x - 8 * k, y)])
		s.draw_colored_polygon(edge, INK)
		s.draw_colored_polygon(nail, c)
		s.draw_colored_polygon(PackedVector2Array([nail[1], nail[2], nail[0]]), c.darkened(0.3)))
	s.focus_entered.connect(func(): play(s, "ui_move", -14.0))
	s.mouse_entered.connect(s.grab_focus)


## The worn stroke of blood under the chosen row of a list, a sword before it.
## SLAIN: a red X slashed across him, two strokes of a wet brush.
static func slain_mark(ci: CanvasItem, c: Vector2, half: Vector2, thick: float = 20.0) -> void:
	var long: float = half.length()
	var tilt: float = half.angle()
	for i in 2:
		ci.draw_set_transform(c, tilt if i == 0 else PI - tilt)
		GothicArt.stroke(ci, -long - 3.0, long + 3.0, 0.0, thick + 7.0, Color(0.02, 0.0, 0.0, 0.75), 3.0 + i * 5.0)
		GothicArt.stroke(ci, -long, long, 0.0, thick, Color(0.78, 0.05, 0.04, 0.96), 3.0 + i * 5.0)
		GothicArt.stroke(ci, -long * 0.85, long * 0.7, -thick * 0.12, thick * 0.3, Color(1.0, 0.3, 0.22, 0.6), 8.0 + i * 3.0)
	ci.draw_set_transform(Vector2.ZERO, 0.0)


static func row_mark(ci: Control, on: bool) -> void:
	if not on:
		return
	var h: float = ci.size.y
	GothicArt.stroke(ci, -h * 0.5, ci.size.x + h * 0.3, h * 0.5, h * 0.86, Color(GothicArt.BLOOD, 0.5), h)
	GothicArt.sword(ci, Vector2(-h * 0.22, h * 0.5), Vector2.RIGHT, h * 0.9, GothicArt.BONE)


static var _empty_icon: ImageTexture = null

static func _nothing() -> Texture2D:
	if _empty_icon == null:
		_empty_icon = ImageTexture.create_from_image(Image.create(1, 1, false, Image.FORMAT_RGBA8))
	return _empty_icon


## The painted bramble, `width` wide, middle at `c`.
static func thorn_line(ci: CanvasItem, c: Vector2, width: float, color: Color = Color.WHITE) -> void:
	if not draw_prop(ci, "Thorns", c, width / 140.0, color):
		GothicArt.thorns(ci, c, c + Vector2(width * 0.5, 0), 10.0, GothicArt.TARNISH, 1.0)
		GothicArt.thorns(ci, c, c - Vector2(width * 0.5, 0), 10.0, GothicArt.TARNISH, 2.0)
