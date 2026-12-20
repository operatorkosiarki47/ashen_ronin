extends Node2D
## A boss arena (used by every boss level). Finds the boss in the "boss"
## group and connects the fight's ending to the end screen:
## the boss falls -> VICTORY, the player falls -> YOU DIED.

@onready var player: Node = $Player
@onready var end_screen: CanvasLayer = $EndScreen
var boss: Node
var fight_over: bool = false   # the FIRST ending counts (no YOU DIED after a VICTORY)


func _ready() -> void:
	boss = get_tree().get_first_node_in_group("boss")
	# Potions for THIS fight (harder fights give a few more).
	if "player_potions" in boss:
		player.max_potions = boss.player_potions
		player.potions = boss.player_potions
	boss.defeated.connect(func():
		if fight_over:
			return
		fight_over = true
		_clear_attacks()
		end_screen.show_result("VICTORY", Color(1.0, 0.85, 0.3), "%s has fallen." % boss.display_name.capitalize(), 2.0))
	player.died.connect(func():
		if fight_over:
			return
		fight_over = true
		end_screen.show_result("YOU DIED", Color(0.85, 0.15, 0.15), boss.death_hint, 1.5))


## The boss fell: its attacks still on their way (red circles, rings of
## sound, arrows, orbs) vanish with it. A dead boss can't kill you.
func _clear_attacks() -> void:
	for group in ["ground_strike", "shock_ring", "arrow", "orb", "fox_shade"]:
		for attack in get_tree().get_nodes_in_group(group):
			attack.queue_free()
