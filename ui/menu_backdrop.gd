extends Control
## THE MENU'S PAINTING: the world after the end.
## A burned-out sun, a black disc in a dying ring, over a cathedral city of
## snapped spires; fog between every depth; a hill of sword graves and dead
## trees; crows; ash that never stops falling. And the Ronin, tiny, kneeling
## alone before it all with one candle, his faded scarf the only colour left.
## The picture shifts a little with the mouse.
##
## Every depth is drawn once by ui/menu_ruins.gd into a picture, weathered by
## ui/menu_layer.gdshader. Sky: ui/menu_sky.gdshader. Fog: ui/menu_fog.gdshader.

const Kit = preload("res://ui/menu_kit.gd")
const Ruins = preload("res://ui/menu_ruins.gd")
const Gallery = preload("res://ui/menu_gallery.gd")

## Where the Ronin kneels (fractions of the screen) and the dead sun.
@export var hero_at: Vector2 = Vector2(0.655, 0.845)
@export var moon_at: Vector2 = Vector2(0.715, 0.275)
## 0..1: how much the left side is shaded, so the menu text reads clearly.
@export var shade_left: float = 0.75
## 0..1: darkens the whole painting (behind the busier screens).
var dim: float = 0.0

var _sky: ColorRect
var _depths: Array = []        # [node, how much it moves with the mouse, how it scales]
var _ronin: Dictionary = {}       # his painted pieces

var _wind: Node2D              # the Ronin (redrawn every frame, in his own small picture)
var _hero: Sprite2D
var _crows: Node2D
var _glow: Node2D
var _t: float = 0.0
var _look: Vector2 = Vector2.ZERO    # the mouse, smoothed: -1..1
var _rng := RandomNumberGenerator.new()
var _headless: bool = DisplayServer.get_name() == "headless"

static var _noise: Texture2D = null

const PAD := Vector2(70, 40)         # (the pictures reach past the screen, for the parallax)
const HERO_BOX := Vector2(360, 260)  # his picture; his knees rest at HERO_FEET
const HERO_FEET := Vector2(210, 214)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_sky = ColorRect.new()
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.material = _shader("res://ui/menu_sky.gdshader", {"sun": moon_at})
	_add_sky()
	_depth(_draw_far, 6.0, {"dark": Color(0.15, 0.147, 0.147), "light": Color(0.27, 0.262, 0.252), "fog": Color(0.27, 0.262, 0.252), "fog_top": 0.44, "fog_low": 0.7, "erode": 2.6, "stone": 0.25, "ash": 0.2, "seed": 1.3})
	_fog(0.66, 0.1, 0.75, 1.0, Color(0.33, 0.318, 0.3))
	_depth(_draw_mid, 11.0, {"dark": Color(0.085, 0.084, 0.088), "light": Color(0.25, 0.242, 0.232), "fog": Color(0.29, 0.28, 0.266), "fog_top": 0.52, "fog_low": 0.78, "erode": 3.4, "stone": 0.6, "ash": 0.35, "seed": 2.9})
	_fog(0.72, 0.08, 0.7, -1.4, Color(0.36, 0.345, 0.325))
	_crows = Node2D.new()
	_crows.draw.connect(_draw_crows)
	add_child(_crows)
	_depth(_draw_cathedral, 17.0, {"dark": Color(0.032, 0.032, 0.036), "light": Color(0.29, 0.28, 0.266), "fog": Color(0.33, 0.318, 0.3), "fog_top": 0.6, "fog_low": 0.84, "fog_max": 0.97, "erode": 3.6, "stone": 1.0, "ash": 0.5, "seed": 5.1})
	_fog(0.79, 0.07, 0.95, 1.8, Color(0.42, 0.4, 0.375))
	_depth(_draw_hill, 30.0, {"dark": Color(0.016, 0.016, 0.018), "light": Color(0.27, 0.262, 0.252), "fog": Color(0.2, 0.193, 0.185), "fog_top": 1.4, "fog_low": 1.6, "erode": 3.0, "stone": 0.0, "ash": 0.9, "rim": Color(0.42, 0.39, 0.35), "seed": 7.7})
	_add_hero()
	_add_particles()
	_depth(_draw_near, 64.0, {"dark": Color(0.007, 0.007, 0.009), "light": Color(0.075, 0.072, 0.07), "fog_top": 2.0, "fog_low": 3.0, "erode": 3.0, "stone": 0.0, "ash": 0.0, "blur": 7.0, "rim": Color(0.16, 0.15, 0.135), "seed": 9.0})
	var shade := Control.new()
	shade.name = "Shade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.draw.connect(func():
		var s: Vector2 = shade.size
		var a: float = shade_left
		if dim > 0.0:
			shade.draw_rect(Rect2(Vector2.ZERO, s), Color(0.022, 0.022, 0.026, 0.8 * dim))
		var dark := Color(0.02, 0.02, 0.024, 0.9 * a)
		var half := Color(0.02, 0.02, 0.024, 0.66 * a)
		var none := Color(0.02, 0.02, 0.024, 0.0)
		shade.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x * 0.3, 0), Vector2(s.x * 0.58, 0), Vector2(s.x * 0.58, s.y), Vector2(s.x * 0.3, s.y), Vector2(0, s.y)]),
			PackedColorArray([dark, half, none, none, half, dark]))
		shade.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.84), Vector2(s.x, s.y * 0.84), Vector2(s.x, s.y), Vector2(0, s.y)]),
			PackedColorArray([none, none, Color(0.02, 0.02, 0.024, 0.85), Color(0.02, 0.02, 0.024, 0.85)]))
		shade.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.2), Vector2(0, s.y * 0.2)]),
			PackedColorArray([half * Color(1, 1, 1, 0.8), half * Color(1, 1, 1, 0.8), none, none])))
	resized.connect(_place)
	_place()


## Soft cloud noise (kept ready made in art/noise_menu.res, see paint_noise.gd).
static func noise_texture() -> Texture2D:
	if _noise == null:
		_noise = preload("res://effects/paint_noise.gd").kept("menu", noise_recipe)
	return _noise


static func noise_recipe() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.seed = 7
	n.frequency = 0.0085
	n.fractal_octaves = 5
	n.fractal_gain = 0.54
	return n


static func _shader(path: String, values: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("noise_tex", noise_texture())
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m


## One depth: painted once into a picture a little larger than the screen.
func _depth(painter: Callable, move: float, look: Dictionary) -> void:
	if _headless:
		return
	var px := Vector2(1920, 1080) + PAD * 2.0
	var called: String = "depth_%d" % _depths.size()
	var shown: Texture2D = Gallery.find(called)
	if shown == null:
		var p: Dictionary = Kit.picture(self, px, func(ci): painter.call(ci))
		p.art.position = PAD
		Gallery.painted[called] = p.canvas
		shown = p.texture
	var picture := Sprite2D.new()
	picture.texture = shown
	picture.centered = false
	picture.offset = -PAD
	look["sun"] = (moon_at * Vector2(1920, 1080) + PAD) / px
	look["keep"] = true
	picture.material = _shader("res://ui/menu_layer.gdshader", look)
	# The weathered stone never changes: worked out once and kept.
	var stone := SubViewport.new()
	stone.size = Vector2i(px)
	stone.transparent_bg = true
	stone.disable_3d = true
	stone.gui_disable_input = true
	stone.render_target_update_mode = SubViewport.UPDATE_ALWAYS   # (for a moment: until the drawing itself is there)
	picture.offset = Vector2.ZERO
	stone.add_child(picture)
	add_child(stone)
	get_tree().create_timer(0.3).timeout.connect(func():
		if is_instance_valid(stone):
			stone.render_target_update_mode = SubViewport.UPDATE_ONCE)
	picture = Sprite2D.new()
	picture.texture = stone.get_texture()
	picture.centered = false
	picture.offset = -PAD
	var moving: Dictionary = {}
	for k in ["fog", "fog_top", "fog_low", "fog_max", "seed"]:
		if look.has(k):
			moving[k] = look[k]
	picture.material = _shader("res://ui/menu_layer_kept.gdshader", moving)
	add_child(picture)
	_depths.append([picture, move])


## The sky drifts so slowly that a new picture of it every third frame does.
var _sky_view: SubViewport = null
var _frames: int = 0

func _add_sky() -> void:
	if _headless:
		add_child(_sky)
		return
	_sky_view = SubViewport.new()
	_sky_view.disable_3d = true
	_sky_view.gui_disable_input = true
	_sky_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sky_view.add_child(_sky)
	add_child(_sky_view)
	var shown := TextureRect.new()
	shown.texture = _sky_view.get_texture()
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shown)


func _fog(at: float, thick: float, amount: float, speed: float, color: Color) -> void:
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.material = _shader("res://ui/menu_fog.gdshader", {"at": at, "thick": thick, "amount": amount, "speed": speed, "color": color, "sun": moon_at})
	add_child(f)


func set_shade(amount: float, darken: float = 0.0) -> void:
	var from := Vector2(shade_left, dim)
	var tween := create_tween()
	tween.tween_method(func(v: Vector2):
		shade_left = v.x
		dim = v.y
		get_node("Shade").queue_redraw(), from, Vector2(amount, darken), 0.4)


func _place() -> void:
	(_sky.material as ShaderMaterial).set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	if _sky_view != null:   # (as many pixels as it covers)
		_sky_view.size = Vector2i((size * (get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale()).ceil().max(Vector2(8, 8)))
		_sky_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	get_node("Shade").queue_redraw()
	_shift()


func _process(delta: float) -> void:
	_t += delta
	_frames += 1
	if _sky_view != null and _frames % 3 == 0:
		_sky_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var s: Vector2 = get_viewport_rect().size
	var m: Vector2 = (get_viewport().get_mouse_position() / s * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	_look = _look.lerp(m, 1.0 - exp(-delta * 1.6))
	_shift()
	if _wind != null:
		_wind.queue_redraw()
	_glow.queue_redraw()
	_crows.queue_redraw()


## Parallax: near things move more than far ones.
func _shift() -> void:
	(_sky.material as ShaderMaterial).set_shader_parameter("par", _look)
	var k := Vector2(size.x / 1920.0, size.y / 1080.0)
	for d in _depths:
		d[0].position = _look * Vector2(-d[1], -d[1] * 0.3)
		d[0].scale = k
	var feet: Vector2 = size * hero_at + _look * Vector2(-30.0, -9.0)
	if _hero != null:
		_hero.position = feet
	_glow.position = feet
	_crows.position = _look * Vector2(-13, -4)
	_crows.scale = k


# ============================ THE CITY ============================
func _draw_far(ci: Node2D) -> void:
	_rng.seed = 12
	for i in 34:
		var x: float = -60.0 + i * 61.0 + _rng.randf_range(-24, 24)
		var h: float = _rng.randf_range(90, 300) * (1.25 if x > 700 else 0.95)
		if absf(x - 1372.0) < 150.0:
			h *= 0.5
		Ruins.tower(ci, x, 800, _rng.randf_range(20, 46), h, _rng.randf(), signf(1372.0 - x), _rng)
	for i in 9:
		var x: float = i * 230.0 + _rng.randf_range(-60, 60)
		Ruins.arcade(ci, x, 800, 4, 30, _rng.randf_range(120, 170), signf(1372.0 - x), _rng)


func _draw_mid(ci: Node2D) -> void:
	_rng.seed = 47
	Ruins.arcade(ci, 60, 850, 7, 62, 235, 1.0, _rng)
	for t in [[30, 84, 420, 0.8], [330, 66, 470, 0.0], [520, 92, 330, 0.9], [700, 58, 520, 0.0], [842, 80, 350, 0.7], [1640, 74, 520, 0.0], [1770, 104, 390, 0.9], [1900, 80, 600, 0.0]]:
		Ruins.tower(ci, t[0], 860, t[1], t[2], t[3], signf(1372.0 - t[0]), _rng, 0.8 if t[3] < 0.5 else 0.0)
	Ruins.arcade(ci, 900, 860, 4, 58, 205, 1.0, _rng)
	Ruins.arcade(ci, 1600, 860, 5, 70, 190, -1.0, _rng)


func _draw_cathedral(ci: Node2D) -> void:
	_rng.seed = 5
	Ruins.cathedral(ci, 1500, 905, 445, -1.0, _rng)
	_rng.seed = 23
	Ruins.arcade(ci, 1010, 915, 3, 84, 215, 1.0, _rng)
	Ruins.tower(ci, 940, 915, 70, 300, 0.9, 1.0, _rng)
	# hanging from the broken arches: a cage, a bell
	for c in [[1094, 750, 66]]:
		ci.draw_line(Vector2(c[0], c[1]), Vector2(c[0], c[1] + c[2]), Ruins.tone(0.1), 1.6)
	for c in [[1284, 503.0, -1.0], [1652, 446, 1.0]]:
		Ruins.crow(ci, Vector2(c[0], c[1]), 0.6, c[2])


## The top of the hill at x (1080p pixels).
func _hill_y(x: float) -> float:
	var hx: float = 1920.0 * hero_at.x
	var y: float = 1080.0 * hero_at.y + 4.0
	var d: float = x - hx
	y += pow(absf(d) * 0.0128, 2.0) * (0.62 if d < 0.0 else 0.8)
	return y + sin(x * 0.011) * 7.0 * minf(absf(d) / 160.0, 1.0) + sin(x * 0.037) * 2.0


func _draw_hill(ci: Node2D) -> void:
	_rng.seed = 8
	# graves on the far slope, behind the crest
	for i in 46:
		var x: float = _rng.randf_range(560, 1960)
		if absf(x - 1920.0 * hero_at.x) < 105.0:
			continue
		var h: float = _rng.randf_range(34, 78)
		Ruins.sword(ci, Vector2(x, _hill_y(x) + 5), h, _rng.randf_range(-0.22, 0.22), 0.16, _rng)
	Ruins.tree(ci, Vector2(1738, _hill_y(1738) + 10), 190, -PI * 0.53, 30, 5, _rng, 0.05)
	Ruins.tree(ci, Vector2(760, _hill_y(760) + 10), 130, -PI * 0.46, 19, 5, _rng, 0.05)
	# the ground, ash over rock
	var steps: int = 60
	for band in 9:   # lighter at the crest, going to black
		var pts := PackedVector2Array()
		var down: float = [0, 5, 14, 30, 54, 86, 124, 166, 210][band]
		for i in steps + 1:
			var x: float = -PAD.x + (1920.0 + PAD.x * 2.0) * i / steps
			pts.append(Vector2(x, _hill_y(x) + down + sin(x * 0.02 + band) * down * 0.09))
		pts.append(Vector2(1920 + PAD.x, 1140))
		pts.append(Vector2(-PAD.x, 1140))
		Ruins.poly(ci, pts, Ruins.tone([0.95, 0.72, 0.55, 0.42, 0.31, 0.22, 0.15, 0.09, 0.05][band]))
	# drifts and half-buried things
	for i in 70:
		var x: float = _rng.randf_range(300, 1960)
		var y: float = _hill_y(x) + _rng.randf_range(12, 150)
		var w: float = _rng.randf_range(30, 130)
		var v: float = 0.5 * (1.0 - (y - _hill_y(x)) / 190.0)
		Ruins.poly(ci, PackedVector2Array([Vector2(x - w, y + 4), Vector2(x - w * 0.3, y - 3), Vector2(x + w * 0.4, y - 2), Vector2(x + w, y + 5), Vector2(x, y + 3)]), Ruins.tone(v * _rng.randf_range(0.7, 1.35)))
	# graves on this side, larger as they come nearer
	var near: Array = []
	for i in 34:
		var x: float = _rng.randf_range(620, 1950)
		var d: float = _rng.randf_range(14, 140)
		if absf(x - 1920.0 * hero_at.x) < 150.0 + d * 0.4:
			continue
		near.append(Vector2(x, d))
	near.sort_custom(func(a, b): return a.y < b.y)
	for n in near:
		var h: float = 74.0 + n.y * 0.95
		var at := Vector2(n.x, _hill_y(n.x) + n.y)
		if _rng.randf() < 0.24:
			Ruins.stone(ci, at, h * 0.7, _rng.randf_range(-0.2, 0.2), 0.3)
		else:
			Ruins.sword(ci, at, h, _rng.randf_range(-0.27, 0.27), 0.3, _rng)
			if _rng.randf() < 0.13:
				Ruins.crow(ci, at + Vector2(0, -h * 0.98), 1.0, signf(_rng.randf() - 0.5))


## The nearest things: black, out of focus, framing the picture.
func _draw_near(ci: Node2D) -> void:
	_rng.seed = 3
	Ruins.tree(ci, Vector2(2000, 330), 330, PI * 1.08, 40, 5, _rng, 0.0)
	Ruins.sword(ci, Vector2(1850, 1130), 470, 0.16, 0.25, _rng)
	Ruins.sword(ci, Vector2(1690, 1150), 300, -0.2, 0.2, _rng)
	Ruins.sword(ci, Vector2(905, 1160), 250, -0.24, 0.2, _rng)
	Ruins.crow(ci, Vector2(1775, 688), 2.6, -1.0, 0.0)
	Ruins.poly(ci, PackedVector2Array([Vector2(700, 1140), Vector2(1000, 1072), Vector2(1400, 1088), Vector2(1700, 1050), Vector2(2000, 1010), Vector2(2000, 1140)]), Ruins.tone(0.05))


# ============================ CROWS ============================
func _draw_crows() -> void:
	for i in 7:
		var u: float = _t * (0.03 + i * 0.0021) + i * 2.1
		var c := Vector2(1330 + sin(u) * (250.0 + i * 46.0), 330 + sin(u * 1.7 + i) * 60.0 + i * 24.0)
		var going: float = signf(cos(u))
		var s: float = 0.55 + 0.12 * (i % 4)
		var beat: float = sin(_t * (5.0 + i * 0.4) + i * 2.0) * smoothstep(-0.3, 0.4, sin(_t * 0.5 + i * 1.3))   # flaps, then glides
		var lift: float = beat * 9.0 - 2.0
		var turn: float = maxf(absf(cos(u)), 0.35) * going
		var P := func(x: float, y: float) -> Vector2: return c + Vector2(x * turn, y) * s
		var ink := Color(0.035, 0.035, 0.04, 0.92)
		Ruins.poly(_crows, PackedVector2Array([P.call(-15, 1), P.call(-6, -2), P.call(8, -3), P.call(14, -1), P.call(7, 2), P.call(-5, 3)]), ink)
		for w in [-1.0, 1.0]:
			Ruins.poly(_crows, PackedVector2Array([P.call(5, -1), P.call(0 + w * 5, -lift * 0.9 - 4), P.call(-3 + w * 12, -lift * 1.7), P.call(-7 + w * 9, -lift * 1.1 + 2), P.call(-6, 1)]), ink)


# ============================ THE RONIN ============================
func _add_hero() -> void:
	if ResourceLoader.exists("res://art/menu_ronin.res"):
		for p in load("res://art/menu_ronin.res").parts:
			_ronin[p.name] = p
	_glow = Node2D.new()
	_glow.draw.connect(_draw_candle)
	if not _headless:
		var canvas := SubViewport.new()
		canvas.size = Vector2i(HERO_BOX * 2.0)
		canvas.transparent_bg = true
		canvas.disable_3d = true
		canvas.gui_disable_input = true
		canvas.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		_wind = Node2D.new()
		_wind.position = HERO_FEET * 2.0
		_wind.scale = Vector2(2, 2)
		_wind.draw.connect(_draw_wind)
		canvas.add_child(_wind)
		add_child(canvas)
		_hero = Sprite2D.new()
		_hero.texture = canvas.get_texture()
		_hero.centered = false
		_hero.offset = -HERO_FEET * 2.0
		_hero.scale = Vector2(0.5, 0.5)
		var ink := ShaderMaterial.new()
		ink.shader = load("res://ui/menu_figure.gdshader")
		for v in [["rim_color", Color(0.78, 0.72, 0.62)], ["light_dir", Vector2(0.3, -0.95)], ["rim", 1.15], ["rim_width", 4.0], ["back_rim", 0.2], ["shade", 0.2], ["gain", 1.25], ["grain", 0.2], ["ragged", 0.8]]:
			ink.set_shader_parameter(v[0], v[1])
		_hero.material = ink
		add_child(_hero)
	add_child(_glow)


## A waving cloth of `cols` x `rows` points from at(u, v) -> (x, y, light).
func _cloth(at: Callable, cols: int, rows: int, light: Color, dark: Color) -> void:
	var pts := PackedVector2Array()
	var shades := PackedColorArray()
	var index := PackedInt32Array()
	for i in cols + 1:
		for j in rows + 1:
			var r: Vector3 = at.call(float(i) / cols, float(j) / rows)
			pts.append(Vector2(r.x, r.y))
			shades.append(dark.lerp(light, clampf(r.z, 0.0, 1.0)))
			if i < cols and j < rows:
				var k: int = i * (rows + 1) + j
				index.append_array([k, k + 1, k + rows + 1, k + 1, k + rows + 2, k + rows + 1])
	RenderingServer.canvas_item_add_triangle_array(_wind.get_canvas_item(), index, pts, shades)


## The Ashen Ronin on his knees, seen from behind: the wide torn hat bowed, the
## cloak spread around him on the ash, his sword standing before him like one
## more grave. (Pixels at 1080p; his knees at 0, 0; about 130 tall.)
func _draw_wind() -> void:
	var t: float = _t
	var b := Vector2(0, sin(t * 1.1) * 0.7)
	# a loose edge of the cloak lifting in the wind, coming apart into ash
	_cloth(func(u: float, v: float) -> Vector3:
		var wave: float = sin(t * 2.0 - u * 5.0 + v) * 7.0 * u
		var x: float = -26.0 - u * 84.0 - (9.0 * absf(sin(v * 19.0)) if u > 0.97 else 0.0)
		return Vector3(x, -46.0 + v * 44.0 * (1.0 - u * 0.62) - u * 9.0 + wave, 0.42 + 0.34 * sin(v * 9.0 + u * 4.0 - t * 1.4)), 12, 9, Color(0.2, 0.195, 0.2), Color(0.03, 0.03, 0.034))
	# the scarf's two tails
	for k in 2:
		_cloth(func(u: float, v: float) -> Vector3:
			var y: float = -98.0 + k * 4.0 - u * (8.0 - k * 22.0) + sin(t * 2.1 - u * 5.6 + k * 1.9) * 8.0 * u
			var wide: float = (9.6 - k * 2.0) * (1.0 - u * 0.4)
			var x: float = -6.0 - u * (112.0 - k * 34.0) - (6.0 * absf(sin(v * 9.0)) if u > 0.97 else 0.0)
			return Vector3(x, y + (v - 0.5) * wide + b.y, 0.5 + 0.42 * sin(t * 2.1 - u * 5.6 + k * 1.9 + 1.2) + (0.5 - v) * 0.3), 18, 3, Color(0.34, 0.12, 0.105), Color(0.13, 0.03, 0.035))
	# himself: painted in tools/figures/menu_ronin.gd
	for called in ["Sword", "Body", "Scarf", "Hat"]:
		if _ronin.has(called):
			var p: Dictionary = _ronin[called]
			Kit.draw_part(_wind, p, p.at * 2.0 + (b if called in ["Scarf", "Hat"] else Vector2.ZERO), 2.0)



## One candle in the ash beside him: the only warm thing in the picture.
func _draw_candle() -> void:
	var flick: float = 0.85 + 0.1 * sin(_t * 7.3) + 0.07 * sin(_t * 17.1)
	var soft: Texture2D = FlickerLight.soft_texture()
	for c in [[Vector2(92, 7), 13.0, 1.0], [Vector2(103, 11), 8.0, 0.7], [Vector2(84, 12), 6.0, 0.0]]:
		var at: Vector2 = c[0]
		var h: float = c[1]
		_glow.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 2), at + Vector2(-2.6, -1), at + Vector2(-2.4, -h), at + Vector2(2.2, -h + 1), at + Vector2(2.8, -1), at + Vector2(7, 2)]), Color(0.4, 0.37, 0.32))
		if c[2] > 0.0:
			var f: Vector2 = at + Vector2(sin(_t * 3.1 + h) * 0.7, -h - 3.0)
			var r: float = 74.0 * c[2] * flick
			_glow.draw_texture_rect(soft, Rect2(f - Vector2(r, r * 0.8), Vector2(r, r * 0.8) * 2.0), false, Color(0.66, 0.3, 0.12, 0.3))
			_glow.draw_texture_rect(soft, Rect2(f + Vector2(-r * 1.3, h), Vector2(r * 2.6, r * 0.34)), false, Color(0.62, 0.3, 0.13, 0.26))
			_glow.draw_colored_polygon(PackedVector2Array([f + Vector2(-1.5, 2), f + Vector2(-0.9, -1.5), f + Vector2(0.3, -5.5 * flick), f + Vector2(1.3, -1), f + Vector2(1.2, 2)]), Color(0.95, 0.66, 0.34))


# ============================ ASH ============================
func _add_particles() -> void:
	for far in [true, false]:   # far ash small and slow, near ash larger, softer
		var ash := CPUParticles2D.new()
		ash.position = Vector2(1100, -30)
		ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		ash.emission_rect_extents = Vector2(1250, 10)
		ash.texture = _flake()
		ash.amount = 230 if far else 46
		ash.lifetime = 26.0 if far else 15.0
		ash.preprocess = ash.lifetime
		ash.direction = Vector2(-0.35, 1)
		ash.spread = 14.0
		ash.gravity = Vector2(-0.6, 0.4)
		ash.initial_velocity_min = 28.0 if far else 60.0
		ash.initial_velocity_max = 52.0 if far else 100.0
		ash.angular_velocity_min = -40.0
		ash.angular_velocity_max = 40.0
		ash.angle_max = 360.0
		ash.scale_amount_min = 0.1 if far else 0.24
		ash.scale_amount_max = 0.24 if far else 0.62
		ash.color = Color(0.66, 0.64, 0.6, 0.62) if far else Color(0.5, 0.485, 0.46, 0.5)
		add_child(ash)
	# A few embers, from nowhere.
	var embers := CPUParticles2D.new()
	embers.position = Vector2(1300, 1000)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(620, 60)
	embers.texture = _flake()
	embers.amount = 12
	embers.lifetime = 11.0
	embers.preprocess = 11.0
	embers.direction = Vector2(-0.3, -1)
	embers.spread = 30.0
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 24.0
	embers.initial_velocity_max = 60.0
	embers.scale_amount_min = 0.09
	embers.scale_amount_max = 0.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(0.7, 0.3, 0.1, 0), Color(0.85, 0.4, 0.15, 0.9), Color(0.35, 0.12, 0.05, 0)])
	embers.color_ramp = ramp
	add_child(embers)


static var _flake_tex: ImageTexture = null

## A flake of ash: small, irregular, soft.
static func _flake() -> Texture2D:
	if _flake_tex == null:
		var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
		for y in 24:
			for x in 24:
				var p := Vector2(x - 11.5, y - 11.5) / 11.5
				var a: float = p.angle()
				var edge: float = 0.72 + 0.1 * sin(a * 2.0 + 1.0) + 0.07 * sin(a * 5.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf((edge - (p * Vector2(1.0, 1.35)).length()) * 2.4, 0.0, 1.0)))
		_flake_tex = ImageTexture.create_from_image(img)
	return _flake_tex
