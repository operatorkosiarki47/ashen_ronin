extends CanvasLayer
## THE BOSS INTRO: plays once when you PICK a boss (from the menu or "Next
## fight"), not when you fight him again. The game holds still, black bars
## slide in, the camera looks at him, his name and the place appear, and he
## says one line. [Esc] skips it.
## (Boss rush: a shorter version, name only.)

## One line per boss, by arena key (effects/music.gd key_for_scene).
const LINES := {
	"black_sun": "(It has no mouth. You hear it all the same: COME CLOSER. BE THE LAST LIGHT I EAT.)",
	"duo_gaolers": "\"Two cells are empty. Pick one, before we pick for you.\"",
	"duo_blade_arrow": "\"Watch my blade. Do not think about the arrow.\"",
	"duo_bride_grave": "\"One of us will dance with you. The other one is digging.\"",
	"duo_smoke_prayer": "\"Pray, little ronin. She likes it when they pray.\"",
	"duo_thunder_bronze": "\"The bell calls. The sky answers. You only have to die.\"",
	"ronin": "\"You came all this way to fight yourself.\"",
	"warden": "\"None leave the Keep. The forge has room for one more.\"",
	"jailer": "\"Another prisoner... Come closer. Closer.\"",
	"rhino": "(It paws at the stone. It has your scent.)",
	"archer": "\"I have never needed a second arrow.\"",
	"duelist": "\"Raise your blade. I will show you what you look like.\"",
	"monk": "\"Pain is a prayer. Let us pray together.\"",
	"widow": "\"Dance with me, little ronin. The ice is thin.\"",
	"shaman": "\"The sky answers me. Who answers you?\"",
	"reaper": "\"Every swing you make, I have already seen.\"",
	"fox": "\"Over here... no. Behind you.\"",
	"toller": "\"When the bell tolls its last, it tolls for you.\"",
}

const Gothic = preload("res://ui/gothic.gd")

const LENGTH: float = 5.4        # the whole intro
const SHORT_LENGTH: float = 2.4  # boss rush
const BAR_HEIGHT: float = 104.0

var boss: Node2D
var other: Node2D = null     # two at once (levels/duo_arena.gd)
var line_key: String = ""    # whose line he says ("" = this arena's)
var place: String = ""
var title: String = ""       # (instead of his name)
var short: bool = false

var _t: float = 0.0
var _done: bool = false
var _camera: Camera2D
var _top: ColorRect
var _bottom: ColorRect
var _name: Label
var _place: Label
var _line: Label
var _hint: Label
var _art: Control        # his kanji, burnt faintly into the air, and the brambles
var _soot: ColorRect
var _sun: ColorRect


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		music.clear_while_paused = true
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_top = _bar(Vector2(0, -BAR_HEIGHT), screen.x)
	_bottom = _bar(Vector2(0, screen.y), screen.x)
	var y: float = screen.y * 0.715
	_soot = Gothic.soot(Rect2(screen.x * 0.5 - 520, y - 120, 1040, 230), 0.72, Vector2(260, 80))
	add_child(_soot)
	_sun = Gothic.eclipse(Vector2(screen.x * 0.5, y - 96), 40.0, Color(0.55, 0.47, 0.38), 1.1)
	add_child(_sun)
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.position = Vector2(screen.x * 0.5, y)
	_art.draw.connect(_draw_art)
	add_child(_art)
	_name = _label(title if title != "" else (boss.display_name if boss != null else ""), 60 if title.length() < 24 else 50, Gothic.BONE, screen, y, 9)
	_place = _label(place.capitalize() if place != "" else "", 19, Gothic.ASH, screen, y + 60, 5)
	_line = _label("" if short else LINES.get(_key(), ""), 22, Gothic.BONE, screen, screen.y - BAR_HEIGHT * 0.5 - 12, 0, true)
	_line.visible_ratio = 0.0
	_hint = _label("[Esc]  skip", 12, Gothic.DIM, screen, screen.y - 22)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.position.x = -30
	for l in [_name, _place, _art, _soot, _sun]:
		l.modulate.a = 0.0
	# A camera of its own, looking at the boss.
	if boss != null:
		_camera = Camera2D.new()
		_camera.name = "IntroCamera"
		_camera.process_mode = Node.PROCESS_MODE_ALWAYS
		_camera.zoom = Vector2.ONE * 1.15
		get_parent().add_child(_camera)
		_camera.global_position = (boss.global_position if other == null else (boss.global_position + other.global_position) * 0.5) + Vector2(0, -4)   # (he stands above his name)
		_camera.make_current()
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play("slam", -4.0, 0.0, 0.6)


func _key() -> String:
	if line_key != "":
		return line_key
	var path: String = get_parent().scene_file_path if get_parent() != null else ""
	return path.get_file().get_basename().trim_suffix("_arena")


func _bar(pos: Vector2, width: float) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 1)
	bar.position = pos
	bar.size = Vector2(width, BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	# Its edge is torn and burnt, not cut.
	var tear := Control.new()
	tear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var up: bool = pos.y > 0.0
	tear.draw.connect(func(): _draw_tear(tear, width, up))
	bar.add_child(tear)
	return bar


func _label(text: String, font_size: int, color: Color, screen: Vector2, y: float, spaced: int = 0, italic: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Gothic.letter(l, font_size, color, spaced, italic)
	l.position = Vector2(0, y - font_size * 0.7)
	l.size = Vector2(screen.x, font_size * 1.5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	var length: float = SHORT_LENGTH if short else LENGTH
	var screen: Vector2 = get_viewport().get_visible_rect().size
	# Bars slide in, and out at the end.
	var bars: float = clampf(_t / 0.45, 0.0, 1.0) * clampf((length - _t) / 0.45, 0.0, 1.0)
	bars = 1.0 - pow(1.0 - bars, 3.0)
	_top.position.y = -BAR_HEIGHT * (1.0 - bars)
	_bottom.position.y = screen.y - BAR_HEIGHT * bars
	# The name, then the place, then his words.
	var fade_out: float = clampf((length - 0.5 - _t) / 0.4, 0.0, 1.0)
	_name.modulate.a = clampf((_t - 0.35) / 0.5, 0.0, 1.0) * fade_out
	_place.modulate.a = clampf((_t - 0.8) / 0.5, 0.0, 1.0) * fade_out
	_soot.modulate.a = _name.modulate.a
	_sun.modulate.a = _name.modulate.a
	_art.modulate.a = clampf((_t - 0.5) / 0.9, 0.0, 1.0) * fade_out
	_line.visible_ratio = clampf((_t - 1.4) / 1.6, 0.0, 1.0)
	_line.modulate.a = fade_out
	_hint.modulate.a = fade_out
	if _camera != null:
		_camera.zoom = Vector2.ONE * lerpf(1.15, 1.35, clampf(_t / length, 0.0, 1.0))
	if _t >= length:
		finish()


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish()


## The fight begins (also when skipped).
func finish() -> void:
	if _done:
		return
	_done = true
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		music.clear_while_paused = false
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.get("camera") != null:
		player.camera.make_current()
	if _camera != null:
		_camera.queue_free()
	get_tree().paused = false
	queue_free()


## The torn edge of a black bar.
func _draw_tear(ci: Control, width: float, up: bool) -> void:
	var n: int = int(width / 9.0)
	var s: float = -1.0 if up else 1.0
	var y0: float = 0.0 if up else BAR_HEIGHT
	for i in n:
		var a: float = 3.0 + 9.0 * Gothic._h(i * 1.3 + y0) * Gothic._h(i * 0.31 + 4.0)
		var b: float = 3.0 + 9.0 * Gothic._h((i + 1) * 1.3 + y0) * Gothic._h((i + 1) * 0.31 + 4.0)
		var x: float = width * i / n
		var x2: float = width * (i + 1) / n
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y0 - s), Vector2(x2, y0 - s), Vector2(x2, y0 + s * b), Vector2(x, y0 + s * a)]), Color.BLACK)
		if Gothic._h(i * 7.7 + y0) > 0.93:
			ci.draw_circle(Vector2(x, y0 + s * (a + 0.5)), 1.1, Color(Gothic.EMBER, 0.8))


## His kanji in the black sun, and brambles to both sides of the place's name.
func _draw_art() -> void:
	var f: Font = Gothic.brush()
	var kanji: String = Gothic.kanji_for(get_parent().scene_file_path if get_parent() != null else "")
	var w: float = f.get_string_size(kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	_art.draw_string(f, Vector2(-w * 0.5, -80), kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Gothic.BONE)
	for s in [-1.0, 1.0]:
		Gothic.thorns(_art, Vector2(s * 62, -96), Vector2(s * 330, -94), 13.0, Color(Gothic.TARNISH, 0.85), 1.0 + s)
	Gothic.hairline(_art, Vector2(-240, 43), Vector2(240, 43), Color(Gothic.TARNISH, 0.9), 1.3)
