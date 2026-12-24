extends RefCounted
## NOISE PICTURES shared by the arena shaders. Reading them is far cheaper for
## the graphics card than working the noise out again for every pixel. They are
## kept ready made in art/noise_*.res: after changing a recipe here (or
## noise_recipe in ui/menu_backdrop.gd) run tools/bake_noise.gd.
##   grain()  - soft clouds in five sizes (stains, moss, smoke, flames)
##   cracks() - a net of broken plates (black along the cracks)

static var _grain: Texture2D = null
static var _cracks: Texture2D = null


static func grain() -> Texture2D:
	if _grain == null:
		_grain = kept("grain", grain_recipe)
	return _grain


static func grain_recipe() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 11
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.011
	n.fractal_octaves = 5
	n.fractal_gain = 0.55
	return n


static func cracks() -> Texture2D:
	if _cracks == null:
		_cracks = kept("cracks", cracks_recipe)
	return _cracks


static func cracks_recipe() -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = 5
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.frequency = 0.016
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 14.0
	n.domain_warp_frequency = 0.03
	return n


## The ready made picture (worked out on the spot if its file is missing).
static func kept(called: String, recipe: Callable) -> Texture2D:
	if DisplayServer.get_name() == "headless":   # (nobody is looking)
		return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_L8))
	var path: String = "res://art/noise_%s.res" % called
	if ResourceLoader.exists(path):
		return ImageTexture.create_from_image(load(path))
	return ImageTexture.create_from_image(picture(recipe.call()))


static func picture(n: FastNoiseLite) -> Image:
	var img: Image = n.get_seamless_image(512, 512, false, false, 0.12, true)
	img.generate_mipmaps()
	return img


## A material with one of our shaders and the noise pictures plugged in.
static func material(path: String, values: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("grain_tex", grain())
	m.set_shader_parameter("crack_tex", cracks())
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m
