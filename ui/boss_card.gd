class_name BossCard
extends Button
## One boss in the JOURNEY list (main menu): a row on the ladder.
##
##   ◇ IV   THE WIND ARCHER                   ◆◆◇◇◇   SLAIN
##
## STATES:
##   LOCKED   - dim, a padlock (hard mode: beat him on normal first).
##   NEXT     - the first boss you haven't beaten: a gold mark breathes.
##   OPEN     - fight him any time.
##   SLAIN    - beaten: his name struck through with red ink.
## Chosen (keys or mouse): a red brush stroke sweeps in behind the name.

enum State { LOCKED, NEXT, OPEN, SLAIN }

const Kit = preload("res://ui/menu_kit.gd")
const GOLD := Color(0.93, 0.78, 0.5)
const PALE := Color(0.86, 0.82, 0.76)
const BLOOD := Color(0.74, 0.09, 0.07)
const DIM := Color(0.4, 0.37, 0.36)

var rank: int = 1                 # 1 = the first (easiest) boss; 0 = no numeral (the secret one)
var fight_name: String = ""
var description: String = ""      # (kept for the dossier: where he's fought, best result)
var difficulty: int = 1           # 1..5 diamonds
var state: State = State.OPEN
var locked_hint: String = ""
var reveal: bool = false
var secret: bool = false          # the hidden fight: red, a star instead of a numeral
var trial_done: bool = false      # ⚔ after the name

var _shake: float = 0.0
var _time: float = 0.0
var _hot: float = 0.0


func _ready() -> void:
	text = ""
	flat = true
	clip_contents = false
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size = Vector2(0, 54)
	mouse_entered.connect(func():
		if not has_focus():
			grab_focus())
	focus_entered.connect(func(): Kit.play(self, "ui_move", -12.0))


func set_state(new_state: State) -> void:
	state = new_state
	tooltip_text = ""
	queue_redraw()


func is_locked() -> bool:
	return state == State.LOCKED


## Pressing a locked row: it shakes "no".
func refuse() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 3.0, 0.0)
	var target: float = 1.0 if has_focus() else 0.0
	var moving: bool = not is_equal_approx(_hot, target)
	_hot = move_toward(_hot, target, delta * 6.0)
	if moving or state == State.NEXT or _shake > 0.0 or target > 0.0:
		queue_redraw()


func _draw() -> void:
	var f: Font = Kit.title_font()
	var w: float = size.x
	var h: float = size.y
	var e: float = ease(_hot, -2.0)
	if _shake > 0.0:
		draw_set_transform(Vector2(sin(_time * 60.0) * 6.0 * _shake, 0))
	var mid_y: float = h * 0.5
	var x: float = 64.0 + 10.0 * e
	var shown: String = fight_name if (state != State.LOCKED or reveal) else "? ? ?"
	var name_size: int = 26
	while name_size > 16 and f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > w - x - 190:
		name_size -= 1
	var tw: float = f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	# Chosen: the brush stroke and a thin gold underline.
	if e > 0.01:
		draw_rect(Rect2(0, 2, w, h - 4), Color(0.25, 0.03, 0.03, 0.35 * e))
		Kit.brush_stroke(self, Rect2(x - 16, mid_y - name_size * 0.62, tw + 60, name_size * 1.15), Color(BLOOD, 0.8 * e), hash(fight_name), e)
		draw_line(Vector2(0, h - 2), Vector2(w * e, h - 2), Color(GOLD, 0.5), 1.0)
		draw_rect(Rect2(0, 2, 3, h - 4), GOLD)
	# The medallion: a diamond with the numeral (a star for the secret fight).
	var mc := Vector2(30, mid_y)
	var edge: Color = DIM if state == State.LOCKED else (Kit.BLOOD_HOT if secret else GOLD.lerp(Color.WHITE, e * 0.3))
	var fill := Color(0.08, 0.03, 0.03) if state != State.SLAIN else Color(0.36, 0.05, 0.04)
	Kit.diamond(self, mc, 20.0, fill)
	Kit.diamond(self, mc, 20.0, edge, false, 1.5)
	if state == State.LOCKED:
		_draw_padlock(mc, DIM)
	else:
		var numeral: String = "✦" if secret else roman(rank)
		var ns: int = 15 if numeral.length() <= 2 else 12
		var nw: float = f.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
		draw_string(f, mc + Vector2(-nw * 0.5, ns * 0.36), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, edge)
	# The name.
	var color: Color = PALE
	match state:
		State.NEXT:
			color = Color(1.0, 0.88, 0.62)
		State.SLAIN:
			color = Color(0.66, 0.56, 0.48)
		State.LOCKED:
			color = DIM
	if secret and state != State.LOCKED:
		color = Color(1.0, 0.45, 0.38)
	color = color.lerp(Color.WHITE, e * 0.35) if state != State.LOCKED else color
	var base: float = mid_y + name_size * 0.36
	draw_string(f, Vector2(x + 2, base + 2), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color(0, 0, 0, 0.6))
	draw_string(f, Vector2(x, base), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, color)
	if trial_done:
		draw_string(f, Vector2(x + tw + 12, base), "⚔", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD)
	if state == State.SLAIN:   # struck through with red ink
		var y: float = mid_y + 1
		draw_line(Vector2(x - 6, y + 3), Vector2(x + tw + 8, y - 3), Color(BLOOD, 0.85), 3.0, true)
	# Difficulty: five diamonds on the right.
	for i in 5:
		var c := Vector2(w - 168 + i * 15, mid_y)
		if i < difficulty:
			Kit.diamond(self, c, 5.0, DIM if state == State.LOCKED else Kit.BLOOD_HOT)
		else:
			Kit.diamond(self, c, 5.0, Color(0.4, 0.33, 0.3), false, 1.0)
	# The tag at the far right.
	match state:
		State.NEXT:
			var glow: float = 0.6 + 0.4 * sin(_time * 3.0)
			_draw_tag("NEXT", Vector2(w - 8, mid_y), Color(GOLD, glow))
		State.SLAIN:
			_draw_tag("SLAIN", Vector2(w - 8, mid_y), Kit.BLOOD_HOT)


func _draw_padlock(c: Vector2, color: Color) -> void:
	draw_rect(Rect2(c + Vector2(-7, -2), Vector2(14, 11)), color)
	draw_arc(c + Vector2(0, -3), 5.0, PI, TAU, 10, color, 2.0)
	draw_rect(Rect2(c + Vector2(-1, 2), Vector2(2, 4)), Color(0.07, 0.065, 0.065))


func _draw_tag(word: String, right_mid: Vector2, color: Color) -> void:
	var font: Font = Kit.title_font()
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var box := Rect2(right_mid + Vector2(-tw - 14, -11), Vector2(tw + 14, 22))
	draw_rect(box, Color(0, 0, 0, 0.5))
	draw_rect(box, color, false, 1.0)
	draw_string(font, box.position + Vector2(7, 16), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)


## 1 -> I, 4 -> IV, 11 -> XI ...
static func roman(n: int) -> String:
	var out := ""
	for pair in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= pair[0]:
			out += pair[1]
			n -= pair[0]
	return out
