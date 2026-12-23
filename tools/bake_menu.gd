extends SceneTree
## Paints the menu's pictures ahead of time: tools/bake_menu.sh -> art/menu_gallery.res

func _initialize() -> void:
	_go()


func _go() -> void:
	await process_frame
	var gallery: GDScript = load("res://ui/menu_gallery.gd")
	gallery.painting = true
	root.add_child(load("res://ui/main_menu.tscn").instantiate())
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var out: Dictionary = {}
	for called in gallery.painted:
		var from = gallery.painted[called]
		var img: Image = from.get_texture().get_image() if from is SubViewport else from.get_image()
		img.convert(Image.FORMAT_RGBA8)
		if not img.has_mipmaps() and not called.begins_with("depth"):
			img.generate_mipmaps()
		var t := PortableCompressedTexture2D.new()
		t.keep_compressed_buffer = true
		t.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
		out[called] = t
		print("  %-14s %s" % [called, img.get_size()])
	var file := Resource.new()
	file.set_meta("pictures", out)
	print("saved: ", error_string(ResourceSaver.save(file, gallery.FILE, ResourceSaver.FLAG_COMPRESS)))
	quit()
