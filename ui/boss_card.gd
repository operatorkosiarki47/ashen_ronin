class_name BossCard
extends Button
## One boss on the main menu: a card on the LADDER of bosses.
##
##   [ II ]  THE HOOK JAILER            <- rank, name
##           drags you in               <- what he's like
##                              ◆◆◇◇◇   <- difficulty (1-5)
##
## A card is in one of these STATES:
##   LOCKED   - dark, a padlock, the name hidden: beat the boss before it.
##   NEXT     - the boss you're up against now: its border breathes gold.
##   OPEN     - unlocked (beaten before or not): fight it any time.
##   SLAIN    - you've beaten it: a red brush-stroke and a "SLAIN" tag.
##   TRAINING - the practice dummy, always open.
## The card draws all of this itself (see _draw), on top of the button.

enum State { LOCKED, NEXT, OPEN, SLAIN, TRAINING }

const GOLD := Color(0.88, 0.72, 0.45)
const PALE := Color(0.72, 0.68, 0.62)
const BLOOD := Color(0.75, 0.1, 0.08)
const DIM := Color(0.38, 0.35, 0.34)

var rank: int = 1                 # 1 = the first (easiest) boss
var fight_name: String = ""
var description: String = ""
var difficulty: int = 1           # 1..5 diamonds
var state: State = State.OPEN
var locked_hint: String = ""      # e.g. "Defeat THE IRON WARDEN"

var _shake: float = 0.0           # wobble when you press a locked card
var _time: float = 0.0


func _ready() -> void:
	text = ""
	clip_contents = false
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func set_state(new_state: State) -> void:
	state = new_state
	tooltip_text = ""
	queue_redraw()


func is_locked() -> bool:
	return state == State.LOCKED


## Pressing a locked card: it shakes "no".
func refuse() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	_time += delta
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 3.0, 0.0)
	# Only the NEXT card (and a shaking card) moves, so only they redraw.
	if state == State.NEXT or _shake > 0.0:
		queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_font("font")
	var w: float = size.x
	var h: float = size.y
	if _shake > 0.0:
		draw_set_transform(Vector2(sin(_time * 60.0) * 6.0 * _shake, 0))
	var hot: bool = has_focus() or is_hovered()

	# --- The breathing gold border of the NEXT fight.
	if state == State.NEXT:
		var glow: float = 0.55 + 0.45 * sin(_time * 3.0)
		for i in 3:
			var grow: float = 2.0 + i * 2.5
			draw_rect(Rect2(-grow, -grow, w + grow * 2.0, h + grow * 2.0), Color(GOLD, (0.5 - i * 0.15) * glow), false, 1.5)

	# --- The rank medallion on the left: a diamond with a roman numeral.
	var mid := Vector2(34, h * 0.5)
	var medal := PackedVector2Array([mid + Vector2(0, -22), mid + Vector2(22, 0), mid + Vector2(0, 22), mid + Vector2(-22, 0)])
	var medal_fill := Color(0.16, 0.05, 0.05)
	var medal_edge := GOLD
	match state:
		State.LOCKED:
			medal_fill = Color(0.07, 0.065, 0.065)
			medal_edge = DIM
		State.SLAIN:
			medal_fill = Color(0.3, 0.05, 0.04)
		State.TRAINING:
			medal_fill = Color(0.06, 0.1, 0.12)
			medal_edge = Color(0.5, 0.7, 0.75)
	draw_colored_polygon(medal, medal_fill)
	draw_polyline(medal + PackedVector2Array([medal[0]]), medal_edge, 1.5, true)
	if state == State.LOCKED:
		_draw_padlock(mid, DIM)
	else:
		var numeral: String = "~" if state == State.TRAINING else roman(rank)
		var ns: int = 15 if numeral.length() <= 2 else 12
		var nw: float = font.get_string_size(numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
		draw_string(font, mid + Vector2(-nw * 0.5, ns * 0.36), numeral, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, medal_edge)

	# --- Name and description.
	var x: float = 66.0
	var name_color: Color = PALE
	var desc_color := Color(0.6, 0.55, 0.5)
	var shown_name: String = fight_name
	var shown_desc: String = description
	match state:
		State.NEXT:
			name_color = Color(1.0, 0.88, 0.62)
		State.OPEN:
			name_color = GOLD if hot else PALE
		State.SLAIN:
			name_color = Color(0.62, 0.52, 0.42)
			desc_color = Color(0.45, 0.4, 0.37)
		State.LOCKED:
			name_color = DIM
			desc_color = Color(0.32, 0.3, 0.3)
			shown_name = "? ? ?"
			shown_desc = locked_hint
		State.TRAINING:
			name_color = Color(0.72, 0.85, 0.88)
			desc_color = Color(0.5, 0.62, 0.65)
	if hot and state != State.LOCKED:
		name_color = name_color.lightened(0.25)
	# Room for the name: leave space for a tag in the top-right corner.
	var room: float = w - x - 10.0
	if state == State.NEXT or state == State.TRAINING or state == State.SLAIN:
		room -= {State.NEXT: 40.0, State.TRAINING: 62.0, State.SLAIN: 48.0}[state]
	var name_size: int = 17
	while name_size > 11 and font.get_string_size(shown_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > room:
		name_size -= 1
	draw_string(font, Vector2(x, h * 0.5 - 4), shown_name, HORIZONTAL_ALIGNMENT_LEFT, w - x - 8, name_size, name_color)
	draw_string(font, Vector2(x, h * 0.5 + 16), shown_desc, HORIZONTAL_ALIGNMENT_LEFT, w - x - 8, 13, desc_color)

	# --- Difficulty: five small diamonds in the bottom-right corner.
	if state != State.TRAINING:
		for i in 5:
			var c := Vector2(w - 14 - (4 - i) * 11, h - 11)
			var d := PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)])
			if i < difficulty:
				draw_colored_polygon(d, DIM if state == State.LOCKED else BLOOD.lightened(0.15))
			else:
				draw_polyline(d + PackedVector2Array([d[0]]), Color(0.35, 0.3, 0.28), 1.0)
	else:
		_draw_tag("PRACTICE", Vector2(w - 8, 13), Color(0.5, 0.7, 0.75))

	# --- NEXT: a small tag. SLAIN: a red brush-stroke and the word.
	if state == State.NEXT:
		_draw_tag("NEXT", Vector2(w - 8, 13), GOLD)
	elif state == State.SLAIN:
		var stroke := PackedVector2Array([
			Vector2(w * 0.28, h * 0.78), Vector2(w * 0.3, h * 0.7), Vector2(w * 0.92, h * 0.22),
			Vector2(w * 0.95, h * 0.27), Vector2(w * 0.33, h * 0.82)])
		draw_colored_polygon(stroke, Color(BLOOD, 0.4))
		_draw_tag("SLAIN", Vector2(w - 8, 13), Color(0.95, 0.32, 0.24))


## A tiny padlock: a body and a shackle.
func _draw_padlock(c: Vector2, color: Color) -> void:
	draw_rect(Rect2(c + Vector2(-7, -2), Vector2(14, 11)), color)
	draw_arc(c + Vector2(0, -3), 5.0, PI, TAU, 10, color, 2.0)
	draw_rect(Rect2(c + Vector2(-1, 2), Vector2(2, 4)), Color(0.07, 0.065, 0.065))


## A small word in a box, right-aligned at `right_mid`.
func _draw_tag(word: String, right_mid: Vector2, color: Color) -> void:
	var font: Font = get_theme_font("font")
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var box := Rect2(right_mid + Vector2(-tw - 10, -7), Vector2(tw + 10, 14))
	draw_rect(box, Color(0, 0, 0, 0.5))
	draw_rect(box, color, false, 1.0)
	draw_string(font, box.position + Vector2(5, 11), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


## 1 -> I, 4 -> IV, 11 -> XI ...
static func roman(n: int) -> String:
	var out := ""
	for pair in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= pair[0]:
			out += pair[1]
			n -= pair[0]
	return out
