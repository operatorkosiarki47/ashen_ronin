class_name Bar
extends ColorRect
## A bar (health, stance...). Two looks:
##   plain  - this dark rectangle with a coloured fill (over the hero's head)
##   ornate - `dress()` it: old blood (ui/bar.gdshader) in a chipped iron
##            reliquary. What was just lost turns to ash and crumbles away,
##            so you SEE how hard a hit was.

@export var fill_color: Color = Color(0.3, 0.85, 0.35)

const Gothic = preload("res://ui/gothic.gd")

var _fill: ColorRect
var _art: ColorRect = null        # the blood (ornate bars)
var _frame: Control = null
var _mat: ShaderMaterial
var ratio: float = 1.0
var centred: bool = false
var low: float = -1.0             # pulses below this (or above it, for a stance bar)
var frame_style: String = ""      # "hero", "boss", "stance"
var _trail: float = 1.0
var _hold: float = 0.0            # the lost part waits this long before it crumbles
var _flash: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill = ColorRect.new()
	_fill.color = fill_color
	_fill.size = size
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fill)
	set_process(_art != null)


## Make it ornate. style: "hero" | "boss" | "stance".
func dress(style: String, deep: Color, bright: Color, pulse_at: float) -> void:
	frame_style = style
	low = pulse_at
	centred = style == "stance"
	color = Color(0, 0, 0, 0)
	_fill.color = Color(0, 0, 0, 0)
	_art = ColorRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://ui/bar.gdshader")
	_mat.set_shader_parameter("deep", deep)
	_mat.set_shader_parameter("bright", bright)
	_mat.set_shader_parameter("centred", 1.0 if centred else 0.0)
	_art.material = _mat
	add_child(_art)
	_frame = Control.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.draw.connect(_draw_frame)
	_frame.resized.connect(_frame.queue_redraw)
	add_child(_frame)
	set_process(true)


## 0.0 = empty, 1.0 = full.
func set_ratio(new_ratio: float) -> void:
	new_ratio = clampf(new_ratio, 0.0, 1.0)
	if new_ratio < ratio - 0.001:
		_hold = 0.45
		_flash = 1.0
	elif new_ratio > ratio + 0.02 and centred:
		_flash = 0.7
	ratio = new_ratio
	# (Height too: bars inside screen layouts get their final size a bit later.)
	_fill.size = Vector2(size.x * ratio, size.y)


func _process(delta: float) -> void:
	_hold -= delta
	if _trail < ratio:
		_trail = ratio
	elif _hold <= 0.0:
		_trail = move_toward(_trail, ratio, delta * maxf(0.25, (_trail - ratio) * 4.0))
	_flash = maxf(_flash - delta * 6.0, 0.0)
	var alarm: float = 0.0
	if low >= 0.0:
		alarm = clampf((ratio - low) / maxf(1.0 - low, 0.01), 0.0, 1.0) if centred else clampf((low - ratio) / maxf(low, 0.01) + 0.35, 0.0, 1.0) * float(ratio < low)
	_mat.set_shader_parameter("px", size)
	_mat.set_shader_parameter("ratio", ratio)
	_mat.set_shader_parameter("trail", _trail)
	_mat.set_shader_parameter("flash", _flash if not centred else _flash * 0.4)
	_mat.set_shader_parameter("pulse", alarm)


## An edge of beaten iron from `a` to `b`: chipped, thicker here and there.
func _iron(a: Vector2, b: Vector2, out: Vector2, thick: float, seed_: float, lit: float) -> void:
	var n: int = maxi(4, int(a.distance_to(b) / 11.0))
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		inner.append(p)
		outer.append(p + out * thick * (0.62 + 0.55 * Gothic._h(i * 1.9 + seed_)))
	for i in n:
		_frame.draw_colored_polygon(PackedVector2Array([inner[i], inner[i + 1], outer[i + 1] + out * 1.4, outer[i] + out * 1.4]), Color(Gothic.SOOT, 0.92))
		_frame.draw_colored_polygon(PackedVector2Array([inner[i], inner[i + 1], outer[i + 1], outer[i]]), Gothic.IRON.darkened(0.25 * Gothic._h(i + seed_) + 0.25 * (1.0 - lit)))
		var edge := Gothic.TARNISH if lit > 0.5 else Gothic.TARNISH.darkened(0.45)
		_frame.draw_line(outer[i], outer[i + 1], Color(edge, 0.45 + 0.5 * Gothic._h(i * 2.7 + seed_)), 1.0, true)


func _spike(foot: Vector2, dir: Vector2, length: float, wide: float, color: Color) -> void:
	var s := dir.orthogonal() * wide
	_frame.draw_colored_polygon(PackedVector2Array([foot + s * 1.5, foot + dir * (length + 2.0), foot - s * 1.5]), Color(Gothic.SOOT, 0.9))
	_frame.draw_colored_polygon(PackedVector2Array([foot + s, foot + dir * length, foot - s]), color)


func _draw_frame() -> void:
	var w: float = size.x
	var h: float = size.y
	var f: Control = _frame
	if frame_style == "stance":
		Gothic.hairline(f, Vector2(-14, h + 2), Vector2(w + 14, h + 2), Color(Gothic.TARNISH, 0.75), 1.1)
		_spike(Vector2(w * 0.5, h + 1), Vector2.DOWN, 8.0, 2.6, Gothic.TARNISH)
		_spike(Vector2(w * 0.5, 0), Vector2.UP, 3.0, 2.6, Gothic.TARNISH)
		return
	_iron(Vector2(0, h), Vector2(w, h), Vector2.DOWN, 2.6, 5.0, 0.0)
	_iron(Vector2(0, 0), Vector2(w, 0), Vector2.UP, 2.4, 1.0, 1.0)
	# Claws of iron hold the glass at the quarters.
	for k in [0.25, 0.5, 0.75]:
		_spike(Vector2(w * k, -2), Vector2.DOWN, h * 0.55, 2.0, Gothic.IRON.lightened(0.12))
		_spike(Vector2(w * k, h + 1), Vector2.DOWN, 4.0, 1.8, Gothic.TARNISH.darkened(0.3))
	if frame_style == "hero":
		# The far end: a broken lance, and a bramble growing under it.
		_spike(Vector2(w - 1, h * 0.5), Vector2.RIGHT, 30.0, h * 0.5 + 2.0, Gothic.IRON)
		f.draw_line(Vector2(w, -1.5), Vector2(w + 28, h * 0.5), Gothic.TARNISH, 1.1, true)
		_spike(Vector2(w + 3, -1), Vector2(0.45, -0.9), 9.0, 2.2, Gothic.TARNISH.darkened(0.15))
		_spike(Vector2(w + 3, h + 1), Vector2(0.45, 0.9), 9.0, 2.2, Gothic.TARNISH.darkened(0.35))
		return
	# "boss": a spear at both ends, barbed.
	for s in [-1.0, 1.0]:
		var x: float = 0.0 if s < 0.0 else w
		_spike(Vector2(x - s, h * 0.5), Vector2(s, 0), 40.0, h * 0.5 + 3.0, Gothic.IRON)
		f.draw_line(Vector2(x, -2), Vector2(x + s * 38, h * 0.5), Gothic.TARNISH, 1.1, true)
		_spike(Vector2(x + s * 4, -1), Vector2(s * 0.5, -0.86), 13.0, 2.6, Gothic.TARNISH.darkened(0.12))
		_spike(Vector2(x + s * 4, h + 1), Vector2(s * 0.5, 0.86), 13.0, 2.6, Gothic.TARNISH.darkened(0.35))
		_spike(Vector2(x + s * 15, 1), Vector2(s * 0.5, -0.86), 7.0, 1.8, Gothic.TARNISH.darkened(0.2))
