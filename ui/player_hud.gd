extends CanvasLayer
## The player's on-screen info, always visible whatever the camera does:
##   Top-left: HEALTH bar with numbers.
##   Bottom-left: the healing potion and its refill progress.
##   Full flask (green)  = ready, press R to drink.
##   Empty flask (grey)  = used. The 5 dots fill up with each successful
##                         deflect or critical hit; all 5 = refilled.

const PIP_ON := Color(0.85, 0.68, 0.36)
const PIP_OFF := Color(0.2, 0.2, 0.2, 0.9)
const LIQUID_FULL := Color(0.8, 0.1, 0.12)   # a vial of blood-red tonic
const LIQUID_EMPTY := Color(0.3, 0.3, 0.3, 0.6)

@onready var liquid: Polygon2D = $Root/Flask/Liquid
@onready var count_label: Label = $Root/Count
@onready var key_label: Label = $Root/Key
@onready var pips_box: HBoxContainer = $Root/Pips
@onready var health_bar: Bar = $Health/Bar
@onready var health_text: Label = $Health/Text

var player: Node
var pips: Array[ColorRect] = []


func _process(_delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return
		_build_pips(player.parries_to_refill)

	health_bar.set_ratio(player.health / player.max_health)
	health_text.text = "%d / %d" % [ceili(player.health), int(player.max_health)]

	var has_potion: bool = player.potions > 0
	liquid.color = LIQUID_FULL if has_potion else LIQUID_EMPTY
	count_label.text = "x%d" % player.potions
	key_label.modulate.a = 1.0 if has_potion else 0.35
	# When full, deflects don't charge anything: hide the dots.
	pips_box.visible = player.potions < player.max_potions
	for i in pips.size():
		pips[i].color = PIP_ON if i < player.parry_charge else PIP_OFF


## One little square per deflect needed (5 by default).
func _build_pips(count: int) -> void:
	for i in count:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(10, 10)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips_box.add_child(pip)
		pips.append(pip)
