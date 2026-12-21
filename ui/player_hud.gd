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
var knife_panel: Control   # the throwing knives left (next to the flask)
var _throw_key: String = "[Ctrl]"
var weapon_panel: Control  # the weapon: its name, embers, dodges, the charge


func _process(_delta: float) -> void:
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return
		_build_pips(player.parries_to_refill)
		_build_knife_panel()
		_build_weapon_panel()
		var settings: Node = get_node_or_null("/root/Settings")
		if settings != null and settings.has_method("key_short"):
			$Root/Key.text = "[%s]" % settings.key_short("heal")
			_throw_key = "[%s]" % settings.key_short("throw")

	health_bar.set_ratio(player.health / player.max_health)
	health_text.text = "%d / %d" % [ceili(player.health), int(player.max_health)]

	var has_potion: bool = player.potions > 0
	liquid.color = LIQUID_FULL if has_potion else LIQUID_EMPTY
	count_label.text = "x%d" % player.potions
	key_label.modulate.a = 1.0 if has_potion else 0.35
	# Deflects only refill an EMPTY flask: the dots show up once you're out.
	pips_box.visible = player.potions == 0
	for i in pips.size():
		pips[i].color = PIP_ON if i < player.parry_charge else PIP_OFF
	if knife_panel != null:
		knife_panel.queue_redraw()
	if weapon_panel != null:
		weapon_panel.queue_redraw()


## One little square per deflect needed (5 by default).
func _build_pips(count: int) -> void:
	for i in count:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(10, 10)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips_box.add_child(pip)
		pips.append(pip)


## Next to the flask: one knife per throw left, and the key.
func _build_knife_panel() -> void:
	knife_panel = Control.new()
	knife_panel.name = "Knives"
	knife_panel.position = Vector2(142, 6)
	knife_panel.size = Vector2(108, 86)
	knife_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knife_panel.draw.connect(func():
		knife_panel.draw_rect(Rect2(Vector2.ZERO, knife_panel.size), Color(0, 0, 0, 0.45))
		var font: Font = knife_panel.get_theme_font("font")
		for i in player.max_knives:
			var x: float = 14.0 + i * 18.0
			var on: bool = i < player.knives
			var blade := Color(0.85, 0.9, 1.0) if on else Color(0.3, 0.3, 0.32)
			var grip := Color(0.45, 0.3, 0.2) if on else Color(0.22, 0.2, 0.2)
			knife_panel.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, 40), Vector2(x, 14), Vector2(x + 3, 40)]), blade)
			knife_panel.draw_line(Vector2(x - 5, 41), Vector2(x + 5, 41), grip, 2.0)
			knife_panel.draw_rect(Rect2(x - 1.5, 42, 3, 10), grip)
		knife_panel.draw_string(font, Vector2(14, 74), _throw_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.72, 0.68, 1.0 if player.knives > 0 else 0.35))
		# The PARRY STREAK: deflects in a row, and the pips toward the next knife.
		if player.parry_streak > 0:
			var step: int = player.streak_step
			knife_panel.draw_string_outline(font, Vector2(4, -10), "STREAK x%d" % player.parry_streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0))
			knife_panel.draw_string(font, Vector2(4, -10), "STREAK x%d" % player.parry_streak, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.6, 0.88, 1.0))
			for i in step:
				var on: bool = i < player.parry_streak % step
				knife_panel.draw_rect(Rect2(96 + i * 14, -20, 10, 6), Color(0.6, 0.88, 1.0) if on else Color(0.25, 0.25, 0.3, 0.9)))
	$Root.add_child(knife_panel)


## Next to the knives: the weapon you carry, and what it runs on
## (the talisman's embers, the daggers' second dodge, a charging blow).
func _build_weapon_panel() -> void:
	weapon_panel = Control.new()
	weapon_panel.name = "Weapon"
	weapon_panel.position = Vector2(0, -118)
	weapon_panel.size = Vector2(250, 84)
	weapon_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weapon_panel.draw.connect(func():
		if not "weapon" in player or player.weapon.is_empty():
			return
		weapon_panel.draw_rect(Rect2(Vector2.ZERO, weapon_panel.size), Color(0, 0, 0, 0.45))
		var font: Font = weapon_panel.get_theme_font("font")
		weapon_panel.draw_string(font, Vector2(10, 22), str(player.weapon.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.8, 0.5))
		var art: Dictionary = player.weapon.get("art", {})
		if not art.is_empty():
			var ready: bool = player.art_timer <= 0.0
			var label: String = ("%s  %s" % [weapon_panel.get_node("/root/Settings").key_short("skill"), art.name]) if ready else ("%s  %ds" % [art.name, ceili(player.art_timer)])
			weapon_panel.draw_string(font, Vector2(100, 22), label, HORIZONTAL_ALIGNMENT_RIGHT, 140, 13, Color(1.0, 0.85, 0.5) if ready else Color(0.55, 0.52, 0.5))
			var frac: float = 1.0 - player.art_timer / maxf(float(art.get("cooldown", 10.0)), 0.01)
			weapon_panel.draw_rect(Rect2(100, 28, 140 * frac, 3), Color(1.0, 0.8, 0.4) if ready else Color(0.5, 0.42, 0.32))
		var y: float = 44.0
		if player.max_embers > 0:
			for i in player.max_embers:
				var fill: float = clampf(player.embers - i, 0.0, 1.0)
				var c := Vector2(18 + i * 24, y)
				weapon_panel.draw_circle(c, 8.0, Color(0.2, 0.12, 0.1))
				if fill > 0.0:
					weapon_panel.draw_circle(c, 8.0 * fill, Color(1.0, 0.5, 0.15) if fill >= 1.0 else Color(0.7, 0.35, 0.15))
					if fill >= 1.0:
						weapon_panel.draw_circle(c, 3.5, Color(1.0, 0.9, 0.6))
			y += 22.0
		if player.has_flag("momentum"):
			weapon_panel.draw_string(font, Vector2(10, y + 5), "Momentum", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.72, 0.68))
			for i in 8:
				weapon_panel.draw_rect(Rect2(86 + i * 18, y - 5, 13, 10), Color(1.0, 0.7, 0.3) if i < player.momentum else Color(0.25, 0.22, 0.2))
			y += 22.0
		if player.max_dodges > 1:
			weapon_panel.draw_string(font, Vector2(10, y + 5), "Dodges", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.72, 0.68))
			for i in player.max_dodges:
				weapon_panel.draw_rect(Rect2(66 + i * 22, y - 5, 16, 10), Color(0.6, 0.88, 1.0) if i < player.dodges_left else Color(0.25, 0.25, 0.3))
			y += 22.0
		if player._charging:
			var full: float = float(player.weapon.get("charge_max", 0.6))
			var level: float = clampf(player._charge_hold / full, 0.0, 1.0)
			weapon_panel.draw_rect(Rect2(10, 72, 150, 7), Color(0.2, 0.15, 0.1))
			weapon_panel.draw_rect(Rect2(10, 72, 150 * level, 7), Color(1.0, 0.75, 0.35) if level < 1.0 else Color(1.0, 0.95, 0.7)))
	$Root.add_child(weapon_panel)
