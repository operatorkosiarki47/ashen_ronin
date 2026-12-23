extends CanvasLayer
## FINISHERS: the two big cinematic moments of every fight.
##
##   PHASE BREAK (mode "phase"): his first health bar runs out. Time all but
##     stops, black bars snap in, a giant ink-brush slash tears across the
##     screen, a gong... and the world creeps back to speed as he falls.
##
##   FATALITY (mode "fatality"): his second bar runs out. He sinks to one
##     knee: FINISH HIM. Click (or wait) and the hero ends it:
##       1. the world darkens, the bars close in, a heartbeat
##       2. the blade is raised, a glint... and the hero VANISHES
##       3. a THOUSAND CUTS: slash after slash tears through him
##       4. the hero stands behind him, back turned. Silence.
##       5. the blade slides home into its scabbard... CLICK
##       6. he comes apart: cut in TWO, SHATTERED into pieces, or burned
##          away to ASH (each boss has his own end)
##       7. FATALITY
##   ESC skips it.
##
## The arena (levels/boss_arena.gd) creates this; when the fatality is done
## it calls boss.complete_fatality() and the victory screen follows.

signal done

## How each boss comes apart, and his epitaph.
const GothicUi = preload("res://ui/gothic.gd")
const ENDS := {
	"warden": ["shatter", "THE IRON WARDEN IS UNMADE"],
	"jailer": ["split", "THE CHAINS FALL SILENT"],
	"rhino": ["shatter", "THE STONE RHINO CRUMBLES TO GRAVEL"],
	"archer": ["split", "THE WIND CARRIES NO MORE ARROWS"],
	"duelist": ["split", "NO REFLECTION REMAINS"],
	"monk": ["split", "THE LAST PRAYER, UNANSWERED"],
	"widow": ["shatter", "THE FROST WIDOW BREAKS LIKE WINTER ICE"],
	"shaman": ["ash", "THE STORM GOES QUIET"],
	"reaper": ["ash", "DEATH, REAPED"],
	"fox": ["ash", "THE FOX'S LAST TRICK"],
	"toller": ["shatter", "THE BELL TOLLS FOR HIM"],
	"ronin": ["split", "YOUR SHADOW FALLS AT LAST"],
	"black_sun": ["ash", "THE BLACK SUN GOES OUT"],
}

const BAR: float = 110.0
const BLOOD := Color(0.75, 0.04, 0.04)

var mode: String = "fatality"
var arena: Node2D
var boss: Node2D
var player: Node2D
var boss_key: String = "warden"

var _bars: Array[ColorRect] = []
var _camera: Camera2D
var _shake: float = 0.0
var _skip: bool = false
var _finished: bool = false
var _shards: Array = []           # flying pieces: {node, vel, spin}
var _embers: Array = []
var _hidden_layers: Array = []
var _modulate: CanvasModulate
var _ambient: Color = Color.WHITE
var _copies: Array = []           # what's left of him
var _ash_mask: Polygon2D
var _ash_edge: float = 0.0
var _ash_active: bool = false
var _overlay: Control             # full-screen drawing (ink slash, flashes)
var _ink: float = -1.0            # the phase-break brush stroke: 0..1 while it sweeps
var _red: float = 0.0


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	for y in [-BAR, screen.y]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.position = Vector2(-400, y)
		bar.size = Vector2(screen.x + 800, BAR)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		_bars.append(bar)
	for n in arena.get_children():
		if n is CanvasModulate:
			_modulate = n
	if _modulate == null:
		for n in arena.find_children("*", "CanvasModulate", true, false):
			_modulate = n
			break
	if _modulate != null:
		_ambient = _modulate.color


func _process(delta: float) -> void:
	# Camera shake (the cinematic camera).
	_shake = maxf(_shake - delta * 18.0, 0.0)
	if _camera != null and is_instance_valid(_camera):
		_camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * GameFeel.shake_scale
	_red = maxf(_red - delta * 1.6, 0.0)
	# Flying shards and rising embers.
	for s in _shards:
		if not is_instance_valid(s.node):
			continue
		s.vel.y += 900.0 * delta
		s.node.position += s.vel * delta
		s.node.rotation += s.spin * delta
		if s.node.position.y > s.floor:   # they land, bounce a little, and lie still
			s.node.position.y = s.floor
			s.vel = Vector2(s.vel.x * 0.4, -s.vel.y * 0.2)
			s.spin *= 0.5
	for e in _embers:
		if not is_instance_valid(e.node):
			continue
		e.node.position += e.vel * delta
		e.vel.x += sin(Time.get_ticks_msec() / 200.0 + e.seed) * 30.0 * delta
		e.node.modulate.a -= delta * 0.7
	_embers = _embers.filter(func(e): return is_instance_valid(e.node) and e.node.modulate.a > 0.0)
	if _ash_active and _ash_mask != null and is_instance_valid(_ash_mask):
		_burn_ash(delta)
	_overlay.queue_redraw()


func _input(event: InputEvent) -> void:
	if mode == "fatality" and not _skip and not _finished and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_skip = true


func _sfx(sound: String, db: float = 0.0, vary: float = 0.0, pitch: float = 1.0) -> void:
	get_node("/root/Sfx").play(sound, db, vary, pitch)


## Wait this many real seconds (skipping cuts it short). True = keep going.
func _wait(seconds: float) -> bool:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not _skip and is_inside_tree():
		await get_tree().process_frame
	return not _skip and is_inside_tree()


func _letterbox(on: bool, time: float) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var tw := create_tween().set_parallel(true).set_ignore_time_scale(true)
	tw.tween_property(_bars[0], "position:y", 0.0 if on else -BAR, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_bars[1], "position:y", screen.y - BAR if on else screen.y, time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _big_text(text: String, size: int, color: Color, y: float, slam: bool = true) -> Label:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	GothicUi.letter(label, size, color, maxi(size / 12, 1))   # the same carved letters as the rest of the game
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", maxi(size / 7, 6))
	label.size = Vector2(screen.x, size * 1.6)
	label.position = Vector2(0, y - label.size.y * 0.5)
	label.pivot_offset = label.size * 0.5
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	if slam:
		label.scale = Vector2.ONE * 2.6
		label.modulate.a = 0.0
		var tw := label.create_tween().set_parallel(true).set_ignore_time_scale(true)
		tw.tween_property(label, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(label, "modulate:a", 1.0, 0.1)
	return label


func _fade_out(node: CanvasItem, time: float, delay: float = 0.0) -> void:
	if not is_instance_valid(node):
		return
	var tw := node.create_tween().set_ignore_time_scale(true)
	tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 0.0, time)
	tw.tween_callback(node.queue_free)


func _draw_overlay() -> void:
	var size: Vector2 = _overlay.size
	# A wash of red (the blood moment).
	if _red > 0.0:
		_overlay.draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.0, 0.0, 0.35 * minf(_red, 1.0)))
	# The INK SLASH: a huge tapering brush stroke tearing across the screen.
	if _ink >= 0.0 and _ink > 0.03:
		var a := Vector2(-0.05, 0.78) * size
		var b := Vector2(1.05, 0.22) * size
		var p: float = clampf(_ink, 0.0, 1.0)
		var fade: float = clampf(2.0 - _ink, 0.0, 1.0)
		var tip: Vector2 = a.lerp(b, 1.0 - pow(1.0 - p, 3.0))
		var dir: Vector2 = (b - a).normalized()
		var n: Vector2 = dir.orthogonal()
		var pts := PackedVector2Array()
		var steps: int = 24
		for i in steps + 1:
			var f: float = float(i) / steps
			var q: Vector2 = a.lerp(tip, f)
			pts.append(q + n * 42.0 * sin(f * PI) * (0.6 + 0.4 * f))
		for i in range(steps - 1, 0, -1):
			var f: float = float(i) / steps
			var q: Vector2 = a.lerp(tip, f)
			pts.append(q - n * 30.0 * sin(f * PI) * (0.6 + 0.4 * f))
		_overlay.draw_colored_polygon(pts, Color(0.04, 0.0, 0.0, 0.92 * fade))
		# A blood-red edge and a white-hot core.
		_overlay.draw_line(a + n * 6.0, tip + n * 6.0, Color(0.85, 0.05, 0.05, 0.9 * fade), 5.0)
		_overlay.draw_line(a, tip, Color(1.0, 0.95, 0.9, fade), 2.5)
		# Droplets flung off the stroke.
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 26:
			var f: float = rng.randf()
			if f > p:
				continue
			var q: Vector2 = a.lerp(b, f) + n * rng.randf_range(-90.0, 90.0) + dir * rng.randf_range(0.0, 60.0) * p
			_overlay.draw_circle(q, rng.randf_range(2.0, 7.0), Color(0.05, 0.0, 0.0, 0.85 * fade))


# =====================================================================
#                              PHASE BREAK
# =====================================================================
func play_phase_break() -> void:
	var hitstop_was: bool = GameFeel.hitstop_enabled
	GameFeel.hitstop_enabled = false   # (his fall's own hitstop would cut our slow-motion short)
	Engine.time_scale = 0.08
	_letterbox(true, 0.15)
	_hide_huds(true)
	# The camera swings to him as he falls.
	_camera = Camera2D.new()
	_camera.name = "PhaseCamera"
	arena.add_child(_camera)
	_camera.global_position = player.global_position.lerp(boss.global_position + Vector2(0, -boss.body_center), 0.7)
	_camera.zoom = Vector2.ONE * 1.25
	_camera.make_current()
	_sfx("big_whoosh", 2.0, 0.0, 0.8)
	_sfx("critical", 2.0, 0.0, 0.7)
	_sfx("heartbeat", 0.0)
	if player.has_method("punch_zoom"):
		player.punch_zoom(0.28)
		player.shake(10.0, 0.4)
	GameFeel.screen_pulse(player, 1.0)
	# The brush stroke sweeps across.
	_ink = 0.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(self, "_ink", 1.0, 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.7)
	tw.tween_property(self, "_ink", 2.0, 0.45)
	var title := _big_text("%s FALLS" % boss.short_name, 58, Color(0.95, 0.88, 0.75), get_viewport().get_visible_rect().size.y * 0.74)   # (below the fighters, never over them)
	await get_tree().create_timer(0.2, true, false, true).timeout
	_sfx("gong", -6.0, 0.0, 1.25)
	GameFeel.blood(arena, boss.global_position + Vector2(0, -boss.body_center), boss.global_position, Vector2.from_angle(-0.5), 3.0)
	await get_tree().create_timer(0.9, true, false, true).timeout
	# Time comes back up to speed as he crashes down.
	for k in 8:
		Engine.time_scale = lerpf(0.08, 1.0, (k + 1) / 8.0)
		await get_tree().create_timer(0.04, true, false, true).timeout
	Engine.time_scale = 1.0
	GameFeel.hitstop_enabled = hitstop_was
	_letterbox(false, 0.35)
	_hide_huds(false)
	if is_instance_valid(_camera):
		_camera.queue_free()
	player.camera.make_current()
	_fade_out(title, 0.4)
	await get_tree().create_timer(0.6, true, false, true).timeout
	done.emit()
	queue_free()


# =====================================================================
#                                FATALITY
# =====================================================================
var _prompt: Array = []

## FINISH HIM: shown while he kneels (the arena waits for the click).
func show_finish_him() -> void:
	var y: float = get_viewport().get_visible_rect().size.y * 0.13
	var title := _big_text("FINISH HIM", 64, Color(0.92, 0.08, 0.06), y)
	var hint := _big_text("[%s]  near him" % get_node("/root/Settings").key_short("attack"), 22, Color(0.9, 0.85, 0.75), y + 50.0, false)
	_prompt = [title, hint]
	_sfx("slam", 2.0, 0.0, 0.6)
	_sfx("gong", -4.0, 0.0, 0.8)
	_shake = 6.0
	var tw := title.create_tween().set_loops()
	tw.tween_property(title, "scale", Vector2.ONE * 1.06, 0.35).set_delay(0.2)
	tw.tween_property(title, "scale", Vector2.ONE, 0.35)


func play_fatality() -> void:
	var sfx_cut: Array = ["hit", "swing"]
	for n in _prompt:
		_fade_out(n, 0.15)
	var end: Array = ENDS.get(boss_key, ENDS.warden)
	boss.critical_mark.visible = false
	# Nobody plays any more: the hero is ours now.
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	_hide_huds(true)
	var from: Vector2 = player.global_position
	var chest: Vector2 = boss.global_position + Vector2(0, -boss.body_center)
	# 1. The world darkens. The bars close in. A heartbeat.
	_camera = Camera2D.new()
	_camera.name = "FatalityCamera"
	arena.add_child(_camera)
	_camera.global_position = (from + boss.global_position) * 0.5 + Vector2(0, -boss.body_center * 0.6)
	_camera.zoom = Vector2.ONE * 1.15
	_camera.make_current()
	var cam := _camera.create_tween().set_parallel(true)
	cam.tween_property(_camera, "zoom", Vector2.ONE * 1.5, 2.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	cam.tween_property(_camera, "global_position", chest + Vector2(0, 20), 2.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_letterbox(true, 0.5)
	if _modulate != null:
		_modulate.create_tween().tween_property(_modulate, "color", _ambient * Color(0.6, 0.45, 0.45), 0.8)
	_sfx("heartbeat", 2.0)
	_face(player, boss.global_position - from)
	if not await _wait(0.75):
		_finish(end)
		return
	_sfx("heartbeat", 3.0)
	# 2. The blade rises; a glint runs along it.
	player.sword_pivot.rotation = -2.4
	GameFeel.glint(arena, player.global_position + Vector2(0, -player.aim_height) + player.facing * 50.0, Color(1.0, 0.95, 0.8))
	_sfx("glint", 2.0, 0.0, 0.8)
	if not await _wait(0.55):
		_finish(end)
		return
	# ...and the hero VANISHES (a streak of ghosts through him).
	var dir: Vector2 = (boss.global_position - from)
	dir = dir.normalized() if dir.length() > 1.0 else Vector2.RIGHT
	player._set_pass_through_enemies(true)   # (through HIM; only walls count)
	var behind: Vector2 = boss.global_position + dir * 115.0
	if player.test_move(player.global_transform, behind - from):
		behind = boss.global_position - dir * 115.0
	for k in 7:
		player.global_position = from.lerp(behind, (k + 1) / 7.0)
		player._leave_afterimage()
	player.global_position = behind
	player.visible = false
	_sfx("big_whoosh", 3.0, 0.0, 1.2)
	_sfx("vanish", 0.0, 0.0, 1.4)
	# 3. A THOUSAND CUTS.
	var cuts: int = 11
	for k in cuts:
		var a: float = randf() * TAU
		_slash(chest + Vector2(randf_range(-18, 18), randf_range(-26, 26)), a, 210.0 + boss.head_height * 0.6, 7.0 if k < cuts - 1 else 12.0)
		_sfx(sfx_cut[k % 2], -2.0 if k % 2 == 0 else -6.0, 0.1, 1.0 + k * 0.04)
		GameFeel.impact(arena, chest, Vector2.from_angle(a), Color(1.0, 0.85, 0.6), 0.8)
		if k % 3 == 0:
			GameFeel.blood(arena, chest, boss.global_position, Vector2.from_angle(a), 1.0)
		boss.visual.position = Vector2(randf_range(-6, 6), randf_range(-3, 3))
		_shake = 4.0
		if not await _wait(0.075 if k < cuts - 1 else 0.2):
			_finish(end)
			return
	boss.visual.position = Vector2.ZERO
	_sfx("critical", 2.0, 0.0, 0.75)
	_shake = 9.0
	GameFeel.screen_pulse(player, 0.9)
	# 4. The hero stands behind him, back turned, blade out. Silence.
	player.visible = true
	_face(player, dir)
	player.sword_pivot.rotation = 1.9
	var cut_angle: float = -0.45 if dir.x >= 0.0 else PI + 0.45
	var cut_line := _glow_line(chest, cut_angle, 120.0 + boss.head_height * 0.4)
	if not await _wait(0.95):
		_finish(end)
		return
	# 5. The blade slides home... CLICK.
	_sfx("sheathe", 4.0)
	var sh := player.create_tween()
	sh.tween_property(player.sword_pivot, "rotation", 0.35, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	sh.tween_property(player.sword_pivot, "rotation", -0.1, 0.05)
	if not await _wait(0.55):
		_finish(end)
		return
	# 6. He comes apart.
	if is_instance_valid(cut_line):
		_fade_out(cut_line, 0.1)
	_shake = 16.0
	_red = 1.2
	_sfx("gong", 4.0)
	_sfx("slam", 4.0, 0.0, 0.7)
	GameFeel.screen_pulse(player, 1.0)
	GameFeel.shockwave(arena, boss.global_position, Color(0.9, 0.1, 0.05, 0.9), 260.0)
	_camera.create_tween().tween_property(_camera, "zoom", Vector2.ONE * 1.3, 0.25).set_ease(Tween.EASE_OUT)
	match end[0]:
		"shatter":
			_shatter()
		"ash":
			_ash()
		_:
			_split(cut_angle)
	if not await _wait(0.45):
		_finish(end)
		return
	# 7. FATALITY.
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_sfx("stance_break", 4.0, 0.0, 0.55)
	_sfx("slam", 3.0, 0.0, 0.5)
	_shake = 10.0
	var title := _big_text("FATALITY", 124, Color(0.85, 0.04, 0.03), screen.y * 0.36)
	title.add_theme_color_override("font_shadow_color", Color(0.2, 0.0, 0.0, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 6)
	title.add_theme_constant_override("shadow_offset_y", 6)
	if not await _wait(0.55):
		_finish(end)
		return
	_big_text(end[1], 26, Color(0.95, 0.82, 0.5), screen.y * 0.36 + 96.0, false)
	_sfx("deflect", -2.0, 0.0, 0.5)
	if not await _wait(2.2):
		_finish(end)
		return
	_finish(end)


## Over (or skipped): what's left of him is gone, the hero is free, the
## world comes back, the victory screen follows.
func _finish(end: Array) -> void:
	if _finished:
		return
	_finished = true
	if _skip:
		# Skipped: make sure he's gone.
		if _copies.is_empty():
			_hide_boss()
	player.visible = true
	player.set_physics_process(true)
	player.sword_pivot.rotation = 0.0
	if _modulate != null:
		_modulate.color = _ambient
	if is_instance_valid(_camera):
		_camera.queue_free()
	if player.get("camera") != null:
		player.camera.make_current()
	_letterbox(false, 0.5)
	_hide_huds(false)
	for c in get_children():
		if c is Label:
			_fade_out(c, 0.5)
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(0.6)
	tw.tween_callback(func():
		done.emit()
		queue_free())


func _face(who: Node2D, dir: Vector2) -> void:
	if dir.length() < 1.0:
		return
	who.facing = dir.normalized()
	who.aim_pivot.rotation = who.facing.angle()
	if who.has_method("_update_facing_look"):
		who._update_facing_look()


func _hide_huds(on: bool) -> void:
	if on:
		for n in arena.get_children():
			if n is CanvasLayer and n != self and n.layer >= 5 and n.visible and n.name != "EndScreen":
				n.visible = false
				_hidden_layers.append(n)
	else:
		for n in _hidden_layers:
			if is_instance_valid(n):
				n.visible = true
		_hidden_layers.clear()


## One cut: a white streak through him that thins away.
func _slash(at: Vector2, angle: float, length: float, width: float) -> void:
	var line := Line2D.new()
	var d := Vector2.from_angle(angle)
	line.points = PackedVector2Array([at - d * length * 0.5, at + d * length * 0.5])
	line.width = width
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0))
	curve.add_point(Vector2(0.5, 1))
	curve.add_point(Vector2(1, 0))
	line.width_curve = curve
	line.default_color = Color(1.0, 0.97, 0.9)
	line.material = GameFeel.unshaded()
	line.z_index = 80
	arena.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "width", 0.0, 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(line.queue_free)


## The one cut that will open: a thin red line glowing across him.
func _glow_line(at: Vector2, angle: float, length: float) -> Line2D:
	var line := Line2D.new()
	var d := Vector2.from_angle(angle)
	line.points = PackedVector2Array([at - d * length * 0.5, at + d * length * 0.5])
	line.width = 0.0
	line.default_color = Color(1.0, 0.25, 0.15)
	line.material = GameFeel.unshaded()
	line.z_index = 80
	arena.add_child(line)
	line.create_tween().tween_property(line, "width", 3.5, 0.6)
	return line


# ---------------------------------------------------------------------
#                      HOW HE COMES APART
# ---------------------------------------------------------------------
## A copy of how he looks right now (body and weapon), with nothing alive in it.
func _copy_of_boss() -> Node2D:
	var holder := Node2D.new()
	for part in [boss.visual, boss.aim_pivot]:
		var c: Node2D = part.duplicate(0)
		for child in c.find_children("*", "", true, false):
			if child is Light2D or child is CollisionObject2D or child is CollisionShape2D:
				child.queue_free()
		holder.add_child(c)
		c.position = part.position
		c.rotation = part.rotation
		c.scale = part.scale
		c.modulate = part.modulate
	return holder


## Hide the real him (his light lingers a moment, then dies).
func _hide_boss() -> void:
	boss.critical_mark.visible = false
	boss.visual.visible = false
	boss.aim_pivot.visible = false
	var shadow: Node = boss.get_node_or_null("Shadow")
	if shadow != null:
		shadow.visible = false
	var aura: Node = boss.get_node_or_null("Aura")
	if aura != null:
		aura.create_tween().tween_property(aura, "energy", 0.0, 1.5)


## A piece of him: a mask in the shape of `poly` (his local space) with a
## copy of him inside, so only that piece of him shows.
func _piece(poly: PackedVector2Array) -> Polygon2D:
	var mask := Polygon2D.new()
	mask.polygon = poly
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.add_child(_copy_of_boss())
	arena.add_child(mask)
	mask.global_position = boss.global_position
	mask.y_sort_enabled = false
	mask.z_index = 2
	_copies.append(mask)
	return mask


## CUT IN TWO along the last cut: the top slides off and topples, the
## bottom slumps, blood fountains from the wound.
func _split(angle: float) -> void:
	var c := Vector2(0, -boss.body_center)
	var d := Vector2.from_angle(angle)
	var n := d.orthogonal()
	if n.y > 0.0:
		n = -n   # n points UP: the top half
	var big: float = 600.0
	var top := _piece(PackedVector2Array([c - d * big, c + d * big, c + d * big + n * big, c - d * big + n * big]))
	var bottom := _piece(PackedVector2Array([c - d * big, c + d * big, c + d * big - n * big, c - d * big - n * big]))
	_hide_boss()
	_sfx("blood_spray", 4.0)
	var slide: Vector2 = d * (1.0 if d.y > 0.0 else -1.0) * 58.0   # slides DOWN the slope of the cut
	var t1 := top.create_tween()
	t1.tween_interval(0.25)
	t1.tween_property(top, "position", top.position + slide, 0.35).set_ease(Tween.EASE_IN)
	t1.tween_property(top, "position", top.position + slide * 2.2 + Vector2(0, boss.body_center * 1.2), 0.45).set_ease(Tween.EASE_IN)
	t1.parallel().tween_property(top, "rotation", 0.9 * signf(slide.x), 0.45).set_ease(Tween.EASE_IN)
	t1.tween_callback(func(): _sfx("slam", 0.0, 0.05, 0.8))
	var t2 := bottom.create_tween()
	t2.tween_interval(0.7)
	t2.tween_property(bottom, "scale", Vector2(1.05, 0.88), 0.25)
	t2.tween_property(bottom, "modulate", Color(0.55, 0.5, 0.5), 1.2)
	# Blood fountains from the wound, again and again.
	for k in 8:
		var spot: Vector2 = boss.global_position + c + d * randf_range(-40.0, 40.0)
		var delay: float = 0.05 + k * 0.12
		get_tree().create_timer(delay, true, false, true).timeout.connect(func():
			GameFeel.blood(arena, spot, boss.global_position, n.rotated(randf_range(-0.7, 0.7)), 2.4))


## SHATTERED: he flashes white and bursts into pieces that fly and fall.
func _shatter() -> void:
	var w: float = maxf(boss.head_height * 0.55, 60.0)
	var top: float = -boss.head_height - 30.0
	var cols: int = 4
	var rows: int = 5
	var grid: Array = []
	for r in rows + 1:
		var row: Array = []
		for col in cols + 1:
			var p := Vector2(lerpf(-w, w, float(col) / cols), lerpf(top, 10.0, float(r) / rows))
			if col > 0 and col < cols and r > 0 and r < rows:
				p += Vector2(randf_range(-12, 12), randf_range(-12, 12))
			row.append(p)
		grid.append(row)
	_sfx("crumble", 4.0)
	var center := Vector2(0, -boss.body_center)
	for r in rows:
		for col in cols:
			var a: Vector2 = grid[r][col]
			var b: Vector2 = grid[r][col + 1]
			var c: Vector2 = grid[r + 1][col + 1]
			var e: Vector2 = grid[r + 1][col]
			for tri in [[a, b, c], [a, c, e]]:
				var mid: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
				# Each piece's own middle is its pivot, so it can spin.
				var poly := PackedVector2Array([tri[0] - mid, tri[1] - mid, tri[2] - mid])
				var piece := _piece(poly)
				piece.get_child(0).position = -mid
				piece.global_position = boss.global_position + mid
				piece.modulate = Color(3, 3, 3)
				piece.create_tween().tween_property(piece, "modulate", Color.WHITE, 0.25)
				var out: Vector2 = (mid - center)
				out = out.normalized() if out.length() > 1.0 else Vector2.UP
				_shards.append({"node": piece, "vel": out * randf_range(160.0, 460.0) + Vector2(0, randf_range(-380.0, -140.0)), "spin": randf_range(-9.0, 9.0), "floor": boss.global_position.y + randf_range(-10.0, 40.0)})
				_fade_out(piece, 1.2, randf_range(1.6, 2.6))
	_hide_boss()
	GameFeel.impact(arena, boss.global_position + center, Vector2.ZERO, Color(1.0, 0.9, 0.7), 3.0)
	for k in 4:
		GameFeel.blood(arena, boss.global_position + center, boss.global_position, Vector2.from_angle(randf() * TAU), 2.0)


## BURNED TO ASH: he blackens, and the dark eats him from the top down in a
## line of fire, embers swirling up into the dark.
func _ash() -> void:
	var w: float = maxf(boss.head_height * 0.8, 90.0)
	var top: float = -boss.head_height - 50.0
	_ash_edge = top
	_ash_mask = _piece(PackedVector2Array([Vector2(-w, top), Vector2(w, top), Vector2(w, 40), Vector2(-w, 40)]))
	_ash_mask.set_meta("w", w)
	_hide_boss()
	var copy: Node2D = _ash_mask.get_child(0)
	copy.modulate = Color(2.5, 1.6, 1.0)
	copy.create_tween().tween_property(copy, "modulate", Color(0.22, 0.12, 0.1), 0.6)
	_sfx("crumble", 0.0, 0.0, 1.3)
	_sfx("vanish", 4.0, 0.0, 0.6)
	_sfx("thunder", -4.0, 0.0, 1.4)
	_ash_active = true


func _burn_ash(delta: float) -> void:
	var w: float = _ash_mask.get_meta("w")
	_ash_edge += delta * (boss.head_height + 90.0) / 1.7
	if _ash_edge >= 40.0:
		_ash_active = false
		_ash_mask.queue_free()
		return
	_ash_mask.polygon = PackedVector2Array([Vector2(-w, _ash_edge), Vector2(w, _ash_edge), Vector2(w, 40), Vector2(-w, 40)])
	# Embers from the burning edge.
	for k in 3:
		var e := Polygon2D.new()
		var s: float = randf_range(2.0, 4.5)
		e.polygon = PackedVector2Array([Vector2(-s, 0), Vector2(0, -s), Vector2(s, 0), Vector2(0, s)])
		e.color = [Color(1.0, 0.55, 0.15), Color(1.0, 0.8, 0.3), Color(0.9, 0.2, 0.08)].pick_random()
		e.material = GameFeel.unshaded()
		e.z_index = 70
		arena.add_child(e)
		e.global_position = boss.global_position + Vector2(randf_range(-w * 0.6, w * 0.6), _ash_edge)
		_embers.append({"node": e, "vel": Vector2(randf_range(-30, 30), randf_range(-150, -60)), "seed": randf() * 10.0})
