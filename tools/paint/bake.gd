extends SceneTree
## Paints the figures and saves them: tools/bake_figures.sh hero warden ...
## Needs a (small) window: shaders do the painting.
## PREVIEW_DIR set: also saves <who>_sheet.png, the whole figure put together.

const FigureSkin = preload("res://effects/figure_skin.gd")
const PER_UNIT := 4.0       # pixels kept per game unit
const FINE := 2             # painted this many times larger, then shrunk
const MARGIN := 3.0


func _initialize() -> void:
	_go()


func _go() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute("res://art")
	for who in OS.get_environment("FIGURES").split(" ", false):
		var recipe = load("res://tools/figures/%s.gd" % who)
		if recipe == null or not recipe.can_instantiate():
			printerr("no recipe: ", who)
			continue
		var figure = recipe.new()
		figure.paint()
		var skin: Resource = FigureSkin.new()
		skin.keep = figure.keep
		var sheet: Array = []
		for pic in figure.pictures:
			var done: Dictionary = await _bake(pic, figure.size if (pic.parent as String).begins_with("Visual") else 1.0)
			if done.is_empty():
				printerr(who, ": nothing painted in ", pic.name)
				continue
			sheet.append([done.image, done.area, pic])
			done.erase("image")
			done.erase("area")
			skin.parts.append(done)
		var err: int = ResourceSaver.save(skin, "res://art/%s.res" % who, ResourceSaver.FLAG_COMPRESS)
		print("baked ", who, ": ", skin.parts.size(), " parts", "" if err == OK else "  SAVE FAILED")
		_sheet(who, sheet, figure)
	quit()


func _bake(pic: Dictionary, size: float) -> Dictionary:
	if pic.shapes.is_empty():
		return {}
	var area := Rect2(pic.shapes[0].points[0], Vector2.ZERO)
	for s in pic.shapes:
		if s.look.get("cut", false):
			continue
		for p in s.points:
			area = area.expand(p)
	area = area.grow(MARGIN)
	var px: float = PER_UNIT * FINE
	var canvas := SubViewport.new()
	canvas.size = Vector2i((area.size * px).ceil())
	canvas.transparent_bg = true
	canvas.disable_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(canvas)
	canvas.canvas_transform = Transform2D(0.0, Vector2(px, px), 0.0, -area.position * px)
	var mats: Array = []
	var wipe := ColorRect.new()      # (the copied background would come back opaque)
	wipe.position = area.position - Vector2(9, 9)
	wipe.size = area.size + Vector2(18, 18)
	var clear := ShaderMaterial.new()
	clear.shader = Shader.new()
	clear.shader.code = "shader_type canvas_item; render_mode unshaded, blend_disabled; void fragment() { COLOR = vec4(0.0, 0.0, 0.0, 1.0); }"
	wipe.material = clear
	canvas.add_child(wipe)
	for s in pic.shapes:
		if s.points.size() < 3:
			continue
		var copy := BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		canvas.add_child(copy)
		var box := Rect2(s.points[0], Vector2.ZERO)
		for p in s.points:
			box = box.expand(p)
		var m := ShaderMaterial.new()
		m.shader = load("res://tools/paint/shape.gdshader")
		for key in s.look:
			m.set_shader_parameter(key, s.look[key])
		var list: PackedVector2Array = s.points
		if list.size() > 240:
			var thin := PackedVector2Array()
			for k in 240:
				thin.append(list[k * list.size() / 240])
			list = thin
		var count: int = list.size()
		list = list.duplicate()
		list.resize(240)
		m.set_shader_parameter("pts", list)
		m.set_shader_parameter("count", count)
		m.set_shader_parameter("box", Vector4(box.position.x, box.position.y, maxf(box.size.x, 0.01), maxf(box.size.y, 0.01)))
		m.set_shader_parameter("unit_px", px)
		var pane := ColorRect.new()
		var outer: Rect2 = box.grow(5.0)
		pane.position = outer.position
		pane.size = outer.size
		pane.material = m
		canvas.add_child(pane)
		mats.append(m)
	var raw: Array = []
	for kind in 3:
		for m in mats:
			m.set_shader_parameter("pass_kind", kind)
		raw.append(await _shot(canvas))
	canvas.queue_free()
	# Put the coverage back into both pictures (and undo the multiplication).
	var shots: Array = []
	for kind in 2:
		var join := SubViewport.new()
		join.size = raw[0].get_size()
		join.transparent_bg = true
		join.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(join)
		var pane := ColorRect.new()
		pane.size = Vector2(join.size)
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = "shader_type canvas_item; render_mode unshaded, blend_disabled; uniform sampler2D paint : filter_nearest; uniform sampler2D cover : filter_nearest; void fragment() { float a = texture(cover, UV).r; COLOR = vec4(texture(paint, UV).rgb / max(a, 0.004), a); }"
		m.set_shader_parameter("paint", ImageTexture.create_from_image(raw[kind]))
		m.set_shader_parameter("cover", ImageTexture.create_from_image(raw[2]))
		pane.material = m
		join.add_child(pane)
		var img: Image = await _shot(join)
		join.queue_free()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		img.resize(maxi(img.get_width() / FINE, 4), maxi(img.get_height() / FINE, 4), Image.INTERPOLATE_BILINEAR)
		shots.append(img)
	# The outline of what was painted: the node's polygon.
	var map := BitMap.new()
	map.create_from_image_alpha(shots[0], 0.05)
	map.grow_mask(2, Rect2i(Vector2i.ZERO, map.get_size()))
	var islands: Array = map.opaque_to_polygons(Rect2i(Vector2i.ZERO, map.get_size()), 1.6)
	if islands.is_empty():
		return {}
	var outline: PackedVector2Array = islands[0]
	if islands.size() > 1:
		var every := PackedVector2Array()
		for isle in islands:
			every.append_array(isle)
		outline = Geometry2D.convex_hull(every)
		outline.remove_at(outline.size() - 1)
	var scale := Vector2(shots[0].get_size()) / Vector2(area.size * PER_UNIT)
	var polygon := PackedVector2Array()
	for p in outline:
		polygon.append((p / scale / PER_UNIT + area.position - pic.at) * size)
	return {"parent": pic.parent, "name": pic.name, "at": pic.at * size, "polygon": polygon, "uv": outline,
		"color": _texture(shots[0]), "normal": _texture(shots[1]), "image": shots[0], "area": area}


func _shot(from: SubViewport) -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return from.get_texture().get_image()


func _texture(img: Image) -> Texture2D:
	var copy: Image = img.duplicate()
	copy.generate_mipmaps()
	var t := PortableCompressedTexture2D.new()
	t.keep_compressed_buffer = true
	t.create_from_image(copy, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	return t


## The whole figure on a grey card (aimed parts laid out where the aim rests).
func _sheet(who: String, sheet: Array, figure) -> void:
	var dir: String = OS.get_environment("PREVIEW_DIR")
	if dir == "" or sheet.is_empty():
		return
	var aim: Vector2 = figure.AIM if "AIM" in figure else Vector2(0, -30)
	var all := Rect2(0, 0, 1, 1)
	for s in sheet:
		var r: Rect2 = s[1]
		if not (s[2].parent as String).begins_with("Visual"):
			r.position += aim
		s.append(r)
		all = all.merge(r)
	all = all.grow(8.0)
	var card := Image.create(int(all.size.x * PER_UNIT), int(all.size.y * PER_UNIT), false, Image.FORMAT_RGBA8)
	card.fill(Color("35353a"))
	for s in sheet:
		card.blend_rect(s[0], Rect2i(Vector2i.ZERO, s[0].get_size()), Vector2i((s[3].position - all.position) * PER_UNIT))
	card.save_png("%s/%s_sheet.png" % [dir, who])
