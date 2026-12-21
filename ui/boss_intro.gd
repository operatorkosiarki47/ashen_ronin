extends CanvasLayer
## THE BOSS INTRO: plays once when you PICK a boss (from the menu or "Next
## fight"), not when you fight him again. The game holds still, black bars
## slide in, the camera looks at him, his name and the place appear, and he
## says one line. [Esc] skips it.
## (Boss rush: a shorter version, name only.)

## One line per boss, by arena key (effects/music.gd key_for_scene).
const LINES := {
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

const LENGTH: float = 5.4        # the whole intro
const SHORT_LENGTH: float = 2.4  # boss rush
const BAR_HEIGHT: float = 130.0

var boss: Node2D
var place: String = ""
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
	_name = _label(boss.display_name if boss != null else "", 64, Color(0.97, 0.86, 0.6), screen, screen.y * 0.62)
	_place = _label(("—  " + place.capitalize() + "  —") if place != "" else "", 20, Color(0.8, 0.62, 0.45), screen, screen.y * 0.62 + 78)
	_line = _label("" if short else LINES.get(_key(), ""), 22, Color(0.9, 0.88, 0.85), screen, screen.y - BAR_HEIGHT * 0.5 - 16)
	_line.visible_ratio = 0.0
	_hint = _label("[Esc]  skip", 14, Color(0.6, 0.58, 0.55), screen, screen.y - 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.offset_right = -30
	for l in [_name, _place]:
		l.modulate.a = 0.0
	# A camera of its own, looking at the boss.
	if boss != null:
		_camera = Camera2D.new()
		_camera.name = "IntroCamera"
		_camera.process_mode = Node.PROCESS_MODE_ALWAYS
		_camera.zoom = Vector2.ONE * 1.15
		get_parent().add_child(_camera)
		_camera.global_position = boss.global_position + Vector2(0, -80)
		_camera.make_current()
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play("slam", -4.0, 0.0, 0.6)


func _key() -> String:
	var path: String = get_parent().scene_file_path if get_parent() != null else ""
	return path.get_file().get_basename().trim_suffix("_arena")


func _bar(pos: Vector2, width: float) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 1)
	bar.position = pos
	bar.size = Vector2(width, BAR_HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	return bar


func _label(text: String, font_size: int, color: Color, screen: Vector2, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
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
