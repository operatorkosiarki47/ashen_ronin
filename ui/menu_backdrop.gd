extends Control
## THE MENU'S PAINTING: a living scene behind every menu screen.
## A blood moon over layered mountains, a pagoda on the far ridge, a torii
## gate, and the Ashen Ronin on a cliff edge, his cape and scarf streaming
## in the wind; ash falls, embers rise, mist drifts by.
##
## The still parts are drawn once; only the wind (cape, scarf, grass, the
## clouds across the moon) is redrawn every frame.

const Kit = preload("res://ui/menu_kit.gd")

## Where the Ronin stands (fractions of the screen) and the moon behind him.
@export var hero_at: Vector2 = Vector2(0.7, 0.74)
@export var moon_at: Vector2 = Vector2(0.73, 0.33)
## 0..1: how much the left side is shaded, so the menu text reads clearly.
@export var shade_left: float = 0.75
## 0..1: darkens the whole painting (behind the busier screens).
var dim: float = 0.0

var _still: Control
var _wind: Control
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still = Control.new()
	_still.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still.draw.connect(_draw_still)
	add_child(_still)
	_add_moon_glow()
	_wind = Control.new()
	_wind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wind.draw.connect(_draw_wind)
	add_child(_wind)
	_add_particles()
	var shade := Control.new()
	shade.name = "Shade"
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.draw.connect(func():
		var s: Vector2 = shade.size
		var a: float = shade_left
		if dim > 0.0:
			shade.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.0, 0.0, 0.62 * dim))
		shade.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x * 0.62, 0), Vector2(s.x * 0.62, s.y), Vector2(0, s.y)]),
			PackedColorArray([Color(0, 0, 0, 0.82 * a), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.82 * a)]))
		shade.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.8), Vector2(s.x, s.y * 0.8), Vector2(s.x, s.y), Vector2(0, s.y)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.7), Color(0, 0, 0, 0.7)])))
	add_child(shade)
	resized.connect(func():
		_still.queue_redraw()
		shade.queue_redraw())


func set_shade(amount: float, darken: float = 0.0) -> void:
	var from := Vector2(shade_left, dim)
	var tween := create_tween()
	tween.tween_method(func(v: Vector2):
		shade_left = v.x
		dim = v.y
		get_node("Shade").queue_redraw(), from, Vector2(amount, darken), 0.3)


func _process(delta: float) -> void:
	_t += delta
	_wind.queue_redraw()


# ============================ THE STILL PAINTING ============================
func _draw_still() -> void:
	var s: Vector2 = size
	# The sky: ink black above, a smouldering red at the horizon.
	_still.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.62), Vector2(0, s.y * 0.62)]),
		PackedColorArray([Color(0.03, 0.022, 0.03), Color(0.04, 0.025, 0.035), Color(0.3, 0.07, 0.05), Color(0.2, 0.05, 0.04)]))
	_still.draw_rect(Rect2(0, s.y * 0.62, s.x, s.y * 0.38), Color(0.2, 0.05, 0.04))
	# Stars, faint.
	_rng.seed = 11
	for i in 90:
		var p := Vector2(_rng.randf() * s.x, _rng.randf() * s.y * 0.45)
		_still.draw_circle(p, _rng.randf_range(0.6, 1.5), Color(1, 0.9, 0.85, _rng.randf_range(0.08, 0.35)))
	# The BLOOD MOON.
	var mc := Vector2(s.x * moon_at.x, s.y * moon_at.y)
	var mr: float = s.y * 0.17
	_still.draw_circle(mc, mr, Color(0.78, 0.2, 0.12))
	_still.draw_circle(mc + Vector2(mr * 0.12, mr * 0.1), mr * 0.92, Color(0.85, 0.27, 0.15))
	_rng.seed = 5
	for i in 9:   # its dark seas
		var p: Vector2 = mc + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6)) * mr
		_still.draw_circle(p, mr * _rng.randf_range(0.08, 0.22), Color(0.62, 0.14, 0.09, 0.22))
	_still.draw_arc(mc, mr, 0.0, TAU, 96, Color(1.0, 0.55, 0.35, 0.5), 2.0, true)
	# Mountains, far to near.
	var layers := [
		[s.y * 0.6, 120.0, Color(0.16, 0.045, 0.04), 3],
		[s.y * 0.68, 150.0, Color(0.1, 0.03, 0.03), 7],
		[s.y * 0.78, 110.0, Color(0.055, 0.02, 0.022), 13],
	]
	for li in layers.size():
		var L: Array = layers[li]
		_ridge(L[0], L[1], L[2], L[3])
		if li == 0:
			_pagoda(Vector2(s.x * 0.9, _ridge_y(s.x * 0.9, L[0], L[1], L[3]) + 6), s.y * 0.2, Color(0.13, 0.04, 0.035))
		if li == 1:
			_torii(Vector2(s.x * 0.44, _ridge_y(s.x * 0.44, L[0], L[1], L[3]) + 4), s.y * 0.11, Color(0.085, 0.025, 0.028))
	# The CLIFF the Ronin stands on, black against the red.
	var hx: float = s.x * hero_at.x
	var hy: float = s.y * hero_at.y
	var cliff := PackedVector2Array([Vector2(hx - s.x * 0.5, s.y), Vector2(hx - s.x * 0.22, hy + 40), Vector2(hx - 90, hy + 6),
		Vector2(hx - 30, hy), Vector2(hx + 60, hy + 2), Vector2(hx + 95, hy + 14), Vector2(hx + 120, hy + 70),
		Vector2(hx + 150, hy + 90), Vector2(hx + 175, s.y * 0.9), Vector2(s.x + 10, s.y * 0.92), Vector2(s.x + 10, s.y)])
	_still.draw_colored_polygon(cliff, Kit.INK)
	_still.draw_polyline(PackedVector2Array([Vector2(hx - 90, hy + 6), Vector2(hx - 30, hy), Vector2(hx + 60, hy + 2), Vector2(hx + 95, hy + 14)]), Color(0.45, 0.12, 0.08, 0.6), 2.0, true)


func _ridge_y(x: float, base: float, height: float, seed: int) -> float:
	var n: float = sin(x * 0.0021 + seed) * 0.5 + sin(x * 0.0057 + seed * 2.1) * 0.3 + sin(x * 0.013 + seed * 0.7) * 0.2
	return base - height * (0.5 + 0.5 * n)


func _ridge(base: float, height: float, color: Color, seed: int) -> void:
	var s: Vector2 = size
	var pts := PackedVector2Array([Vector2(0, s.y)])
	var x: float = 0.0
	while x <= s.x + 20.0:
		pts.append(Vector2(x, _ridge_y(x, base, height, seed)))
		x += 16.0
	pts.append(Vector2(s.x, s.y))
	_still.draw_colored_polygon(pts, color)


func _pagoda(at: Vector2, h: float, color: Color) -> void:
	var w: float = h * 0.42
	var y: float = at.y
	for tier in 5:
		var tw: float = w * (1.0 - tier * 0.15)
		var th: float = h * 0.15
		_still.draw_rect(Rect2(at.x - tw * 0.32, y - th, tw * 0.64, th), color)
		# the swept-up roof
		_still.draw_colored_polygon(PackedVector2Array([Vector2(at.x - tw * 0.62, y - th + 4), Vector2(at.x - tw * 0.4, y - th - 8),
			Vector2(at.x + tw * 0.4, y - th - 8), Vector2(at.x + tw * 0.62, y - th + 4), Vector2(at.x, y - th - 4)]), color)
		y -= th + 6
	_still.draw_line(Vector2(at.x, y), Vector2(at.x, y - h * 0.18), color, 3.0)


func _torii(at: Vector2, h: float, color: Color) -> void:
	var w: float = h * 1.1
	_still.draw_rect(Rect2(at.x - w * 0.36, at.y - h, h * 0.08, h), color)
	_still.draw_rect(Rect2(at.x + w * 0.28, at.y - h, h * 0.08, h), color)
	_still.draw_rect(Rect2(at.x - w * 0.45, at.y - h * 0.78, w * 0.9, h * 0.07), color)
	_still.draw_colored_polygon(PackedVector2Array([Vector2(at.x - w * 0.62, at.y - h * 1.02), Vector2(at.x + w * 0.62, at.y - h * 1.02),
		Vector2(at.x + w * 0.54, at.y - h * 0.92), Vector2(at.x - w * 0.54, at.y - h * 0.92)]), color)


# ============================ THE WIND ============================
func _draw_wind() -> void:
	var s: Vector2 = size
	var t: float = _t
	# Thin clouds sliding across the moon.
	var mc := Vector2(s.x * moon_at.x, s.y * moon_at.y)
	for k in 3:
		var y: float = mc.y - s.y * 0.08 + k * s.y * 0.07
		var x: float = fmod(t * (12.0 + k * 5.0) + k * 400.0, s.x + 900.0) - 450.0
		var w: float = 380.0 + k * 90.0
		_wind.draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y - 6), Vector2(x + w * 1.1, y + 8), Vector2(x + 40, y + 14)]),
			PackedColorArray([Color(0.05, 0.02, 0.03, 0.0), Color(0.05, 0.02, 0.03, 0.7), Color(0.05, 0.02, 0.03, 0.5), Color(0.05, 0.02, 0.03, 0.0)]))
	# Grass on the cliff edge, bending.
	var hx: float = s.x * hero_at.x
	var hy: float = s.y * hero_at.y
	_rng.seed = 3
	for i in 40:
		var gx: float = hx - 90 + i * 4.6
		var gy: float = hy + (0 if gx < hx + 60 else (gx - hx - 60) * 0.35) + 2
		var lean: float = sin(t * 2.2 + i * 0.4) * 4.0 - 7.0
		var gh: float = _rng.randf_range(8, 20)
		_wind.draw_line(Vector2(gx, gy), Vector2(gx + lean, gy - gh), Kit.INK, 2.0, true)
	_draw_ronin(Vector2(hx + 10, hy), s.y * 0.0019, t)


## The Ashen Ronin from behind-ish, facing the moon: a wide straw hat, his
## shoulders under a cape, the katana at his hip, a long red scarf.
func _draw_ronin(feet: Vector2, k: float, t: float) -> void:
	var u: float = 100.0 * k   # one "unit" (he is about 1.75 units tall)
	var ink := Kit.INK
	var rim := Color(1.0, 0.42, 0.26, 0.75)
	var P := func(x: float, y: float) -> Vector2: return feet + Vector2(x, y) * u
	# The cape: from his shoulders, streaming left in the wind.
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 9:
		var v: float = float(i) / 8.0
		var wave: float = sin(t * 3.2 - v * 5.0) * 0.07 * v
		top.append(P.call(-0.1 - v * 1.05, -1.3 + v * 0.42 + wave))
		low.append(P.call(-0.12 - v * 0.95, -0.72 + v * 0.1 + wave * 1.6 + sin(t * 4.1 - v * 7.0) * 0.03 * v))
	var cape := PackedVector2Array([P.call(0.16, -1.3)])
	cape.append_array(top)
	low.reverse()
	cape.append_array(low)
	_wind.draw_colored_polygon(cape, Color(0.07, 0.025, 0.03))
	# Hakama (wide trousers), slightly apart, flaring at the hem.
	_wind.draw_colored_polygon(PackedVector2Array([P.call(-0.18, -0.78), P.call(0.2, -0.78), P.call(0.34, 0.0),
		P.call(0.06, 0.0), P.call(0.02, -0.3), P.call(-0.04, 0.0), P.call(-0.3, 0.0)]), ink)
	# Torso: broad shoulders narrowing to the sash.
	_wind.draw_colored_polygon(PackedVector2Array([P.call(-0.24, -1.3), P.call(0.24, -1.32), P.call(0.19, -0.76), P.call(-0.17, -0.76)]), ink)
	_wind.draw_line(P.call(0.24, -1.31), P.call(0.19, -0.78), rim, 2.0, true)
	# The katana at his hip: the scabbard slants back, the hilt forward.
	_wind.draw_line(P.call(0.08, -0.84), P.call(-0.72, -0.56), ink, 0.045 * u, true)
	_wind.draw_line(P.call(0.08, -0.84), P.call(0.36, -0.96), ink, 0.04 * u, true)
	_wind.draw_line(P.call(0.08, -0.86), P.call(0.36, -0.98), Color(0.55, 0.42, 0.25, 0.8), 1.5, true)
	# His right arm resting on the hilt.
	_wind.draw_colored_polygon(PackedVector2Array([P.call(0.14, -1.28), P.call(0.26, -1.26), P.call(0.36, -0.98), P.call(0.26, -0.94)]), ink)
	# Head and the wide straw hat, the moon catching its top edge.
	_wind.draw_circle(P.call(0.03, -1.42), 0.12 * u, ink)
	_wind.draw_colored_polygon(PackedVector2Array([P.call(-0.5, -1.45), P.call(0.03, -1.72), P.call(0.56, -1.45), P.call(0.03, -1.5)]), ink)
	_wind.draw_line(P.call(0.03, -1.72), P.call(0.56, -1.45), rim, 2.0, true)
	# The red scarf: a long ribbon trailing from his neck.
	var c1 := PackedVector2Array()
	var c2 := PackedVector2Array()
	for i in 14:
		var v: float = float(i) / 13.0
		var p: Vector2 = P.call(-0.02 - v * 1.55, -1.32 - v * 0.05 + sin(t * 4.2 - v * 6.5) * 0.1 * v)
		var half: float = 0.04 * u * (1.0 - v * 0.6)
		c1.append(p + Vector2(0, -half))
		c2.append(p + Vector2(0, half))
	c2.reverse()
	c1.append_array(c2)
	_wind.draw_colored_polygon(c1, Color(0.72, 0.07, 0.05))

# ============================ GLOW, ASH, EMBERS, MIST ============================
func _add_moon_glow() -> void:
	var glow := TextureRect.new()
	glow.texture = FlickerLight.soft_texture()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.modulate = Color(1.0, 0.35, 0.2, 0.45)
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.material = preload("res://effects/game_feel.gd")._additive()
	add_child(glow)
	var place := func():
		var r: float = size.y * 0.55
		glow.position = Vector2(size.x * moon_at.x, size.y * moon_at.y) - Vector2(r, r)
		glow.size = Vector2(r, r) * 2.0
	place.call()
	resized.connect(place)


func _add_particles() -> void:
	var vp: Vector2 = Vector2(1920, 1080)
	# Ash, drifting down and sideways.
	var ash := CPUParticles2D.new()
	ash.position = Vector2(vp.x * 0.6, -20)
	ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ash.emission_rect_extents = Vector2(vp.x * 0.7, 10)
	ash.amount = 140
	ash.lifetime = 12.0
	ash.preprocess = 12.0
	ash.direction = Vector2(-0.4, 1)
	ash.spread = 15.0
	ash.gravity = Vector2(0, 6)
	ash.initial_velocity_min = 40.0
	ash.initial_velocity_max = 90.0
	ash.angular_velocity_min = -90
	ash.angular_velocity_max = 90
	ash.scale_amount_min = 1.2
	ash.scale_amount_max = 3.2
	ash.color = Color(0.75, 0.7, 0.68, 0.55)
	add_child(ash)
	# Embers rising from below.
	var embers := CPUParticles2D.new()
	embers.position = Vector2(vp.x * 0.5, vp.y + 10)
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(vp.x * 0.6, 10)
	embers.amount = 45
	embers.lifetime = 8.0
	embers.preprocess = 8.0
	embers.direction = Vector2(-0.2, -1)
	embers.spread = 25.0
	embers.gravity = Vector2.ZERO
	embers.initial_velocity_min = 50.0
	embers.initial_velocity_max = 110.0
	embers.scale_amount_min = 1.5
	embers.scale_amount_max = 3.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.5, 0.15, 0), Color(1, 0.5, 0.15, 0.95), Color(0.7, 0.15, 0.05, 0)])
	embers.color_ramp = ramp
	embers.material = preload("res://effects/game_feel.gd")._additive()
	add_child(embers)
	# Mist banks low over the mountains.
	for i in 5:
		var mist := Sprite2D.new()
		mist.texture = FlickerLight.soft_texture()
		mist.modulate = Color(0.55, 0.2, 0.16, 0.16)
		mist.scale = Vector2(randf_range(5.0, 8.0), randf_range(0.6, 1.0))
		mist.position = Vector2(randf_range(0, vp.x), vp.y * randf_range(0.62, 0.85))
		add_child(mist)
		var drift := mist.create_tween().set_loops()
		var dx: float = randf_range(120, 260) * (1 if i % 2 == 0 else -1)
		drift.tween_property(mist, "position:x", mist.position.x + dx, randf_range(14, 22)).set_trans(Tween.TRANS_SINE)
		drift.tween_property(mist, "position:x", mist.position.x, randf_range(14, 22)).set_trans(Tween.TRANS_SINE)
