class_name LightMap
extends SubViewport
## ALL THE ARENA'S LIGHTS IN ONE SMALL PICTURE, mixed anew every frame: a white
## sheet over the whole place, seen by nobody but this little canvas, lit by the
## real lights with their real shadows and flicker. The floor, the props and the
## fighters read their light from it (effects/light_map.gdshaderinc) instead of
## adding up every torch for every pixel: the lights used to cost half of all
## the graphics card did.
##   - big painted things: `LightMap.wear(material)`, and light_mask = 0
##   - everything else is still lit by the lights themselves

const SHRINK: float = 8.0         # one of its pixels = this many of the world's
const KEPT: float = 0.4           # (the same number as in the shader)
const LIGHTS: int = 4             # the light layer of the sheet
const SHEET: int = 1 << 9         # the drawing layer only this canvas sees

static var _worn: Array = []      # everyone who reads it (weak)
static var _now: LightMap = null

var decor: Node2D
var area: Rect2
var _dark := Color(0, 0, 0, 0)
var _sheet: RID


func _init(of: Node2D, over: Rect2) -> void:
	name = "LightMap"
	decor = of
	area = over


func _ready() -> void:
	var main: Viewport = decor.get_viewport()
	world_2d = main.world_2d
	size = Vector2i((area.size / SHRINK).ceil())
	area.size = Vector2(size) * SHRINK
	canvas_transform = Transform2D(0.0, Vector2.ONE / SHRINK, 0.0, -area.position / SHRINK)
	disable_3d = true
	gui_disable_input = true
	canvas_cull_mask = SHEET
	main.canvas_cull_mask &= ~SHEET
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# (drawn straight onto the canvas: as a child of a node the main picture
	# shows, it would be left out together with that node)
	_sheet = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_sheet, world_2d.canvas)
	RenderingServer.canvas_item_set_light_mask(_sheet, LIGHTS)
	RenderingServer.canvas_item_set_visibility_layer(_sheet, SHEET)
	RenderingServer.canvas_item_add_rect(_sheet, area, Color(KEPT, KEPT, KEPT))
	_now = self
	_worn = _worn.filter(func(w): return w.get_ref() != null)
	for w in _worn:
		_tell(w.get_ref())


func _exit_tree() -> void:
	RenderingServer.free_rid(_sheet)
	if _now == self:
		_now = null
		for w in _worn:
			if w.get_ref() != null:
				w.get_ref().set_shader_parameter("light_area", Vector4.ZERO)


func _process(_delta: float) -> void:
	if decor._modulate.color != _dark:
		_dark = decor._modulate.color
		for w in _worn:
			var m: ShaderMaterial = w.get_ref()
			if m != null:
				m.set_shader_parameter("light_dark", Vector3(_dark.r, _dark.g, _dark.b))


## This material reads its light here (now, and in every arena to come).
static func wear(m: ShaderMaterial) -> ShaderMaterial:
	_worn.append(weakref(m))
	if _now != null:
		_now._tell(m)
	return m


func _tell(m: ShaderMaterial) -> void:
	if m == null:
		return
	var c: Color = decor._modulate.color
	m.set_shader_parameter("light_map", get_texture())
	m.set_shader_parameter("light_area", Vector4(area.position.x, area.position.y, 1.0 / area.size.x, 1.0 / area.size.y))
	m.set_shader_parameter("light_dark", Vector3(c.r, c.g, c.b))
