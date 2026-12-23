extends Button
## ONE ENTRY of a menu list: words cut into the dark.
##
##      JOURNEY            <- at rest: pale, still
##      J O U R N E Y      <- chosen: an ember glows under it, a worn stroke of
##      Face the eleven       old paint shows behind, a thin line below
##
## Mouse or keys: hovering takes the focus, so both feel the same.

const Kit = preload("res://ui/menu_kit.gd")
const Gothic = preload("res://ui/gothic.gd")

var title: String = ""
var subtitle: String = ""      # shown under the title
var badge: String = ""         # small text on the right ("3 / 11")
var locked: bool = false       # dim, with a padlock (still focusable: it says why)
var font_size: int = 40
var quiet: bool = false        # smaller, plainer (Back buttons and such)
var prominent: bool = false    # centred between two lines (the FIGHT button)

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
		_hot = move_toward(_hot, target, delta * 5.0)
		queue_redraw()


func _draw() -> void:
	var f: Font = Kit.display_font()
	var small: Font = Kit.title_font()
	var e: float = ease(_hot, -2.0)   # snappy in, soft out
	var h: float = size.y
	var under: bool = subtitle != "" and not quiet
	var base_y: float = h * 0.5 + font_size * (0.34 if not under else 0.08)
	var tw: float = f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x: float = 34.0 + 26.0 * e if not prominent else (size.x - tw) * 0.5
	var breath: float = 0.86 + 0.14 * sin(_t * 2.3)
	if e > 0.01:
		var mid := Vector2(x + tw * 0.5, base_y - font_size * 0.3)
		Kit.ember_glow(self, mid + Vector2(0, font_size * 0.35), Vector2(tw * 0.75 + 70, font_size * 1.25), 0.36 * e * breath)
		var deep: float = (0.85 if not locked else 0.3) * e
		var x1: float = lerpf(x, x + tw + 44.0, e)
		Gothic.stroke(self, x - 44.0, x1, mid.y, font_size * 1.02, Color(Gothic.BLOOD, deep), tw)
		Gothic.stroke(self, x - 30.0, x1 - 24.0, mid.y + 4.0, font_size * 0.42, Color(Gothic.BLOOD_WET, deep * 0.4), tw + 3.0)
		Gothic.sword(self, Vector2(x - 12.0 - 12.0 * (1.0 - e), mid.y + 1.0), Vector2.RIGHT, font_size * 1.15, Color(Gothic.BONE, e))
		if prominent:
			Gothic.sword(self, Vector2(x + tw + 12.0 + 12.0 * (1.0 - e), mid.y + 1.0), Vector2.LEFT, font_size * 1.15, Color(Gothic.BONE, e))
	if prominent:
		for y in [4.0, h - 5.0]:
			_hairline(size.x * 0.5, y, size.x * 0.48, 0.55 + 0.45 * e)
	var color: Color = Color(0.77, 0.745, 0.7).lerp(Color(1.0, 0.965, 0.9), e)
	if locked:
		color = Kit.DIM.lerp(Kit.ASH, e)
	elif quiet:
		color = Kit.ASH.lerp(Color(1.0, 0.95, 0.87), e)
	draw_string_outline(f, Vector2(x, base_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0.02, 0.02, 0.024, 0.55))
	draw_string(f, Vector2(x + 1.5, base_y + 2.5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.7))
	draw_string(f, Vector2(x, base_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	if locked:
		Kit.padlock(self, Vector2(x + tw + 26, base_y - font_size * 0.3), font_size * 0.26, color)
	if badge != "":
		var bs: int = maxi(20, int(font_size * 0.52))
		var bw: float = small.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x
		draw_string(small, Vector2(size.x - bw - 12, base_y - 2), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Kit.GOLD_DIM.lerp(Kit.GOLD, e))
	if under:
		draw_string_outline(small, Vector2(x + 2, base_y + 34), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 8, 21, 5, Color(0.02, 0.02, 0.024, 0.7))
		draw_string(small, Vector2(x + 2, base_y + 34), subtitle, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 8, 21, Color(0.62, 0.6, 0.565).lerp(Color(0.86, 0.82, 0.75), e))


## A thin line fading to both ends, a small lozenge in its middle.
func _hairline(cx: float, y: float, half: float, alpha: float) -> void:
	var c: Color = Kit.GOLD_DIM.lerp(Color(0.86, 0.5, 0.26), _hot)
	for k in 10:
		var a: float = k / 10.0
		for s in [-1.0, 1.0]:
			draw_line(Vector2(cx + s * half * a, y), Vector2(cx + s * half * (a + 0.1), y), Color(c, alpha * (1.0 - a)), 1.4, true)
	draw_colored_polygon(PackedVector2Array([Vector2(cx, y - 4), Vector2(cx + 7, y), Vector2(cx, y + 4), Vector2(cx - 7, y)]), Color(c, alpha))
