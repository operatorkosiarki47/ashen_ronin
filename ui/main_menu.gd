extends Control
## THE MAIN MENU: a set of SCREENS over one living painting (ui/menu_backdrop.gd).
##
##   HUB         the big list: Journey, Challenges, Armory, Trophies,
##               Settings, Game file, Quit (each says what it is below it)
##   JOURNEY     the eleven bosses (and the secret one) on the left; the
##               chosen one's dossier on the right; Normal / Hard tabs
##   CHALLENGES  Hard mode, the Boss Rush, Modifiers (each says how to open it)
##   MODIFIERS   the twists, switched on and off
##   ARMORY      weapons and charms (ui/character_panel.gd)
##   TROPHIES    every achievement, earned or not
##   SETTINGS    sound, comfort, controls (ui/settings_panel.tscn)
##
## Keys: arrows / WASD move, Enter or Space chooses, Esc or right-click goes
## back. The mouse works everywhere (pointing at something chooses it).
##
## THE LADDER: FIGHTS lists the bosses from EASIEST to HARDEST:
##   [name, where the fight takes place, arena scene, potions, difficulty 1-5]

const MAIN_MENU: String = "res://ui/main_menu.tscn"
const WARDEN_ARENA: String = "res://levels/warden_arena.tscn"
const ARCHER_ARENA: String = "res://levels/archer_arena.tscn"

const FIGHTS: Array = [
	["THE IRON WARDEN", "the Molten Keep", WARDEN_ARENA, 3, 1],
	["THE HOOK JAILER", "the Oubliette", "res://levels/jailer_arena.tscn", 3, 1],
	["THE STONE RHINO", "the Quarry", "res://levels/rhino_arena.tscn", 3, 2],
	["THE WIND ARCHER", "the Ruins", ARCHER_ARENA, 3, 2],
	["THE MIRROR DUELIST", "the Cathedral", "res://levels/duelist_arena.tscn", 3, 3],
	["THE BLOOD MONK", "the Crimson Shrine", "res://levels/monk_arena.tscn", 3, 3],
	["THE FROST WIDOW", "the Frozen Lake", "res://levels/widow_arena.tscn", 3, 3],
	["THE STORM SHAMAN", "the Stone Henge", "res://levels/shaman_arena.tscn", 3, 4],
	["THE GRAVE REAPER", "the Crypt", "res://levels/reaper_arena.tscn", 3, 4],
	["THE VEILED FOX", "the Dead Forest", "res://levels/fox_arena.tscn", 3, 5],
	["THE BELL TOLLER", "the Belfry", "res://levels/toller_arena.tscn", 3, 5],
]

## THE SECRET FIGHT: not on the ladder.
const SECRET_FIGHT: Array = ["THE HOLLOW RONIN", "the Ashen Peak", "res://levels/ronin_arena.tscn", 3, 5]

## Each foe's seal (a kanji) and a line of legend for his dossier.
const LORE: Dictionary = {
	WARDEN_ARENA: ["鉄", "Keeper of the Molten Keep. His iron has never cooled."],
	"res://levels/jailer_arena.tscn": ["鎖", "He kept the Oubliette long after the prisoners stopped screaming."],
	"res://levels/rhino_arena.tscn": ["岩", "A beast of the quarry, raised on stone and fury."],
	ARCHER_ARENA: ["風", "The ruins are watched. No one has seen the archer's face up close."],
	"res://levels/duelist_arena.tscn": ["鏡", "In the moonlit nave, a swordsman waits for an equal."],
	"res://levels/monk_arena.tscn": ["血", "A monk of the Crimson Shrine. His prayers are written in blood."],
	"res://levels/widow_arena.tscn": ["氷", "She waits on the frozen lake for one who will never return."],
	"res://levels/shaman_arena.tscn": ["雷", "He calls the storm down upon the standing stones."],
	"res://levels/reaper_arena.tscn": ["墓", "The crypt's keeper. Every grave is a name he collected."],
	"res://levels/fox_arena.tscn": ["狐", "Something in the dead forest wears a fox's face."],
	"res://levels/toller_arena.tscn": ["鐘", "The last bell of the belfry tolls for whoever climbs to it."],
	"res://levels/ronin_arena.tscn": ["灰", "On the Ashen Peak, something waits that fights the way you do."],
}

const Kit = preload("res://ui/menu_kit.gd")
const MenuItem = preload("res://ui/menu_item.gd")
const Backdrop = preload("res://ui/menu_backdrop.gd")
const BossCardScript = preload("res://ui/boss_card.gd")
const AchievementList = preload("res://effects/achievements.gd")

var backdrop: Control
var screens: Dictionary = {}       # name -> Control
var current: String = ""
var _history: Array = []
var _last_focus: Dictionary = {}   # screen -> the control that had focus
var hints: HBoxContainer
var _busy: bool = false            # mid-transition

# HUB
var hub: Control
var buttons: VBoxContainer         # the hub's list
var journey_item: Button
var challenges_item: Button
var armory_item: Button
var character_button: Button       # (= armory_item)
var trophies_item: Button
var achievement_button: Button     # (= trophies_item)
var settings_button: Button
var file_button: Button
var quit_button: Button
var _status: Label

# JOURNEY
var fights: VBoxContainer
var fight_buttons: Dictionary = {}   # arena scene -> its row
var warden_button: Button
var archer_button: Button
var secret_card: Button
var hard_mode: bool = false
var hard_toggle: Button              # the HARD tab
var normal_tab: Button
var _shown_fight: Array = []
var _d_sigil: Control
var _d_name: Label
var _d_place: Label
var _d_lore: Label
var _d_info: VBoxContainer
var _d_stamp: Control
var _d_danger: Control
var fight_button: Button

# CHALLENGES / MODIFIERS
var rush_button: Button
var modifier_button: Button
var hard_tile: Button
var _challenge_text: Label
var _mod_boxes: Dictionary = {}
var _ultimate_box: CheckBox
var _mod_total: Label

# ARMORY / SETTINGS / TROPHIES
var character_panel: VBoxContainer
var settings_panel: VBoxContainer
var _achievement_list: GridContainer
var _trophy_title: Label


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)
	var sfx_node: Node = get_node_or_null("/root/Sfx")
	if sfx_node != null and sfx_node.has_method("stop_ambience"):
		sfx_node.stop_ambience(0.3)
	get_tree().paused = false
	Engine.time_scale = 1.0
	var music: Node = get_node_or_null("/root/Music")
	if music != null and music.current != "menu":
		music.play_theme("menu")
	backdrop = Backdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	_build_hub()
	_build_journey()
	_build_challenges()
	_build_modifiers()
	_build_armory()
	_build_trophies()
	_build_settings()
	hints = Kit.hint_bar([])
	hints.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hints.offset_left = -1300
	hints.offset_right = -60
	hints.offset_top = -72
	hints.offset_bottom = -36
	add_child(hints)
	_add_screen_fx()
	refresh()
	_progress().changed.connect(refresh)
	_progress().achievement_unlocked.connect(func(_id): refresh())
	for s in screens.values():
		s.visible = false
	_show("hub", false)
	journey_item.grab_focus()



## The menu is laid out for 1920 x 1080 and scaled to the window.
func _fit() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var k: float = vp.y / 1080.0
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	grow_horizontal = Control.GROW_DIRECTION_END
	grow_vertical = Control.GROW_DIRECTION_END
	scale = Vector2(k, k)
	size = vp / k
	position = Vector2.ZERO

## The Progress autoload (looked up by path, so this script also works when
## a test loads it before the autoloads exist).
static func _progress() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("Progress")


## Every boss can be fought, in any order. (The CHALLENGES are what you
## unlock: a boss's hard mode once you beat him, modifiers after any win,
## the rush once all eleven fall.)
static func is_unlocked(_index: int) -> bool:
	return true


## The fight that comes after `arena` on the ladder ([] if it's the last).
static func next_fight_after(arena: String) -> Array:
	for i in FIGHTS.size() - 1:
		if FIGHTS[i][2] == arena:
			return FIGHTS[i + 1]
	return []


static func boss_count() -> int:
	return FIGHTS.size()


static func slain_count() -> int:
	var n := 0
	for i in boss_count():
		if _progress().is_defeated(FIGHTS[i][2]):
			n += 1
	return n


## Every boss beaten on HARD (an achievement checks this).
static func secret_unlocked() -> bool:
	var p: Node = _progress()
	if p == null:
		return false
	for f in FIGHTS:
		if not p.is_defeated_hard(f[2]):
			return false
	return true


## Any menu can send you back here with: MainMenu.go_to_menu(get_tree())
static func go_to_menu(tree: SceneTree) -> void:
	tree.paused = false
	Engine.time_scale = 1.0
	tree.change_scene_to_file(MAIN_MENU)


## Load a level, replacing this menu.
func start(level_path: String) -> void:
	Kit.play(self, "ui_select", -4.0)
	get_node("/root/Sfx").play("deflect", -6.0, 0.0, 0.8)   # a ringing blade as you set out
	get_tree().change_scene_to_file(level_path)


# ============================ SCREENS AND MOVING BETWEEN THEM ============================
func _new_screen(screen_name: String) -> Control:
	var s := Control.new()
	s.name = screen_name.capitalize().replace(" ", "")
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(s)
	screens[screen_name] = s
	return s


## Go to a screen (remembering where you came from, for Back).
func go(screen_name: String) -> void:
	if screen_name == current or _busy:
		return
	Kit.play(self, "ui_select", -10.0)
	_history.append(current)
	_show(screen_name, true)


## Back to the screen before (from the hub: nothing).
func back() -> void:
	if _history.is_empty() or _busy:
		return
	Kit.play(self, "ui_back", -6.0)
	_show(_history.pop_back(), true)


func _show(screen_name: String, animate: bool) -> void:
	var old: Control = screens.get(current)
	var new: Control = screens[screen_name]
	if old != null:
		var f: Control = get_viewport().gui_get_focus_owner()
		if f != null and old.is_ancestor_of(f):
			_last_focus[current] = f
	current = screen_name
	backdrop.set_shade(0.75 if screen_name == "hub" else 1.0, 0.0 if screen_name == "hub" else 1.0)
	_on_enter(screen_name)
	if animate and old != null:
		_busy = true
		var t := create_tween()
		t.tween_property(old, "modulate:a", 0.0, 0.1)
		t.tween_callback(func():
			old.visible = false
			old.modulate.a = 1.0
			new.visible = true
			new.modulate.a = 0.0
			new.position.x = 36.0
			_focus_screen(screen_name))
		t.tween_property(new, "modulate:a", 1.0, 0.16)
		t.parallel().tween_property(new, "position:x", 0.0, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_callback(func(): _busy = false)
	else:
		if old != null:
			old.visible = false
		new.visible = true
		new.modulate.a = 1.0
		new.position.x = 0.0
		_focus_screen(screen_name)


func _focus_screen(screen_name: String) -> void:
	var f: Control = _last_focus.get(screen_name)
	if f != null and is_instance_valid(f) and f.is_visible_in_tree():
		f.grab_focus()
		return
	match screen_name:
		"hub": journey_item.grab_focus()
		"journey": next_card().grab_focus()
		"challenges": hard_tile.grab_focus()
		"modifiers": (_mod_boxes.values()[0] as Control).grab_focus()
		"trophies": screens["trophies"].find_child("TrophyBack", true, false).grab_focus()
		"armory": character_panel.open()
		"settings": settings_panel.open()


## What each screen needs as you arrive, and its key hints.
func _on_enter(screen_name: String) -> void:
	var back_hint: Array = ["Esc", "Back"]
	match screen_name:
		"hub":
			Kit.set_hints(hints, [["↑↓", "Move"], ["Enter", "Choose"]])
			_refresh_hub()
		"journey":
			Kit.set_hints(hints, [["↑↓", "Choose foe"], ["Enter", "Fight"], ["Tab", "Normal / Hard"], back_hint])
			refresh()
		"challenges":
			Kit.set_hints(hints, [["←→", "Move"], ["Enter", "Choose"], back_hint])
			refresh()
		"modifiers":
			Kit.set_hints(hints, [["↑↓", "Move"], ["Enter", "Switch on / off"], back_hint])
			_refresh_mods()
		"armory":
			Kit.set_hints(hints, [["↑↓", "Choose"], ["Enter", "Look closer"], back_hint])
		"trophies":
			Kit.set_hints(hints, [back_hint])
			_fill_achievements()
		"settings":
			Kit.set_hints(hints, [["↑↓", "Move"], ["←→", "Change"], back_hint])


func _unhandled_input(event: InputEvent) -> void:
	var back_pressed: bool = event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT)
	if back_pressed:
		get_viewport().set_input_as_handled()
		match current:
			"hub":
				quit_button.grab_focus()
			"armory":
				character_panel.close()
			"settings":
				settings_panel.close()
			_:
				back()
		return


## Tab (or Q / E) flips Normal / Hard on the Journey (before the buttons use Tab).
func _input(event: InputEvent) -> void:
	if current == "journey" and not _busy and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.keycode == KEY_Q or event.keycode == KEY_E:
			get_viewport().set_input_as_handled()
			_set_hard(not hard_mode)


## Vignette and grain, like the arenas (lighter: menus must read clearly).
func _add_screen_fx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	var fx := ColorRect.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://effects/post_fx.gdshader")
	mat.set_shader_parameter("vignette", 0.4)
	mat.set_shader_parameter("saturation", 0.9)
	mat.set_shader_parameter("tint", Color(1, 0.96, 0.92))
	fx.material = mat
	layer.add_child(fx)
	add_child(layer)
	GameFeel.add_glow(self)


# ============================ HUB ============================
func _build_hub() -> void:
	hub = _new_screen("hub")
	var col := VBoxContainer.new()
	col.position = Vector2(130, 70)
	col.custom_minimum_size = Vector2(720, 0)
	col.add_theme_constant_override("separation", 0)
	hub.add_child(col)
	# The logo: a red seal with 灰 ("ash"), the name, a line of verse.
	var logo := Control.new()
	logo.name = "Logo"
	logo.custom_minimum_size = Vector2(720, 230)
	logo.draw.connect(func():
		var bf: Font = Kit.brush_font()
		logo.draw_rect(Rect2(6, 34, 92, 92), Color(0.62, 0.07, 0.05))
		logo.draw_rect(Rect2(10, 38, 84, 84), Color(0.9, 0.75, 0.55, 0.9), false, 2.0)
		logo.draw_string(bf, Vector2(12, 112), "灰", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Color(0.97, 0.9, 0.8))
		var tf: Font = Kit.title_font()
		logo.draw_string(tf, Vector2(124, 116), "ASHEN RONIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 92, Color(0, 0, 0, 0.75))
		logo.draw_string(tf, Vector2(120, 110), "ASHEN RONIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 92, Kit.GOLD)
		Kit.ornament(logo, Vector2(124, 148), Vector2(690, 148))
		logo.draw_string(tf, Vector2(126, 186), "Eleven masters. One blade. No mercy.", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Kit.ASH))
	col.add_child(logo)
	buttons = VBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 2)
	col.add_child(buttons)
	journey_item = _hub_item("JOURNEY", "Face the eleven, in any order.", func(): go("journey"))
	journey_item.name = "JourneyButton"
	challenges_item = _hub_item("CHALLENGES", "Hard mode, the Boss Rush, modifiers.", func(): go("challenges"))
	challenges_item.name = "ChallengesButton"
	armory_item = _hub_item("ARMORY", "", func(): go("armory"))
	armory_item.name = "CharacterButton"
	character_button = armory_item
	trophies_item = _hub_item("TROPHIES", "Every deed, written down.", func(): go("trophies"))
	trophies_item.name = "AchievementButton"
	achievement_button = trophies_item
	settings_button = _hub_item("SETTINGS", "Sound, comfort and controls.", func(): go("settings"))
	settings_button.name = "SettingsButton"
	var slot: int = _progress().slot
	if slot > 0:
		file_button = _hub_item("GAME FILE", "File %d.  Switch to another." % slot, func():
			Kit.play(self, "ui_back", -6.0)
			get_tree().change_scene_to_file("res://ui/save_select.tscn"))
		file_button.name = "FileButton"
	quit_button = _hub_item("QUIT", "Leave the ash behind.", func(): get_tree().quit())
	quit_button.name = "QuitButton"
	# Bottom left: where you stand.
	_status = Kit.label("", 19, Kit.ASH)
	_status.name = "Status"
	_status.position = Vector2(134, size.y - 64)
	hub.add_child(_status)


func _hub_item(title: String, subtitle: String, action: Callable) -> Button:
	var b = MenuItem.new()
	b.title = title
	b.subtitle = subtitle
	b.font_size = 40
	b.custom_minimum_size = Vector2(620, 80)
	b.pressed.connect(action)
	buttons.add_child(b)
	return b


func _refresh_hub() -> void:
	var w: Dictionary = (load("res://player/weapons.gd") as GDScript).get_weapon(_progress().weapon)
	var n: int = _progress().charms.size()
	armory_item.subtitle = "Wielding the %s%s.  Weapons and charms." % [w.name, "" if n == 0 else ", %d charm%s" % [n, "" if n == 1 else "s"]]
	journey_item.badge = "%d / %d" % [slain_count(), boss_count()]
	trophies_item.badge = "%d / %d" % [_progress().unlocked.size(), AchievementList.LIST.size()]
	var any_win: bool = slain_count() > 0
	challenges_item.locked = not any_win
	challenges_item.subtitle = "Hard mode, the Boss Rush, modifiers." if any_win else "Slay any boss to open them."
	for b in buttons.get_children():
		b.queue_redraw()
	var slot: int = _progress().slot
	_status.text = "%s%s slain   ·   %s   ·   %d trophies" % ["File %d   ·   " % slot if slot > 0 else "", "%d / %d" % [slain_count(), boss_count()], w.name, _progress().unlocked.size()]


# ============================ JOURNEY ============================
func _build_journey() -> void:
	var s: Control = _new_screen("journey")
	var head: Control = Kit.header("THE JOURNEY", "旅", "Eleven foes, weakest to strongest. Face them in any order.")
	head.position = Vector2(120, 34)
	head.size = Vector2(900, 118)
	s.add_child(head)
	# Normal / Hard tabs.
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(120, 172)
	tabs.add_theme_constant_override("separation", 8)
	s.add_child(tabs)
	normal_tab = _tab("NORMAL")
	normal_tab.name = "NormalTab"
	tabs.add_child(normal_tab)
	hard_toggle = _tab("HARD")
	hard_toggle.name = "HardToggle"
	tabs.add_child(hard_toggle)
	normal_tab.pressed.connect(func(): _set_hard(false))
	hard_toggle.pressed.connect(func(): _set_hard(true))
	# The list of foes.
	var list_panel := PanelContainer.new()
	var ls: StyleBoxFlat = Kit.panel_style(false, 0.72)
	ls.set_content_margin_all(10)
	list_panel.add_theme_stylebox_override("panel", ls)
	list_panel.position = Vector2(120, 226)
	list_panel.custom_minimum_size = Vector2(700, 0)
	s.add_child(list_panel)
	fights = VBoxContainer.new()
	fights.name = "Fights"
	fights.add_theme_constant_override("separation", 2)
	list_panel.add_child(fights)
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = BossCardScript.new()
		card.rank = i + 1
		card.fight_name = fight[0]
		card.difficulty = fight[4]
		card.custom_minimum_size = Vector2(680, 54)
		card.pressed.connect(func(): _on_card_pressed(i))
		card.focus_entered.connect(func(): _show_dossier(fight))
		fights.add_child(card)
		fight_buttons[fight[2]] = card
	warden_button = fight_buttons[WARDEN_ARENA]
	archer_button = fight_buttons[ARCHER_ARENA]
	# The secret foe, set apart under a thin rule.
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(0, 14)
	rule.draw.connect(func(): Kit.ornament(rule, Vector2(40, 7), Vector2(rule.size.x - 40, 7)))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_panel.get_child(0).add_child(rule)
	secret_card = BossCardScript.new()
	secret_card.name = "SecretCard"
	secret_card.secret = true
	secret_card.rank = 0
	secret_card.fight_name = SECRET_FIGHT[0]
	secret_card.difficulty = SECRET_FIGHT[4]
	secret_card.custom_minimum_size = Vector2(680, 54)
	secret_card.pressed.connect(func():
		var run: Node = get_node("/root/Run")
		run.mode = "normal"
		run.intro_pending = true
		start(SECRET_FIGHT[2]))
	secret_card.focus_entered.connect(func(): _show_dossier(SECRET_FIGHT))
	fights.add_child(secret_card)
	# The dossier.
	var d := PanelContainer.new()
	d.name = "Dossier"
	d.add_theme_stylebox_override("panel", Kit.panel_style(true, 0.8))
	d.position = Vector2(860, 226)
	d.custom_minimum_size = Vector2(940, 724)
	s.add_child(d)
	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 6)
	d.add_child(dcol)
	var top := HBoxContainer.new()
	dcol.add_child(top)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 2)
	top.add_child(names)
	_d_name = Kit.label("", 50, Kit.PAPER)
	_d_name.add_theme_font_override("font", Kit.title_font())
	names.add_child(_d_name)
	_d_place = Kit.label("", 24, Kit.GOLD)
	names.add_child(_d_place)
	_d_danger = Control.new()
	_d_danger.custom_minimum_size = Vector2(0, 40)
	_d_danger.draw.connect(_draw_danger)
	names.add_child(_d_danger)
	_d_sigil = Control.new()
	_d_sigil.custom_minimum_size = Vector2(250, 230)
	_d_sigil.draw.connect(_draw_sigil)
	top.add_child(_d_sigil)
	_d_lore = Kit.label("", 22, Kit.ASH, true)
	_d_lore.custom_minimum_size = Vector2(880, 0)
	dcol.add_child(_d_lore)
	var orn := Control.new()
	orn.custom_minimum_size = Vector2(0, 26)
	orn.draw.connect(func(): Kit.ornament(orn, Vector2(0, 13), Vector2(orn.size.x, 13)))
	dcol.add_child(orn)
	_d_info = VBoxContainer.new()
	_d_info.add_theme_constant_override("separation", 8)
	_d_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dcol.add_child(_d_info)
	var bottom := HBoxContainer.new()
	dcol.add_child(bottom)
	var controls := Kit.label("", 15, Color(Kit.ASH, 0.8), true)
	controls.name = "Controls"
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("controls_hint"):
		controls.text = settings.controls_hint()
	bottom.add_child(controls)
	fight_button = MenuItem.new()
	fight_button.name = "FightButton"
	fight_button.title = "FIGHT"
	fight_button.prominent = true
	fight_button.font_size = 44
	fight_button.custom_minimum_size = Vector2(250, 76)
	fight_button.pressed.connect(func():
		if _shown_fight == SECRET_FIGHT:
			secret_card.pressed.emit()
		elif not _shown_fight.is_empty():
			_on_card_pressed(FIGHTS.find(_shown_fight)))
	bottom.add_child(fight_button)
	# The red SLAIN stamp, over the dossier's corner.
	_d_stamp = Control.new()
	_d_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d_stamp.position = Vector2(1500, 560)
	_d_stamp.draw.connect(func():
		_d_stamp.draw_set_transform(Vector2.ZERO, -0.2)
		var c := Color(Kit.BLOOD_HOT, 0.85)
		_d_stamp.draw_rect(Rect2(-110, -40, 220, 80), c, false, 5.0)
		_d_stamp.draw_rect(Rect2(-102, -32, 204, 64), c, false, 2.0)
		_d_stamp.draw_string(Kit.title_font(), Vector2(-88, 18), "SLAIN", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, c))
	s.add_child(_d_stamp)


func _tab(word: String) -> Button:
	var b := Button.new()
	b.text = word
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(160, 42)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _set_hard(on: bool) -> void:
	if on and slain_count() == 0:
		hard_toggle.set_pressed_no_signal(false)
		Kit.play(self, "ui_back", -6.0)
		_show_hard_locked()
		return
	if on != hard_mode:
		Kit.play(self, "ui_select" if on else "ui_move", -8.0)
	hard_mode = on
	refresh()
	var f: Control = get_viewport().gui_get_focus_owner()
	if f is BossCardScript:
		_show_dossier(SECRET_FIGHT if f == secret_card else FIGHTS[fight_buttons.values().find(f)])


func _show_hard_locked() -> void:
	_d_info.get_children().map(func(c): c.queue_free())
	_info_line("HARD MODE is closed.", "Slay a boss first: then he can be fought again, faster and fiercer.", Kit.BLOOD_HOT)


## Give every row the right state (next / open / slain / locked).
## HARD view: only the bosses you've beaten are open; slain = beaten on hard.
func refresh() -> void:
	_refresh_hub()
	var any_win: bool = slain_count() > 0
	normal_tab.set_pressed_no_signal(not hard_mode)
	hard_toggle.set_pressed_no_signal(hard_mode)
	hard_toggle.text = "HARD" if any_win else "HARD  🔒"
	hard_toggle.disabled = not any_win
	if not any_win:
		hard_mode = false
	fights.modulate = Color(1.0, 0.8, 0.76) if hard_mode else Color.WHITE
	var next_marked := false
	var trials: Array = _progress().totals.get("trials", [])
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = fight_buttons[fight[2]]
		card.reveal = false
		card.trial_done = fight[2] in trials
		if hard_mode:
			if not _progress().is_defeated(fight[2]):
				card.reveal = true
				card.locked_hint = "Beat him on normal first"
				card.set_state(BossCardScript.State.LOCKED)
			elif _progress().is_defeated_hard(fight[2]):
				card.set_state(BossCardScript.State.SLAIN)
			else:
				card.set_state(BossCardScript.State.OPEN)
			continue
		if _progress().is_defeated(fight[2]):
			card.set_state(BossCardScript.State.SLAIN)
		elif not next_marked:
			next_marked = true
			card.set_state(BossCardScript.State.NEXT)
		else:
			card.set_state(BossCardScript.State.OPEN)
	secret_card.set_state(BossCardScript.State.SLAIN if not _progress().record(SECRET_FIGHT[2], false).is_empty() else BossCardScript.State.OPEN)
	if rush_button != null:
		_refresh_challenges()
	if not _shown_fight.is_empty():
		_show_dossier(_shown_fight)


## The row to start on: the next boss to beat (or the first, if all are slain).
func next_card() -> Button:
	for fight in FIGHTS:
		if fight_buttons[fight[2]].state == BossCardScript.State.NEXT:
			return fight_buttons[fight[2]]
	return warden_button


func _on_card_pressed(index: int) -> void:
	var card = fight_buttons[FIGHTS[index][2]]
	if card.is_locked():
		card.refuse()
		get_node("/root/Sfx").play("chain", -8.0, 0.05, 0.7)   # a dull clank: locked
		return
	get_node("/root/Run").pick_fight(hard_mode)
	start(FIGHTS[index][2])


## The right-hand page: who he is, where, how dangerous, your best, his trial.
func _show_dossier(fight: Array) -> void:
	_shown_fight = fight
	var secret: bool = fight == SECRET_FIGHT
	var arena: String = fight[2]
	var locked: bool = hard_mode and not secret and not _progress().is_defeated(arena)
	_d_name.text = fight[0]
	_d_name.add_theme_color_override("font_color", Color(1.0, 0.5, 0.42) if secret else Kit.PAPER)
	_d_place.text = ("Fought in %s" % fight[1]) + ("   ·   HARD" if hard_mode and not secret else "")
	_d_lore.text = "\u201C%s\u201D" % LORE.get(arena, ["", ""])[1]
	for c in _d_info.get_children():
		c.queue_free()
	var potions: int = fight[3]
	if locked:
		_info_line("Closed", "Beat him on normal first: then his hard version opens.", Kit.BLOOD_HOT)
	else:
		_info_line("Potions", "%d for this fight" % potions)
		var best: Dictionary = _progress().record(arena, hard_mode and not secret)
		_info_line("Best", "—" if best.is_empty() else "%s   ·   rank %s" % [_progress().format_time(float(best.time)), best.rank])
		if not secret and not hard_mode:
			var hard_best: Dictionary = _progress().record(arena, true)
			if not hard_best.is_empty():
				_info_line("Best on hard", "%s   ·   rank %s" % [_progress().format_time(float(hard_best.time)), hard_best.rank])
		var trial: Array = (load("res://player/weapons.gd") as GDScript).trial_for(arena)
		if not trial.is_empty():
			var wname: String = (load("res://player/weapons.gd") as GDScript).get_weapon(trial[0]).name
			if arena in _progress().totals.get("trials", []):
				_info_line("Trial  ⚔", "Done:  \u201C%s\u201D" % trial[1], Kit.GOLD)
			else:
				_info_line("Trial", "Beat him with the %s to earn \u201C%s\u201D" % [wname, trial[1]])
		var knows: Array = (load("res://enemies/boss_mind.gd") as GDScript).describe(_progress().mind_state(arena.get_file().get_basename().trim_suffix("_arena")))
		if not knows.is_empty():
			_info_line("He knows", ", ".join(knows), Color(0.78, 0.68, 1.0))
		if hard_mode and not secret:
			_info_line("Hard", "Faster attacks, a tougher foe, harder hits.", Color(1.0, 0.6, 0.5))
		if secret:
			_info_line("Secret", "Not on the ladder. He waits all the same.", Color(1.0, 0.5, 0.42))
	var slain: bool = (_progress().is_defeated_hard(arena) if hard_mode else _progress().is_defeated(arena)) if not secret else not _progress().record(arena, false).is_empty()
	_d_stamp.visible = slain
	fight_button.locked = locked
	fight_button.queue_redraw()
	_d_sigil.queue_redraw()
	_d_danger.queue_redraw()
	_d_stamp.queue_redraw()


func _info_line(what: String, text: String, color: Color = Kit.PAPER) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var k := Kit.label(what.to_upper(), 16, Kit.GOLD_DIM)
	k.custom_minimum_size = Vector2(170, 0)
	row.add_child(k)
	var v := Kit.label(text, 22, color, true)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	_d_info.add_child(row)


## The foe's seal: an ink circle and his kanji, big.
func _draw_sigil() -> void:
	if _shown_fight.is_empty():
		return
	var c: Vector2 = _d_sigil.size * 0.5 + Vector2(10, 0)
	var secret: bool = _shown_fight == SECRET_FIGHT
	Kit.enso(_d_sigil, c, 98.0, Color(Kit.BLOOD, 0.9) if not secret else Color(0.9, 0.2, 0.15), 16.0)
	var kanji: String = LORE.get(_shown_fight[2], ["?", ""])[0]
	var bf: Font = Kit.brush_font()
	var sz: int = 120
	var tw: float = bf.get_string_size(kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	_d_sigil.draw_string(bf, c + Vector2(-tw * 0.5 + 4, sz * 0.36 + 4), kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.6))
	_d_sigil.draw_string(bf, c + Vector2(-tw * 0.5, sz * 0.36), kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Kit.PAPER)


func _draw_danger() -> void:
	if _shown_fight.is_empty():
		return
	var f: Font = Kit.title_font()
	_d_danger.draw_string(f, Vector2(0, 28), "DANGER", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.GOLD_DIM)
	var d: int = _shown_fight[4] + (1 if hard_mode and _shown_fight != SECRET_FIGHT else 0)
	for i in 6 if hard_mode else 5:
		var c := Vector2(104 + i * 28, 22)
		if i < d:
			Kit.diamond(_d_danger, c, 10.0, Kit.BLOOD_HOT if i < 5 else Color(1.0, 0.75, 0.3))
		else:
			Kit.diamond(_d_danger, c, 10.0, Color(0.45, 0.36, 0.32), false, 1.5)


# ============================ CHALLENGES ============================
func _build_challenges() -> void:
	var s: Control = _new_screen("challenges")
	var head: Control = Kit.header("CHALLENGES", "試", "For those who have already won once.")
	head.position = Vector2(120, 34)
	head.size = Vector2(900, 118)
	s.add_child(head)
	var row := HBoxContainer.new()
	row.position = Vector2(120, 250)
	row.add_theme_constant_override("separation", 34)
	s.add_child(row)
	hard_tile = _tile("HARD MODE", "難", "Fight the bosses you have slain again: faster, tougher, crueller.", func():
		_history.append("challenges")
		Kit.play(self, "ui_select", -10.0)
		hard_mode = true
		_show("journey", true)
		_set_hard(true))
	hard_tile.name = "HardTile"
	row.add_child(hard_tile)
	rush_button = _tile("BOSS RUSH", "連", "All eleven, one after another. Potions carry over. One death ends it.", func():
		get_node("/root/Sfx").play("deflect", -4.0, 0.0, 0.6)
		get_tree().change_scene_to_file(get_node("/root/Run").start_rush()))
	rush_button.name = "RushButton"
	row.add_child(rush_button)
	modifier_button = _tile("MODIFIERS", "呪", "Curse your next fights. Each twist raises your rank.", func(): go("modifiers"))
	modifier_button.name = "ModifierButton"
	row.add_child(modifier_button)
	_challenge_text = Kit.label("", 22, Kit.ASH, true)
	_challenge_text.position = Vector2(124, 830)
	_challenge_text.custom_minimum_size = Vector2(1660, 0)
	s.add_child(_challenge_text)


## A big tile: its seal, its name, what it is, and (when closed) how to open it.
func _tile(title: String, kanji: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(530, 520)
	b.flat = true
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.set_meta("title", title)
	b.set_meta("kanji", kanji)
	b.set_meta("text", text)
	b.set_meta("lock", "")
	b.set_meta("extra", "")
	b.pressed.connect(func():
		if b.get_meta("lock") != "":
			Kit.play(self, "ui_back", -6.0)
			return
		action.call())
	b.mouse_entered.connect(func():
		if not b.has_focus():
			b.grab_focus())
	b.focus_entered.connect(func():
		Kit.play(self, "ui_move", -12.0)
		b.queue_redraw())
	b.focus_exited.connect(b.queue_redraw)
	b.draw.connect(func(): _draw_tile(b))
	return b


func _draw_tile(b: Button) -> void:
	var w: float = b.size.x
	var h: float = b.size.y
	var hot: bool = b.has_focus()
	var locked: bool = b.get_meta("lock") != ""
	b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(0.04, 0.03, 0.033, 0.86))
	if hot:
		b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(0.3, 0.03, 0.03, 0.35))
	b.draw_rect(Rect2(Vector2.ZERO, b.size), Kit.GOLD if hot else Color(Kit.GOLD_DIM, 0.5), false, 2.0 if hot else 1.0)
	var c := Vector2(w * 0.5, 170)
	Kit.enso(b, c, 112.0, Color(Kit.BLOOD, 0.9 if not locked else 0.3), 15.0)
	var bf: Font = Kit.brush_font()
	var k: String = b.get_meta("kanji")
	var tw: float = bf.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 130).x
	b.draw_string(bf, c + Vector2(-tw * 0.5, 46), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 130, Kit.PAPER if not locked else Kit.DIM)
	var tf: Font = Kit.title_font()
	var title: String = b.get_meta("title")
	var t_w: float = tf.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	if hot and not locked:
		Kit.brush_stroke(b, Rect2(w * 0.5 - t_w * 0.5 - 24, 318, t_w + 60, 40), Color(Kit.BLOOD, 0.85), hash(title))
	b.draw_string(tf, Vector2(w * 0.5 - t_w * 0.5, 352), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Kit.PAPER if not locked else Kit.DIM)
	var y: float = 400.0
	var text: String = b.get_meta("text")
	b.draw_multiline_string(tf, Vector2(34, y), text, HORIZONTAL_ALIGNMENT_CENTER, w - 68, 19, -1, Kit.ASH if not locked else Kit.DIM)
	var extra: String = b.get_meta("extra")
	if locked:
		extra = "🔒  " + b.get_meta("lock")
	if extra != "":
		b.draw_multiline_string(tf, Vector2(34, h - 46), extra, HORIZONTAL_ALIGNMENT_CENTER, w - 68, 19, -1, Kit.BLOOD_HOT if locked else Kit.GOLD)


func _refresh_challenges() -> void:
	var run: Node = get_node("/root/Run")
	var slain: int = slain_count()
	hard_tile.set_meta("lock", "" if slain > 0 else "Slay any boss to open it.")
	var hard_done := 0
	for f in FIGHTS:
		if _progress().is_defeated_hard(f[2]):
			hard_done += 1
	hard_tile.set_meta("extra", "%d / %d slain on hard" % [hard_done, boss_count()])
	rush_button.disabled = slain < boss_count()
	rush_button.set_meta("lock", "" if not rush_button.disabled else "Slay all eleven to open it.  (%d / %d)" % [slain, boss_count()])
	var best: Dictionary = _progress().record("rush")
	rush_button.set_meta("extra", "" if best.is_empty() else "Best: %d / %d bosses, %s" % [int(best.bosses), boss_count(), _progress().format_time(float(best.time))])
	modifier_button.disabled = slain == 0
	modifier_button.set_meta("lock", "" if slain > 0 else "Slay any boss to open them.")
	var n: int = run.modifiers.size()
	modifier_button.set_meta("extra", "" if n == 0 else ("%s  ·  +%d rank" % [run.ULTIMATE_NAME, run.mod_bonus()] if run.is_ultimate() else "%d active  ·  +%d rank" % [n, run.mod_bonus()]))
	for b in [hard_tile, rush_button, modifier_button]:
		b.queue_redraw()
	_challenge_text.text = "" if slain > 0 else "The challenges wait until you have proven yourself. Win one fight on the Journey."


# ============================ MODIFIERS ============================
func _build_modifiers() -> void:
	var s: Control = _new_screen("modifiers")
	var run: Node = get_node("/root/Run")
	var head: Control = Kit.header("MODIFIERS", "呪", "Twists for your next fights. Each one raises your rank. They only twist the bosses you have slain.")
	head.position = Vector2(120, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.panel_style(true))
	p.position = Vector2(120, 200)
	p.custom_minimum_size = Vector2(1100, 0)
	s.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	p.add_child(col)
	for key in run.MODIFIERS:
		var m: Array = run.MODIFIERS[key]
		var box := CheckBox.new()
		box.text = "%s   (+%d)   —   %s" % [m[0], m[2], m[1]]
		box.add_theme_font_size_override("font_size", 22)
		box.custom_minimum_size = Vector2(0, 50)
		box.toggled.connect(func(on: bool):
			run.toggle_mod(key, on)
			Kit.play(self, "ui_select" if on else "ui_move", -10.0)
			_refresh_mods())
		box.mouse_entered.connect(box.grab_focus)
		col.add_child(box)
		_mod_boxes[key] = box
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(0, 20)
	rule.draw.connect(func(): Kit.ornament(rule, Vector2(0, 10), Vector2(rule.size.x, 10)))
	col.add_child(rule)
	_ultimate_box = CheckBox.new()
	_ultimate_box.text = "%s   —   all of them at once   (+%d more)" % [run.ULTIMATE_NAME, run.ULTIMATE_BONUS]
	_ultimate_box.add_theme_font_size_override("font_size", 24)
	_ultimate_box.add_theme_color_override("font_color", Color(1.0, 0.4, 0.33))
	_ultimate_box.custom_minimum_size = Vector2(0, 54)
	_ultimate_box.mouse_entered.connect(_ultimate_box.grab_focus)
	_ultimate_box.toggled.connect(func(on: bool):
		if on != run.is_ultimate():
			run.set_ultimate(on)
			get_node("/root/Sfx").play("gong" if on else "swing", -8.0, 0.0, 1.0)
		_refresh_mods())
	col.add_child(_ultimate_box)
	_mod_total = Kit.label("", 22, Kit.GOLD)
	col.add_child(_mod_total)
	var back_b = MenuItem.new()
	back_b.title = "BACK"
	back_b.quiet = true
	back_b.font_size = 28
	back_b.custom_minimum_size = Vector2(240, 50)
	back_b.pressed.connect(back)
	col.add_child(back_b)


func _refresh_mods() -> void:
	var run: Node = get_node("/root/Run")
	for key in _mod_boxes:
		_mod_boxes[key].set_pressed_no_signal(run.has_mod(key))
	_ultimate_box.set_pressed_no_signal(run.is_ultimate())
	var n: int = run.modifiers.size()
	_mod_total.text = "No modifiers." if n == 0 else "%s   ·   +%d rank" % [run.mod_names(), run.mod_bonus()]
	if rush_button != null:
		_refresh_challenges()


# ============================ ARMORY ============================
func _build_armory() -> void:
	var s: Control = _new_screen("armory")
	var head: Control = Kit.header("ARMORY", "武", "Choose your weapon and your charms. Each weapon fights in its own way.")
	head.position = Vector2(120, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.panel_style(true))
	p.position = Vector2(120, 190)
	s.add_child(p)
	character_panel = (load("res://ui/character_panel.gd") as GDScript).new()
	p.add_child(character_panel)
	var old_title: Node = character_panel.get_child(0)
	if old_title is Label:
		old_title.visible = false   # the screen's header says it
	character_panel.closed.connect(func():
		if current == "armory":
			character_panel.visible = true   # (it hides itself; the screen hides instead)
			back())


# ============================ SETTINGS ============================
func _build_settings() -> void:
	var s: Control = _new_screen("settings")
	var head: Control = Kit.header("SETTINGS", "設", "Sound, comfort and controls. Saved for this game file.")
	head.position = Vector2(120, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.panel_style(true))
	p.position = Vector2(120, 190)
	p.custom_minimum_size = Vector2(760, 0)
	s.add_child(p)
	settings_panel = load("res://ui/settings_panel.tscn").instantiate()
	p.add_child(settings_panel)
	var old_title: Node = settings_panel.get_node_or_null("Title")
	if old_title != null:
		old_title.visible = false
	settings_panel.closed.connect(func():
		if current == "settings":
			settings_panel.visible = true
			var controls: Label = screens["journey"].find_child("Controls", true, false)
			var st: Node = get_node_or_null("/root/Settings")
			if controls != null and st != null and st.has_method("controls_hint"):
				controls.text = st.controls_hint()
			back())


# ============================ TROPHIES ============================
func _build_trophies() -> void:
	var s: Control = _new_screen("trophies")
	var head: Control = Kit.header("TROPHIES", "誉", "")
	head.position = Vector2(120, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	_trophy_title = Kit.label("", 22, Kit.GOLD)
	_trophy_title.position = Vector2(124, 150)
	s.add_child(_trophy_title)
	var scroll := ScrollContainer.new()
	scroll.name = "TrophyScroll"
	scroll.position = Vector2(120, 200)
	scroll.size = Vector2(1690, 720)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.add_child(scroll)
	_achievement_list = GridContainer.new()
	_achievement_list.columns = 3
	_achievement_list.add_theme_constant_override("h_separation", 14)
	_achievement_list.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_achievement_list)
	var back_b = MenuItem.new()
	back_b.name = "TrophyBack"
	back_b.title = "BACK"
	back_b.quiet = true
	back_b.font_size = 28
	back_b.custom_minimum_size = Vector2(240, 50)
	back_b.position = Vector2(110, 950)
	back_b.pressed.connect(back)
	s.add_child(back_b)


func _fill_achievements() -> void:
	var p: Node = _progress()
	var got_n: int = p.unlocked.size()
	var total: int = AchievementList.LIST.size()
	_trophy_title.text = "%d of %d earned" % [got_n, total]
	for c in _achievement_list.get_children():
		c.queue_free()
	# Earned first, then the rest, each in the list's own order.
	var ordered: Array = []
	for a in AchievementList.LIST:
		if p.has_achievement(a[0]):
			ordered.append(a)
	for a in AchievementList.LIST:
		if not p.has_achievement(a[0]):
			ordered.append(a)
	for a in ordered:
		var got: bool = p.has_achievement(a[0])
		var tile := Control.new()
		tile.custom_minimum_size = Vector2(550, 96)
		tile.draw.connect(func():
			var w: float = tile.size.x
			var h: float = tile.size.y
			tile.draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.035, 0.035, 0.85) if got else Color(0.03, 0.03, 0.03, 0.7))
			tile.draw_rect(Rect2(0, 0, w, h), Color(Kit.GOLD, 0.6) if got else Color(0.3, 0.28, 0.27, 0.5), false, 1.0)
			var c := Vector2(48, h * 0.5)
			if got:
				Kit.diamond(tile, c, 26.0, Color(0.5, 0.07, 0.05))
				Kit.diamond(tile, c, 26.0, Kit.GOLD, false, 2.0)
				Kit.diamond(tile, c, 10.0, Kit.GOLD)
			else:
				Kit.diamond(tile, c, 26.0, Color(0.35, 0.33, 0.32), false, 1.5)
			var tf: Font = Kit.title_font()
			tile.draw_string(tf, Vector2(92, 38), a[1], HORIZONTAL_ALIGNMENT_LEFT, w - 104, 22, Kit.GOLD if got else Color(0.62, 0.58, 0.55))
			tile.draw_multiline_string(tf, Vector2(92, 64), a[2], HORIZONTAL_ALIGNMENT_LEFT, w - 104, 16, 2, Kit.ASH if got else Kit.DIM))
		_achievement_list.add_child(tile)
