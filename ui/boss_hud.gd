extends CanvasLayer
## The boss's name, health and posture, drawn big at the bottom of the screen
## (like in Souls games). Reads the boss's numbers every frame.

@export var boss_path: NodePath

@onready var boss: Node = get_node(boss_path)
@onready var name_label: Label = $Root/Name
@onready var health_bar: Bar = $Root/HealthBar
@onready var posture_bar: Bar = $Root/PostureBar
@onready var phase_label: Label = $Root/Phase


func _ready() -> void:
	name_label.text = boss.display_name


func _process(_delta: float) -> void:
	health_bar.set_ratio(boss.health / boss.max_health)
	posture_bar.set_ratio(boss.posture / boss.max_posture)
	phase_label.visible = boss.enraged
	if boss.health <= 0.0:
		visible = false
