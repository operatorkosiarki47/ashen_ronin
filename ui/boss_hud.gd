extends CanvasLayer
## The boss at the bottom of the screen (like in Souls games): his name carved
## in bone, his health (old blood between two spears) and under it his stance,
## smouldering from the middle outward: when it reaches both ends, he breaks.
## Left over the bar: a black sun for each life he still has. Right: the damage
## you just did.

const Gothic = preload("res://ui/gothic.gd")

@export var boss_path: NodePath
## Two at once: -1 = the left half of the screen, 1 = the right one.
@export var side: int = 0

@onready var boss: Node = get_node(boss_path)
@onready var name_label: Label = $Root/Name
@onready var health_bar: Bar = $Root/HealthBar
@onready var posture_bar: Bar = $Root/PostureBar
@onready var phase_label: Label = $Root/Phase


var pointer: BossPointer   # the arrow at the screen edge when he's off screen
var mind_label: Label      # what the boss has learned about you (above its name)
var _marks: Still        # lives and damage
var _in: float = 0.0       # sliding in at the start


func _ready() -> void:
	name_label.text = boss.display_name
	pointer = BossPointer.new()
	pointer.name = "Pointer"
	pointer.boss = boss
	add_child(pointer)
	var back := Gothic.soot(Rect2(-420, -112, 840, 150), 0.66, Vector2(150, 42))
	back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back.offset_left = -420.0
	back.offset_right = 420.0
	back.offset_top = -108.0
	back.offset_bottom = 34.0
	$Root.add_child(back)
	$Root.move_child(back, 0)
	Gothic.letter(name_label, 21, Gothic.BONE, 4)
	Gothic.letter(phase_label, 12, Gothic.EMBER_HOT, 3)
	health_bar.dress("boss", Gothic.BLOOD_DEEP, Color(0.52, 0.11, 0.105), -1.0)
	posture_bar.dress("stance", Color(0.36, 0.15, 0.07), Gothic.EMBER_HOT, 0.7)
	mind_label = Label.new()
	mind_label.name = "Mind"
	mind_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	mind_label.offset_left = -300.0
	mind_label.offset_right = 300.0
	mind_label.offset_top = -119.0
	mind_label.offset_bottom = -101.0
	mind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mind_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	Gothic.letter(mind_label, 12, Color(0.6, 0.65, 0.7), 1)
	$Root.add_child(mind_label)
	_marks = Still.new(Rect2(-302, -70, 90, 28), _draw_marks)
	_marks.name = "Marks"
	_marks.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	$Root.add_child(_marks)
	if side != 0:
		$Root.set_anchors_preset(Control.PRESET_TOP_LEFT)
		$Root.size = get_viewport().get_visible_rect().size
		mind_label.visible = false
		_stand_aside(0.0)


func _process(delta: float) -> void:
	health_bar.set_ratio(boss.health / boss.max_health)
	posture_bar.set_ratio(boss.posture / boss.max_posture)
	name_label.text = boss.display_name   # (it changes when the boss rises again)
	var learned: String = boss.mind.summary() if "mind" in boss and boss.mind != null else ""
	mind_label.text = ("ADAPTED:  " + learned) if learned != "" else ""
	var risen: bool = "second_phase" in boss and boss.second_phase
	phase_label.visible = false   # (the user wants few words: his look and his suns say it)
	mind_label.visible = false
	phase_label.text = "ENRAGED" if not risen else ("GRIEVING" if boss.get("grieving") == true else ("LAST PHASE" if boss.phase > 2 else "SECOND PHASE"))
	# Hidden once it's dead for good (not while it lies there, about to rise).
	visible = boss.health > 0.0 or boss.state == 10   # 10 = REBORN
	if side != 0 and _alone < 1.0 and boss.get("grieving") == true:
		_alone = minf(_alone + delta / 0.8, 1.0)
		_stand_aside(_alone)
	# He rises into view.
	if _in < 1.0:
		_in = minf(_in + delta / 0.9, 1.0)
		$Root.modulate.a = _in
	_marks.show_if([_lives(), _spent()])


## Two bars side by side, clear of the hero's flask and knives. Once he is
## alone (`alone` 0..1) his bar grows and takes the middle.
var _alone: float = 0.0

func _stand_aside(alone: float) -> void:
	var screen: Vector2 = $Root.size
	var a: float = smoothstep(0.0, 1.0, alone)
	var k: float = lerpf(0.66, 1.0, a)
	var middle: float = lerpf(screen.x * 0.595 + side * screen.x * 0.194, screen.x * 0.5, a)
	$Root.scale = Vector2(k, k)
	$Root.position = Vector2(middle - screen.x * 0.5 * k, screen.y * (1.0 - k) - 4.0 * (1.0 - a))


func _risen() -> bool:
	return "second_phase" in boss and boss.second_phase


func _lives() -> int:
	return boss.phases if boss.get("rises_again") == true or (_risen() and boss.get("grieving") != true) else 1


func _spent() -> int:
	return boss.phase - 1 if _risen() else 0


func _draw_marks(ci: CanvasItem) -> void:
	# Lives: one black sun each; a spent one is only a scratch.
	var lives: int = _lives()
	var spent: int = _spent()
	for i in lives:
		var at := Vector2(-288 + i * 20.0, -56)
		if lives > 1 and i >= lives - spent:
			ci.draw_line(at + Vector2(-4, 4), at + Vector2(4, -4), Color(Gothic.DIM, 0.8), 1.4, true)
			ci.draw_line(at + Vector2(-4, -4), at + Vector2(4, 4), Color(Gothic.DIM, 0.8), 1.4, true)
			continue
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8.0 + 0.2)
			ci.draw_line(at + d * 5.0, at + d * (9.0 if k % 2 == 0 else 7.0), Gothic.TARNISH, 1.2, true)
		ci.draw_circle(at, 5.6, Gothic.TARNISH)
		ci.draw_circle(at + Vector2(0.5, 0.6), 4.7, Gothic.SOOT)
