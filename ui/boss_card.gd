class_name BossCard
extends Button
## One foe on the JOURNEY: a votive niche. A pointed arch of worn stone, his
## likeness in the dark of it, one candle on the sill, his name cut below.
##
## STATES:
##   NEXT / OPEN - he lives: his candle burns (NEXT also has a mark under his name).
##   SLAIN       - a red X across him; his candle is snuffed, the niche grey.
##   LOCKED      - (hard mode: beat him on normal first) a black shape, a padlock.
## Chosen: an ember wakes in the niche and he steps out of the dark.

enum State { LOCKED, NEXT, OPEN, SLAIN }

const Kit = preload("res://ui/menu_kit.gd")
const Portrait = preload("res://ui/boss_portrait.gd")
const NAME_ROOM: float = 66.0     # under the arch, for his name

var rank: int = 1                 # 1 = the first (easiest) boss; 0 = no numeral (the secret one)
var fight_name: String = ""
var description: String = ""      # (kept for the dossier: where he's fought, best result)
var difficulty: int = 1           # 1..5
var state: State = State.OPEN
var locked_hint: String = ""
var reveal: bool = false
var secret: bool = false          # the hidden fight: a dagger mark instead of a numeral
var trial_done: bool = false      # crossed swords by his numeral
var arena: String = ""            # whose likeness
var gallery: Node = null          # keeps the painted figures (ui/boss_portrait.gd)

var _shake: float = 0.0
var _time: float = 0.0
var _hot: float = 0.0
var _frame: Node2D
var _figure: TextureRect
var _front: Control               # candle, padlock, numeral: in front of him


func _ready() -> void:
	text = ""
	flat = true
	clip_contents = false
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size = Vector2(152, 330)
	mouse_entered.connect(func():
		if not has_focus():
			grab_focus())
	focus_entered.connect(func(): Kit.play(self, "ui_move", -12.0))
	var niche := _full(Control.new(), self)
	niche.offset_bottom = -NAME_ROOM
	_frame = Kit.frame(niche, {"shape": 1, "wall": 13.0, "sharp": 1.02, "seed": fmod(rank * 0.173, 1.0), "fill": Color(0.045, 0.045, 0.05, 0.95)})
	var hold := _full(Control.new(), niche)
	hold.clip_contents = true
	hold.offset_left = 13
	hold.offset_right = -13
	hold.offset_top = 14
	hold.offset_bottom = -3
	_figure = Portrait.new()
	_full(_figure, hold)
	_figure.offset_left = -26
	_figure.offset_right = 26
	if arena != "" and gallery != null:
		_figure.show_boss(arena, gallery)
	_front = _full(Control.new(), self)
	_front.draw.connect(_draw_front)
	_light()


func _full(c: Control, into: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	into.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


func set_state(new_state: State) -> void:
	state = new_state
	tooltip_text = ""
	queue_redraw()
	_light()


func is_locked() -> bool:
	return state == State.LOCKED


## Pressing a locked niche: it shakes "no".
func refuse() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	_time += delta
	if not is_visible_in_tree():
		return
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 3.0, 0.0)
	var target: float = 1.0 if has_focus() else 0.0
	if not is_equal_approx(_hot, target):
		_hot = move_toward(_hot, target, delta * 4.5)
		_light()
	_front.queue_redraw()   # (the candle)
	if state == State.NEXT or _hot > 0.0 or _shake > 0.0 or target > 0.0:
		queue_redraw()


## How much of him can be seen.
func _light() -> void:
	if _figure == null:
		return
	var e: float = ease(_hot, -2.0)
	var alive: bool = state != State.SLAIN
	Kit.frame_hot(_frame, e * (1.0 if state != State.LOCKED else 0.35))
	_figure.look("darken", 0.0 if state == State.LOCKED else lerpf(0.8 if alive else 0.42, 1.2, e))
	_figure.look("mute", lerpf(0.55 if alive else 1.0, 0.25, e))
	_figure.look("rim", lerpf(0.95 if alive else 0.5, 1.4, e) * (0.5 if state == State.LOCKED else 1.0))
	_figure.look("rim_color", Color(0.7, 0.67, 0.61).lerp(Color(0.95, 0.66, 0.42), e * 0.6))


## His name under the arch.
func _draw() -> void:
	var f: Font = Kit.title_font()
	var e: float = ease(_hot, -2.0)
	if _shake > 0.0:
		draw_set_transform(Vector2(sin(_time * 60.0) * 6.0 * _shake, 0))
	var shown: String = fight_name if (state != State.LOCKED or reveal) else "? ? ?"
	var words: PackedStringArray = shown.trim_prefix("THE ").split(" ")
	var color: Color = Color(0.84, 0.81, 0.755)
	match state:
		State.SLAIN: color = Color(0.58, 0.565, 0.54)
		State.LOCKED: color = Kit.DIM
	if secret and state == State.OPEN:
		color = Color(0.82, 0.5, 0.42)
	color = color.lerp(Color(1.0, 0.95, 0.88), e)
	var y: float = size.y - NAME_ROOM + 27.0
	if e > 0.01:
		Kit.ember_glow(self, Vector2(size.x * 0.5, y + 6), Vector2(size.x * 0.75, 40), 0.36 * e)
	for i in words.size():
		Kit.text_centered(self, f, words[i], Vector2(size.x * 0.5, y + i * 23.0), 21, color)
	if state == State.NEXT:   # the one to face next
		var a: float = 0.6 + 0.4 * sin(_time * 2.2)
		var c := Vector2(size.x * 0.5, size.y - 4.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(15, 0), c + Vector2(0, 4), c + Vector2(-15, 0)]), Color(Kit.GOLD, a))


## What stands before him: the sill, a candle, the numeral, the padlock.
func _draw_front() -> void:
	var sill: float = size.y - NAME_ROOM
	var f: Font = Kit.title_font()
	if state == State.SLAIN:
		Kit.slain_mark(_front, Vector2(size.x * 0.5, sill * 0.53), Vector2(size.x * 0.36, sill * 0.3), 19.0)
	var ledge := PackedVector2Array([Vector2(-5, sill - 5), Vector2(size.x * 0.3, sill - 7), Vector2(size.x * 0.7, sill - 6), Vector2(size.x + 5, sill - 5), Vector2(size.x + 3, sill + 4), Vector2(size.x * 0.6, sill + 6), Vector2(size.x * 0.35, sill + 4), Vector2(-3, sill + 5)])
	if not Kit.draw_prop(_front, "Sill", Vector2(size.x * 0.5, sill), (size.x + 12.0) / 40.0):
		_front.draw_polygon(ledge, PackedColorArray([Color(0.33, 0.32, 0.305), Color(0.39, 0.38, 0.36), Color(0.31, 0.3, 0.288), Color(0.22, 0.213, 0.206), Color(0.075, 0.073, 0.075), Color(0.1, 0.098, 0.1), Color(0.12, 0.118, 0.12), Color(0.13, 0.127, 0.128)]))
	if state == State.LOCKED:
		Kit.padlock(_front, Vector2(size.x * 0.5, sill * 0.62), 15.0, Color(0.56, 0.53, 0.48))
	else:
		Kit.candle(_front, Vector2(size.x - 28.0, sill - 5.0), 30.0, state != State.SLAIN, _time, fmod(rank * 0.37, 1.0), 1.0 + _hot * 0.4)
	var numeral: String = "\u2020" if secret else roman(rank)
	_front.draw_string_outline(f, Vector2(18, sill - 14), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 7, Color(0.02, 0.02, 0.024, 0.9))
	_front.draw_string(f, Vector2(18, sill - 14), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Kit.GOLD_DIM.lerp(Kit.GOLD, _hot) if state != State.LOCKED else Kit.DIM)
	if trial_done:
		_front.draw_string(f, Vector2(18, sill - 38), "\u2694", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Kit.GOLD)


## 1 -> I, 4 -> IV, 11 -> XI ...
static func roman(n: int) -> String:
	var out := ""
	for pair in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= pair[0]:
			out += pair[1]
			n -= pair[0]
	return out
