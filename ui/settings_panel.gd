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
@onready var taunts_box: CheckBox = $TauntsBox
@onready var back_button: Button = $BackButton

var _last_preview_ms: int = -1000


func _ready() -> void:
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
	taunts_box.button_pressed = Settings.taunts
	shake_slider.value_changed.connect(func(v: float):
		Settings.shake_amount = v / 100.0
		Settings.apply()
		_update_labels())
	flash_slider.value_changed.connect(func(v: float):
		Settings.flash_amount = v / 100.0
		Settings.apply()
		_update_labels())
	colorblind_box.toggled.connect(func(on: bool): Settings.colorblind = on)
	taunts_box.toggled.connect(func(on: bool): Settings.taunts = on)
	_update_labels()
	back_button.pressed.connect(close)


func open() -> void:
	visible = true
	master_slider.grab_focus()  # arrow keys work too


func close() -> void:
	if not visible:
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
	var alpha: float = 0.4 if mute_box.button_pressed else 1.0
	$MasterRow.modulate.a = alpha
	$SfxRow.modulate.a = alpha
	$MusicRow.modulate.a = alpha


## Play a sample sound so you can hear the new volume
## (at most every 0.15 s, so dragging doesn't spam it).
func _preview() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_preview_ms < 150:
		return
	_last_preview_ms = now
	Sfx.play("deflect", -4.0)
