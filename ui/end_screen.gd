extends CanvasLayer
## "VICTORY" or "YOU DIED": the fight drains to ash behind it, the words rise
## slowly out of the dark. After a victory: the RANK in a black sun, the
## fight's numbers, what was won, and a "Next fight" button.
## Keeps working while the game is paused (Process Mode: Always).

const Gothic = preload("res://ui/gothic.gd")
const FightButton = preload("res://ui/fight_button.gd")

@onready var title: Label = $Root/Center/Box/Title
@onready var rank_label: Label = $Root/Center/Box/Rank
@onready var subtitle: Label = $Root/Center/Box/Subtitle   # the whole report as text (shown carved up in Report)
@onready var report: VBoxContainer = $Root/Center/Box/Report
@onready var next_button: Button = $Root/Center/Box/Buttons/NextButton
@onready var restart_button: Button = $Root/Center/Box/Buttons/RestartButton
@onready var quit_button: Button = $Root/Center/Box/Buttons/QuitButton
@onready var menu_button: Button = $Root/Center/Box/Buttons/MenuButton

var next_level: String = ""   # the arena "Next fight" goes to ("" = no button)
var _restart_action: Callable = Callable()   # set by restart_as (boss rush)
var _veil: ColorRect
var _rank_letter: String = ""
var _rank_color := Color.WHITE


func _ready() -> void:
	visible = false
	rank_label.visible = false
	restart_button.pressed.connect(_restart)
	quit_button.pressed.connect(func(): get_tree().quit())
	menu_button.pressed.connect(func(): preload("res://ui/main_menu.gd").go_to_menu(get_tree()))
	next_button.pressed.connect(func():
		var run: Node = get_node_or_null("/root/Run")
		if run != null and not run.is_rush():
			run.pick_fight(false)   # a new boss: he introduces himself
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file(next_level))
	for b in [next_button, restart_button, menu_button, quit_button]:
		FightButton.dress(b, 20)


## Offer the next boss on the ladder (call before show_result).
func offer_next(level: String, boss_name: String, label: String = "Next fight:  %s") -> void:
	next_level = level
	next_button.text = label % boss_name


## The rank letter, in a black sun under the title (call before show_result).
func show_rank(letter: String, color: Color) -> void:
	rank_label.text = "RANK  " + letter
	rank_label.add_theme_color_override("font_color", Color(0, 0, 0, 0))   # drawn by hand below
	rank_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	rank_label.visible = true
	_rank_letter = letter
	# Bone for the best, tired iron for the rest.
	_rank_color = {"S": Gothic.PALE, "A": Color(0.86, 0.66, 0.46), "B": Gothic.BONE.darkened(0.1), "C": Gothic.ASH}.get(letter, Gothic.DIM.lightened(0.1))
	var sun := Gothic.eclipse(Vector2(130, 56), 42.0, _rank_color.lerp(Gothic.TARNISH, 0.45), {"S": 1.5, "A": 1.15}.get(letter, 0.75))
	rank_label.add_child(sun)
	var ink := Control.new()
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink.draw.connect(func():
		Gothic.text(ink, Vector2(130, 75), letter, 54, _rank_color, 0.5)
		for s in [-1.0, 1.0]:
			Gothic.thorns(ink, Vector2(130 + s * 62, 58), Vector2(130 + s * 250, 56), 11.0, Color(Gothic.TARNISH, 0.75), 2.0 + s)
		Gothic.text(ink, Vector2(130 - 262, 62), "RANK", 13, Gothic.ASH, 1.0, 4))
	rank_label.add_child(ink)
	rank_label.resized.connect(func():
		var c := rank_label.size * 0.5
		sun.position = c - sun.size * 0.5
		ink.position = c - Vector2(130, 56))


## Change what "Fight again" does (boss rush): `text` "" hides the button.
func restart_as(text: String, action: Callable) -> void:
	restart_button.visible = text != ""
	restart_button.text = text
	_restart_action = action


## Show the screen after a short delay, so the final blow can play out.
func show_result(text: String, color: Color, sub: String, delay: float = 1.5) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	var dead: bool = color.g < 0.4
	title.text = text
	Gothic.letter(title, 80 if text.length() < 12 else 66, Gothic.BLOOD_WET if dead else Gothic.BONE, 10)
	title.add_theme_color_override("font_outline_color", Color(0.09, 0.02, 0.02, 0.7) if dead else Color(Gothic.SOOT, 0.8))
	subtitle.text = sub
	_veil = Gothic.veil(Color(0.52, 0.4, 0.39) if dead else Color(0.5, 0.49, 0.47), 0.52)
	$Root.add_child(_veil)
	$Root.move_child(_veil, 0)
	_build_report(sub, dead)
	next_button.visible = next_level != ""
	visible = true
	get_tree().paused = true
	_link_buttons()
	if next_button.visible:
		next_button.grab_focus()
	elif restart_button.visible:
		restart_button.grab_focus()
	else:
		menu_button.grab_focus()
	_rise(dead)


## Everything comes up out of the dark, the words first.
func _rise(dead: bool) -> void:
	var under: Control = $Root/Center/Box/Line
	under.draw.connect(func():
		var c := Vector2(under.size.x * 0.5, 8)
		for s in [-1.0, 1.0]:
			Gothic.thorns(under, c + Vector2(s * 16, 0), c + Vector2(s * 330, 1), 10.0, Color(0.34, 0.11, 0.1) if dead else Color(Gothic.TARNISH, 0.8), 1.0 + s)
		Gothic.sword(under, c + Vector2(0, 26), Vector2.DOWN, 40.0, Gothic.BONE if not dead else Gothic.ASH))
	under.visible = not rank_label.visible
	var t := create_tween().set_parallel(true)
	var mat: ShaderMaterial = _veil.material
	mat.set_shader_parameter("open", 0.0)
	_veil.modulate.a = 0.0
	t.tween_property(_veil, "modulate:a", 1.0, 0.15)
	t.tween_method(func(v: float): mat.set_shader_parameter("open", v), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	title.modulate.a = 0.0
	t.tween_property(title, "modulate:a", 1.0, 0.9).set_delay(0.1)
	await get_tree().process_frame   # (the layout knows its size now)
	title.pivot_offset = title.size * 0.5
	title.scale = Vector2(0.94, 0.94)
	create_tween().tween_property(title, "scale", Vector2.ONE, 5.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var k: int = 0
	for n in [under, report, $Root/Center/Box/Buttons]:
		n.modulate.a = 0.0
		create_tween().tween_property(n, "modulate:a", 1.0, 0.45).set_delay(0.25 + 0.2 * k)
		k += 1
	if rank_label.visible:
		# The seal slams in.
		rank_label.pivot_offset = rank_label.size * 0.5
		rank_label.scale = Vector2(2.2, 2.2)
		rank_label.modulate.a = 0.0
		var tween := create_tween().set_parallel(true)
		tween.tween_property(rank_label, "scale", Vector2.ONE, 0.35).set_delay(0.35).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
		tween.tween_property(rank_label, "modulate:a", 1.0, 0.3).set_delay(0.35)
		get_node("/root/Sfx").play("critical", -6.0, 0.0, 0.9)


## Up / down walk the row of buttons too, not only left / right.
func _link_buttons() -> void:
	var row: Array = [next_button, restart_button, menu_button, quit_button].filter(func(b): return b.visible)
	for i in row.size():
		var before: NodePath = row[i].get_path_to(row[posmod(i - 1, row.size())])
		var after: NodePath = row[i].get_path_to(row[(i + 1) % row.size()])
		row[i].focus_neighbor_left = before
		row[i].focus_neighbor_top = before
		row[i].focus_neighbor_right = after
		row[i].focus_neighbor_bottom = after


## Carve the report up: numbers as a row of figures, prizes brighter, words quiet.
func _build_report(sub: String, dead: bool) -> void:
	for c in report.get_children():
		c.queue_free()
	var first: bool = true
	for line in sub.split("\n"):
		if line.strip_edges() == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 4)
			report.add_child(gap)
			continue
		if line.begins_with("Time ") or line.begins_with("Bosses beaten") or line.begins_with("Total time"):
			report.add_child(_figures(line))
			first = false
			continue
		var l := Label.new()
		l.text = line
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(760, 0)
		if line.begins_with("\"") or line.begins_with("("):
			Gothic.letter(l, 21, Gothic.BONE, 0, true)   # his last words to you
		elif line.begins_with("NEW ") or line.begins_with("MASTERY UP") or line.begins_with("WEAPON TRIAL") or line.begins_with("BOSS RUSH") or "Hard mode" in line or line.begins_with("A new foe") or line.begins_with("All eleven"):
			Gothic.letter(l, 16, Color(0.9, 0.74, 0.54), 1)
			l.text = "†   %s   †" % line
		elif first and not dead:
			Gothic.letter(l, 20, Gothic.BONE, 1)
		elif dead:
			Gothic.letter(l, 17, Gothic.ASH.lightened(0.12))
		else:
			Gothic.letter(l, 14, Gothic.ASH)
		if line.begins_with("Mastery") or line.begins_with("Weapon:"):
			Gothic.letter(l, 14, Gothic.ASH)
		report.add_child(l)
		first = false


## "Time 1:20   ·   Deflects 12" -> big numbers with their names beneath.
func _figures(line: String) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	var parts: PackedStringArray = line.split("   ·   ")
	for i in parts.size():
		var part: String = parts[i].strip_edges()
		var what: String
		var value: String
		if ":" in part and part.get_slice(":", 0).to_lower() == "bosses beaten":
			what = "Bosses beaten"
			value = part.get_slice(":", 1).strip_edges().replace(" ", "")
		else:
			what = part.left(part.rfind(" "))
			value = part.substr(part.rfind(" ") + 1)
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(118, 56)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", -3)
		for t in [[value, 27, Gothic.BONE, 0], [what.to_upper(), 11, Gothic.ASH, 2]]:
			var l := Label.new()
			l.text = t[0]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Gothic.letter(l, t[1], t[2], t[3])
			cell.add_child(l)
		if i > 0:
			cell.draw.connect(func(): Gothic.hairline(cell, Vector2(0, 2), Vector2(0, cell.size.y - 2), Color(Gothic.TARNISH, 0.8)))
		row.add_child(cell)
	return row


func _restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if _restart_action.is_valid():
		_restart_action.call()
		return
	get_tree().reload_current_scene()
