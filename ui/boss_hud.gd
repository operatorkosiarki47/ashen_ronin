extends CanvasLayer
## The boss's name, health and posture, drawn big at the bottom of the screen
## (like in Souls games). Reads the boss's numbers every frame.

@export var boss_path: NodePath

@onready var boss: Node = get_node(boss_path)
@onready var name_label: Label = $Root/Name
@onready var health_bar: Bar = $Root/HealthBar
@onready var posture_bar: Bar = $Root/PostureBar
@onready var phase_label: Label = $Root/Phase


var pointer: BossPointer   # the arrow at the screen edge when he's off screen
var mind_label: Label      # what the boss has learned about you (violet, above its name)


func _ready() -> void:
	name_label.text = boss.display_name
	pointer = BossPointer.new()
	pointer.name = "Pointer"
	pointer.boss = boss
	add_child(pointer)
	mind_label = Label.new()
	mind_label.name = "Mind"
	mind_label.anchor_left = 0.5
	mind_label.anchor_right = 0.5
	mind_label.anchor_top = 1.0
	mind_label.anchor_bottom = 1.0
	mind_label.offset_left = -300.0
	mind_label.offset_right = 300.0
	mind_label.offset_top = -108.0
	mind_label.offset_bottom = -88.0
	mind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mind_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mind_label.add_theme_font_size_override("font_size", 13)
	mind_label.add_theme_color_override("font_color", Color(0.72, 0.6, 0.95))
	$Root.add_child(mind_label)


func _process(_delta: float) -> void:
	health_bar.set_ratio(boss.health / boss.max_health)
	posture_bar.set_ratio(boss.posture / boss.max_posture)
	name_label.text = boss.display_name   # (it changes when the boss rises again)
	var learned: String = boss.mind.summary() if "mind" in boss and boss.mind != null else ""
	mind_label.text = ("ADAPTED:  " + learned) if learned != "" else ""
	var risen: bool = "second_phase" in boss and boss.second_phase
	phase_label.visible = boss.enraged
	phase_label.text = "SECOND PHASE" if risen else "ENRAGED"
	# Hidden once it's dead for good (not while it lies there, about to rise).
	visible = boss.health > 0.0 or boss.state == 10   # 10 = REBORN
