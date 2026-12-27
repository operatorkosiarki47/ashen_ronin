class_name Bloom
extends CanvasLayer
## A SOFT GLOW around whatever is really bright (blades, embers, signals): the
## finished picture, shrunk to a stamp, its bright parts kept and blurred, laid
## over the next frame. Costs almost nothing; the engine's own glow was one of
## the dearest things on screen (and on OpenGL it ate the dark tones).


func _init() -> void:
	name = "Glow"
	layer = 90


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var bright := _stamp(Vector2i(320, 180), get_viewport().get_texture(), true)
	var soft := _stamp(Vector2i(120, 68), bright.get_texture(), false)
	var wide := _stamp(Vector2i(48, 27), soft.get_texture(), false)
	add_child(wide)      # (the innermost is painted first)
	wide.add_child(soft)
	soft.add_child(bright)
	var over := ColorRect.new()
	over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://effects/bloom_over.gdshader")
	m.set_shader_parameter("near_tex", bright.get_texture())
	m.set_shader_parameter("soft_tex", soft.get_texture())
	m.set_shader_parameter("wide_tex", wide.get_texture())
	over.material = m
	add_child(over)
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null:
		var fit := func(level: int):
			visible = level > 0
			for v in [bright, soft, wide]:
				v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if level > 0 else SubViewport.UPDATE_DISABLED
		settings.graphics_changed.connect(fit)
		fit.call(settings.level)


func _stamp(px: Vector2i, of: Texture2D, first: bool) -> SubViewport:
	var v := SubViewport.new()
	v.size = px
	v.disable_3d = true
	v.gui_disable_input = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := TextureRect.new()
	r.texture = of
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = Vector2(px)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := ShaderMaterial.new()
	m.shader = load("res://effects/bloom_shrink.gdshader")
	m.set_shader_parameter("first", first)
	m.set_shader_parameter("step_uv", Vector2.ONE / Vector2(px))
	r.material = m
	v.add_child(r)
	return v
