class_name GameFeel
extends RefCounted
## Small effects that make combat FEEL good ("juice").
## "static" functions can be used from anywhere: GameFeel.hitstop(self)

## Tests switch this off so slow-motion doesn't mess up their timing.
static var hitstop_enabled: bool = true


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


## Effects and warnings must stay bright in the dark arenas.
static var _unshaded: CanvasItemMaterial = null

static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded
