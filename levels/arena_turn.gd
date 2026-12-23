extends Node
## THE PLACE TURNS. When a boss rises again, his world breaks with him: the
## floor splits open from where he stands, the fires die or flare, the air
## thickens, and where there is a sky, the black sun opens its eye.
## Only looks: walls, pits and what hurts stay as they were.
## Used by levels/arena_decor.gd (turn).

## theme -> what happens:
##   fires  - how bright the fires are afterwards (0 = every candle dies)
##   flame  - and their colour (missing = the same)
##   dark   - what the darkness becomes (multiplies the arena's own)
##   crack  - the light in the split floor; wide = how wide it splits
##   fog    - how much thicker; haze = its colour
##   wake   - how far the sun's eye opens (0 = no sky to see)
##   motes  - what rises from the cracks
const TURNS := {
	"keep": {"fires": 1.45, "dark": Color(0.98, 0.76, 0.68), "crack": Color(1.0, 0.42, 0.1), "wide": 1.25, "fog": 1.2, "haze": Color(0.42, 0.33, 0.3), "wake": 0.7, "motes": Color(1.0, 0.5, 0.2)},
	"ruins": {"fires": 0.0, "dark": Color(0.72, 0.74, 0.82), "crack": Color(0.55, 0.62, 0.72), "wide": 1.0, "fog": 1.8, "haze": Color(0.4, 0.41, 0.44), "wake": 1.0, "motes": Color(0.7, 0.72, 0.76)},
	"cathedral": {"fires": 0.0, "dark": Color(0.72, 0.74, 0.88), "crack": Color(0.72, 0.8, 0.95), "wide": 0.6, "fog": 1.3, "haze": Color(0.4, 0.4, 0.46), "wake": 1.0, "motes": Color(0.8, 0.86, 0.95)},
	"henge": {"fires": 0.5, "dark": Color(0.72, 0.78, 0.88), "crack": Color(0.5, 0.62, 0.78), "wide": 0.8, "fog": 1.5, "haze": Color(0.38, 0.41, 0.46), "wake": 1.0, "motes": Color(0.7, 0.85, 1.0)},
	"peak": {"fires": 1.3, "dark": Color(0.95, 0.74, 0.7), "crack": Color(1.0, 0.36, 0.1), "wide": 1.35, "fog": 1.3, "haze": Color(0.44, 0.34, 0.32), "wake": 1.0, "motes": Color(1.0, 0.45, 0.18)},
	"quarry": {"fires": 0.0, "dark": Color(0.84, 0.76, 0.7), "crack": Color(0.75, 0.42, 0.2), "wide": 1.6, "fog": 1.9, "haze": Color(0.42, 0.38, 0.34), "wake": 0.8, "motes": Color(0.7, 0.6, 0.48)},
	"forest": {"fires": 0.0, "dark": Color(0.72, 0.75, 0.76), "crack": Color(0.72, 0.1, 0.08), "wide": 0.85, "fog": 1.9, "haze": Color(0.36, 0.38, 0.37), "wake": 1.0, "motes": Color(0.8, 0.2, 0.16)},
	"oubliette": {"fires": 0.35, "flame": Color(0.62, 0.74, 0.5), "dark": Color(0.76, 0.8, 0.72), "crack": Color(0.42, 0.5, 0.28), "wide": 1.0, "fog": 1.7, "haze": Color(0.34, 0.38, 0.31), "wake": 0.0, "motes": Color(0.6, 0.72, 0.4)},
	"shrine": {"fires": 1.2, "flame": Color(0.92, 0.2, 0.14), "dark": Color(0.94, 0.7, 0.7), "crack": Color(0.8, 0.07, 0.06), "wide": 0.9, "fog": 1.4, "haze": Color(0.42, 0.29, 0.29), "wake": 1.0, "motes": Color(0.9, 0.2, 0.16)},
	"crypt": {"fires": 0.8, "flame": Color(0.62, 0.86, 0.84), "dark": Color(0.76, 0.86, 0.9), "crack": Color(0.4, 0.6, 0.6), "wide": 1.0, "fog": 1.8, "haze": Color(0.34, 0.41, 0.42), "wake": 0.0, "motes": Color(0.66, 0.92, 0.9)},
	"glacier": {"fires": 0.0, "dark": Color(0.74, 0.79, 0.9), "crack": Color(0.16, 0.24, 0.32), "wide": 1.5, "fog": 1.9, "haze": Color(0.5, 0.53, 0.58), "wake": 1.0, "motes": Color(0.85, 0.92, 1.0)},
	"belfry": {"fires": 0.0, "dark": Color(0.85, 0.72, 0.68), "crack": Color(1.0, 0.4, 0.14), "wide": 1.2, "fog": 1.4, "haze": Color(0.42, 0.35, 0.33), "wake": 1.0, "motes": Color(1.0, 0.5, 0.22)},
	"yard": {"fires": 0.0, "dark": Color(0.8, 0.8, 0.84), "crack": Color(0.6, 0.6, 0.66), "wide": 1.0, "fog": 1.3, "haze": Color(0.4, 0.4, 0.42), "wake": 1.0, "motes": Color(0.7, 0.7, 0.74)},
	"eclipse": {"fires": 0.0, "dark": Color(0.86, 0.68, 0.68), "crack": Color(0.95, 0.16, 0.08), "wide": 1.1, "fog": 1.3, "haze": Color(0.4, 0.28, 0.28), "wake": 1.0, "motes": Color(1.0, 0.3, 0.16)},
}
## The Black Sun's last phase: the world has all but ended.
const LAST := {"fires": 0.0, "dark": Color(1.0, 0.56, 0.48), "crack": Color(1.0, 0.5, 0.16), "wide": 2.1, "fog": 1.5, "haze": Color(0.5, 0.26, 0.2), "wake": 1.35, "motes": Color(1.0, 0.6, 0.25)}
const TAKES: float = 1.7        # seconds until the split has crossed the floor

var decor: Node2D
var stage: int = 0


## He rises at `at`.
func turn(at: Vector2) -> void:
	stage += 1
	var t: Dictionary = LAST if stage >= 2 else TURNS.get(decor.theme, TURNS["yard"])
	_quake(at, t)
	var tw: Tween = create_tween().set_parallel(true)
	var before: Color = decor.ambient_now
	tw.tween_method(decor.set_ambient, before, Color(decor.cfg.ambient) * t.dark, TAKES)
	_floor(tw, at, t)
	_fires(tw, t)
	if decor._sky != null and t.wake > 0.0:
		decor._sky.set_shader_parameter("wake_color", (t.crack as Color).lerp(Color(0.95, 0.13, 0.05), 0.65))
		var from: float = 0.0 if stage < 2 else 1.0
		tw.tween_method(func(v: float): decor._sky.set_shader_parameter("wake", v), from, float(t.wake), TAKES * 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var air: Node = decor.get_node_or_null("Atmosphere")
	if air != null:
		var fog: float = decor.ATMOS.get(decor.theme, [0.3])[0]
		tw.tween_property(air.material, "shader_parameter/fog_amount", minf(fog * t.fog, 0.62) * decor.CALM, TAKES * 1.5)
		tw.tween_property(air.material, "shader_parameter/fog_color", t.haze, TAKES * 1.5)
	# What rises out of the cracks from now on.
	var motes: CPUParticles2D = decor._flakes(22, 3.4, Vector2(0.1, -1), 20.0, Vector2(26, 78), Vector2(1.0, 2.2), Color(t.motes, 0.6))
	motes.name = "Motes%d" % stage
	motes.preprocess = 0.0
	if decor.theme == "henge":
		decor.storm = 2.2     # the sky never rests again


func _floor(tw: Tween, at: Vector2, t: Dictionary) -> void:
	var picture: Node = decor.get_node_or_null("FloorPicture")
	if picture == null:
		return   # (no screen: tests)
	var mat: ShaderMaterial = picture.material
	mat.set_shader_parameter("heart", at - picture.position)
	mat.set_shader_parameter("split_color", t.crack)
	mat.set_shader_parameter("split_seed", float(hash(decor.theme) % 97) / 97.0)
	tw.tween_method(func(v: float): mat.set_shader_parameter("split", v), 0.0 if stage < 2 else 0.5, 1.0, TAKES).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): mat.set_shader_parameter("split_wide", v), 0.3 if stage < 2 else 1.1, float(t.wide), TAKES)
	# The cracks light the fighters from below.
	if (t.crack as Color).get_luminance() > 0.2:
		var glow: PointLight2D = decor.get_node_or_null("CrackGlow")
		if glow == null:
			glow = FlickerLight.make(t.crack, 620.0, 0.0)
			glow.name = "CrackGlow"
			glow.flicker = 0.1
			glow.flicker_speed = 2.4
			glow.set_meta("no_shadow", true)
			glow.position = at
			decor.add_child(glow)
		glow.color = t.crack
		tw.tween_property(glow, "base_energy", 0.2 if stage < 2 else 0.32, TAKES)


func _fires(tw: Tween, t: Dictionary) -> void:
	for node in decor.find_children("*", "", true, false):
		if node is FlickerLight and node.name != "CrackGlow":
			var wait: float = randf_range(0.0, TAKES * 0.7)
			tw.tween_property(node, "base_energy", node.base_energy * maxf(t.fires, 0.12), 0.25).set_delay(wait)
			if t.has("flame"):
				tw.tween_property(node, "color", (node.color as Color).lerp(t.flame, 0.75), 0.4).set_delay(wait)
		elif node.get_script() == decor.Flame:
			var wait: float = randf_range(0.0, TAKES * 0.7)
			if t.fires <= 0.05:
				tw.tween_property(node, "scale", Vector2(0.4, 0.0), 0.22).set_delay(wait)
				tw.tween_callback(node.hide).set_delay(wait + 0.24)
				if node.size.y > 20.0:
					tw.tween_callback(_smoke.bind(node.global_position)).set_delay(wait + 0.1)
			else:
				tw.tween_property(node, "scale", Vector2.ONE * lerpf(1.0, t.fires, 0.8), 0.3).set_delay(wait)
				if t.has("flame"):
					node.material.set_shader_parameter("fire", t.flame)
					node.modulate = Color(1.0, 1.0, 1.0).lerp(t.flame, 0.4)


func _smoke(at: Vector2) -> void:
	GameFeel.ash_puff(decor, at, Color(0.36, 0.35, 0.35), 34.0)


func _quake(at: Vector2, t: Dictionary) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play("crumble", 3.0, 0.0, 0.62)
		sfx.play("slam", 1.0, 0.0, 0.6)
	GameFeel.shockwave(decor, at, Color(t.crack, 0.8), 420.0)
	var hero: Node = get_tree().get_first_node_in_group("player")
	if hero != null and hero.has_method("shake"):
		hero.shake(13.0, 0.9)
	# Dust and grit come down from above, all over the place.
	var grit: CPUParticles2D = decor._flakes(70, 1.5, Vector2(0, 1), 8.0, Vector2(260, 520), Vector2(1.6, 4.2), Color(0.42, 0.4, 0.38, 0.95))
	grit.one_shot = true
	grit.preprocess = 0.0
	grit.explosiveness = 0.35
	get_tree().create_timer(4.0).timeout.connect(func():
		if is_instance_valid(grit): grit.queue_free())
