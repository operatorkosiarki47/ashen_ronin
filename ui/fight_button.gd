extends Control
## DRESSES A BUTTON for the pause and end screens: no box, only carved
## letters. The chosen one lies on a stroke of dried blood with a sword
## pointing at it from each side.
## Use: FightButton.dress(button)   (this node is the drawing behind it)

const Gothic = preload("res://ui/gothic.gd")

var button: Button
var glow: float = 0.0


static func dress(b: Button, font_size: int = 22) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.add_theme_font_override("font", Gothic.font(2))
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Gothic.ASH)
	b.add_theme_color_override("font_hover_color", Gothic.PALE)
	b.add_theme_color_override("font_focus_color", Gothic.PALE)
	b.add_theme_color_override("font_hover_pressed_color", Gothic.BONE)
	b.add_theme_color_override("font_pressed_color", Gothic.BONE)
	b.add_theme_color_override("font_outline_color", Color(Gothic.SOOT, 0.9))
	b.add_theme_constant_override("outline_size", 5)
	var art = load("res://ui/fight_button.gd").new()
	art.name = "Dress"
	art.button = b
	art.show_behind_parent = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(art)
	b.mouse_entered.connect(func(): if b.is_visible_in_tree() and not b.disabled: b.grab_focus())
	b.focus_entered.connect(func():
		var sfx: Node = b.get_node_or_null("/root/Sfx")
		if sfx != null and sfx.sounds.has("ui_move") and art.glow < 0.1:
			sfx.play("ui_move", -8.0, 0.03))


func _process(delta: float) -> void:
	var want: float = 1.0 if button.has_focus() else 0.0
	if not is_equal_approx(glow, want):
		glow = move_toward(glow, want, delta * 6.0)
		queue_redraw()


func _draw() -> void:
	if glow <= 0.0:
		return
	var w: float = button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	var mid := size * 0.5
	var e: float = 1.0 - pow(1.0 - glow, 3.0)
	var half: float = (w * 0.5 + 34.0) * e
	Gothic.stroke(self, mid.x - half, mid.x + half, mid.y + 1.0, size.y * 0.8, Color(Gothic.BLOOD, 0.8 * glow), w)
	Gothic.stroke(self, mid.x - half * 0.9, mid.x + half * 0.75, mid.y + 4.0, size.y * 0.34, Color(Gothic.BLOOD_WET, 0.4 * glow), w + 3.0)
	for s in [-1.0, 1.0]:
		Gothic.sword(self, mid + Vector2(s * (w * 0.5 + 14.0 + 14.0 * (1.0 - e)), 1), Vector2(-s, 0), 34.0, Color(Gothic.BONE, glow))
