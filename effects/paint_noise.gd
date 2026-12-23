extends RefCounted
## NOISE PICTURES shared by the arena shaders: made once in code when the first
## arena loads. Reading them is far cheaper for the graphics card than working
## the noise out again for every pixel.
##   grain()  - soft clouds in five sizes (stains, moss, smoke, flames)
##   cracks() - a net of broken plates (black along the cracks)

static var _grain: Texture2D = null
static var _cracks: Texture2D = null


static func grain() -> Texture2D:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.seed = 11
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.011
		n.fractal_octaves = 5
		n.fractal_gain = 0.55
		_grain = _picture(n)
	return _grain


static func cracks() -> Texture2D:
	if _cracks == null:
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
		_cracks = _picture(n)
	return _cracks


static func _picture(n: FastNoiseLite) -> Texture2D:
	if DisplayServer.get_name() == "headless":   # (nobody is looking)
		return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_L8))
	var img: Image = n.get_seamless_image(512, 512, false, false, 0.12, true)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## A material with one of our shaders and the noise pictures plugged in.
static func material(path: String, values: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("grain_tex", grain())
	m.set_shader_parameter("crack_tex", cracks())
	for key in values:
		m.set_shader_parameter(key, values[key])
	return m
