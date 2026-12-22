extends Button
## ONE ENTRY of a menu list, drawn like ink on paper:
##
##      JOURNEY            <- quiet, pale
##  ─╼ ▓▓JOURNEY▓▓▓▓▓      <- chosen: a red brush stroke sweeps in behind it,
##      Face the eleven       a blade points at it, a line of text below
##
## Mouse or keys: hovering takes the focus, so both feel the same.

const Kit = preload("res://ui/menu_kit.gd")

var title: String = ""
var subtitle: String = ""      # shown under the title while chosen
var badge: String = ""         # small text on the right ("3 / 11")
var locked: bool = false       # dim, with a padlock (still focusable: it says why)
var font_size: int = 40
var quiet: bool = false        # smaller, plainer (Back buttons and such)
var prominent: bool = false   # framed in gold (the FIGHT button)

var _hot: float = 0.0          # 0 = resting, 1 = fully chosen (animated)
var _t: float = 0.0


func _ready() -> void:
	text = ""
	flat = true
	focus_mode = Control.FOCUS_ALL
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size = Vector2(380, font_size + 34 if not quiet else font_size + 18)
	mouse_entered.connect(func():
		if not has_focus():
			grab_focus())
	focus_entered.connect(func(): Kit.play(self, "ui_move", -12.0))


func _process(delta: float) -> void:
	_t += delta
	var target: float = 1.0 if has_focus() else 0.0
	if not is_equal_approx(_hot, target) or target > 0.0:
		_hot = move_toward(_hot, target, delta * 6.0)
		queue_redraw()


func _draw() -> void:
	var f: Font = Kit.title_font()
	var e: float = ease(_hot, -2.0)   # snappy in, soft out
	var size_now: int = font_size
	var h: float = size.y
	var base_y: float = (font_size + 4) if subtitle != "" and not quiet else h * 0.5 + font_size * 0.36
	var x: float = 34.0 + 16.0 * e
	var tw: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x
	if prominent:
		draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(0.3, 0.03, 0.03, 0.5 + 0.3 * e))
		draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Kit.GOLD if not locked else Kit.DIM, false, 2.0)
	if e > 0.01:
		# The brush stroke behind the word.
		var stroke := Rect2(x - 22, base_y - font_size * 0.78, tw + 70, font_size * 0.95)
		Kit.brush_stroke(self, stroke, Color(Kit.BLOOD, 0.85 if not locked else 0.35), hash(title), e)
		# The blade pointing at it: a small katana, its tip toward the word.
		var by: float = base_y - font_size * 0.32
		var tip := Vector2(x - 26, by)
		var hilt := tip - Vector2(34 * e + 6, 0)
		draw_line(hilt, tip, Kit.PAPER, 2.5, true)
		draw_line(hilt - Vector2(12, 0), hilt, Kit.GOLD_DIM, 4.0)
		draw_line(hilt + Vector2(0, -5), hilt + Vector2(0, 5), Kit.GOLD, 2.0)
	var color: Color = Kit.ASH.lerp(Kit.PAPER, e)
	if prominent and not locked:
		color = Kit.GOLD.lerp(Kit.PAPER, e)
	if locked:
		color = Kit.DIM.lerp(Kit.ASH, e)
	if quiet:
		color = Kit.ASH.lerp(Kit.GOLD, e)
	draw_string(f, Vector2(x + 2, base_y + 3), title, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, Color(0, 0, 0, 0.6))
	draw_string(f, Vector2(x, base_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now, color)
	if locked:
		_padlock(Vector2(x + tw + 22, base_y - font_size * 0.32), color)
	if badge != "":
		var bs: int = maxi(16, int(font_size * 0.45))
		var bw: float = f.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x
		draw_string(f, Vector2(size.x - bw - 12, base_y - 2), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Kit.GOLD_DIM.lerp(Kit.GOLD, e))
	if subtitle != "" and not quiet:
		var sub_color := Color(Kit.ASH, 0.55 + 0.45 * e)
		draw_string(f, Vector2(x + 2, base_y + 26), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 8, 18, sub_color)


func _padlock(c: Vector2, color: Color) -> void:
	draw_rect(Rect2(c + Vector2(-8, -1), Vector2(16, 12)), color)
	draw_arc(c + Vector2(0, -2), 5.5, PI, TAU, 10, color, 2.0)
