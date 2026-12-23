extends Node2D
## A boss's taunt over his head: types itself out IN HIS VOICE (a syllable
## every few letters, effects/sfx.gd "voice_<boss>"), follows him, fades.

const TauntScript = preload("res://effects/taunts.gd")
const Gothic = preload("res://ui/gothic.gd")

var target: Node2D
var text: String = ""
var voice: String = ""      # the boss key ("warden"...); "" = silent
var head: float = 110.0
var life: float = 3.2
var color: Color = Gothic.BONE

var _t: float = 0.0
var _label: Label
var _soot: ColorRect     # the dark breath his words hang in
var _char_time: float = 0.025
var _per_syllable: int = 3
var _pitch_var: float = 0.08
var _volume: float = 0.0
var _shown: int = 0
var _letters: int = 0
var _last_syllable: float = -1.0


func _ready() -> void:
	z_index = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	var talk: Array = TauntScript.TALK.get(voice, [])
	if not talk.is_empty():
		_char_time = talk[0]
		_per_syllable = talk[1]
		_pitch_var = talk[2]
		_volume = talk[3]
	_label = Label.new()
	_label.text = text
	_label.visible_characters = 0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.custom_minimum_size = Vector2(380, 0)
	_label.size = Vector2(380, 0)
	_label.position = Vector2(-190, -40)
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	Gothic.letter(_label, 21, Color(color.r * 1.7, color.g * 1.7, color.b * 1.7), 0, true)
	_label.add_theme_constant_override("outline_size", 6)
	_label.material = GameFeel.unshaded()
	_soot = Gothic.soot(Rect2(0, 0, 10, 10), 0.62, Vector2(70, 22))
	add_child(_soot)
	add_child(_label)
	life = maxf(life, 1.4 + text.length() * (_char_time + 0.025))
	_follow()


func _process(delta: float) -> void:
	_t += delta
	var want: int = mini(int(_t / _char_time), text.length())
	while _shown < want:
		var c: String = text[_shown]
		_shown += 1
		if c.to_lower() != c.to_upper():   # a letter
			if _letters % _per_syllable == 0:
				_speak(c)
			_letters += 1
		elif c in ".!?,":
			_letters = 0   # a pause: the next word starts fresh
	_label.visible_characters = _shown
	# The soot spreads with the words.
	var f: Font = _label.get_theme_font("font")
	var w: float = minf(f.get_string_size(text.left(maxi(_shown, 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, 380.0) + 120.0
	_soot.size = Vector2(w, _label.size.y + 34.0)
	_soot.position = Vector2(-w * 0.5, _label.position.y - 17.0)
	_follow()
	if _t > life - 0.5:
		modulate.a = maxf(0.0, (life - _t) / 0.5)
	if _t >= life:
		queue_free()


## One syllable. Capitals and "!" lines are shouted a little higher.
func _speak(c: String) -> void:
	if voice == "":
		return
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx == null or not sfx.sounds.has("voice_" + voice):
		return
	var pitch: float = 1.0
	if c == c.to_upper():
		pitch = 1.08
	if text.ends_with("!"):
		pitch *= 1.05
	if _t - _last_syllable < 0.085:
		return
	_last_syllable = _t
	sfx.play_voice("voice_" + voice, _volume, _pitch_var, pitch)


func _follow() -> void:
	if target != null and is_instance_valid(target):
		global_position = target.global_position + Vector2(0, -head - 30)
	# Keep it on screen (tall bosses reach past the top edge).
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var h: float = _label.size.y if _label != null else 40.0
	global_position.x = clampf(global_position.x, view.position.x + 200.0, view.end.x - 200.0)
	global_position.y = clampf(global_position.y, view.position.y + h + 50.0, view.end.y - 40.0)
