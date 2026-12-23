class_name GameFeel
extends RefCounted
## Small effects that make combat FEEL good ("juice").
## "static" functions can be used from anywhere: GameFeel.hitstop(self)

## Tests switch this off so slow-motion doesn't mess up their timing.
static var hitstop_enabled: bool = true
## Comfort settings (effects/settings.gd): screen shake and flash strength.
static var shake_scale: float = 1.0
static var flash_scale: float = 1.0


## HITSTOP: freeze the game for a split second at an important moment.
## Almost every action game does this. You barely notice it consciously,
## but hits and deflects feel MUCH heavier with it.
static func hitstop(node: Node, duration: float = 0.08, slow: float = 0.05) -> void:
	if not hitstop_enabled:
		return
	Engine.time_scale = slow
	# The last "true" means: this timer ignores the slow-motion we just set.
	await node.get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


## A burst of thin hot needles that shoot out and die to dull orange. A dull
## colour (smoke, ash) makes a puff of ash instead.
static func spark(parent: Node, where: Vector2, color: Color, size: float = 26.0) -> void:
	if color.get_luminance() < 0.55 and color.s < 0.6:
		ash_puff(parent, where, color, size)
		return
	color = _not_red(color)
	var star := Polygon2D.new()
	var points := PackedVector2Array()
	var rays: int = 15
	for i in rays:
		var a: float = (i + randf_range(-0.35, 0.35)) * TAU / rays
		var long: float = size * (randf_range(1.2, 1.9) if i % 4 == 0 else randf_range(0.35, 1.0))
		points.append(Vector2.from_angle(a) * long)
		points.append(Vector2.from_angle((i + 0.5) * TAU / rays) * size * 0.07)
	star.polygon = points
	star.color = Color.WHITE
	star.z_index = 50
	star.material = _additive()
	parent.add_child(star)
	star.global_position = where
	star.scale = Vector2.ONE * 0.35
	star.rotation = randf() * TAU
	var tween := star.create_tween().set_parallel(true)
	tween.tween_property(star, "scale", Vector2.ONE * 1.35, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(star, "modulate", Color(color.lerp(EMBER_DULL, 0.6), 0.0), 0.2).from(color.lerp(Color.WHITE, 0.55))
	tween.chain().tween_callback(star.queue_free)
	# A small hot heart and one long flare across it; the floor lights up.
	var core := Sprite2D.new()
	core.texture = FlickerLight.soft_texture()
	core.material = _additive()
	core.modulate = Color(color.lightened(0.2), 0.8)
	core.z_index = 51
	parent.add_child(core)
	core.global_position = where
	var ct := core.create_tween().set_parallel(true)
	ct.tween_property(core, "scale", Vector2.ONE * size / 170.0, 0.2).from(Vector2.ONE * size / 300.0).set_ease(Tween.EASE_OUT)
	ct.tween_property(core, "modulate:a", 0.0, 0.2)
	ct.chain().tween_callback(core.queue_free)
	var flare := Polygon2D.new()
	var w: float = size * 0.055
	flare.polygon = PackedVector2Array([Vector2(-size * 2.4, 0), Vector2(0, -w), Vector2(size * 2.4, 0), Vector2(0, w)])
	flare.color = Color.WHITE.lerp(color, 0.35)
	flare.material = _additive()
	flare.z_index = 52
	parent.add_child(flare)
	flare.global_position = where
	flare.rotation = randf_range(-0.12, 0.12)
	var ft := flare.create_tween().set_parallel(true)
	ft.tween_property(flare, "scale:x", 0.05, 0.2).set_ease(Tween.EASE_IN)
	ft.tween_property(flare, "modulate:a", 0.0, 0.2)
	ft.chain().tween_callback(flare.queue_free)
	flash_light(parent, where, color, size * 9.0, 1.2, 0.2)


## Bright red means "cannot be blocked": sparks never use it, they turn to embers.
static func _not_red(color: Color) -> Color:
	if color.r > 2.0 * maxf(color.g, color.b):
		return Color(0.88, 0.52, 0.3, color.a)
	return color


## What sparks and embers cool down to.
const EMBER_DULL := Color(0.62, 0.24, 0.08)


## A soft burst of ash: torn grey clouds that swell, drift up and thin out.
static func ash_puff(parent: Node, where: Vector2, color: Color, size: float = 40.0) -> void:
	var dull: Color = color.lerp(Color(0.46, 0.45, 0.44), 0.7)
	for i in 6:
		var puff := Sprite2D.new()
		puff.texture = puff_texture(i)
		puff.modulate = Color(dull.darkened(randf_range(0.0, 0.45)), 0.95)
		puff.material = unshaded()
		puff.z_index = 50
		parent.add_child(puff)
		var way := Vector2.from_angle(TAU * i / 6.0 + randf_range(-0.4, 0.4))
		puff.global_position = where + way * size * 0.2
		puff.rotation = randf() * TAU
		var big: float = size * randf_range(1.0, 1.7) / 48.0
		var life: float = randf_range(0.35, 0.65)
		var t := puff.create_tween().set_parallel(true)
		t.tween_property(puff, "scale", Vector2.ONE * big, life).from(Vector2.ONE * big * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(puff, "global_position", where + way * size * randf_range(0.5, 0.9) + Vector2(0, -size * 0.35), life).set_ease(Tween.EASE_OUT)
		t.tween_property(puff, "rotation", puff.rotation + randf_range(-0.8, 0.8), life)
		t.tween_property(puff, "modulate:a", 0.0, life).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(puff.queue_free)
	shreds(parent, where, Vector2.ZERO, dull, int(size * 0.2))


## A wave of dust that runs across the floor and falls apart: a slam.
## Squashed vertically (0.5) so it looks like it lies on the angled floor.
static func shockwave(parent: Node, where: Vector2, color: Color, radius: float = 120.0, squash: float = 0.5) -> void:
	var ring := Polygon2D.new()
	var h: float = radius * 1.12   # (SQUARE in slash.gdshader)
	var v: float = float(randi() % 37) * 10.0
	ring.polygon = PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	ring.uv = PackedVector2Array([Vector2(30, v), Vector2(31, v), Vector2(31, v + 1), Vector2(30, v + 1)])
	ring.texture = DeflectCue._blank()   # (without a texture a polygon has no UV)
	ring.color = color
	ring.z_index = -1
	ring.material = slash_material()
	parent.add_child(ring)
	ring.global_position = where
	ring.scale = Vector2(0.2, 0.1)

	var tween := ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(1.0, squash), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, 0.32).set_delay(0.1)
	tween.chain().tween_callback(ring.queue_free)


## The smear of a blow, shared by every hit area (effects/slash.gdshader).
static var _slash_mat: ShaderMaterial = null

static func slash_material() -> ShaderMaterial:
	if _slash_mat == null:
		_slash_mat = preload("res://effects/paint_noise.gd").material("res://effects/slash.gdshader")
	return _slash_mat


## Text that floats up and fades: "-10", "DEFLECT!", ...
static func floating_text(parent: Node, where: Vector2, text: String, color: Color, font_size: int = 18) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", preload("res://ui/menu_kit.gd").title_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 5)
	label.z_index = 100
	label.material = unshaded()
	parent.add_child(label)
	# Wide enough for the whole text, so long messages stay centered too.
	label.size = Vector2(maxf(220.0, label.get_minimum_size().x + 20.0), 30)
	label.global_position = where - label.size / 2.0
	# It lands with a little punch (big words punch harder).
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * (1.25 + 0.02 * maxf(font_size - 14, 0))
	label.create_tween().tween_property(label, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 45.0, 0.8) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)


# ======================= IMPACTS: the "weight" of a blow =======================
## A blow lands: a small white-hot FLASH at the point of contact, NEEDLES of
## light along the blow, sparks that spray, fall and die to dull orange, and
## the ash he is made of.
##   dir      - the way the blow travels (sparks fly that way); ZERO = all around
##   strength - 1 = a normal hit, 2 = a critical, 0.5 = a glancing touch
static func impact(parent: Node, where: Vector2, dir: Vector2, color: Color, strength: float = 1.0) -> void:
	color = _not_red(color)
	# 1) The flash: pops and vanishes in a tenth of a second.
	var flash := Sprite2D.new()
	flash.texture = FlickerLight.soft_texture()
	flash.modulate = Color(1.0, 0.96, 0.9, 0.85)
	flash.z_index = 60
	flash.material = _additive()
	parent.add_child(flash)
	flash.global_position = where
	var t := flash.create_tween().set_parallel(true)
	t.tween_property(flash, "scale", Vector2.ONE * 0.05 * strength, 0.11).from(Vector2.ONE * 0.22 * minf(strength, 2.0))
	t.tween_property(flash, "modulate", Color(color.r, color.g, color.b, 0.0), 0.11)
	t.chain().tween_callback(flash.queue_free)
	# 2) Needles: thin splinters of light shooting out, like the air splitting.
	var count: int = int(5 + 4 * strength)
	for i in count:
		var a: float = randf() * TAU if dir == Vector2.ZERO else dir.angle() + randf_range(-0.9, 0.9)
		var line := Polygon2D.new()
		var length: float = randf_range(26.0, 64.0) * strength
		var w: float = randf_range(0.5, 1.0) * minf(strength, 1.4)
		line.polygon = PackedVector2Array([Vector2.ZERO, Vector2(length * 0.7, -w), Vector2(length, 0), Vector2(length * 0.7, w)])
		line.color = Color.WHITE
		line.z_index = 59
		line.material = _additive()
		parent.add_child(line)
		line.global_position = where
		line.rotation = a
		var dist: float = randf_range(30.0, 74.0) * strength
		var lt := line.create_tween().set_parallel(true)
		lt.tween_property(line, "global_position", where + Vector2.from_angle(a) * dist, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		lt.tween_property(line, "scale:x", 0.1, 0.18).from(1.0)
		lt.tween_property(line, "modulate", Color(color.lerp(EMBER_DULL, 0.7), 0.0), 0.18).from(color.lerp(Color.WHITE, 0.5))
		lt.chain().tween_callback(line.queue_free)
	# 3) Sparks: hot slivers that spray out, fall, and go out.
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = int(10 + 12 * strength)
	sparks.lifetime = 0.6
	sparks.local_coords = false
	sparks.direction = Vector2.UP if dir == Vector2.ZERO else dir
	sparks.spread = 180.0 if dir == Vector2.ZERO else 50.0
	sparks.initial_velocity_min = 140.0 * strength
	sparks.initial_velocity_max = 560.0 * strength
	sparks.gravity = Vector2(0, 1000)
	sparks.damping_min = 80.0
	sparks.damping_max = 220.0
	sparks.scale_amount_min = 0.4
	sparks.scale_amount_max = 0.9
	sparks.particle_flag_align_y = true
	sparks.texture = _spark_texture()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.98, 0.94, 1), color.lightened(0.15), Color(EMBER_DULL.lerp(color, 0.2), 0.95), Color(0.24, 0.07, 0.03, 0.0)])
	sparks.color_ramp = ramp
	sparks.z_index = 58
	sparks.material = _additive()
	parent.add_child(sparks)
	sparks.global_position = where
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	# 4) Ash knocked loose, slower than everything else.
	shreds(parent, where, dir, Color(0.4, 0.39, 0.38), int(4 + 6 * strength))
	flash_light(parent, where, color.lerp(Color.WHITE, 0.2), 150.0 + 85.0 * strength, 0.8 + 0.45 * strength, 0.16)


## Flakes of ash and scraps of cloth: thrown up, then they drift and sink.
static func shreds(parent: Node, where: Vector2, dir: Vector2, color: Color, count: int, big: float = 1.0) -> void:
	if count < 1:
		return
	var bits := CPUParticles2D.new()
	bits.one_shot = true
	bits.explosiveness = 0.95
	bits.amount = count
	bits.lifetime = 1.1
	bits.local_coords = false
	bits.direction = Vector2(dir.x, dir.y - 0.5) if dir != Vector2.ZERO else Vector2.UP
	bits.spread = 60.0 if dir != Vector2.ZERO else 180.0
	bits.initial_velocity_min = 40.0
	bits.initial_velocity_max = 230.0
	bits.gravity = Vector2(0, 90)
	bits.damping_min = 120.0
	bits.damping_max = 260.0
	bits.angle_min = 0.0
	bits.angle_max = 360.0
	bits.angular_velocity_min = -260.0
	bits.angular_velocity_max = 260.0
	bits.scale_amount_min = 0.3 * big
	bits.scale_amount_max = 0.85 * big
	bits.texture = _shred_texture()
	bits.color = color
	bits.color_initial_ramp = _ash_tones()
	bits.color_ramp = _fade_out()
	bits.z_index = 56
	bits.material = unshaded()
	parent.add_child(bits)
	bits.global_position = where
	bits.emitting = true
	bits.finished.connect(bits.queue_free)


## BLOOD: old and nearly black. It sprays from the wound with scraps of cloth,
## and stains the floor for a long while.
const STAINS_MAX: int = 14

static func blood(parent: Node, where: Vector2, feet: Vector2, dir: Vector2, amount: float = 1.0) -> void:
	var drops := CPUParticles2D.new()
	drops.one_shot = true
	drops.explosiveness = 0.9
	drops.amount = int(14 * amount) + 5
	drops.lifetime = 0.6
	drops.local_coords = false
	drops.direction = dir if dir != Vector2.ZERO else Vector2.UP
	drops.spread = 36.0
	drops.initial_velocity_min = 90.0
	drops.initial_velocity_max = 420.0
	drops.gravity = Vector2(0, 1300)
	drops.scale_amount_min = 0.7
	drops.scale_amount_max = 1.9
	drops.particle_flag_align_y = true
	drops.texture = _spark_texture()
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(0.25, 0.045, 0.035, 1.0), Color(0.07, 0.026, 0.02, 0.95)])
	drops.color_ramp = ramp
	drops.z_index = 57
	drops.material = unshaded()
	parent.add_child(drops)
	drops.global_position = where
	drops.emitting = true
	drops.finished.connect(drops.queue_free)
	shreds(parent, where, dir, Color(0.2, 0.17, 0.165), int(3 + 3 * amount), 1.5)
	# The stain: splashes on the floor, thrown a little way along the blow.
	var stain := Node2D.new()
	stain.z_index = -4
	stain.add_to_group("blood_stain")
	var along: float = Vector2(dir.x, dir.y * 0.5).angle() if dir != Vector2.ZERO else 0.0
	for i in int(1 + 1.5 * amount):
		var blot := Sprite2D.new()
		blot.texture = _stain_texture(randi())
		var size: float = randf_range(20.0, 40.0) * lerpf(1.0, amount, 0.5) / 64.0
		blot.scale = Vector2(size * randf_range(1.0, 1.5), size * 0.55)
		blot.position = Vector2(dir.x, dir.y * 0.5) * randf_range(8.0, 52.0) + Vector2(randf_range(-10, 10), randf_range(-5, 5))
		blot.rotation = along * 0.5 + randf_range(-0.3, 0.3)
		blot.modulate = Color(0.1, 0.034, 0.028, randf_range(0.7, 0.92))
		stain.add_child(blot)
	parent.add_child(stain)
	stain.global_position = feet
	var old: Array[Node] = parent.get_tree().get_nodes_in_group("blood_stain") if parent.is_inside_tree() else ([] as Array[Node])
	if old.size() > STAINS_MAX:
		old[0].remove_from_group("blood_stain")
		old[0].queue_free()
	var st := stain.create_tween()
	st.tween_interval(14.0)
	st.tween_property(stain, "modulate:a", 0.0, 5.0)
	st.tween_callback(stain.queue_free)


## STEEL ON STEEL: a disc of light split by the blade, a ring snapping open
## around it and shards thrown to both sides of the blow (a deflect).
static var _clash_shader: Shader = null

static func clash(parent: Node, where: Vector2, dir: Vector2, color: Color, size: float = 1.0) -> void:
	if _clash_shader == null:
		_clash_shader = load("res://effects/clash.gdshader")
	var mat := ShaderMaterial.new()
	mat.shader = _clash_shader
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("seed", randf() * 40.0)
	var disc := Polygon2D.new()
	var h: float = 95.0 * size
	disc.polygon = PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	disc.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	disc.texture = DeflectCue._blank()
	disc.material = mat
	disc.z_index = 56
	parent.add_child(disc)
	disc.global_position = where
	disc.rotation = dir.angle() + randf_range(-0.25, 0.25)
	shreds(parent, where, Vector2.ZERO, Color(0.46, 0.45, 0.44), int(9 * size))
	var tween := disc.create_tween()
	tween.tween_method(func(v: float): mat.set_shader_parameter("age", v), 0.0, 1.0, 0.3)
	tween.tween_callback(disc.queue_free)


## The whole SCREEN reacts to a big blow: colors split apart for an
## instant (chromatic aberration), the picture flares and kicks inward.
## `hurt` > 0 also bleeds red into the edges (when YOU get hit).
static var screen_material: ShaderMaterial = null   # set by the arena (ArenaDecor)

static func screen_pulse(node: Node, amount: float, hurt: float = 0.0) -> void:
	amount *= flash_scale
	hurt *= flash_scale
	if screen_material == null or not is_instance_valid(node) or not node.is_inside_tree():
		return
	var tween := node.get_tree().create_tween().set_parallel(true)
	tween.set_ignore_time_scale(true)   # (hitstop slows time; the flash shouldn't)
	tween.tween_method(func(v): screen_material.set_shader_parameter("impact", v), amount, 0.0, 0.28).set_ease(Tween.EASE_OUT)
	if hurt > 0.0:
		tween.tween_method(func(v): screen_material.set_shader_parameter("hurt", v), hurt, 0.0, 0.55).set_ease(Tween.EASE_OUT)


## A GHOST of a whole fighter (his "Visual", a CanvasGroup): one flat shape in
## `tint`, brightest along its edge, fading out where it stands. Free to call
## every few frames.
static var _ghost_mats: Dictionary = {}
static var _ghost_shader: Shader = null

static func ghost_material(tint: Color) -> ShaderMaterial:
	var key: String = tint.to_html()
	if not _ghost_mats.has(key):
		var mat := ShaderMaterial.new()
		if _ghost_shader == null:
			_ghost_shader = Shader.new()
			_ghost_shader.code = "shader_type canvas_item;\nrender_mode unshaded;\nuniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;\nuniform vec4 tint : source_color;\nvarying vec4 fade;\nvoid vertex() { fade = COLOR; }\nvoid fragment() {\n\tfloat a = texture(screen_tex, SCREEN_UV).a;\n\tfloat edge = a * (1.0 - texture(screen_tex, SCREEN_UV + vec2(-0.7, -0.7) * 4.0 * SCREEN_PIXEL_SIZE).a);\n\tCOLOR = vec4(tint.rgb * (0.8 + 0.7 * edge), a * fade.a * (0.75 + 0.6 * edge));\n}\n"
		mat.shader = _ghost_shader
		mat.set_shader_parameter("tint", tint)
		_ghost_mats[key] = mat
	return _ghost_mats[key]


static func leave_ghost(figure: Node2D, parent: Node, where: Transform2D, tint: Color, strength: float = 0.5, time: float = 0.22) -> void:
	var ghost: Node2D = figure.duplicate(0)   # (0 = the drawing only, no scripts or signals)
	ghost.material = ghost_material(tint)
	for child in ghost.find_children("*", "CanvasItem", true, false):
		child.material = null
		if child is Light2D:
			child.queue_free()
	ghost.modulate = Color(1, 1, 1, strength)
	ghost.z_index = -1
	parent.add_child(ghost)
	ghost.global_transform = where
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, time)
	tween.tween_callback(ghost.queue_free)


## A sliver of light with a sharp head (sparks and flying drops).
static var _spark_tex: Texture2D = null

static func _spark_texture() -> Texture2D:
	if _spark_tex == null:
		var img := Image.create(5, 22, false, Image.FORMAT_RGBA8)
		for y in 22:
			var along: float = y / 21.0                            # 0 = tail, 1 = head
			var half: float = 1.5 * pow(along, 0.7) * smoothstep(1.02, 0.86, along) + 0.25
			for x in 5:
				img.set_pixel(x, y, Color(1, 1, 1, clampf((half - absf(x - 2.0) + 0.5) * (0.25 + 0.75 * along), 0.0, 1.0)))
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


static func _rough(seed_: int, frequency: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = frequency
	n.fractal_octaves = 4
	return n


## Clouds of ash with torn edges: 4 different ones, 48 pixels wide.
static var _puffs: Array[Texture2D] = []

static func puff_texture(which: int) -> Texture2D:
	if _puffs.is_empty():
		for k in 4:
			var n := _rough(20 + k, 0.055)
			var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
			for y in 48:
				for x in 48:
					var p := Vector2(x - 23.5, y - 23.5) / 23.5
					var g: float = n.get_noise_2d(x, y)
					var a: float = smoothstep(0.0, 0.75, 1.0 - p.length() * 1.05 + g * 1.0) * smoothstep(1.0, 0.8, p.length())
					var light: float = clampf(0.72 + g * 0.6 - p.y * 0.22, 0.0, 1.0)
					img.set_pixel(x, y, Color(light, light, light, a * 0.8))
			_puffs.append(ImageTexture.create_from_image(img))
	return _puffs[absi(which) % _puffs.size()]


## Splashes on the floor: a pool with fingers and drops. 4 different ones.
static var _stains: Array[Texture2D] = []

static func _stain_texture(which: int) -> Texture2D:
	if _stains.is_empty():
		for k in 4:
			var n := _rough(50 + k, 0.05)
			var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			for y in 64:
				for x in 64:
					var p := Vector2(x - 31.5, y - 31.5) / 31.5
					var ray := Vector2.from_angle(p.angle()) * 26.0
					var reach: float = 0.5 + 0.75 * n.get_noise_2d(ray.x + 90.0, ray.y)
					var a: float = smoothstep(0.05, -0.06, p.length() - reach)
					a = maxf(a, smoothstep(0.3, 0.38, n.get_noise_2d(x * 2.2, y * 2.2 + 200.0)) * smoothstep(1.0, 0.7, p.length()))
					a *= 0.78 + 0.5 * n.get_noise_2d(x, y + 400.0)
					img.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
			_stains.append(ImageTexture.create_from_image(img))
	return _stains[absi(which) % _stains.size()]


## One torn scrap.
static var _shred_tex: Texture2D = null

static func _shred_texture() -> Texture2D:
	if _shred_tex == null:
		var n := _rough(7, 0.13)
		var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 12:
				var p := Vector2((x - 5.5) / 5.5, (y - 5.5) / 3.4)
				img.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.1, 0.35, 0.95 - p.length() + n.get_noise_2d(x, y) * 1.3)))
		_shred_tex = ImageTexture.create_from_image(img)
	return _shred_tex


static var _tones: Gradient = null
static var _fade: Gradient = null

static func _ash_tones() -> Gradient:
	if _tones == null:
		_tones = Gradient.new()
		_tones.colors = PackedColorArray([Color(0.5, 0.5, 0.5), Color(1.5, 1.5, 1.5)])
	return _tones

static func _fade_out() -> Gradient:
	if _fade == null:
		_fade = Gradient.new()
		_fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		_fade.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
	return _fade


## Long hairs of light, blurred along x: what a blade leaves (motion_fx.gd).
static var _hair_tex: Texture2D = null

static func hair_texture() -> Texture2D:
	if _hair_tex == null:
		var n := _rough(3, 0.09)
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var turn := Vector2.from_angle(TAU * x / 64.0) * 5.0    # (so it repeats)
				var g: float = n.get_noise_3d(turn.x, turn.y, y * 3.2)
				img.set_pixel(x, y, Color(1, 1, 1, smoothstep(-0.32, 0.4, g)))
		img.generate_mipmaps()
		_hair_tex = ImageTexture.create_from_image(img)
	return _hair_tex


static func _circle(center: Vector2, r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		pts.append(center + Vector2.from_angle(TAU * i / n) * r)
	return pts


## Effects and warnings must stay bright in the dark arenas.
static var _unshaded: CanvasItemMaterial = null

## GLINT: a four-pointed star of light that pops and spins on a blade, the
## instant you can deflect it (red when you can't: dodge).
static func glint(parent: Node, where: Vector2, color: Color) -> void:
	var root := Node2D.new()
	root.z_index = 20
	root.material = unshaded()
	root.position = where
	parent.add_child(root)
	root.modulate = Color(3.0, 3.0, 3.0)   # brighter than white: it cuts through the arena's darkness
	var glow := Sprite2D.new()
	glow.texture = FlickerLight.soft_texture()
	glow.scale = Vector2.ONE * 0.2
	glow.modulate = Color(color, 0.27)
	glow.use_parent_material = true
	root.add_child(glow)
	for long_arm in [true, false]:
		var star := Polygon2D.new()
		var a: float = 24.0 if long_arm else 11.0
		var w: float = 0.9 if long_arm else 0.7
		star.polygon = PackedVector2Array([Vector2(0, -a), Vector2(w, -w), Vector2(a, 0), Vector2(w, w), Vector2(0, a), Vector2(-w, w), Vector2(-a, 0), Vector2(-w, -w)])
		star.color = Color(1, 1, 1) if long_arm else color
		star.rotation = 0.0 if long_arm else PI / 4.0
		star.use_parent_material = true
		root.add_child(star)
	root.scale = Vector2.ZERO
	var tween := root.create_tween()
	tween.set_parallel(true)
	tween.tween_property(root, "scale", Vector2.ONE * 1.25, 0.06).set_ease(Tween.EASE_OUT)
	tween.tween_property(root, "rotation", 0.8, 0.32)
	tween.chain().tween_property(root, "scale", Vector2.ZERO, 0.3).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(root.queue_free)


## WARM-UP: the first time the graphics card draws with a new shader it has
## to build it first, and that freezes the game for a moment (a stutter on the
## first dodge, for example). So while the arena loads, when nobody notices,
## draw everything special once, nearly invisible, and throw it away.
static func warm_up(parent: Node2D) -> void:
	var tri := PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(0, 4)])
	puff_texture(0)
	_stain_texture(0)
	_shred_texture()
	hair_texture()
	for mat in [ghost_material(Color(0.5, 0.85, 1.0)), unshaded(), slash_material(), _additive()]:
		var dot := Polygon2D.new()
		dot.polygon = tri
		dot.material = mat
		dot.self_modulate = Color(1, 1, 1, 0.02)
		parent.add_child(dot)
		parent.get_tree().create_timer(0.3).timeout.connect(dot.queue_free)


static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## BLOOM: bright things (fire, sparks, glints, eyes, magic) glow and bleed
## light into the dark around them. Needs the project's 2D HDR (on), and is
## switched off in Settings ("Bloom") for slow PCs.
static func add_glow(parent: Node) -> void:
	var settings: Node = parent.get_tree().root.get_node_or_null("Settings") if parent.is_inside_tree() else null
	if settings != null and "bloom" in settings and not settings.bloom:
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.72
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.6)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(4, 0.5)
	env.set_glow_level(5, 0.3)
	var world := WorldEnvironment.new()
	world.name = "Glow"
	world.environment = env
	parent.add_child(world)


## THE INK LOOK: a dark outline and a rim of light around a whole figure
## (effects/ink.gdshader). `figure` must be a CanvasGroup (each fighter's
## "Visual"). One material shared by everyone; the arena tints its rim.
static var _ink: ShaderMaterial = null

static func ink_material() -> ShaderMaterial:
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = load("res://effects/ink.gdshader")
	return _ink

## WHO IS WHO at a glance: a thin line around the whole figure, bone-pale for
## the hero, blood-red for everyone who wants him dead.
const HALO_HERO := Color(0.93, 0.95, 1.0, 0.8)
const HALO_FOE := Color(0.8, 0.2, 0.13, 0.85)
static var _ink_hero: ShaderMaterial = null

static func ink_hero_material() -> ShaderMaterial:
	if _ink_hero == null:
		_ink_hero = ShaderMaterial.new()
		_ink_hero.shader = load("res://effects/ink.gdshader")
		_ink_hero.set_shader_parameter("halo_color", HALO_HERO)
	return _ink_hero

static func ink(figure: Node, hero: bool = false) -> void:
	if figure is CanvasGroup:
		figure.material = ink_hero_material() if hero else ink_material()
		if not hero:
			ink_material().set_shader_parameter("halo_color", HALO_FOE)
		figure.fit_margin = 10.0

static func set_ink_rim(color: Color, strength: float = 0.85) -> void:
	for m in [ink_material(), ink_hero_material()]:
		m.set_shader_parameter("rim_color", color)
		m.set_shader_parameter("rim", strength)


## Torches throw this figure's SHADOW across the floor (effects/cast_shadow.gd),
## as wide as the dark spot at its feet ("Shadow").
static func cast_shadow(body: Node2D) -> void:
	var spot: Polygon2D = body.get_node_or_null("Shadow") as Polygon2D
	if spot == null or spot.polygon.is_empty():
		return
	var widest: float = 0.0
	for p in spot.polygon:
		widest = maxf(widest, absf(p.x))
	var shadow := CastShadow.new()
	shadow.name = "CastShadow"
	shadow.reach = widest
	shadow.position = spot.position
	body.add_child(shadow)
	body.move_child(shadow, spot.get_index() + 1)   # on the floor, under the figure


## A light that throws soft shadows (from pillars, trees, fighters...).
static func soft_shadows(light: Light2D) -> void:
	light.add_to_group("shadow_lights")
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF13
	light.shadow_filter_smooth = 4.0


## A blow LIGHTS UP its surroundings for a moment: the floor, the fighters
## and the pillars nearby flash in its colour.
static func flash_light(parent: Node, where: Vector2, color: Color, radius: float, energy: float, time: float) -> void:
	if DisplayServer.get_name() == "headless" or parent == null or not parent.is_inside_tree():
		return
	var light := PointLight2D.new()
	light.texture = FlickerLight.soft_texture()
	light.texture_scale = radius / 128.0
	light.color = color
	light.energy = energy * 0.45   # (the painted figures drink a lot of light)
	parent.add_child(light)
	light.global_position = where
	var t := light.create_tween()
	t.tween_property(light, "energy", 0.0, time).set_ease(Tween.EASE_IN)
	t.tween_callback(light.queue_free)


## Glow that ADDS light (sparks, flares): never darkens, never lit by others.
static var _add_mat: CanvasItemMaterial = null

static func _additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _add_mat
