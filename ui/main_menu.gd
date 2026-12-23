extends Control
## THE MAIN MENU: a set of SCREENS over one living painting (ui/menu_backdrop.gd).
##
##   HUB         the big list: Journey, Challenges, Armory, Trophies,
##               Settings, Game file, Quit (each says what it is below it)
##   JOURNEY     eleven votive niches (and a twelfth) on the left; the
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

## THE LAST FIGHT: opens when the Hollow Ronin has fallen (at the foot of the Journey).
const LAST_FIGHT: Array = ["THE BLACK SUN", "the Eclipse", "res://levels/black_sun_arena.tscn", 4, 5]

## TWO AT ONCE: [name, place, arena, potions, difficulty, one of them, the other].
## A pair opens once you have slain both of them alone.
const DUOS: Array = [
	["THE TWO GAOLERS", "the Molten Keep", "res://levels/duo_gaolers_arena.tscn", 4, 3, WARDEN_ARENA, "res://levels/jailer_arena.tscn"],
	["THE BLADE AND THE ARROW", "the Ruins", "res://levels/duo_blade_arrow_arena.tscn", 4, 4, "res://levels/duelist_arena.tscn", ARCHER_ARENA],
	["THE BRIDE AND THE GRAVE", "the Crypt", "res://levels/duo_bride_grave_arena.tscn", 4, 4, "res://levels/widow_arena.tscn", "res://levels/reaper_arena.tscn"],
	["SMOKE AND PRAYER", "the Crimson Shrine", "res://levels/duo_smoke_prayer_arena.tscn", 4, 5, "res://levels/fox_arena.tscn", "res://levels/monk_arena.tscn"],
	["THUNDER AND BRONZE", "the Stone Henge", "res://levels/duo_thunder_bronze_arena.tscn", 4, 5, "res://levels/shaman_arena.tscn", "res://levels/toller_arena.tscn"],
]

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
	"res://levels/black_sun_arena.tscn": ["蝕", "It did not burn out. It closed its eye, and waited for one who would climb this far."],
	"res://levels/duo_gaolers_arena.tscn": ["獄", "One built the cells. One kept the keys. They never needed to speak."],
	"res://levels/duo_blade_arrow_arena.tscn": ["双", "He keeps you busy. The other one keeps count."],
	"res://levels/duo_bride_grave_arena.tscn": ["葬", "He dug the grave she froze beside. They have been waiting for the third guest."],
	"res://levels/duo_smoke_prayer_arena.tscn": ["煙", "The monk bleeds for a god. The fox knows there is none, and laughs."],
	"res://levels/duo_thunder_bronze_arena.tscn": ["雷", "When the bell answers the thunder, count the seconds. There are none."],
}

const Kit = preload("res://ui/menu_kit.gd")
const MenuItem = preload("res://ui/menu_item.gd")
const Backdrop = preload("res://ui/menu_backdrop.gd")
const BossCardScript = preload("res://ui/boss_card.gd")
const Gothic = preload("res://ui/gothic.gd")
const Portrait = preload("res://ui/boss_portrait.gd")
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
var tutorial_item: Button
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
var fights: GridContainer
var fight_buttons: Dictionary = {}   # arena scene -> its row
var warden_button: Button
var archer_button: Button
var secret_card: Button
var sun_door: Button                 # the last fight, under all the niches
var hard_mode: bool = false
var hard_toggle: Button              # the HARD tab
var normal_tab: Button
var _shown_fight: Array = []
var _d_portrait: TextureRect
var _d_name: Label
var _d_place: Label
var _d_lore: Label
var _d_info: VBoxContainer
var _d_stamp: Control
var _d_danger: Control
var fight_button: Button

# CHALLENGES / MODIFIERS
var rush_button: Button
var duo_tile: Button
var duo_items: Array = []            # one per pair (screen "pairs")
var _shown_duo: Array = []
var _duo_page: Control
var _duo_a: TextureRect
var _duo_b: TextureRect
var modifier_button: Button
var hard_tile: Button
var _challenge_text: Label
var _mod_boxes: Dictionary = {}
var _ultimate_box: CheckBox
var _mod_total: Label
var _mod_arch: Control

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
	_build_pairs()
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
	_focus_screen("hub")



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


## Is this arena one of the eleven?
static func on_ladder(arena: String) -> bool:
	return FIGHTS.any(func(f): return f[2] == arena)


## The Black Sun wakes when the Hollow Ronin falls.
static func sun_unlocked() -> bool:
	return _progress().is_defeated(SECRET_FIGHT[2])


static func duo_open(duo: Array) -> bool:
	return _progress().is_defeated(duo[5]) and _progress().is_defeated(duo[6])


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
		"hub": (tutorial_item if is_new_here() else journey_item).grab_focus()
		"journey": next_card().grab_focus()
		"challenges": hard_tile.grab_focus()
		"pairs": duo_items[0].grab_focus()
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
			Kit.set_hints(hints, [["←↑↓→", "Choose foe"], ["Enter", "Fight"], ["Tab", "Normal / Hard"], back_hint])
			refresh()
		"challenges":
			Kit.set_hints(hints, [["←→", "Move"], ["Enter", "Choose"], back_hint])
			refresh()
		"pairs":
			Kit.set_hints(hints, [["↑↓", "Choose a pair"], ["Enter", "Fight"], back_hint])
			_refresh_pairs()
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


## A soft glow around the brightest things.
func _add_screen_fx() -> void:
	GameFeel.add_glow(self)   # (the painting has its own dark edges; the words stay clear)


# ============================ HUB ============================
func _build_hub() -> void:
	hub = _new_screen("hub")
	var col := VBoxContainer.new()
	col.position = Vector2(110, 84)
	col.custom_minimum_size = Vector2(760, 0)
	col.add_theme_constant_override("separation", 0)
	hub.add_child(col)
	# The name, cut in stone, over a bramble; a line of verse.
	var logo := Control.new()
	logo.name = "Logo"
	logo.custom_minimum_size = Vector2(760, 232)
	logo.draw.connect(func():
		Kit.thorn_line(logo, Vector2(390, 138), 720.0)
		logo.draw_string_outline(Gothic.font(2, true), Vector2(38, 188), "Eleven masters.  One blade.  No mercy.", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 6, Color(0.02, 0.02, 0.024, 0.8))
		logo.draw_string(Gothic.font(2, true), Vector2(38, 188), "Eleven masters.  One blade.  No mercy.", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Kit.ASH))
	logo.add_child(Kit.gold_text("ASHEN RONIN", 92, Vector2(32, 96)))
	col.add_child(logo)
	buttons = VBoxContainer.new()
	buttons.name = "Buttons"
	buttons.add_theme_constant_override("separation", 4)
	col.add_child(buttons)
	journey_item = _hub_item("JOURNEY", "Face the eleven, in any order.", func(): go("journey"))
	journey_item.name = "JourneyButton"
	tutorial_item = _hub_item("TUTORIAL", "Learn to fight, in two minutes.", _start_tutorial)
	tutorial_item.name = "TutorialButton"
	challenges_item = _hub_item("CHALLENGES", "Hard mode, the Boss Rush, two at once, modifiers.", func(): go("challenges"))
	challenges_item.name = "ChallengesButton"
	armory_item = _hub_item("ARMORY", "", func(): go("armory"))
	armory_item.name = "CharacterButton"
	character_button = armory_item
	trophies_item = _hub_item("TROPHIES", "Every deed, one candle.", func(): go("trophies"))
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
	_status = Kit.label("", 21, Kit.ASH)
	_status.name = "Status"
	_status.position = Vector2(146, size.y - 66)
	hub.add_child(_status)


func _hub_item(title: String, subtitle: String, action: Callable) -> Button:
	var b = MenuItem.new()
	b.title = title
	b.subtitle = subtitle
	b.font_size = 42
	b.custom_minimum_size = Vector2(700, 80)
	b.pressed.connect(action)
	buttons.add_child(b)
	return b


func _start_tutorial() -> void:
	var run: Node = get_node_or_null("/root/Run")
	if run != null:
		run.pick_tutorial()
	start(FIGHTS[0][2])      # (the Iron Warden teaches)


## Never fought before? Then the tutorial is the first thing offered.
static func is_new_here() -> bool:
	return not _progress().tutorial_done and slain_count() == 0


func _refresh_hub() -> void:
	tutorial_item.badge = "NEW" if is_new_here() else ""
	var w: Dictionary = (load("res://player/weapons.gd") as GDScript).get_weapon(_progress().weapon)
	var n: int = _progress().charms.size()
	armory_item.subtitle = "Wielding the %s%s.  Weapons and charms." % [w.name, "" if n == 0 else ", %d charm%s" % [n, "" if n == 1 else "s"]]
	journey_item.badge = "%d / %d" % [slain_count(), boss_count()]
	trophies_item.badge = "%d / %d" % [_progress().unlocked.size(), AchievementList.LIST.size()]
	var any_win: bool = slain_count() > 0
	challenges_item.locked = not any_win
	challenges_item.subtitle = "Hard mode, the Boss Rush, two at once, modifiers." if any_win else "Slay any boss to open them."
	for b in buttons.get_children():
		b.queue_redraw()
	var slot: int = _progress().slot
	_status.text = "%s%s slain   ·   %s   ·   %d trophies" % ["File %d   ·   " % slot if slot > 0 else "", "%d / %d" % [slain_count(), boss_count()], w.name, _progress().unlocked.size()]


# ============================ JOURNEY ============================
func _build_journey() -> void:
	var s: Control = _new_screen("journey")
	var head: Control = Kit.header("THE JOURNEY", "旅", "Eleven foes, weakest to strongest.  A candle burns for each one still alive.")
	head.position = Vector2(84, 34)
	head.size = Vector2(900, 118)
	s.add_child(head)
	# Normal / Hard.
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(694, 56)
	tabs.add_theme_constant_override("separation", 14)
	s.add_child(tabs)
	normal_tab = _tab("NORMAL")
	normal_tab.name = "NormalTab"
	tabs.add_child(normal_tab)
	hard_toggle = _tab("HARD")
	hard_toggle.name = "HardToggle"
	tabs.add_child(hard_toggle)
	hard_toggle.draw.connect(func():
		if hard_toggle.disabled:
			Kit.padlock(hard_toggle, Vector2(hard_toggle.size.x - 16, hard_toggle.size.y * 0.5 - 1), 9.0, Kit.DIM))
	normal_tab.pressed.connect(func(): _set_hard(false))
	hard_toggle.pressed.connect(func(): _set_hard(true))
	# Twelve niches in the wall.
	fights = GridContainer.new()
	fights.name = "Fights"
	fights.columns = 6
	fights.position = Vector2(84, 186)
	fights.add_theme_constant_override("h_separation", 13)
	fights.add_theme_constant_override("v_separation", 14)
	s.add_child(fights)
	for i in FIGHTS.size():
		var fight: Array = FIGHTS[i]
		var card = BossCardScript.new()
		card.rank = i + 1
		card.fight_name = fight[0]
		card.difficulty = fight[4]
		card.arena = fight[2]
		card.gallery = self
		card.custom_minimum_size = Vector2(152, 322)
		card.pressed.connect(func(): _on_card_pressed(i))
		card.focus_entered.connect(func(): _show_dossier(fight))
		fights.add_child(card)
		fight_buttons[fight[2]] = card
	warden_button = fight_buttons[WARDEN_ARENA]
	archer_button = fight_buttons[ARCHER_ARENA]
	secret_card = BossCardScript.new()
	secret_card.name = "SecretCard"
	secret_card.secret = true
	secret_card.rank = 0
	secret_card.fight_name = SECRET_FIGHT[0]
	secret_card.difficulty = SECRET_FIGHT[4]
	secret_card.arena = SECRET_FIGHT[2]
	secret_card.gallery = self
	secret_card.custom_minimum_size = Vector2(152, 322)
	secret_card.pressed.connect(func():
		var run: Node = get_node("/root/Run")
		run.mode = "normal"
		run.intro_pending = true
		start(SECRET_FIGHT[2]))
	secret_card.focus_entered.connect(func(): _show_dossier(SECRET_FIGHT))
	fights.add_child(secret_card)
	_build_sun_door(s)
	_build_dossier(s)


## THE LAST DOOR: a long lintel under the twelve niches. Sealed, it is only a
## ring in the dark; when the Ronin has fallen, the sun behind it is awake.
func _build_sun_door(s: Control) -> void:
	var b := Button.new()
	b.name = "SunDoor"
	b.flat = true
	b.position = Vector2(84, 856)
	b.size = Vector2(977, 104)
	b.custom_minimum_size = b.size
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var frame: Node2D = Kit.frame(b, {"shape": 0, "wall": 11.0, "seed": 0.77, "fill": Color(0.035, 0.035, 0.04, 0.96)})
	var sun: ColorRect = Gothic.eclipse(Vector2(488, 52), 34.0, Color(0.55, 0.47, 0.38), 1.0)
	b.add_child(sun)
	sun.name = "Sun"
	var cross := Control.new()      # (over the sun, not behind it)
	cross.name = "Cross"
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.position = Vector2(488, 52)
	cross.draw.connect(func(): Kit.slain_mark(cross, Vector2.ZERO, Vector2(44, 32), 13.0))
	b.add_child(cross)
	b.draw.connect(func(): _draw_sun_door(b))
	b.mouse_entered.connect(func():
		if not b.has_focus():
			b.grab_focus())
	var light := func(to: float):
		b.create_tween().tween_method(func(v: float):
			b.set_meta("hot", v)
			Kit.frame_hot(frame, v * (1.0 if sun_unlocked() else 0.3))
			b.queue_redraw(), float(b.get_meta("hot", 0.0)), to, 0.18)
	b.focus_entered.connect(func():
		Kit.play(self, "ui_move", -12.0)
		light.call(1.0)
		_show_dossier(LAST_FIGHT))
	b.focus_exited.connect(func(): light.call(0.0))
	b.pressed.connect(func():
		if not sun_unlocked():
			get_node("/root/Sfx").play("chain", -8.0, 0.05, 0.7)
			return
		var run: Node = get_node("/root/Run")
		run.mode = "normal"
		run.intro_pending = true
		start(LAST_FIGHT[2]))
	sun_door = b
	s.add_child(b)


func _draw_sun_door(b: Button) -> void:
	var open: bool = sun_unlocked()
	var hot: float = b.get_meta("hot", 0.0)
	var c := Vector2(b.size.x * 0.5, b.size.y * 0.5)
	if hot > 0.01 and open:
		Kit.ember_glow(b, c, Vector2(420, 90), 0.42 * hot)
	var ink: Color = Kit.DIM.lightened(0.12) if not open else Kit.PAPER.lerp(Color(1.0, 0.95, 0.88), hot)
	Gothic.text(b, c + Vector2(-92, 13), "THE BLACK", 36, ink, 1.0, 7)
	Gothic.text(b, c + Vector2(92, 13), "SUN", 36, ink, 0.0, 7)
	var under: String = "Sealed until the Ronin falls" if not open else ("Slain.  The sky is empty." if _progress().is_defeated(LAST_FIGHT[2]) else "It is awake.  It is looking at you.")
	b.draw_string(Kit.title_font(), Vector2(c.x + 214, c.y + 10), under, HORIZONTAL_ALIGNMENT_LEFT, 268, 17, Color(0.6, 0.585, 0.56) if not open else Kit.GOLD)
	b.get_node("Cross").visible = _progress().is_defeated(LAST_FIGHT[2])
	if open:
		Gothic.sword(b, c + Vector2(-378, 1), Vector2.RIGHT, 62, Color(Gothic.BONE, 0.5 + 0.5 * hot))
	else:
		Kit.padlock(b, c + Vector2(-420, 0), 12.0, Kit.GOLD_DIM)


## The right-hand page: his likeness in a tall arch, and what is known of him.
func _build_dossier(s: Control) -> void:
	var d := Control.new()
	d.name = "Dossier"
	d.position = Vector2(1106, 34)
	d.size = Vector2(752, 930)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(d)
	d.add_child(Gothic.soot(Rect2(-50, -30, 850, 990), 0.62, Vector2(110, 90)))
	_d_name = Kit.label("", 46, Kit.PAPER)
	_d_name.add_theme_font_override("font", Gothic.font(2))
	_d_name.position = Vector2(0, 8)
	d.add_child(_d_name)
	_d_place = Kit.label("", 24, Kit.GOLD)
	_d_place.position = Vector2(3, 70)
	d.add_child(_d_place)
	var bramble := Control.new()
	bramble.draw.connect(func(): Kit.thorn_line(bramble, Vector2(376, 122), 740.0))
	d.add_child(bramble)
	# his arch
	var niche := Control.new()
	niche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	niche.position = Vector2(0, 158)
	niche.size = Vector2(318, 634)
	d.add_child(niche)
	Kit.frame_hot(Kit.frame(niche, {"shape": 1, "wall": 20.0, "sharp": 1.02, "seed": 0.31, "fill": Color(0.05, 0.05, 0.056, 0.96)}), 0.35)
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.clip_contents = true
	hold.position = Vector2(20, 24)
	hold.size = Vector2(278, 606)
	niche.add_child(hold)
	_d_portrait = Portrait.new()
	_d_portrait.position = Vector2(-86, 16)
	_d_portrait.size = Vector2(450, 611)
	hold.add_child(_d_portrait)
	var sill := Control.new()
	sill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sill.draw.connect(func(): Kit.draw_prop(sill, "Ledge", Vector2(159, 636), 2.85))
	niche.add_child(sill)
	# what is known
	var page := VBoxContainer.new()
	page.position = Vector2(352, 156)
	page.size = Vector2(400, 640)
	page.custom_minimum_size = Vector2(400, 0)
	page.add_theme_constant_override("separation", 20)
	d.add_child(page)
	_d_danger = Control.new()
	_d_danger.custom_minimum_size = Vector2(0, 40)
	_d_danger.draw.connect(_draw_danger)
	page.add_child(_d_danger)
	_d_lore = Kit.label("", 27, Color(0.76, 0.735, 0.695), true)
	_d_lore.add_theme_font_override("font", Gothic.font(0, true))
	_d_lore.custom_minimum_size = Vector2(400, 0)
	page.add_child(_d_lore)
	_d_info = VBoxContainer.new()
	_d_info.add_theme_constant_override("separation", 16)
	page.add_child(_d_info)
	fight_button = MenuItem.new()
	fight_button.name = "FightButton"
	fight_button.title = "FIGHT"
	fight_button.prominent = true
	fight_button.font_size = 46
	fight_button.position = Vector2(126, 818)
	fight_button.custom_minimum_size = Vector2(500, 86)
	fight_button.pressed.connect(func():
		if _shown_fight == SECRET_FIGHT:
			secret_card.pressed.emit()
		elif _shown_fight == LAST_FIGHT:
			sun_door.pressed.emit()
		elif not _shown_fight.is_empty():
			_on_card_pressed(FIGHTS.find(_shown_fight)))
	d.add_child(fight_button)
	var controls := Kit.label("", 17, Color(0.56, 0.545, 0.52), false)
	controls.name = "Controls"
	controls.position = Vector2(84, 972)
	var settings: Node = get_node_or_null("/root/Settings")
	if settings != null and settings.has_method("controls_hint"):
		controls.text = settings.controls_hint()
	s.add_child(controls)
	# SLAIN: a stroke of old blood across the arch.
	_d_stamp = Control.new()
	_d_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_d_stamp.position = Vector2(159, 490)
	_d_stamp.draw.connect(func(): Kit.slain_mark(_d_stamp, Vector2.ZERO, Vector2(112, 190), 36.0))
	d.add_child(_d_stamp)


func _tab(word: String) -> Button:
	var b := Button.new()
	b.text = word
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(178, 50)
	b.focus_mode = Control.FOCUS_NONE
	Kit.dress(b, 25)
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
	_info_line("Hard mode is closed", "Slay a boss first: then he can be fought again, faster and fiercer.", Kit.BLOOD_HOT)


## Give every niche the right state (next / open / slain / locked).
## HARD view: only the bosses you've beaten are open; slain = beaten on hard.
func refresh() -> void:
	_refresh_hub()
	var any_win: bool = slain_count() > 0
	hard_toggle.disabled = not any_win
	if not any_win:
		hard_mode = false
	normal_tab.set_pressed_no_signal(not hard_mode)
	hard_toggle.set_pressed_no_signal(hard_mode)
	normal_tab.queue_redraw()
	hard_toggle.queue_redraw()
	fights.modulate = Color(1.0, 0.86, 0.82) if hard_mode else Color.WHITE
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
	sun_door.queue_redraw()
	sun_door.get_node("Sun").modulate = Color.WHITE if sun_unlocked() else Color(0.4, 0.4, 0.42)
	if rush_button != null:
		_refresh_challenges()
	if not _shown_fight.is_empty():
		_show_dossier(_shown_fight)


## The niche to start on: the next boss to beat (or the first, if all are slain).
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
	if _shown_fight != fight or _d_portrait.key == "":
		_d_portrait.show_boss(fight[2], self)
	_shown_fight = fight
	var last: bool = fight == LAST_FIGHT
	var secret: bool = fight == SECRET_FIGHT or last
	var arena: String = fight[2]
	var locked: bool = (hard_mode and not secret and not _progress().is_defeated(arena)) or (last and not sun_unlocked())
	_d_name.text = fight[0]
	_d_name.add_theme_color_override("font_color", Color(0.86, 0.52, 0.44) if secret else Kit.PAPER)
	_d_place.text = ("Fought in %s" % fight[1]) + ("   ·   HARD" if hard_mode and not secret else "")
	_d_lore.text = "\u201C%s\u201D" % LORE.get(arena, ["", ""])[1]
	for c in _d_info.get_children():
		c.queue_free()
	var potions: int = fight[3]
	if locked and last:
		_info_line("Sealed", "Slay the Hollow Ronin on the Ashen Peak. Then it will open its eye.", Kit.BLOOD_HOT)
	elif locked:
		_info_line("Closed", "Beat him on normal first: then his hard version opens.", Kit.BLOOD_HOT)
	else:
		var best: Dictionary = _progress().record(arena, hard_mode and not secret)
		_info_line("Your best", "Never beaten" if best.is_empty() else "%s   ·   rank %s" % [_progress().format_time(float(best.time)), best.rank], Kit.ASH if best.is_empty() else Kit.PAPER)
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
			_info_line("He knows", ", ".join(knows), Color(0.77, 0.72, 0.8))
		_info_line("Potions", "%d for this fight" % potions)
		if hard_mode and not secret:
			_info_line("Hard", "Faster attacks, a tougher foe, harder hits.", Kit.BLOOD_HOT)
		if last:
			_info_line("The end", "Three lives. Each one darker than the last.", Color(0.86, 0.52, 0.44))
		elif secret:
			_info_line("Secret", "Not on the ladder. He waits all the same.", Color(0.86, 0.52, 0.44))
	var slain: bool = (_progress().is_defeated_hard(arena) if hard_mode else _progress().is_defeated(arena)) if not secret else not _progress().record(arena, false).is_empty()
	_d_stamp.visible = slain
	_d_portrait.look("darken", 0.0 if locked else (0.62 if slain else 1.12))
	_d_portrait.look("mute", 0.95 if slain else 0.3)
	fight_button.locked = locked
	fight_button.queue_redraw()
	_d_danger.queue_redraw()


func _info_line(what: String, text: String, color: Color = Kit.PAPER) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var k := Kit.label(what.to_upper(), 18, Kit.GOLD_DIM.lightened(0.08))
	k.add_theme_font_override("font", Gothic.font(3))
	row.add_child(k)
	var v := Kit.label(text, 25, color, true)
	v.custom_minimum_size = Vector2(400, 0)
	row.add_child(v)
	_d_info.add_child(row)


func _draw_danger() -> void:
	if _shown_fight.is_empty():
		return
	Gothic.text(_d_danger, Vector2(0, 29), "DANGER", 17, Kit.GOLD_DIM.lightened(0.08), 0.0, 3)
	var d: int = _shown_fight[4] + (1 if hard_mode and on_ladder(_shown_fight[2]) else 0)
	for i in 6 if hard_mode else 5:
		Kit.thorn(_d_danger, Vector2(136 + i * 42, 20), 21.0, i < d, Color(0.66, 0.24, 0.17) if i < 5 else Color(0.85, 0.5, 0.25))


# ============================ CHALLENGES ============================
func _build_challenges() -> void:
	var s: Control = _new_screen("challenges")
	var head: Control = Kit.header("CHALLENGES", "試", "For those who have already won once.")
	head.position = Vector2(110, 34)
	head.size = Vector2(900, 118)
	s.add_child(head)
	var row := HBoxContainer.new()
	row.position = Vector2(92, 186)
	row.add_theme_constant_override("separation", 32)
	s.add_child(row)
	hard_tile = _tile("HARD MODE", "SignHard", "Fight the bosses you have slain again: faster, tougher, crueller.", func():
		_history.append("challenges")
		Kit.play(self, "ui_select", -10.0)
		hard_mode = true
		_show("journey", true)
		_set_hard(true))
	hard_tile.name = "HardTile"
	row.add_child(hard_tile)
	rush_button = _tile("BOSS RUSH", "SignRush", "All eleven, one after another. Potions carry over. One death ends it.", func():
		get_node("/root/Sfx").play("deflect", -4.0, 0.0, 0.6)
		get_tree().change_scene_to_file(get_node("/root/Run").start_rush()))
	rush_button.name = "RushButton"
	row.add_child(rush_button)
	duo_tile = _tile("TWO GRAVES", "SignDuo", "Two bosses at once. When one falls, the other stops holding back.", func(): go("pairs"))
	duo_tile.name = "DuoTile"
	row.add_child(duo_tile)
	modifier_button = _tile("MODIFIERS", "SignCurse", "Curse your next fights. Each twist raises your rank.", func(): go("modifiers"))
	modifier_button.name = "ModifierButton"
	row.add_child(modifier_button)
	_challenge_text = Kit.label("", 24, Kit.ASH, true)
	_challenge_text.position = Vector2(130, 992)
	_challenge_text.custom_minimum_size = Vector2(1100, 0)
	s.add_child(_challenge_text)


## A tall niche: its relic, its name, what it is, and (when closed) how to open it.
func _tile(title: String, sign: String, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(410, 760)
	b.flat = true
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.set_meta("title", title)
	b.set_meta("sign", sign)
	b.set_meta("text", text)
	b.set_meta("lock", "")
	b.set_meta("extra", "")
	var frame: Node2D = Kit.frame(b, {"shape": 1, "wall": 26.0, "sharp": 0.95, "seed": fmod(title.length() * 0.27, 1.0), "fill": Color(0.045, 0.045, 0.05, 0.96)})
	b.pressed.connect(func():
		if b.get_meta("lock") != "":
			Kit.play(self, "ui_back", -6.0)
			return
		action.call())
	b.mouse_entered.connect(func():
		if not b.has_focus():
			b.grab_focus())
	var light := func(to: float):
		b.create_tween().tween_method(func(v: float):
			b.set_meta("hot", v)
			Kit.frame_hot(frame, v * (0.3 if b.get_meta("lock") != "" else 1.0))
			b.queue_redraw(), float(b.get_meta("hot", 0.0)), to, 0.18)
	b.focus_entered.connect(func():
		Kit.play(self, "ui_move", -12.0)
		light.call(1.0))
	b.focus_exited.connect(func(): light.call(0.0))
	b.draw.connect(func(): _draw_tile(b))
	var candles := Control.new()
	candles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	candles.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	candles.draw.connect(func():
		var open: bool = b.get_meta("lock") == ""
		var t: float = Time.get_ticks_msec() / 1000.0
		Kit.draw_prop(candles, "Ledge", Vector2(b.size.x * 0.5, b.size.y), 3.55)
		for c in [[24.0, 60.0], [52.0, 36.0], [b.size.x - 26.0, 48.0]]:
			Kit.candle(candles, Vector2(c[0], b.size.y - 16.0), c[1], open, t, c[1] * 0.1)
		candles.get_tree().process_frame.connect(candles.queue_redraw, CONNECT_ONE_SHOT))
	b.add_child(candles)
	return b


func _draw_tile(b: Button) -> void:
	var w: float = b.size.x
	var h: float = b.size.y
	var hot: float = b.get_meta("hot", 0.0)
	var locked: bool = b.get_meta("lock") != ""
	if hot > 0.01 and not locked:
		Kit.ember_glow(b, Vector2(w * 0.5, 290), Vector2(250, 260), 0.34 * hot)
	var tint: float = (0.5 if locked else 0.85) + 0.2 * hot
	Kit.draw_prop(b, b.get_meta("sign"), Vector2(w * 0.5, 446), 3.5 if b.get_meta("sign") != "SignHard" else 3.2, Color(tint, tint, tint))
	if b.get_meta("sign") == "SignRush" and not locked:   # the wheel's candles burn
		var t: float = Time.get_ticks_msec() / 1000.0
		for i in 6:
			var a: float = PI * (0.06 + 0.176 * i)
			var top: float = 11.0 + (i * 5 % 4) * 1.6
			Kit.ember_glow(b, Vector2(w * 0.5, 446) + Vector2(cos(a) * 29.0, -37.5 + sin(a) * 8.6 - top) * 3.5, Vector2(30, 36), 0.55 + 0.1 * sin(t * 6.0 + i * 2.0))
	var title: String = b.get_meta("title")
	var tw: float = Gothic.font(5).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	if hot > 0.01 and not locked:
		Gothic.stroke(b, w * 0.5 - (tw * 0.5 + 46) * hot, w * 0.5 + (tw * 0.5 + 46) * hot, 507, 46, Color(Gothic.BLOOD, 0.85 * hot), tw)
		for s in [-1.0, 1.0]:
			Gothic.sword(b, Vector2(w * 0.5 + s * (tw * 0.5 + 14), 508), Vector2(-s, 0), 48, Color(Gothic.BONE, hot))
	Gothic.text(b, Vector2(w * 0.5, 521), title, 40, Kit.DIM.lightened(0.15) if locked else Kit.PAPER.lerp(Color(1.0, 0.97, 0.92), hot), 0.5, 5)
	var tf: Font = Kit.title_font()
	b.draw_multiline_string(tf, Vector2(40, 566), b.get_meta("text"), HORIZONTAL_ALIGNMENT_CENTER, w - 80, 22, -1, Color(0.6, 0.585, 0.56) if locked else Color(0.79, 0.765, 0.72))
	var extra: String = b.get_meta("lock") if locked else b.get_meta("extra")
	if locked:
		Kit.padlock(b, Vector2(w * 0.5, 662), 12.0, Kit.GOLD_DIM)
	if extra != "":
		b.draw_multiline_string(tf, Vector2(44, 698 if locked else 676), extra, HORIZONTAL_ALIGNMENT_CENTER, w - 88, 20, -1, Color(0.82, 0.45, 0.35) if locked else Kit.GOLD)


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
	var pairs_open: int = DUOS.filter(duo_open).size()
	var pairs_won: int = DUOS.filter(func(d): return _progress().is_defeated(d[2])).size()
	duo_tile.disabled = pairs_open == 0
	duo_tile.set_meta("lock", "" if pairs_open > 0 else "Slay both of a pair alone, and you may face them together.")
	duo_tile.set_meta("extra", "%d / %d pairs slain" % [pairs_won, DUOS.size()])
	modifier_button.disabled = slain == 0
	modifier_button.set_meta("lock", "" if slain > 0 else "Slay any boss to open them.")
	var n: int = run.modifiers.size()
	modifier_button.set_meta("extra", "" if n == 0 else ("%s  ·  +%d rank" % [run.ULTIMATE_NAME, run.mod_bonus()] if run.is_ultimate() else "%d active  ·  +%d rank" % [n, run.mod_bonus()]))
	for b in [hard_tile, rush_button, duo_tile, modifier_button]:
		b.queue_redraw()
	_challenge_text.text = "" if slain > 0 else "Win one fight on the Journey, and these doors begin to open."


# ============================ TWO AT ONCE ============================
func _build_pairs() -> void:
	var s: Control = _new_screen("pairs")
	var head: Control = Kit.header("TWO GRAVES", "双", "Two at once.  They take turns, until one of them is dead.")
	head.position = Vector2(110, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	s.add_child(Gothic.soot(Rect2(60, 180, 860, 700), 0.55, Vector2(110, 70)))
	var col := VBoxContainer.new()
	col.position = Vector2(110, 206)
	col.add_theme_constant_override("separation", 14)
	s.add_child(col)
	for duo in DUOS:
		var item = MenuItem.new()
		item.name = duo[2].get_file().get_basename().to_pascal_case()
		item.title = duo[0]
		item.font_size = 38
		item.custom_minimum_size = Vector2(760, 98)
		item.focus_entered.connect(func(): _show_duo(duo))
		item.pressed.connect(func(): _start_duo(duo))
		var cross := Control.new()
		cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cross.position = Vector2(700, 49)
		cross.draw.connect(func(): Kit.slain_mark(cross, Vector2.ZERO, Vector2(24, 24), 11.0))
		item.add_child(cross)
		item.set_meta("cross", cross)
		col.add_child(item)
		duo_items.append(item)
	var back_b = MenuItem.new()
	back_b.title = "Back"
	back_b.quiet = true
	back_b.font_size = 30
	back_b.custom_minimum_size = Vector2(240, 54)
	back_b.pressed.connect(back)
	col.add_child(back_b)
	# Both of them, in one wide arch.
	_duo_page = Control.new()
	_duo_page.position = Vector2(1010, 130)
	_duo_page.size = Vector2(800, 830)
	_duo_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(_duo_page)
	Kit.frame_hot(Kit.frame(_duo_page, {"shape": 1, "wall": 26.0, "sharp": 0.8, "seed": 0.61, "fill": Color(0.045, 0.045, 0.05, 0.96)}), 0.3)
	for i in 2:
		var hold := Control.new()
		hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hold.clip_contents = true
		hold.position = Vector2(30 + i * 370, 30)
		hold.size = Vector2(370, 560)
		_duo_page.add_child(hold)
		var p = Portrait.new()
		p.position = Vector2(-30, 10)
		p.size = Vector2(430, 560)
		p.flip_h = i == 1      # they face each other, and you
		hold.add_child(p)
		if i == 0:
			_duo_a = p
		else:
			_duo_b = p
	_duo_page.add_child(Gothic.soot(Rect2(352, 230, 96, 370), 0.96, Vector2(42, 90), Color(0.035, 0.032, 0.036)))   # (a dark between them: their weapons end in it)
	var words := Control.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.draw.connect(func(): _draw_duo(words))
	_duo_page.add_child(words)
	_duo_page.set_meta("words", words)
	_show_duo(DUOS[0])


func _start_duo(duo: Array) -> void:
	if not duo_open(duo):
		get_node("/root/Sfx").play("chain", -8.0, 0.05, 0.7)
		return
	get_node("/root/Run").pick_fight(false)
	start(duo[2])


func _show_duo(duo: Array) -> void:
	_shown_duo = duo
	_duo_a.show_boss(duo[5], self)
	_duo_b.show_boss(duo[6], self)
	for p in [_duo_a, _duo_b]:
		p.look("darken", 1.05 if duo_open(duo) else 0.0)
		p.look("mute", 0.95 if _progress().is_defeated(duo[2]) else 0.3)
	_duo_page.get_meta("words").queue_redraw()


func _draw_duo(ci: Control) -> void:
	if _shown_duo.is_empty():
		return
	var mid: float = ci.size.x * 0.5
	var open: bool = duo_open(_shown_duo)
	if _progress().is_defeated(_shown_duo[2]):
		Kit.slain_mark(ci, Vector2(mid, 320), Vector2(230, 190), 40.0)
	Kit.draw_prop(ci, "Ledge", Vector2(mid, 606), 6.6)
	Gothic.text(ci, Vector2(mid, 662), _shown_duo[0], 34, Kit.PAPER if open else Kit.DIM.lightened(0.15), 0.5, 4)
	var f: Font = Kit.title_font()
	ci.draw_multiline_string(f, Vector2(90, 696), "\u201C%s\u201D" % LORE[_shown_duo[2]][1], HORIZONTAL_ALIGNMENT_CENTER, ci.size.x - 180, 23, -1, Color(0.76, 0.735, 0.695))
	var best: Dictionary = _progress().record(_shown_duo[2], false)
	var line: String = "Never beaten   ·   fought in %s" % _shown_duo[1] if best.is_empty() else "Your best:  %s   ·   rank %s" % [_progress().format_time(float(best.time)), best.rank]
	if not open:
		line = "Slay both of them alone first."
	ci.draw_string(f, Vector2(90, 772), line, HORIZONTAL_ALIGNMENT_CENTER, ci.size.x - 180, 22, Kit.GOLD if open else Color(0.82, 0.45, 0.35))


func _refresh_pairs() -> void:
	for i in DUOS.size():
		var duo: Array = DUOS[i]
		var item = duo_items[i]
		item.locked = not duo_open(duo)
		var names: Array = [duo[5], duo[6]].map(func(a): return FIGHTS.filter(func(f): return f[2] == a)[0][0].capitalize())
		item.subtitle = "%s  and  %s" % names if not item.locked else "Slay them both alone first."
		var best: Dictionary = _progress().record(duo[2], false)
		item.badge = "" if best.is_empty() else str(best.rank)
		item.get_meta("cross").visible = _progress().is_defeated(duo[2])
		item.queue_redraw()
	_show_duo(_shown_duo)


# ============================ MODIFIERS ============================
func _build_modifiers() -> void:
	var s: Control = _new_screen("modifiers")
	var run: Node = get_node("/root/Run")
	var head: Control = Kit.header("MODIFIERS", "呪", "Curses for your next fights, on the bosses you have slain.  Each one raises your rank.")
	head.position = Vector2(110, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	s.add_child(Gothic.soot(Rect2(70, 170, 1130, 790), 0.6, Vector2(110, 70)))
	var col := VBoxContainer.new()
	col.position = Vector2(130, 196)
	col.custom_minimum_size = Vector2(1000, 0)
	col.add_theme_constant_override("separation", 6)
	s.add_child(col)
	for key in run.MODIFIERS:
		var m: Array = run.MODIFIERS[key]
		var box := CheckBox.new()
		box.text = m[0]
		Kit.dress_check(box, 29, 80)
		box.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_second_line(box, m[1], "+%d" % m[2])
		box.toggled.connect(func(on: bool):
			run.toggle_mod(key, on)
			Kit.play(self, "ui_select" if on else "ui_move", -10.0)
			_refresh_mods())
		col.add_child(box)
		_mod_boxes[key] = box
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(0, 34)
	rule.draw.connect(func(): Kit.thorn_line(rule, Vector2(rule.size.x * 0.5, 17), rule.size.x * 0.9))
	col.add_child(rule)
	_ultimate_box = CheckBox.new()
	_ultimate_box.text = run.ULTIMATE_NAME
	Kit.dress_check(_ultimate_box, 32, 84)
	_ultimate_box.add_theme_color_override("font_color", Color(0.82, 0.45, 0.35))
	_ultimate_box.add_theme_color_override("font_pressed_color", Color(0.9, 0.5, 0.38))
	_second_line(_ultimate_box, "All of them at once.", "+%d more" % run.ULTIMATE_BONUS)
	_ultimate_box.toggled.connect(func(on: bool):
		if on != run.is_ultimate():
			run.set_ultimate(on)
			get_node("/root/Sfx").play("gong" if on else "swing", -8.0, 0.0, 1.0)
		_refresh_mods())
	col.add_child(_ultimate_box)
	var back_b = MenuItem.new()
	back_b.title = "BACK"
	back_b.quiet = true
	back_b.font_size = 30
	back_b.custom_minimum_size = Vector2(240, 54)
	back_b.pressed.connect(back)
	col.add_child(back_b)
	# What it comes to: the crown of thorns in its arch.
	_mod_arch = Control.new()
	_mod_arch.position = Vector2(1290, 130)
	_mod_arch.size = Vector2(480, 800)
	_mod_arch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(_mod_arch)
	_mod_arch.set_meta("frame", Kit.frame(_mod_arch, {"shape": 1, "wall": 26.0, "sharp": 0.95, "seed": 0.43, "fill": Color(0.045, 0.045, 0.05, 0.96)}))
	_mod_arch.draw.connect(func():
		var n: int = run.modifiers.size()
		var lit: float = 0.4 + 0.65 * n / float(run.MODIFIERS.size())
		Kit.ember_glow(_mod_arch, Vector2(240, 330), Vector2(230, 240), 0.4 * n / float(run.MODIFIERS.size()))
		Kit.draw_prop(_mod_arch, "SignCurse", Vector2(240, 470), 3.6, Color(lit, lit, lit))
		Gothic.text(_mod_arch, Vector2(240, 586), "+%d" % run.mod_bonus(), 76, Kit.PAPER if n > 0 else Kit.DIM, 0.5, 2)
		Gothic.text(_mod_arch, Vector2(240, 622), "RANK", 22, Kit.GOLD_DIM, 0.5, 8)
		Kit.draw_prop(_mod_arch, "Ledge", Vector2(240, 800), 4.1))
	_mod_total = Kit.label("", 22, Kit.GOLD, true)
	_mod_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mod_total.position = Vector2(54, 646)
	_mod_total.size = Vector2(372, 120)
	_mod_arch.add_child(_mod_total)


## Under a modifier's name: what it does; before its candle: what it is worth.
func _second_line(box: CheckBox, text: String, worth: String) -> void:
	for s in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
		(box.get_theme_stylebox(s) as StyleBox).content_margin_bottom = 34.0
	var l := Kit.label(text, 22, Kit.ASH)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(0, box.custom_minimum_size.y * 0.5 + 3)
	box.add_child(l)
	var v := Kit.label(worth, 27, Kit.GOLD)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.position = Vector2(700, box.custom_minimum_size.y * 0.5 - 20)
	box.add_child(v)


func _refresh_mods() -> void:
	var run: Node = get_node("/root/Run")
	for key in _mod_boxes:
		_mod_boxes[key].set_pressed_no_signal(run.has_mod(key))
	_ultimate_box.set_pressed_no_signal(run.is_ultimate())
	var n: int = run.modifiers.size()
	_mod_total.text = "No curse upon you." if n == 0 else run.mod_names()
	Kit.frame_hot(_mod_arch.get_meta("frame"), n / float(run.MODIFIERS.size()))
	_mod_arch.queue_redraw()
	if rush_button != null:
		_refresh_challenges()


# ============================ ARMORY ============================
func _build_armory() -> void:
	var s: Control = _new_screen("armory")
	var head: Control = Kit.header("ARMORY", "武", "Choose your weapon and your charms.  Each weapon fights in its own way.")
	head.position = Vector2(110, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	character_panel = (load("res://ui/character_panel.gd") as GDScript).new()
	s.add_child(character_panel)
	character_panel.position = Vector2(110, 176)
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
	var head: Control = Kit.header("SETTINGS", "設", "Sound, comfort and controls.  Saved for this game file.")
	head.position = Vector2(110, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	s.add_child(Gothic.soot(Rect2(50, 160, 1740, 840), 0.62, Vector2(120, 80)))
	settings_panel = load("res://ui/settings_panel.tscn").instantiate()
	settings_panel.big = 1.9
	s.add_child(settings_panel)
	settings_panel.position = Vector2(130, 200)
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
	var head: Control = Kit.header("TROPHIES", "誉", "One candle for every deed.")
	head.position = Vector2(110, 34)
	head.size = Vector2(1400, 118)
	s.add_child(head)
	_trophy_title = Kit.label("", 30, Kit.GOLD)
	_trophy_title.add_theme_font_override("font", Gothic.font(2))
	_trophy_title.position = Vector2(1330, 74)
	_trophy_title.size = Vector2(470, 44)
	_trophy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.add_child(_trophy_title)
	s.add_child(Gothic.soot(Rect2(60, 160, 1800, 810), 0.6, Vector2(100, 60)))
	var scroll := ScrollContainer.new()
	scroll.name = "TrophyScroll"
	scroll.position = Vector2(110, 186)
	scroll.size = Vector2(1710, 756)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.add_child(scroll)
	_achievement_list = GridContainer.new()
	_achievement_list.columns = 3
	_achievement_list.add_theme_constant_override("h_separation", 24)
	_achievement_list.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_achievement_list)
	var back_b = MenuItem.new()
	back_b.name = "TrophyBack"
	back_b.title = "BACK"
	back_b.quiet = true
	back_b.font_size = 30
	back_b.custom_minimum_size = Vector2(240, 54)
	back_b.position = Vector2(120, 964)
	back_b.pressed.connect(back)
	back_b.gui_input.connect(func(e: InputEvent):   # the keys move the wall
		if e.is_action_pressed("ui_down", true) or e.is_action_pressed("ui_up", true):
			scroll.scroll_vertical += 112 if e.is_action_pressed("ui_down", true) else -112
			back_b.accept_event())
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
		tile.custom_minimum_size = Vector2(546, 102)
		tile.draw.connect(func():
			var w: float = tile.size.x
			var h: float = tile.size.y
			Gothic.hairline(tile, Vector2(20, h - 4), Vector2(w, h - 4), Color(Kit.GOLD_DIM, 0.75 if got else 0.3), 1.3, false)
			if got:
				Kit.candle(tile, Vector2(42, h - 6), 44.0, true, Time.get_ticks_msec() / 1000.0, float(hash(a[0]) % 97) * 0.1)
				tile.get_tree().process_frame.connect(tile.queue_redraw, CONNECT_ONE_SHOT)
			else:   # never lit
				Kit.candle(tile, Vector2(42, h - 6), 44.0, false, 0.0, 0.0, 0.0)
			var tf: Font = Kit.title_font()
			Gothic.text(tile, Vector2(86, 38), a[1], 26, Kit.PAPER if got else Color(0.62, 0.6, 0.57))
			tile.draw_multiline_string(tf, Vector2(86, 66), a[2], HORIZONTAL_ALIGNMENT_LEFT, w - 96, 20, 2, Color(0.77, 0.74, 0.69) if got else Color(0.54, 0.525, 0.5)))
		_achievement_list.add_child(tile)
