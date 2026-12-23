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


## A star-shaped spark that pops and fades. Used for deflects.
static func spark(parent: Node, where: Vector2, color: Color, size: float = 26.0) -> void:
	var star := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 16:
		var radius: float = size if i % 2 == 0 else size * 0.3
		points.append(Vector2.from_angle(i * TAU / 16.0) * radius)
	star.polygon = points
	star.color = color
	star.z_index = 50
	star.material = unshaded()
	parent.add_child(star)
	star.global_position = where
	star.scale = Vector2.ONE * 0.4
	star.rotation = randf() * TAU

	var tween := star.create_tween().set_parallel(true)
	tween.tween_property(star, "scale", Vector2.ONE * 1.5, 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(star, "modulate:a", 0.0, 0.18)
	tween.chain().tween_callback(star.queue_free)
	# A hot glowing core and a flare across it, and the floor lights up
	# (not for dull puffs of smoke).
	if color.get_luminance() < 0.5:
		return
	var core := Sprite2D.new()
	core.texture = FlickerLight.soft_texture()
	core.material = _additive()
	core.modulate = color.lightened(0.3)
	core.z_index = 51
	parent.add_child(core)
	core.global_position = where
	var ct := core.create_tween().set_parallel(true)
	ct.tween_property(core, "scale", Vector2.ONE * size / 70.0, 0.22).from(Vector2.ONE * size / 200.0).set_ease(Tween.EASE_OUT)
	ct.tween_property(core, "modulate:a", 0.0, 0.22)
	ct.chain().tween_callback(core.queue_free)
	for k in 2:
		var flare := Line2D.new()
		flare.points = PackedVector2Array([Vector2(-size * 2.6, 0), Vector2.ZERO, Vector2(size * 2.6, 0)])
		flare.width = size * 0.16
		var taper := Curve.new()
		taper.add_point(Vector2(0, 0))
		taper.add_point(Vector2(0.5, 1))
		taper.add_point(Vector2(1, 0))
		flare.width_curve = taper
		flare.default_color = Color(1, 1, 1).lerp(color, 0.35)
		flare.material = _additive()
		flare.z_index = 52
		parent.add_child(flare)
		flare.global_position = where
		flare.rotation = k * PI * 0.5
		flare.scale = Vector2(1.0, 1.0) if k == 0 else Vector2(0.45, 1.0)
		var ft := flare.create_tween().set_parallel(true)
		ft.tween_property(flare, "scale:x", 0.05, 0.2).set_ease(Tween.EASE_IN)
		ft.tween_property(flare, "modulate:a", 0.0, 0.2)
		ft.chain().tween_callback(flare.queue_free)
	flash_light(parent, where, color, size * 9.0, 1.4, 0.2)


## A flat ring that spreads across the floor and fades: a slam's shockwave.
## Squashed vertically (0.5) so it looks like it lies on the angled floor.
static func shockwave(parent: Node, where: Vector2, color: Color, radius: float = 120.0, squash: float = 0.5) -> void:
	var ring := Line2D.new()
	var points := PackedVector2Array()
	for i in 33:
		points.append(Vector2.from_angle(i * TAU / 32.0) * radius)
	ring.points = points
	ring.width = 10.0
	ring.default_color = color
	ring.z_index = -1
	ring.material = unshaded()
	parent.add_child(ring)
	ring.global_position = where
	ring.scale = Vector2(0.2, 0.1)

	var tween := ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(1.0, squash), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(ring, "modulate:a", 0.0, 0.3).set_delay(0.1)
	tween.chain().tween_callback(ring.queue_free)


## Text that floats up and fades: "-10", "DEFLECT!", ...
static func floating_text(parent: Node, where: Vector2, text: String, color: Color, font_size: int = 18) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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

	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 45.0, 0.8) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)


# ======================= IMPACTS: the "weight" of a blow =======================
## A blow lands: a white-hot FLASH at the point of contact, STREAKS flying
## out along the blow, and SPARKS that spray, fall and bounce on the floor.
##   dir      - the way the blow travels (sparks fly that way); ZERO = all around
##   strength - 1 = a normal hit, 2 = a critical, 0.5 = a glancing touch
static func impact(parent: Node, where: Vector2, dir: Vector2, color: Color, strength: float = 1.0) -> void:
	# 1) The flash: a bright disc that pops and vanishes in a tenth of a second.
	var flash := Sprite2D.new()
	flash.texture = FlickerLight.soft_texture()
	flash.modulate = Color(1.0, 1.0, 1.0, 0.95)
	flash.z_index = 60
	flash.material = _additive()
	parent.add_child(flash)
	flash.global_position = where
	var t := flash.create_tween().set_parallel(true)
	t.tween_property(flash, "scale", Vector2.ONE * 0.05 * strength, 0.12).from(Vector2.ONE * 0.42 * strength)
	t.tween_property(flash, "modulate", Color(color.r, color.g, color.b, 0.0), 0.12)
	t.chain().tween_callback(flash.queue_free)
	# 2) Streaks: thin lines shooting out, like the air splitting.
	var count: int = int(5 + 4 * strength)
	for i in count:
		var a: float = randf() * TAU if dir == Vector2.ZERO else dir.angle() + randf_range(-0.9, 0.9)
		var line := Line2D.new()
		var length: float = randf_range(18.0, 42.0) * strength
		line.points = PackedVector2Array([Vector2.ZERO, Vector2(length, 0)])
		line.width = randf_range(2.0, 3.5) * minf(strength, 1.5)
		line.default_color = color.lightened(0.4)
		line.z_index = 59
		line.material = unshaded()
		parent.add_child(line)
		line.global_position = where
		line.rotation = a
		var dist: float = randf_range(30.0, 70.0) * strength
		var lt := line.create_tween().set_parallel(true)
		lt.tween_property(line, "global_position", where + Vector2.from_angle(a) * dist, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		lt.tween_property(line, "scale:x", 0.1, 0.16).from(1.0)
		lt.tween_property(line, "modulate:a", 0.0, 0.16)
		lt.chain().tween_callback(line.queue_free)
	# 3) Sparks: hot bits that spray out, then fall under gravity.
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = int(10 + 10 * strength)
	sparks.lifetime = 0.5
	sparks.local_coords = false
	sparks.direction = Vector2.UP if dir == Vector2.ZERO else dir
	sparks.spread = 180.0 if dir == Vector2.ZERO else 55.0
	sparks.initial_velocity_min = 180.0 * strength
	sparks.initial_velocity_max = 520.0 * strength
	sparks.gravity = Vector2(0, 1100)
	sparks.damping_min = 80.0
	sparks.damping_max = 200.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 3.5
	sparks.particle_flag_align_y = true
	sparks.texture = _spark_texture()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), color, Color(color.r, color.g * 0.4, color.b * 0.2, 0.0)])
	sparks.color_ramp = ramp
	sparks.z_index = 58
	sparks.material = unshaded()
	parent.add_child(sparks)
	sparks.global_position = where
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	flash_light(parent, where, color.lerp(Color.WHITE, 0.3), 160.0 + 90.0 * strength, 0.9 + 0.5 * strength, 0.16)


## BLOOD: dark drops spraying from a wound (they fall, and leave a stain on
## the floor that slowly fades away).
static func blood(parent: Node, where: Vector2, feet: Vector2, dir: Vector2, amount: float = 1.0) -> void:
	var drops := CPUParticles2D.new()
	drops.one_shot = true
	drops.explosiveness = 0.9
	drops.amount = int(12 * amount) + 4
	drops.lifetime = 0.6
	drops.local_coords = false
	drops.direction = dir if dir != Vector2.ZERO else Vector2.UP
	drops.spread = 40.0
	drops.initial_velocity_min = 120.0
	drops.initial_velocity_max = 380.0
	drops.gravity = Vector2(0, 1300)
	drops.scale_amount_min = 2.0
	drops.scale_amount_max = 4.5
	drops.color = Color(0.55, 0.02, 0.04)
	drops.z_index = 57
	parent.add_child(drops)
	drops.global_position = where
	drops.emitting = true
	drops.finished.connect(drops.queue_free)
	# The stain: a few dark blots on the floor, a little way along the blow.
	var stain := Node2D.new()
	stain.z_index = -4
	for i in int(2 + 2 * amount):
		var blot := Polygon2D.new()
		var r: float = randf_range(3.0, 8.0) * amount
		blot.polygon = _circle(Vector2.ZERO, r, 10)
		blot.scale = Vector2(1.0, 0.5)
		blot.position = Vector2(dir.x, dir.y * 0.5) * randf_range(10.0, 55.0) + Vector2(randf_range(-10, 10), randf_range(-5, 5))
		blot.color = Color(0.32, 0.02, 0.03, 0.85)
		stain.add_child(blot)
	parent.add_child(stain)
	stain.global_position = feet
	var st := stain.create_tween()
	st.tween_interval(3.0)
	st.tween_property(stain, "modulate:a", 0.0, 2.0)
	st.tween_callback(stain.queue_free)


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


## A soft round dot, stretched by the particles into a streak of light.
static var _spark_tex: Texture2D = null

static func _spark_texture() -> Texture2D:
	if _spark_tex == null:
		var img := Image.create(4, 12, false, Image.FORMAT_RGBA8)
		for y in 12:
			for x in 4:
				var a: float = (1.0 - absf(x - 1.5) / 2.0) * (1.0 - absf(y - 5.5) / 6.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(a * 1.6, 0.0, 1.0)))
		_spark_tex = ImageTexture.create_from_image(img)
	return _spark_tex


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
	glow.scale = Vector2.ONE * 0.5
	glow.modulate = Color(color, 0.55)
	glow.use_parent_material = true
	root.add_child(glow)
	for long_arm in [true, false]:
		var star := Polygon2D.new()
		var a: float = 52.0 if long_arm else 26.0
		var w: float = 5.0 if long_arm else 4.0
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
	for mat in [ghost_material(Color(0.5, 0.85, 1.0)), unshaded()]:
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

static func ink(figure: Node) -> void:
	if figure is CanvasGroup:
		figure.material = ink_material()
		figure.fit_margin = 6.0

static func set_ink_rim(color: Color, strength: float = 0.85) -> void:
	ink_material().set_shader_parameter("rim_color", color)
	ink_material().set_shader_parameter("rim", strength)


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
	light.energy = energy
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
