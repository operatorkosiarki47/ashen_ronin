extends Node2D
## The boss arena. Connects the fight's ending to the end screen:
## the boss falls -> VICTORY, the player falls -> YOU DIED.

@onready var boss: Node = $IronWarden
@onready var player: Node = $Player
@onready var end_screen: CanvasLayer = $EndScreen


func _ready() -> void:
	boss.defeated.connect(func():
		end_screen.show_result("VICTORY", Color(1.0, 0.85, 0.3), "The Iron Warden has fallen.", 2.0))
	player.died.connect(func():
		end_screen.show_result("YOU DIED", Color(0.85, 0.15, 0.15), "Deflect the slashes and slams. Dodge the red thrust.", 1.5))
