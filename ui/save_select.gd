extends Control
## THE FIRST SCREEN: pick your game file (or start a new one).
## Each file keeps its own progress, achievements, settings, and what every
## boss has learned about you (effects/progress.gd, GAME FILES).
## Then the main menu opens.

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const GOLD := Color(0.85, 0.72, 0.5)
const DIM := Color(0.62, 0.6, 0.58)

var _rows: Array = []          # [play button, erase button] per file
var _erase_armed: int = 0      # file whose Erase was pressed once (press again to erase)
var _erase_timer: float = 0.0
var _embers: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Engine.time_scale = 1.0
	var music: Node = get_node_or_null("/root/Music")
	if music != null and music.current != "menu":
		music.play_theme("menu")
	for i in 70:
		_embers.append([Vector2(randf(), randf()), randf_range(0.02, 0.07), randf_range(1.0, 2.6), randf() * TAU])
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	var title := Label.new()
	title.text = "ASHEN RONIN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 10)
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Choose your game file. Every boss remembers how you fought him, file by file."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", DIM)
	box.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	box.add_child(gap)
	var progress: Node = get_node("/root/Progress")
	for n in range(1, progress.SLOTS + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		box.add_child(row)
		var play := Button.new()
		play.name = "File%d" % n
		play.custom_minimum_size = Vector2(700, 96)
		play.alignment = HORIZONTAL_ALIGNMENT_LEFT
		play.add_theme_font_size_override("font_size", 19)
		play.pressed.connect(func(): _open(n))
		row.add_child(play)
		var erase := Button.new()
		erase.name = "Erase%d" % n
		erase.custom_minimum_size = Vector2(130, 96)
		erase.pressed.connect(func(): _erase(n))
		row.add_child(erase)
		_rows.append([play, erase])
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap2)
	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(0, 42)
	quit.pressed.connect(func(): get_tree().quit())
	box.add_child(quit)
	_refresh()
	_rows[_last_played() - 1][0].grab_focus()


func _process(delta: float) -> void:
	if _erase_timer > 0.0:
		_erase_timer -= delta
		if _erase_timer <= 0.0:
			_erase_armed = 0
			_refresh()
	for e in _embers:
		e[0].y -= e[1] * delta * 0.25
		e[0].x += sin(Time.get_ticks_msec() / 1000.0 * 0.6 + e[3]) * delta * 0.004
		if e[0].y < -0.02:
			e[0] = Vector2(randf(), 1.02)
	queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.045, 0.04, 0.05))
	draw_rect(Rect2(0, s.y * 0.82, s.x, s.y * 0.18), Color(0.07, 0.05, 0.05))
	# A pale moon and rising embers, like the main menu.
	draw_circle(Vector2(s.x * 0.78, s.y * 0.2), 70.0, Color(0.9, 0.85, 0.75, 0.06))
	draw_circle(Vector2(s.x * 0.78, s.y * 0.2), 46.0, Color(0.92, 0.86, 0.76, 0.12))
	for e in _embers:
		var a: float = 0.35 + 0.35 * sin(Time.get_ticks_msec() / 300.0 + e[3])
		draw_circle(e[0] * s, e[2], Color(1.0, 0.45, 0.15, a))


func _refresh() -> void:
	var progress: Node = get_node("/root/Progress")
	for i in _rows.size():
		var n: int = i + 1
		var play: Button = _rows[i][0]
		var erase: Button = _rows[i][1]
		var info: Dictionary = progress.slot_info(n)
		if info.is_empty():
			play.text = "   FILE %d\n   New game" % n
			erase.visible = false
		else:
			var line: String = "%d / 11 bosses slain" % info.slain
			if info.hard > 0:
				line += "   ·   %d on hard" % info.hard
			line += "   ·   %d achievements" % info.achievements
			if info.learned > 0:
				line += "   ·   %d %s you" % [info.learned, "boss knows" if info.learned == 1 else "bosses know"]
			play.text = "   FILE %d\n   %s\n   %s" % [n, line, _when(info.played)]
			erase.visible = true
			erase.text = "Really\nerase?" if _erase_armed == n else "Erase"
			erase.add_theme_color_override("font_color", Color(1.0, 0.35, 0.3) if _erase_armed == n else DIM)


func _when(unix: float) -> String:
	if unix <= 0.0:
		return ""
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix + Time.get_time_zone_from_system().bias * 60))
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "Last played %d %s %d, %02d:%02d" % [d.day, months[d.month - 1], d.year, d.hour, d.minute]


## The file played most recently (to put the focus on it).
func _last_played() -> int:
	var progress: Node = get_node("/root/Progress")
	var best: int = 1
	var when: float = -1.0
	for n in range(1, progress.SLOTS + 1):
		var info: Dictionary = progress.slot_info(n)
		if not info.is_empty() and info.played > when:
			when = info.played
			best = n
	return best


func _open(n: int) -> void:
	get_node("/root/Sfx").play("deflect", -4.0, 0.0, 0.8)
	get_node("/root/Progress").use_slot(n)
	get_tree().change_scene_to_file(MAIN_MENU)


## Erase: press once to arm it (it turns red), again within 3 s to erase.
func _erase(n: int) -> void:
	if _erase_armed != n:
		_erase_armed = n
		_erase_timer = 3.0
		get_node("/root/Sfx").play("chain", -8.0, 0.05, 0.7)
		_refresh()
		return
	_erase_armed = 0
	get_node("/root/Progress").delete_slot(n)
	get_node("/root/Sfx").play("crumble", -6.0)
	_refresh()
	_rows[n - 1][0].grab_focus()
