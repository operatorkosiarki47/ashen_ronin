extends Control
## THE FIRST SCREEN: the title over the living painting, "Press any key",
## then your game file (or a new one).
## Each file keeps its own progress, achievements, settings, and what every
## boss has learned about you (effects/progress.gd, GAME FILES).
## Then the main menu opens.

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const Kit = preload("res://ui/menu_kit.gd")
const MenuItem = preload("res://ui/menu_item.gd")
const Backdrop = preload("res://ui/menu_backdrop.gd")
const Gothic = preload("res://ui/gothic.gd")

var _rows: Array = []          # [play button, erase button] per file
var _erase_armed: int = 0      # file whose Erase was pressed once (press again to erase)
var _erase_timer: float = 0.0
var _title_phase: bool = true  # showing "Press any key"
var _t: float = 0.0
var _logo: Control
var _prompt: Label
var _files: Control
var _hints: HBoxContainer
var _backdrop: Control


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)
	get_tree().paused = false
	Engine.time_scale = 1.0
	var music: Node = get_node_or_null("/root/Music")
	if music != null and music.current != "menu":
		music.play_theme("menu")
	_backdrop = Backdrop.new()
	_backdrop.shade_left = 0.55
	add_child(_backdrop)
	# The logo, big.
	_logo = Control.new()
	_logo.name = "Logo"
	_logo.position = Vector2(120, 190)
	_logo.size = Vector2(900, 420)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.draw.connect(_draw_logo)
	_logo.add_child(Kit.gold_text("ASHEN", 168, Vector2(0, 150)))
	_logo.add_child(Kit.gold_text("RONIN", 168, Vector2(0, 306)))
	add_child(_logo)
	_prompt = Kit.label("PRESS ANY KEY", 30, Kit.PAPER)
	_prompt.name = "Prompt"
	_prompt.add_theme_font_override("font", Gothic.font(6))
	_prompt.position = Vector2(128, 640)
	add_child(_prompt)
	# The files (shown after a key).
	_files = Control.new()
	_files.name = "Files"
	_files.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_files.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_files.visible = false
	add_child(_files)
	var head: Control = Kit.header("GAME FILES", "記", "Every boss remembers how you fought him, file by file.")
	head.position = Vector2(110, 34)
	head.size = Vector2(1000, 118)
	_files.add_child(head)
	var col := VBoxContainer.new()
	col.position = Vector2(110, 196)
	col.add_theme_constant_override("separation", 16)
	_files.add_child(col)
	var progress: Node = get_node("/root/Progress")
	for n in range(1, progress.SLOTS + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		col.add_child(row)
		var slab := Control.new()
		slab.name = "Slab%d" % n
		slab.custom_minimum_size = Vector2(980, 196)
		slab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slab)
		Kit.frame(slab, {"shape": 0, "seed": n * 0.31, "fill": Color(0.034, 0.034, 0.039, 0.82)})
		var play = MenuItem.new()
		play.name = "File%d" % n
		play.font_size = 44
		play.position = Vector2(26, 12)
		play.custom_minimum_size = Vector2(920, 104)
		play.pressed.connect(func(): _open(n))
		slab.add_child(play)
		var wall := Control.new()      # eleven candles: one goes out for each boss slain
		wall.name = "Candles"
		wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wall.position = Vector2(66, 174)
		wall.draw.connect(func(): _draw_candles(wall, n))
		slab.add_child(wall)
		var erase = MenuItem.new()
		erase.name = "Erase%d" % n
		erase.quiet = true
		erase.font_size = 24
		erase.custom_minimum_size = Vector2(290, 60)
		erase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		erase.pressed.connect(func(): _erase(n))
		row.add_child(erase)
		_rows.append([play, erase])
	var quit = MenuItem.new()
	quit.name = "Quit"
	quit.title = "QUIT"
	quit.quiet = true
	quit.font_size = 32
	quit.custom_minimum_size = Vector2(300, 60)
	quit.pressed.connect(func(): get_tree().quit())
	col.add_child(quit)
	_hints = Kit.hint_bar([])
	_hints.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hints.offset_left = -1300
	_hints.offset_right = -60
	_hints.offset_top = -72
	_hints.offset_bottom = -36
	add_child(_hints)
	_add_screen_fx()
	_refresh()


## Laid out for 1920 x 1080, scaled to the window.
func _fit() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var k: float = vp.y / 1080.0
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	scale = Vector2(k, k)
	size = vp / k
	position = Vector2.ZERO


func _add_screen_fx() -> void:
	GameFeel.add_glow(self)   # (the painting has its own dark edges; the words stay clear)


func _draw_logo() -> void:
	Kit.thorn_line(_logo, Vector2(330, 366), 660.0)


func _draw_candles(wall: Control, n: int) -> void:
	var dead: int = int(get_node("/root/Progress").slot_info(n).get("slain", 0))
	var t: float = Time.get_ticks_msec() / 1000.0
	Gothic.hairline(wall, Vector2(-30, 2), Vector2(560, 2), Kit.GOLD_DIM, 1.4)
	for i in 11:
		Kit.candle(wall, Vector2(i * 48.0, 0), 27.0 + 9.0 * absf(sin(i * 2.3)), i >= dead, t, i * 0.37 + n, 0.9)
	wall.get_tree().process_frame.connect(wall.queue_redraw, CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
	_t += delta
	if _title_phase:
		_prompt.modulate.a = 0.45 + 0.55 * absf(sin(_t * 1.8))
	if _erase_timer > 0.0:
		_erase_timer -= delta
		if _erase_timer <= 0.0:
			_erase_armed = 0
			_refresh()


func _input(event: InputEvent) -> void:
	if not _title_phase:
		if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
			get_viewport().set_input_as_handled()
			_show_title()
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventJoypadButton and event.pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		_show_files()


## Any key: the logo steps aside and the files come in.
func _show_files() -> void:
	_title_phase = false
	Kit.play(self, "ui_select", -6.0)
	_prompt.visible = false
	_files.visible = true
	_files.modulate.a = 0.0
	_files.position.x = 40.0
	var t := create_tween().set_parallel()
	t.tween_property(_logo, "modulate:a", 0.0, 0.2)
	t.tween_property(_files, "modulate:a", 1.0, 0.25).set_delay(0.1)
	t.tween_property(_files, "position:x", 0.0, 0.3).set_delay(0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_backdrop.set_shade(1.0, 0.5)
	Kit.set_hints(_hints, [["↑↓", "Choose"], ["Enter", "Play"], ["Esc", "Title"]])
	_rows[_last_played() - 1][0].grab_focus()


func _show_title() -> void:
	_title_phase = true
	Kit.play(self, "ui_back", -6.0)
	_files.visible = false
	_logo.modulate.a = 1.0
	_prompt.visible = true
	_backdrop.set_shade(0.55, 0.0)
	Kit.set_hints(_hints, [])
	var f: Control = get_viewport().gui_get_focus_owner()
	if f != null:
		f.release_focus()


func _refresh() -> void:
	var progress: Node = get_node("/root/Progress")
	for i in _rows.size():
		var n: int = i + 1
		var play = _rows[i][0]
		var erase = _rows[i][1]
		var info: Dictionary = progress.slot_info(n)
		play.title = "FILE %d" % n
		if info.is_empty():
			play.subtitle = "New game.  The ash is still warm."
			play.badge = ""
			erase.visible = false
		else:
			var line: String = "%d / 11 slain" % info.slain
			if info.hard > 0:
				line += "  ·  %d on hard" % info.hard
			line += "  ·  %d %s" % [info.achievements, "trophy" if info.achievements == 1 else "trophies"]
			if info.learned > 0:
				line += "  ·  %d %s you" % [info.learned, "boss knows" if info.learned == 1 else "bosses know"]
			play.subtitle = line
			play.badge = _when(info.played)
			erase.visible = true
			erase.title = "REALLY ERASE?" if _erase_armed == n else "ERASE"
		play.queue_redraw()
		erase.queue_redraw()


func _when(unix: float) -> String:
	if unix <= 0.0:
		return ""
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(int(unix + Time.get_time_zone_from_system().bias * 60))
	var months := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return "%d %s %d, %02d:%02d" % [d.day, months[d.month - 1], d.year, d.hour, d.minute]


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
	Kit.play(self, "ui_select", -4.0)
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
