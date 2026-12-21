extends Node2D
## A boss arena (used by every boss level). Finds the boss in the "boss"
## group and connects the fight's ending to the end screen:
## the boss falls -> VICTORY, the player falls -> YOU DIED.

const MainMenuScript = preload("res://ui/main_menu.gd")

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
	# THE MUSIC: his own theme. It sinks when he falls and swells with an
	# extra layer when he rises for the second phase (effects/music.gd).
	var music: Node = get_node_or_null("/root/Music")
	if music != null:
		music.play_theme(music.key_for_scene(scene_file_path))
		boss.fell.connect(music.hush)
		boss.risen.connect(music.rise_up)
	boss.defeated.connect(func():
		if fight_over:
			return
		fight_over = true
		if music != null:
			music.fade_out(3.0)
		_clear_attacks()
		end_screen.show_result("VICTORY", Color(1.0, 0.85, 0.3), _victory_text(), 2.0))
	player.died.connect(func():
		if fight_over:
			return
		fight_over = true
		if music != null:
			music.fade_out(1.5)
		end_screen.show_result("YOU DIED", Color(0.85, 0.15, 0.15), _death_text(), 1.5))


## Leaving the fight (menu, retry, next boss): the music fades quickly.
func _exit_tree() -> void:
	var music: Node = get_node_or_null("/root/Music")
	if music != null and music.current == music.key_for_scene(scene_file_path):
		music.fade_out(0.4)


## The boss fell: its attacks still on their way (red circles, rings of
## sound, arrows, orbs) vanish with it. A dead boss can't kill you.
func _clear_attacks() -> void:
	for group in ["ground_strike", "shock_ring", "arrow", "orb", "fox_shade"]:
		for attack in get_tree().get_nodes_in_group(group):
			attack.queue_free()


## Victory: remember it (Progress), and if that opened the next boss on the
## ladder, say so and offer to fight him right away.
func _victory_text() -> String:
	var text: String = "%s has fallen." % boss.display_name.capitalize()
	var first_time: bool = Progress.mark_defeated(scene_file_path)
	var next: Array = MainMenuScript.next_fight_after(scene_file_path)
	if next.is_empty():
		if MainMenuScript.slain_count() == MainMenuScript.boss_count():
			text += "\nAll eleven have fallen. The path is yours."
		return text
	end_screen.offer_next(next[2], next[0])
	if first_time:
		text += "\nA new foe awaits:  %s" % next[0]
	return text


## YOU DIED: the boss's tip, plus how to beat what it learned about you.
func _death_text() -> String:
	var tip: String = boss.mind.death_tip() if "mind" in boss and boss.mind != null else ""
	return boss.death_hint + ("\n" + tip if tip != "" else "")
