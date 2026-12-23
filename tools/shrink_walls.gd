extends SceneTree
## The wall pieces are huge and never seen close up: keep them at half size
## (run after baking props_walls / props_walls2).
##   godot --headless --path . -s res://tools/shrink_walls.gd

func _initialize() -> void:
	for file in ["props_walls", "props_walls2"]:
		var path: String = "res://art/%s.res" % file
		var res: Resource = load(path)
		if res.has_meta("half"):
			continue
		for p in res.parts:
			for key in ["color", "normal"]:
				var img: Image = p[key].get_image()
				img.clear_mipmaps()
				img.resize(maxi(1, img.get_width() / 2), maxi(1, img.get_height() / 2), Image.INTERPOLATE_LANCZOS)
				img.generate_mipmaps()
				var t := PortableCompressedTexture2D.new()
				t.keep_compressed_buffer = true
				t.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
				p[key] = t
			var uv := PackedVector2Array()
			for q in p.uv:
				uv.append(q * 0.5)
			p.uv = uv
		res.set_meta("half", true)
		print(file, " ", ResourceSaver.save(res, path, ResourceSaver.FLAG_COMPRESS))
	quit()
