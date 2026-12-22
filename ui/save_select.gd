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
	_logo.position = Vector2(140, 250)
	_logo.size = Vector2(900, 300)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.draw.connect(_draw_logo)
	add_child(_logo)
	_prompt = Kit.label("PRESS ANY KEY", 26, Kit.PAPER)
	_prompt.name = "Prompt"
	_prompt.add_theme_font_override("font", Kit.title_font())
	_prompt.position = Vector2(286, 640)
	add_child(_prompt)
	# The files (shown after a key).
	_files = Control.new()
	_files.name = "Files"
	_files.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_files.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_files.visible = false
	add_child(_files)
	var head: Control = Kit.header("GAME FILES", "記", "Every boss remembers how you fought him, file by file.")
	head.position = Vector2(120, 34)
	head.size = Vector2(1000, 118)
	_files.add_child(head)
	var col := VBoxContainer.new()
	col.position = Vector2(120, 220)
	col.add_theme_constant_override("separation", 16)
	_files.add_child(col)
	var progress: Node = get_node("/root/Progress")
	for n in range(1, progress.SLOTS + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		col.add_child(row)
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", Kit.panel_style(false, 0.75))
		row.add_child(frame)
		var play = MenuItem.new()
		play.name = "File%d" % n
		play.font_size = 38
		play.custom_minimum_size = Vector2(900, 112)
		play.pressed.connect(func(): _open(n))
		frame.add_child(play)
		var erase = MenuItem.new()
		erase.name = "Erase%d" % n
		erase.quiet = true
		erase.font_size = 22
		erase.custom_minimum_size = Vector2(230, 112)
		erase.pressed.connect(func(): _erase(n))
		row.add_child(erase)
		_rows.append([play, erase])
	var quit = MenuItem.new()
	quit.name = "Quit"
	quit.title = "QUIT"
	quit.quiet = true
	quit.font_size = 28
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
	var layer := CanvasLayer.new()
	layer.layer = 4
	var fx := ColorRect.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/post_fx.gdshader")
	mat.set_shader_parameter("vignette", 0.4)
	mat.set_shader_parameter("saturation", 0.9)
	mat.set_shader_parameter("tint", Color(1, 0.96, 0.92))
	fx.material = mat
	layer.add_child(fx)
	add_child(layer)
	GameFeel.add_glow(self)


func _draw_logo() -> void:
	var bf: Font = Kit.brush_font()
	var tf: Font = Kit.title_font()
	# The red seal.
	_logo.draw_rect(Rect2(0, 20, 120, 120), Color(0.62, 0.07, 0.05))
	_logo.draw_rect(Rect2(6, 26, 108, 108), Color(0.9, 0.75, 0.55, 0.9), false, 2.0)
	_logo.draw_string(bf, Vector2(4, 124), "灰", HORIZONTAL_ALIGNMENT_LEFT, -1, 108, Color(0.97, 0.9, 0.8))
	_logo.draw_string(tf, Vector2(156, 124), "ASHEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(0, 0, 0, 0.75))
	_logo.draw_string(tf, Vector2(150, 118), "ASHEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Kit.GOLD)
	_logo.draw_string(tf, Vector2(156, 244), "RONIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Color(0, 0, 0, 0.75))
	_logo.draw_string(tf, Vector2(150, 238), "RONIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 120, Kit.GOLD)
	Kit.ornament(_logo, Vector2(150, 278), Vector2(760, 278))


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
			line += "  ·  %d trophies" % info.achievements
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
