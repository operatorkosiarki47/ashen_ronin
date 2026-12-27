extends VBoxContainer
## The settings panel: volume sliders, mute, the deflect ring, screen shake / flash strength, colour-blind colours.
## Changes are heard immediately and saved when you close the panel.

signal closed

@onready var master_slider: HSlider = $MasterRow/Slider
@onready var master_value: Label = $MasterRow/Value
@onready var sfx_slider: HSlider = $SfxRow/Slider
@onready var sfx_value: Label = $SfxRow/Value
@onready var music_slider: HSlider = $MusicRow/Slider
@onready var music_value: Label = $MusicRow/Value
@onready var mute_box: CheckBox = $MuteBox
@onready var ring_box: CheckBox = $RingBox   # the deflect timing ring around the hero
@onready var shake_slider: HSlider = $ShakeRow/Slider
@onready var shake_value: Label = $ShakeRow/Value
@onready var flash_slider: HSlider = $FlashRow/Slider
@onready var flash_value: Label = $FlashRow/Value
@onready var colorblind_box: CheckBox = $ColorblindBox
@onready var back_button: Button = $BackButton

var _last_preview_ms: int = -1000

## Set before it enters the tree: the main menu shows it bigger.
var big: float = 1.0

const Kit = preload("res://ui/menu_kit.gd")
const Gothic = preload("res://ui/gothic.gd")
var _columns: HBoxContainer


func _ready() -> void:
	_dress()
	# Show the current settings (sliders go 0-100, settings are 0.0-1.0).
	master_slider.value = Settings.master_volume * 100.0
	sfx_slider.value = Settings.sfx_volume * 100.0
	music_slider.value = Settings.music_volume * 100.0
	mute_box.button_pressed = Settings.muted
	_update_labels()
	master_slider.value_changed.connect(func(v: float):
		Settings.set_master_volume(v / 100.0)
		_update_labels()
		_preview())
	sfx_slider.value_changed.connect(func(v: float):
		Settings.set_sfx_volume(v / 100.0)
		_update_labels()
		_preview())
	music_slider.value_changed.connect(func(v: float):
		Settings.set_music_volume(v / 100.0)
		_update_labels())
	mute_box.toggled.connect(func(on: bool):
		Settings.set_muted(on)
		_update_labels())
	ring_box.button_pressed = Settings.deflect_ring
	ring_box.toggled.connect(func(on: bool): Settings.deflect_ring = on)
	shake_slider.value = Settings.shake_amount * 100.0
	flash_slider.value = Settings.flash_amount * 100.0
	colorblind_box.button_pressed = Settings.colorblind
	shake_slider.value_changed.connect(func(v: float):
		Settings.shake_amount = v / 100.0
		Settings.apply()
		_update_labels())
	flash_slider.value_changed.connect(func(v: float):
		Settings.flash_amount = v / 100.0
		Settings.apply()
		_update_labels())
	colorblind_box.toggled.connect(func(on: bool): Settings.colorblind = on)
	_add_controls()
	_update_labels()
	back_button.pressed.connect(close)


func open() -> void:
	visible = true
	master_slider.grab_focus()  # arrow keys work too


func close() -> void:
	if not visible:
		return
	if _controls != null and _controls.visible:
		_show_controls(false)
		return
	Settings.save_settings()
	visible = false
	closed.emit()


func _update_labels() -> void:
	master_value.text = "%d%%" % int(master_slider.value)
	sfx_value.text = "%d%%" % int(sfx_slider.value)
	music_value.text = "%d%%" % int(music_slider.value)
	if shake_value != null:
		shake_value.text = "%d%%" % int(shake_slider.value)
		flash_value.text = "%d%%" % int(flash_slider.value)
	# Greyed out while muted, so it's obvious why it's silent.
	var alpha: float = 0.45 if mute_box.button_pressed else 1.0
	for slider in [master_slider, sfx_slider, music_slider]:
		slider.get_parent().modulate.a = alpha


# ============================ THE LOOK ============================
## Two columns of carved words: what you hear, what you see. Sliders are nails
## on a line, switches are candles. (Same in the main menu and the pause menu.)
func _dress() -> void:
	add_theme_constant_override("separation", int(12 * big))
	Gothic.letter($Title, int(40 * big), Gothic.BONE, 8)
	_columns = HBoxContainer.new()
	_columns.name = "Columns"
	_columns.add_theme_constant_override("separation", int(76 * big))
	add_child(_columns)
	move_child(_columns, 1)
	var heard: VBoxContainer = _column("SOUND")
	var seen: VBoxContainer = _column("SIGHT")
	for n in ["MasterRow", "SfxRow", "MusicRow", "MuteBox"]:
		get_node(n).reparent(heard, false)
	for n in ["ShakeRow", "FlashRow", "RingBox", "ColorblindBox"]:
		get_node(n).reparent(seen, false)
	_add_graphics(seen)
	colorblind_box.text = "Colour-blind colours"
	var h: float = 40.0 * big
	for slider in [master_slider, sfx_slider, music_slider, shake_slider, flash_slider]:
		var row: HBoxContainer = slider.get_parent()
		row.custom_minimum_size.y = h
		row.add_theme_constant_override("separation", int(14 * big))
		Kit.dress_slider(slider, h)
		var name_label: Label = row.get_node("Name")
		var value: Label = row.get_node("Value")
		name_label.custom_minimum_size.x = 132.0 * big
		value.custom_minimum_size.x = 50.0 * big
		Gothic.letter(name_label, int(18 * big), Color(0.78, 0.755, 0.71))
		Gothic.letter(value, int(18 * big), Kit.GOLD)
		row.draw.connect(func(): Kit.row_mark(row, slider.has_focus()))
		var light := func():
			name_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.9) if slider.has_focus() else Color(0.78, 0.755, 0.71))
			row.queue_redraw()
		slider.focus_entered.connect(light)
		slider.focus_exited.connect(light)
	for box in [mute_box, ring_box, colorblind_box]:
		Kit.dress_check(box, int(18 * big), h)
	_word_button(back_button)


## "Graphics": each press goes to the next one (Auto, High, Medium, Low).
func _add_graphics(into: Control) -> void:
	var b := Button.new()
	b.name = "Graphics"
	b.custom_minimum_size = Vector2(372 * big, 40 * big)
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.add_theme_font_override("font", Gothic.font())
	b.add_theme_font_size_override("font_size", int(18 * big))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Kit.GOLD)
	var l := Label.new()
	l.text = "Graphics"
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Gothic.letter(l, int(18 * big), Color(0.78, 0.755, 0.71))
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.draw.connect(func(): Kit.row_mark(b, b.has_focus()))
	b.mouse_entered.connect(b.grab_focus)
	b.text = Settings.quality_name()
	Settings.graphics_changed.connect(func(_l): b.text = Settings.quality_name())
	b.pressed.connect(func():
		Settings.set_quality(Settings.HIGH if Settings.quality == Settings.AUTO else Settings.quality - 1)
		b.text = Settings.quality_name()
		Kit.play(b, "ui_select", -12.0))
	into.add_child(b)


func _column(title: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(372 * big, 0)
	col.add_theme_constant_override("separation", int(5 * big))
	_columns.add_child(col)
	var head := Control.new()
	head.custom_minimum_size = Vector2(0, 38 * big)
	head.draw.connect(func():
		Gothic.text(head, Vector2(0, 21 * big), title, int(17 * big), Kit.GOLD, 0.0, int(5 * big))
		var x: float = Gothic.font(int(5 * big)).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * big)).x + 12 * big
		Gothic.thorns(head, Vector2(x, 15 * big), Vector2(head.size.x, 15 * big), 9.0 * big, Color(Gothic.TARNISH, 0.9), float(title.length())))
	col.add_child(head)
	return col


## Only words, a stroke of blood when chosen (as in the pause menu).
func _word_button(b: Button) -> void:
	b.custom_minimum_size = Vector2(300 * big, 42 * big)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(load("res://ui/fight_button.gd") as GDScript).dress(b, int(22 * big))
	b.add_theme_color_override("font_color", Color(0.76, 0.735, 0.69))


## Play a sample sound so you can hear the new volume
## (at most every 0.15 s, so dragging doesn't spam it).
func _preview() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_preview_ms < 150:
		return
	_last_preview_ms = now
	Sfx.play("deflect", -4.0)


# ============================ CONTROLS ============================
## "Controls": every action and its key. Click one, press the new key (or
## mouse button). Esc cancels. Keys another action used are swapped.
var _controls: VBoxContainer
var _controls_button: Button
var _key_buttons: Dictionary = {}   # action -> its button
var _listening: String = ""


func _add_controls() -> void:
	_controls_button = Button.new()
	_controls_button.name = "ControlsButton"
	_controls_button.text = "Controls"
	add_child(_controls_button)
	move_child(_controls_button, back_button.get_index())
	_word_button(_controls_button)
	_controls_button.pressed.connect(func(): _show_controls(true))
	_controls = VBoxContainer.new()
	_controls.name = "Controls"
	_controls.add_theme_constant_override("separation", int(10 * big))
	_controls.visible = false
	add_child(_controls)
	move_child(_controls, back_button.get_index())
	var hint := Kit.label("Choose an action, then press its new key or mouse button.  Esc cancels.", int(15 * big), Kit.ASH)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls.add_child(hint)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", int(76 * big))
	grid.add_theme_constant_override("v_separation", int(3 * big))
	_controls.add_child(grid)
	for a in Settings.ACTIONS:
		var key := Button.new()     # the whole row is the button: its key on the right
		key.custom_minimum_size = Vector2(372 * big, 36 * big)
		key.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			key.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		key.add_theme_font_size_override("font_size", int(17 * big))
		var name_label := Label.new()
		name_label.text = a[1]
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Gothic.letter(name_label, int(17 * big), Color(0.78, 0.755, 0.71))
		name_label.position = Vector2(0, 7.5 * big)
		key.add_child(name_label)
		key.draw.connect(func():
			Kit.row_mark(key, key.has_focus())
			Gothic.hairline(key, Vector2(0, key.size.y - 1), Vector2(key.size.x, key.size.y - 1), Color(Gothic.TARNISH, 0.4), 1.0))
		key.mouse_entered.connect(key.grab_focus)
		key.focus_entered.connect(func(): Kit.play(key, "ui_move", -14.0))
		var action: String = a[0]
		key.pressed.connect(func(): _listen(action))
		grid.add_child(key)
		_key_buttons[action] = key
	var reset := Button.new()
	reset.text = "Reset to default keys"
	_controls.add_child(reset)
	_word_button(reset)
	reset.pressed.connect(func():
		Settings.reset_controls()
		_listening = ""
		_refresh_keys())
	_refresh_keys()


func _show_controls(on: bool) -> void:
	_listening = ""
	_columns.visible = not on
	_controls_button.visible = not on
	_controls.visible = on
	back_button.text = "Done" if on else "Back"
	_refresh_keys()
	if on:
		_key_buttons[Settings.ACTIONS[0][0]].grab_focus()
	else:
		_controls_button.grab_focus()



func _listen(action: String) -> void:
	_listening = action
	_refresh_keys()


func _refresh_keys() -> void:
	for action in _key_buttons:
		var b: Button = _key_buttons[action]
		b.text = "Press a key..." if action == _listening else Settings.key_name(action)
		b.add_theme_color_override("font_color", Color(0.95, 0.6, 0.32) if action == _listening else Kit.PAPER)


func _input(event: InputEvent) -> void:
	if _listening == "" or not visible:
		return
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed and event.button_index <= MOUSE_BUTTON_XBUTTON2 and event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT])
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_listening = ""   # cancel
	else:
		Settings.rebind(_listening, event)
		Sfx.play("deflect", -8.0)
		_listening = ""
	_refresh_keys()
