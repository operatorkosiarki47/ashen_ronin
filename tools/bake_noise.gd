extends SceneTree
## The noise pictures the shaders read, worked out ahead of time (it takes the
## game a moment to make them). Run after changing one of the recipes:
##   godot --headless --path . -s res://tools/bake_noise.gd

func _initialize() -> void:
	var noise: GDScript = load("res://effects/paint_noise.gd")
	var menu: GDScript = load("res://ui/menu_backdrop.gd")
	for job in [["grain", noise.grain_recipe()], ["cracks", noise.cracks_recipe()], ["menu", menu.noise_recipe()]]:
		var path: String = "res://art/noise_%s.res" % job[0]
		var err: int = ResourceSaver.save(noise.picture(job[1]), path, ResourceSaver.FLAG_COMPRESS)
		print(path, "  ", "ok" if err == OK else "FAILED %d" % err)
	quit()
