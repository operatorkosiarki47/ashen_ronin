extends Node2D
## A boss arena (used by every boss level). Finds the boss in the "boss"
## group and connects the fight's ending to the end screen:
## the boss falls -> VICTORY, the player falls -> YOU DIED.

@onready var player: Node = $Player
@onready var end_screen: CanvasLayer = $EndScreen
var boss: Node


func _ready() -> void:
	boss = get_tree().get_first_node_in_group("boss")
	# Potions for THIS fight (harder fights give a few more).
	if "player_potions" in boss:
		player.max_potions = boss.player_potions
		player.potions = boss.player_potions
	boss.defeated.connect(func():
		end_screen.show_result("VICTORY", Color(1.0, 0.85, 0.3), "%s has fallen." % boss.display_name.capitalize(), 2.0))
	player.died.connect(func():
		end_screen.show_result("YOU DIED", Color(0.85, 0.15, 0.15), boss.death_hint, 1.5))
