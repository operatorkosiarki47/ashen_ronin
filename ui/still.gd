class_name Still
extends Control
## A DRAWING THAT RARELY CHANGES, painted once and shown as a picture. The
## fight's frames, niches and thorns are hundreds of little strokes: sending
## them all again every frame was most of the processor's drawing work.
##   var s := Still.new(box, func(ci): ...draw on ci...)
##   s.show_if(key)      # paints it again only when `key` is a new one

const SHADER: String = "res://ui/still.gdshader"

static var _mat: ShaderMaterial = null

var box: Rect2             # everything the painter draws lies in here
var painter: Callable
var key: Variant = null
var painted: int = 0       # (tests)
var _canvas: SubViewport
var _art: Node2D
var _was: Transform2D
var _at: Rect2             # where the picture goes


func _init(area: Rect2, paint: Callable) -> void:
	box = area
	painter = paint
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER)
	material = _mat
	_canvas = SubViewport.new()
	_canvas.transparent_bg = true
	_canvas.disable_3d = true
	_canvas.gui_disable_input = true
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_art = Node2D.new()
	_art.draw.connect(func(): painter.call(_art))
	_canvas.add_child(_art)
	add_child(_canvas)


func show_if(new_key: Variant) -> void:
	if key != new_key:
		key = new_key
		repaint()


func set_box(area: Rect2) -> void:
	if area != box:
		box = area
		repaint()


func repaint() -> void:
	painted += 1
	if _canvas == null:
		queue_redraw()
		return
	# As many pixels as it covers on the screen, and exactly on them: sharp.
	var to_screen: Transform2D = get_viewport().get_final_transform() * get_global_transform_with_canvas()
	_was = to_screen
	var k: Vector2 = to_screen.get_scale().max(Vector2(0.05, 0.05))
	var corner: Vector2 = (to_screen * box.position).floor()
	var size_px := Vector2i((box.size * k).ceil()) + Vector2i.ONE
	_canvas.size = size_px
	_at = Rect2((corner - to_screen.origin) / k, Vector2(size_px) / k)
	_art.transform = Transform2D(0.0, k, 0.0, to_screen.origin - corner)
	_art.queue_redraw()
	_canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


func _process(_delta: float) -> void:
	if _canvas != null and is_visible_in_tree():
		var now: Transform2D = get_viewport().get_final_transform() * get_global_transform_with_canvas()
		if now != _was:   # the window or the layout changed
			repaint()


func _draw() -> void:
	if _canvas == null:
		painter.call(self)
	else:
		draw_texture_rect(_canvas.get_texture(), _at, false)
