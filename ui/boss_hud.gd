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


func _ready() -> void:
	name_label.text = boss.display_name
	pointer = BossPointer.new()
	pointer.name = "Pointer"
	pointer.boss = boss
	add_child(pointer)


func _process(_delta: float) -> void:
	health_bar.set_ratio(boss.health / boss.max_health)
	posture_bar.set_ratio(boss.posture / boss.max_posture)
	name_label.text = boss.display_name   # (it changes when the boss rises again)
	var risen: bool = "second_phase" in boss and boss.second_phase
	phase_label.visible = boss.enraged
	phase_label.text = "SECOND PHASE" if risen else "ENRAGED"
	# Hidden once it's dead for good (not while it lies there, about to rise).
	visible = boss.health > 0.0 or boss.state == 10   # 10 = REBORN
