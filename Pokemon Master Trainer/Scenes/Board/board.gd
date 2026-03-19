extends Node2D

@onready var spaces_node: Node2D   = $Spaces
@onready var tokens_node: Node2D   = $Tokens
@onready var ui_layer: CanvasLayer = $UI

var setup_screen
var dice_roller
var player_panel
var catch_popup
var battle_popup
var win_screen
var pokemon_viewer
var item_viewer
var city_panel
var starter_popup
var wild_choice_panel
var fly_picker_panel
var notification_label: Label
var notification_panel: PanelContainer
var _battle_done_this_turn: bool = false
var _claimed_starters: Array = []
var turn_log_label: Label
var turn_log_scroll: ScrollContainer
var turn_log_panel: PanelContainer
var turn_log_button: Button
var _catch_item_panel
var _catch_item_list: VBoxContainer
var _catch_item_title: Label
signal _catch_item_chosen(item: String)
signal _discard_chosen(item: String)
var view_pokemon_button: Button
var view_items_button:   Button
var end_turn_button:     Button
var fly_button:          Button
var _fly_picker_list:    VBoxContainer

# Wild encounter choice state
var _pending_wild_pokemon: Dictionary = {}
signal _wild_choice_done(choice: String)

# Trap state: space_node_id → player_index who planted it
var trapped_spaces: Dictionary = {}
# Final-stretch announcement gate
var _final_stretch_notified: bool = false
signal _fly_dest_chosen(pos: int)
signal _dir_chosen(next_node: int)
var _wild_panel_label: Label
var _wild_panel_info: Label

# Trade / extra-gym state
signal _trade_battle_chosen(choice: String)
signal _trade_pokemon_chosen(idx: int)
signal _yes_no_chosen(val: bool)
var _pending_extra_gym: bool = false

const SETUP_SCENE   = preload("res://Scenes/UI/SetupScreen.tscn")
const DICE_SCENE    = preload("res://Scenes/UI/DiceRoller.tscn")
const PANEL_SCENE   = preload("res://Scenes/UI/PlayerPanel.tscn")
const CATCH_SCENE   = preload("res://Scenes/UI/CatchAttempt.tscn")
const BATTLE_SCENE  = preload("res://Scenes/Battle/AutoBattle.tscn")
const WIN_SCENE     = preload("res://Scenes/UI/WinScreen.tscn")
const VIEWER_SCENE  = preload("res://Scenes/UI/PokemonViewer.tscn")
const ITEM_SCENE    = preload("res://Scenes/UI/ItemViewer.tscn")
const CITY_SCENE    = preload("res://Scenes/UI/CityPanel.tscn")
const STARTER_SCENE = preload("res://Scenes/UI/StartingPokemon.tscn")
const SPACE_SCENE    = preload("res://Scenes/Board/BoardSpace.tscn")
const TOKEN_SCENE    = preload("res://Scenes/Board/PlayerToken.tscn")
const TOKEN3D_SCENE  = preload("res://Scenes/Board/PlayerToken3D.tscn")

# ─── Board graph: hub-and-spoke network map ───────────────────────────────────
# Viewport: 1600×940.  Each space is 36×36px; two spaces overlap if BOTH
# |dx|<36 AND |dy|<36, so every adjacent pair needs dx≥36 OR dy≥36.
# Color coding:
#   Pink  (POKEMON_STRONG) = weak evolving basics (stage 0, low stats)
#   Green (POKEMON_STAGE1) = stage 1 Pokémon (one pre-evolution)
#   Blue  (POKEMON_STAGE2) = stage 2 Pokémon (two pre-evolutions)
#   Red   (POKEMON_BASIC)  = strong basics or mixed-stage encounters
# Every route: 5 Pokémon spots + 1 ITEM + 2 EVENT = 8 route spaces.
# Cities (IDs): 0 Pallet, 9 Pewter, 18 Cerulean, 27 Fuschia,
#               36 Vermilion, 45 Celadon, 54 Viridian, 63 Lavender.
# E4 ring (IDs 64–69) far right, cycles forever.
# Gym spurs (IDs 94–100): dead-end GYM spaces adjacent to each non-start city.
# Junctions: Cerulean(18)→P3 or P9; Celadon(45)→P6 or shortcut;
#            Viridian(54)→P7 or P8; Vermilion(36)←P4 or P8.
# New route: Cerulean→Viridian (P9, IDs 86–93) cuts diagonally.
const SPACES: Array = [
	# 0: Pallet Town — dead-end start
	{"t":"START_CITY",     "p":Vector2( 100, 870), "n":[1]},
	# ── Path 1: Pallet→Pewter  (left side, going up) — POKEMON_STRONG ──────────
	{"t":"POKEMON_STRONG", "p":Vector2( 111, 780), "n":[0,  2]},   # 1   dy=90 ✓
	{"t":"EVENT",          "p":Vector2( 122, 690), "n":[1,  3]},   # 2   dy=90 ✓
	{"t":"ITEM",           "p":Vector2( 133, 600), "n":[2,  4]},   # 3   dy=90 ✓
	{"t":"POKEMON_STRONG", "p":Vector2( 144, 510), "n":[3,  5]},   # 4   dy=90 ✓
	{"t":"ITEM",           "p":Vector2( 156, 420), "n":[4,  6]},   # 5   dy=90 ✓
	{"t":"POKEMON_STRONG", "p":Vector2( 167, 330), "n":[5,  7]},   # 6   dy=90 ✓
	{"t":"EVENT",          "p":Vector2( 178, 240), "n":[6,  8]},   # 7   dy=90 ✓
	{"t":"POKEMON_STRONG", "p":Vector2( 189, 150), "n":[7,  9]},   # 8   dy=90 ✓
	# 9: Pewter City
	{"t":"CITY",           "p":Vector2( 200,  60), "n":[8, 10]},       # 9   Pewter City
	# ── Path 2: Pewter→Cerulean  (top edge, going right) — STRONG+STAGE1 ────────
	{"t":"POKEMON_STRONG", "p":Vector2( 271,  60), "n":[9, 11]},   # 10  dx=71 ✓
	{"t":"EVENT",          "p":Vector2( 342,  60), "n":[10,12]},   # 11  dx=71 ✓
	{"t":"ITEM",           "p":Vector2( 413,  60), "n":[11,13]},   # 12  dx=71 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 484,  60), "n":[12,14]},   # 13  dx=71 ✓
	{"t":"ITEM",           "p":Vector2( 556,  60), "n":[13,15]},   # 14  dx=72 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 627,  60), "n":[14,16]},   # 15  dx=71 ✓
	{"t":"EVENT",          "p":Vector2( 698,  60), "n":[15,17]},   # 16  dx=71 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 769,  60), "n":[16,18]},   # 17  dx=71 ✓
	# 18: Cerulean City — junction: P3(Fuschia), P9(Viridian), shortcut-end(77)
	{"t":"CERULEAN_CITY",  "p":Vector2( 840,  60), "n":[17,19,77,86]},     # 18
	# ── Path 3: Cerulean→Fuschia  (upper-right arc) — STAGE1 ────────────────────
	{"t":"POKEMON_STAGE1", "p":Vector2( 900,  45), "n":[18,20]},   # 19  dx=40 ✓
	{"t":"EVENT",          "p":Vector2( 928,  89), "n":[19,21]},   # 20  dy=44 ✓
	{"t":"ITEM",           "p":Vector2( 956, 133), "n":[20,22]},   # 21  dy=44 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 984, 177), "n":[21,23]},   # 22  dy=44 ✓
	{"t":"ITEM",           "p":Vector2(1012, 221), "n":[22,24]},   # 23  dy=44 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2(1040, 265), "n":[23,25]},   # 24  dy=44 ✓
	{"t":"EVENT",          "p":Vector2(1068, 309), "n":[24,26]},   # 25  dy=44 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2(1096, 353), "n":[25,27]},   # 26  dy=44 ✓
	# 27: Fuschia City
	{"t":"CITY",           "p":Vector2(1121, 400), "n":[26,28]},       # 27  Fuschia City
	# ── Path 4: Fuschia→Vermilion  (right side, going down) — BASIC+STAGE2 ──────
	{"t":"EVENT",          "p":Vector2(1116, 450), "n":[27,29]},   # 28  dy=50 ✓
	{"t":"POKEMON_BASIC",  "p":Vector2(1111, 500), "n":[28,30]},   # 29  dy=50 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2(1107, 550), "n":[29,31]},   # 30  dy=50 ✓
	{"t":"ITEM",           "p":Vector2(1102, 600), "n":[30,32]},   # 31  dy=50 ✓
	{"t":"POKEMON_BASIC",  "p":Vector2(1098, 650), "n":[31,33]},   # 32  dy=50 ✓
	{"t":"ITEM",           "p":Vector2(1093, 700), "n":[32,34]},   # 33  dy=50 ✓
	{"t":"EVENT",          "p":Vector2(1089, 750), "n":[33,35]},   # 34  dy=50 ✓
	{"t":"POKEMON_BASIC",  "p":Vector2(1084, 800), "n":[34,36]},   # 35  dy=50 ✓
	# 36: Vermilion City — junction: P4 end, P5 start, P8 end(85)
	{"t":"CITY",           "p":Vector2(1060, 870), "n":[35,37,85]},    # 36  Vermilion City
	# ── Path 5: Vermilion→Celadon  (bottom edge, going left) — STAGE2+BASIC ─────
	{"t":"POKEMON_STAGE2", "p":Vector2( 984, 870), "n":[36,38]},   # 37  dx=76 ✓
	{"t":"EVENT",          "p":Vector2( 908, 870), "n":[37,39]},   # 38  dx=76 ✓
	{"t":"ITEM",           "p":Vector2( 832, 870), "n":[38,40]},   # 39  dx=76 ✓
	{"t":"POKEMON_BASIC",  "p":Vector2( 756, 870), "n":[39,41]},   # 40  dx=76 ✓
	{"t":"ITEM",           "p":Vector2( 680, 870), "n":[40,42]},   # 41  dx=76 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 604, 870), "n":[41,43]},   # 42  dx=76 ✓
	{"t":"EVENT",          "p":Vector2( 528, 870), "n":[42,44]},   # 43  dx=76 ✓
	{"t":"POKEMON_BASIC",  "p":Vector2( 452, 870), "n":[43,45]},   # 44  dx=76 ✓
	# 45: Celadon City — junction: P5 end, P6(Viridian), shortcut start(70)
	{"t":"CITY",           "p":Vector2( 380, 870), "n":[44,46,70]},    # 45  Celadon City
	# ── Path 6: Celadon→Viridian  (inner diagonal) — STAGE2+BASIC ───────────────
	{"t":"EVENT",          "p":Vector2( 404, 831), "n":[45,47]},   # 46  dy=39 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 428, 792), "n":[46,48]},   # 47  dy=39 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 453, 753), "n":[47,49]},   # 48  dy=39 ✓
	{"t":"ITEM",           "p":Vector2( 477, 714), "n":[48,50]},   # 49  dy=39 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 502, 675), "n":[49,51]},   # 50  dy=39 ✓
	{"t":"ITEM",           "p":Vector2( 526, 636), "n":[50,52]},   # 51  dy=39 ✓
	{"t":"EVENT",          "p":Vector2( 551, 597), "n":[51,53]},   # 52  dy=39 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 575, 558), "n":[52,54]},   # 53  dy=39 ✓
	# 54: Viridian City — junction: P6 end, P7(Lavender), P8(Vermilion), P9 end(93)
	{"t":"CITY",           "p":Vector2( 600, 520), "n":[53,55,78,93]},   # 54  Viridian City
	# ── Path 7: Viridian→Lavender  (going right) — STAGE2+BASIC ─────────────────
	# Shifted +50x / -80y to move path upward and clear of P9 node 93
	{"t":"EVENT",          "p":Vector2( 698, 442), "n":[54,56]},   # 55  dx=98 from Viridian ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 736, 450), "n":[55,57]},   # 56  dx=38 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 774, 457), "n":[56,58]},   # 57  dx=38 ✓
	{"t":"ITEM",           "p":Vector2( 812, 464), "n":[57,59]},   # 58  dx=38 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 850, 472), "n":[58,60]},   # 59  dx=38 ✓
	{"t":"ITEM",           "p":Vector2( 888, 480), "n":[59,61]},   # 60  dx=38 ✓
	{"t":"EVENT",          "p":Vector2( 926, 487), "n":[60,62]},   # 61  dx=38 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 960, 495), "n":[61,63]},   # 62  dx=34 ✓
	# 63: Lavender Town — dead-end E4 gateway
	{"t":"CITY",           "p":Vector2( 980, 545), "n":[62]},      # 63  Lavender Town
	# ── E4 Ring (IDs 64–69, far right — isolated, cycles forward 64→65→…→69→64) ─
	# Compact hexagon, center (1360, 580), radius ~95px (tightened from 110).
	{"t":"ELITE_FOUR",     "p":Vector2(1360, 487), "n":[]},        # 64  Elite Four  (top)
	{"t":"E4_ITEM",        "p":Vector2(1441, 533), "n":[]},        # 65  ← E4_GATE   (top-right)
	{"t":"ELITE_FOUR",     "p":Vector2(1441, 627), "n":[]},        # 66  Elite Four  (bottom-right)
	{"t":"ELITE_FOUR",     "p":Vector2(1360, 673), "n":[]},        # 67  Elite Four  (bottom)
	{"t":"E4_ITEM",        "p":Vector2(1279, 627), "n":[]},        # 68  E4 item     (bottom-left)
	{"t":"ELITE_FOUR",     "p":Vector2(1279, 533), "n":[]},        # 69  Elite Four  (top-left)
	# ── Shortcut: Celadon→Cerulean  (IDs 70–77, diagonal — 5×STAGE1+ITEM+2×EVENT)
	# Shifted 100px left vs P6 (Celadon→Viridian) to avoid visual overlap
	{"t":"EVENT",          "p":Vector2( 320, 780), "n":[45, 71]},  # 70
	{"t":"POKEMON_STAGE1", "p":Vector2( 362, 690), "n":[70, 72]},  # 71
	{"t":"ITEM",           "p":Vector2( 404, 600), "n":[71, 73]},  # 72
	{"t":"POKEMON_STAGE1", "p":Vector2( 443, 514), "n":[72, 74]},  # 73
	{"t":"ITEM",           "p":Vector2( 478, 420), "n":[73, 75]},  # 74
	{"t":"POKEMON_STAGE1", "p":Vector2( 510, 328), "n":[74, 76]},  # 75
	{"t":"POKEMON_STAGE1", "p":Vector2( 542, 238), "n":[75, 77]},  # 76
	{"t":"EVENT",          "p":Vector2( 600, 145), "n":[76, 18]},  # 77  → Cerulean
	# ── Path 8: Viridian→Vermilion  (diagonal SE) — STAGE1+STAGE2 ───────────────
	{"t":"EVENT",          "p":Vector2( 636, 562), "n":[54, 79]},  # 78  dx=36 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 689, 601), "n":[78, 80]},  # 79  dx=53 ✓
	{"t":"ITEM",           "p":Vector2( 742, 640), "n":[79, 81]},  # 80  dx=53 ✓
	{"t":"ITEM",           "p":Vector2( 795, 679), "n":[80, 82]},  # 81  dx=53 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 848, 718), "n":[81, 83]},  # 82  dx=53 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 901, 757), "n":[82, 84]},  # 83  dx=53 ✓
	{"t":"EVENT",          "p":Vector2( 954, 796), "n":[83, 85]},  # 84  dx=53 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2(1012, 828), "n":[84, 36]},  # 85  dx=58 ✓ → Vermilion
	# ── Path 9: Cerulean→Viridian  (diagonal SW, NEW) — STAGE1+STAGE2 ───────────
	{"t":"POKEMON_STAGE1", "p":Vector2( 840, 105), "n":[18, 87]},  # 86  dy=45 ✓
	{"t":"EVENT",          "p":Vector2( 810, 157), "n":[86, 88]},  # 87  dy=52 ✓
	{"t":"ITEM",           "p":Vector2( 780, 209), "n":[87, 89]},  # 88  dy=52 ✓
	{"t":"POKEMON_STAGE1", "p":Vector2( 750, 261), "n":[88, 90]},  # 89  dy=52 ✓
	{"t":"ITEM",           "p":Vector2( 720, 313), "n":[89, 91]},  # 90  dy=52 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 690, 365), "n":[90, 92]},  # 91  dy=52 ✓
	{"t":"EVENT",          "p":Vector2( 660, 417), "n":[91, 93]},  # 92  dy=52 ✓
	{"t":"POKEMON_STAGE2", "p":Vector2( 630, 469), "n":[92, 54]},  # 93  dy=52 ✓ → Viridian
	# Gym spaces removed — gym challenges now trigger via city prompts and
	# 20% event-card chance when a player has 1+ badges.
]

# City name lookup by node ID
const CITY_NAMES: Dictionary = {
	0:  "Pallet Town",
	9:  "Pewter City",
	18: "Cerulean City",
	27: "Fuschia City",
	36: "Vermilion City",
	45: "Celadon City",
	54: "Viridian City",
	63: "Lavender Town",
}

# Cerulean City node ID (universal faint respawn)
const CERULEAN_POS: int = 18
# Lavender Town node ID (E4 gateway city)
const LAVENDER_POS: int = 63
# First ID of the inner E4 ring
const E4_START: int = 64
# Size of the E4 ring
const E4_SIZE: int = 6
# First E4_ITEM space — fly destination so you land on item, not fight space
const E4_GATE: int  = 65

var space_positions: Array = []
var space_nodes: Array     = []
var tokens: Array          = []

# ── 3D mode world ─────────────────────────────────────────────────────────────
var _viewport_3d: SubViewport = null   # SubViewport that owns the 3D scene
var _scene_3d_root: Node3D    = null
var tokens_3d: Array          = []

func _ready() -> void:
	_build_board()
	_build_ui()
	Events.turn_started.connect(_on_turn_started)

# ─── UI construction ──────────────────────────────────────────────────────────
func _build_ui() -> void:
	setup_screen = SETUP_SCENE.instantiate()
	ui_layer.add_child(setup_screen)
	setup_screen.get_node("VBox/StartButton").pressed.connect(_on_setup_start_pressed)
	var np: int = GameManager.num_players
	if GameManager.adventure_mode:
		setup_screen.get_node("VBox/SubLabel").text = "Adventure Mode — Enter Your Name"
		# P2 and P3 are CPUs — lock their inputs and mark them visually
		var p2 = setup_screen.get_node("VBox/P2Input")
		var p3 = setup_screen.get_node("VBox/P3Input")
		p2.text = "CPU Medium"
		p2.editable = false
		p3.text = "CPU Hard"
		p3.editable = false
		p3.visible = true
		# Pre-set CPU levels: P1=Human, P2=Medium(2), P3=Hard(3)
		setup_screen.cpu_levels = [0, 2, 3]
		# Update CPU toggle buttons to reflect locked levels
		if setup_screen._cpu_btns.size() >= 3:
			setup_screen._cpu_btns[1].text = "CPU 2 (Med)"
			setup_screen._cpu_btns[1].add_theme_color_override("font_color", Color(0.95, 0.75, 0.1))
			setup_screen._cpu_btns[1].disabled = true
			setup_screen._cpu_btns[2].text = "CPU 3 (Hard)"
			setup_screen._cpu_btns[2].add_theme_color_override("font_color", Color(0.95, 0.25, 0.25))
			setup_screen._cpu_btns[2].disabled = true
	else:
		setup_screen.get_node("VBox/SubLabel").text = "Enter player names (%d players)" % np
		setup_screen.get_node("VBox/P3Input").visible = np >= 3

	dice_roller = DICE_SCENE.instantiate()
	ui_layer.add_child(dice_roller)
	dice_roller.hide()
	dice_roller.get_node("VBox/RollButton").pressed.connect(_on_roll_button_pressed)

	player_panel = PANEL_SCENE.instantiate()
	ui_layer.add_child(player_panel)
	# Pin player panel to top-right corner, clear of the E4 ring
	player_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	player_panel.offset_left   = -240.0
	player_panel.offset_top    =   8.0
	player_panel.offset_right  =  -8.0
	player_panel.offset_bottom = 400.0
	player_panel.hide()

	catch_popup = CATCH_SCENE.instantiate()
	ui_layer.add_child(catch_popup)
	catch_popup.hide()
	catch_popup.get_node("VBox/HBox/CatchButton").pressed.connect(catch_popup._on_catch_button_pressed)
	catch_popup.catch_resolved.connect(_on_catch_result)

	battle_popup = BATTLE_SCENE.instantiate()
	ui_layer.add_child(battle_popup)
	battle_popup.hide()
	battle_popup.get_node("VBox/BtnHBox/NextButton").pressed.connect(battle_popup._on_next_button_pressed)
	battle_popup.get_node("VBox/BtnHBox/AutoButton").pressed.connect(battle_popup._on_auto_button_pressed)
	battle_popup.get_node("VBox/BtnHBox/SpeedBox/Speed1x").pressed.connect(battle_popup._on_speed_1x_pressed)
	battle_popup.get_node("VBox/BtnHBox/SpeedBox/Speed2x").pressed.connect(battle_popup._on_speed_2x_pressed)
	battle_popup.get_node("VBox/BtnHBox/SpeedBox/Speed3x").pressed.connect(battle_popup._on_speed_3x_pressed)
	battle_popup.get_node("VBox/CloseButton").pressed.connect(battle_popup._on_close_button_pressed)
	battle_popup.battle_resolved.connect(_on_battle_result)

	win_screen = WIN_SCENE.instantiate()
	ui_layer.add_child(win_screen)
	win_screen.hide()

	pokemon_viewer = VIEWER_SCENE.instantiate()
	ui_layer.add_child(pokemon_viewer)
	pokemon_viewer.hide()
	pokemon_viewer.get_node("VBox/TabBox/TeamTabBtn").pressed.connect(func(): pokemon_viewer._on_team_tab_btn_pressed())
	pokemon_viewer.get_node("VBox/TabBox/PCTabBtn").pressed.connect(func(): pokemon_viewer._on_pc_tab_btn_pressed())
	pokemon_viewer.get_node("VBox/CloseButton").pressed.connect(func(): pokemon_viewer._on_close_button_pressed())

	item_viewer = ITEM_SCENE.instantiate()
	ui_layer.add_child(item_viewer)
	item_viewer.hide()
	item_viewer.get_node("VBox/CloseButton").pressed.connect(func(): item_viewer._on_close_button_pressed())

	city_panel = CITY_SCENE.instantiate()
	ui_layer.add_child(city_panel)
	city_panel.hide()
	city_panel.get_node("VBox/BtnBox/GymButton").pressed.connect(func(): city_panel._on_gym_button_pressed())
	city_panel.get_node("VBox/BtnBox/FlyButton").pressed.connect(func(): city_panel._on_fly_button_pressed())
	city_panel.get_node("VBox/LeaveButton").pressed.connect(func(): city_panel._on_leave_button_pressed())

	starter_popup = STARTER_SCENE.instantiate()
	ui_layer.add_child(starter_popup)
	starter_popup.hide()

	# ── Wild encounter choice panel ───────────────────────────────────────────
	wild_choice_panel = PanelContainer.new()
	wild_choice_panel.set_anchors_preset(Control.PRESET_CENTER)
	wild_choice_panel.custom_minimum_size = Vector2(320, 140)
	wild_choice_panel.offset_left   = -160.0
	wild_choice_panel.offset_right  =  160.0
	wild_choice_panel.offset_top    =  -70.0
	wild_choice_panel.offset_bottom =   70.0
	var wvb := VBoxContainer.new()
	wild_choice_panel.add_child(wvb)
	_wild_panel_label = Label.new()
	_wild_panel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wild_panel_label.add_theme_font_size_override("font_size", 14)
	wvb.add_child(_wild_panel_label)
	_wild_panel_info = Label.new()
	_wild_panel_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wild_panel_info.add_theme_font_size_override("font_size", 12)
	wvb.add_child(_wild_panel_info)
	var whb := HBoxContainer.new()
	whb.alignment = BoxContainer.ALIGNMENT_CENTER
	wvb.add_child(whb)
	var w_fight_btn := Button.new()
	w_fight_btn.text = "Fight! (★ on win)"
	w_fight_btn.add_theme_font_size_override("font_size", 13)
	w_fight_btn.pressed.connect(func(): _wild_choice_done.emit("fight"))
	whb.add_child(w_fight_btn)
	var w_catch_btn := Button.new()
	w_catch_btn.text = "Catch!"
	w_catch_btn.add_theme_font_size_override("font_size", 13)
	w_catch_btn.pressed.connect(func(): _wild_choice_done.emit("catch"))
	whb.add_child(w_catch_btn)
	wild_choice_panel.hide()
	ui_layer.add_child(wild_choice_panel)

	# ── Fly destination picker panel ──────────────────────────────────────────
	fly_picker_panel = PanelContainer.new()
	fly_picker_panel.set_anchors_preset(Control.PRESET_CENTER)
	fly_picker_panel.custom_minimum_size = Vector2(300, 220)
	fly_picker_panel.offset_left   = -150.0
	fly_picker_panel.offset_right  =  150.0
	fly_picker_panel.offset_top    = -110.0
	fly_picker_panel.offset_bottom =  110.0
	var fvb := VBoxContainer.new()
	fly_picker_panel.add_child(fvb)
	var fly_title := Label.new()
	fly_title.text = "✈ Fly — Choose Destination"
	fly_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fly_title.add_theme_font_size_override("font_size", 14)
	fvb.add_child(fly_title)
	var fly_hint := Label.new()
	fly_hint.text = "3+ badges: fly to any city or the Elite Four!"
	fly_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fly_hint.add_theme_font_size_override("font_size", 10)
	fvb.add_child(fly_hint)
	var fly_scroll := ScrollContainer.new()
	fly_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fvb.add_child(fly_scroll)
	_fly_picker_list = VBoxContainer.new()
	fly_scroll.add_child(_fly_picker_list)
	var fly_cancel := Button.new()
	fly_cancel.text = "Cancel"
	fly_cancel.add_theme_font_size_override("font_size", 12)
	fly_cancel.pressed.connect(func(): _fly_dest_chosen.emit(-1))
	fvb.add_child(fly_cancel)
	fly_picker_panel.hide()
	ui_layer.add_child(fly_picker_panel)

	# ── HUD buttons ───────────────────────────────────────────────────────────
	view_pokemon_button = Button.new()
	view_pokemon_button.text = "View Pokemon"
	view_pokemon_button.add_theme_font_size_override("font_size", 13)
	view_pokemon_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	view_pokemon_button.offset_left   = -160.0
	view_pokemon_button.offset_top    = -90.0
	view_pokemon_button.offset_right  = -8.0
	view_pokemon_button.offset_bottom = -52.0
	view_pokemon_button.hide()
	view_pokemon_button.pressed.connect(_on_view_pokemon_pressed)
	ui_layer.add_child(view_pokemon_button)

	view_items_button = Button.new()
	view_items_button.text = "View Items"
	view_items_button.add_theme_font_size_override("font_size", 13)
	view_items_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	view_items_button.offset_left   = -160.0
	view_items_button.offset_top    = -48.0
	view_items_button.offset_right  = -8.0
	view_items_button.offset_bottom = -8.0
	view_items_button.hide()
	view_items_button.pressed.connect(_on_view_items_pressed)
	ui_layer.add_child(view_items_button)

	end_turn_button = Button.new()
	end_turn_button.text = "End Turn"
	end_turn_button.add_theme_font_size_override("font_size", 14)
	end_turn_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	end_turn_button.offset_left   = 8.0
	end_turn_button.offset_top    = -48.0
	end_turn_button.offset_right  = 130.0
	end_turn_button.offset_bottom = -8.0
	end_turn_button.hide()
	ui_layer.add_child(end_turn_button)

	# Fly button — visible during roll phase when player has 3+ badges and is at a city
	fly_button = Button.new()
	fly_button.text = "✈ Fly"
	fly_button.add_theme_font_size_override("font_size", 13)
	fly_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	fly_button.offset_left   = 140.0
	fly_button.offset_top    = -48.0
	fly_button.offset_right  = 240.0
	fly_button.offset_bottom = -8.0
	fly_button.hide()
	fly_button.pressed.connect(_on_fly_button_pressed)
	ui_layer.add_child(fly_button)

	# ── Notification panel (framed yellow banner) ─────────────────────────────
	notification_panel = PanelContainer.new()
	var notif_style := StyleBoxFlat.new()
	notif_style.bg_color            = Color(0.08, 0.08, 0.12, 0.92)
	notif_style.border_color        = Color(1.0, 0.85, 0.0, 1.0)
	notif_style.border_width_top    = 3
	notif_style.border_width_bottom = 3
	notif_style.border_width_left   = 3
	notif_style.border_width_right  = 3
	notif_style.corner_radius_top_left    = 6
	notif_style.corner_radius_top_right   = 6
	notif_style.corner_radius_bottom_left = 6
	notif_style.corner_radius_bottom_right = 6
	notif_style.content_margin_left   = 18
	notif_style.content_margin_right  = 18
	notif_style.content_margin_top    = 8
	notif_style.content_margin_bottom = 8
	notification_panel.add_theme_stylebox_override("panel", notif_style)
	notification_panel.set_anchors_preset(Control.PRESET_CENTER)
	notification_panel.custom_minimum_size = Vector2(500, 0)
	notification_panel.offset_left   = -250
	notification_panel.offset_top    = -30
	notification_panel.offset_right  = 250
	notification_panel.offset_bottom = 30
	notification_label = Label.new()
	notification_label.add_theme_font_size_override("font_size", 18)
	notification_label.add_theme_color_override("font_color", Color(1, 1, 0))
	notification_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	notification_label.add_theme_constant_override("shadow_offset_x", 2)
	notification_label.add_theme_constant_override("shadow_offset_y", 2)
	notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notification_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notification_panel.add_child(notification_label)
	ui_layer.add_child(notification_panel)
	notification_panel.hide()

	# ── Turn log popup ────────────────────────────────────────────────────────
	turn_log_panel = PanelContainer.new()
	turn_log_panel.set_anchors_preset(Control.PRESET_CENTER)
	turn_log_panel.custom_minimum_size = Vector2(520, 420)
	turn_log_panel.offset_left   = -260.0
	turn_log_panel.offset_top    = -210.0
	turn_log_panel.offset_right  = 260.0
	turn_log_panel.offset_bottom = 210.0
	ui_layer.add_child(turn_log_panel)
	var log_vb := VBoxContainer.new()
	turn_log_panel.add_child(log_vb)
	var log_header := HBoxContainer.new()
	log_vb.add_child(log_header)
	var log_title := Label.new()
	log_title.text = "📋 Turn Log"
	log_title.add_theme_font_size_override("font_size", 14)
	log_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_header.add_child(log_title)
	var log_close_btn := Button.new()
	log_close_btn.text = "✕ Close"
	log_close_btn.add_theme_font_size_override("font_size", 12)
	log_close_btn.pressed.connect(func(): turn_log_panel.hide())
	log_header.add_child(log_close_btn)
	turn_log_scroll = ScrollContainer.new()
	turn_log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_vb.add_child(turn_log_scroll)
	turn_log_label = Label.new()
	turn_log_label.add_theme_font_size_override("font_size", 11)
	turn_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	turn_log_label.custom_minimum_size = Vector2(490, 0)
	turn_log_scroll.add_child(turn_log_label)
	turn_log_panel.hide()

	turn_log_button = Button.new()
	turn_log_button.text = "📋 Turn Log"
	turn_log_button.add_theme_font_size_override("font_size", 12)
	turn_log_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	turn_log_button.offset_left   = 0.0
	turn_log_button.offset_top    = 640.0
	turn_log_button.offset_right  = 160.0
	turn_log_button.offset_bottom = 674.0
	turn_log_button.hide()
	turn_log_button.pressed.connect(func():
		turn_log_scroll.call_deferred("set", "scroll_vertical", 999999)
		turn_log_panel.show()
	)
	ui_layer.add_child(turn_log_button)

	# ── Catch-item picker (after wild fight win) ──────────────────────────────
	_catch_item_panel = PanelContainer.new()
	_catch_item_panel.set_anchors_preset(Control.PRESET_CENTER)
	_catch_item_panel.custom_minimum_size = Vector2(300, 200)
	_catch_item_panel.offset_left   = -150.0
	_catch_item_panel.offset_right  =  150.0
	_catch_item_panel.offset_top    = -100.0
	_catch_item_panel.offset_bottom =  100.0
	var civb := VBoxContainer.new()
	_catch_item_panel.add_child(civb)
	_catch_item_title = Label.new()
	_catch_item_title.text = "Use a ball to catch?"
	_catch_item_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_catch_item_title.add_theme_font_size_override("font_size", 13)
	civb.add_child(_catch_item_title)
	var ci_hint := Label.new()
	ci_hint.text = "(Pick a ball from your items)"
	ci_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ci_hint.add_theme_font_size_override("font_size", 10)
	civb.add_child(ci_hint)
	var ci_scroll := ScrollContainer.new()
	ci_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	civb.add_child(ci_scroll)
	_catch_item_list = VBoxContainer.new()
	ci_scroll.add_child(_catch_item_list)
	var ci_skip := Button.new()
	ci_skip.text = "Skip (don't catch)"
	ci_skip.add_theme_font_size_override("font_size", 11)
	ci_skip.pressed.connect(func(): _catch_item_chosen.emit("skip"))
	civb.add_child(ci_skip)
	_catch_item_panel.hide()
	ui_layer.add_child(_catch_item_panel)

# ─── Board construction ───────────────────────────────────────────────────────
func _build_board() -> void:
	# Draw path lines first (renders behind spaces)
	var drawn: Dictionary = {}
	for i in range(SPACES.size()):
		for j in SPACES[i]["n"]:
			var key: String = "%d_%d" % [mini(i, j), maxi(i, j)]
			if drawn.has(key):
				continue
			drawn[key] = true
			var line := Line2D.new()
			line.default_color = Color(0.55, 0.55, 0.55, 0.45)
			line.width = 3.0
			line.add_point(SPACES[i]["p"])
			line.add_point(SPACES[j]["p"])
			spaces_node.add_child(line)

	# Instantiate each space node
	for idx in range(SPACES.size()):
		var sd: Dictionary = SPACES[idx]
		space_positions.append(sd["p"])
		var sp: BoardSpace = SPACE_SCENE.instantiate()
		sp.position = sd["p"]
		sp.space_index = idx
		sp.space_type = _str_to_type(sd["t"])
		spaces_node.add_child(sp)
		sp.get_node("Label").text = sp.get_label_text()
		space_nodes.append(sp)
		# City name label
		if idx in CITY_NAMES:
			var city_lbl := Label.new()
			city_lbl.text = CITY_NAMES[idx]
			city_lbl.add_theme_font_size_override("font_size", 7)
			city_lbl.position = Vector2(-18, 13)
			city_lbl.custom_minimum_size = Vector2(36, 12)
			city_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			city_lbl.modulate = Color(1, 1, 0.8, 1)
			sp.add_child(city_lbl)
	# Shift entire board right so it clears the player panel on the left edge
	spaces_node.position = Vector2(100, 0)
	tokens_node.position = Vector2(100, 0)
	# Build the full 3D world when 3D mode is enabled
	if GameManager.mode_3d:
		_build_3d_world()

# ─── Full 3D board world ───────────────────────────────────────────────────────
# Y coordinate layout (3D):
#   y = 0        ground plane / path lines
#   y = 0..2.5   space tiles (BoxMesh height 2.5, center at 1.25)
#   y = 2.5+     player tokens sit on tile surface
const TILE_H: float = 2.5   # 3D tile box height

func _build_3d_world() -> void:
	# ── Hide all 2D board elements ─────────────────────────────────────────────
	get_node("Background").hide()
	spaces_node.hide()
	tokens_node.hide()

	# ── SubViewportContainer in ui_layer at index 0 ────────────────────────────
	# Mirrors exactly the original working overlay setup (transparent_bg kept
	# true so the same rendering path is used — board geometry provides the
	# background visually via the ground plane mesh).
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch      = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_viewport_3d = SubViewport.new()
	_viewport_3d.size                      = Vector2i(1600, 940)
	_viewport_3d.transparent_bg            = true   # same flag as working overlay
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(_viewport_3d)

	_scene_3d_root = Node3D.new()
	_viewport_3d.add_child(_scene_3d_root)

	# ── Camera ─────────────────────────────────────────────────────────────────
	# Board spans X 200–1541, Z 45–870.  Centre ≈ (870, 0, 457).
	# Height 900 + back-distance 1350 gives ~34° tilt — a natural board angle.
	var cam := Camera3D.new()
	cam.position = Vector3(870.0, 900.0, 1350.0)
	cam.look_at(Vector3(870.0, 0.0, 457.0), Vector3.UP)
	cam.fov = 65.0
	_scene_3d_root.add_child(cam)

	# ── World environment ──────────────────────────────────────────────────────
	var env_node := WorldEnvironment.new()
	var env      := Environment.new()
	env.background_mode      = Environment.BG_COLOR
	env.background_color     = Color(0.06, 0.06, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color  = Color(0.80, 0.85, 1.0)
	env.ambient_light_energy = 0.60
	env_node.environment     = env
	_scene_3d_root.add_child(env_node)

	# ── Lighting ───────────────────────────────────────────────────────────────
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy     = 1.9
	sun.shadow_enabled   = false
	_scene_3d_root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-15.0, 150.0, 0.0)
	fill.light_energy     = 0.45
	fill.shadow_enabled   = false
	_scene_3d_root.add_child(fill)

	# ── Add the board geometry one frame later ─────────────────────────────────
	# MeshInstance3D objects submitted to a new SubViewport during _ready()
	# aren't picked up by the RenderingServer until the next frame.
	# Deferring ensures the viewport is fully registered before meshes arrive.
	ui_layer.add_child(svc)
	ui_layer.move_child(svc, 0)   # index 0 → behind every panel / popup
	call_deferred("_populate_3d_board")

# Geometry that fills the 3D board — called one frame after _build_3d_world().
func _populate_3d_board() -> void:
	if _scene_3d_root == null:
		return

	# ── Background table plane ─────────────────────────────────────────────────
	var bg_inst  := MeshInstance3D.new()
	var bg_plane := PlaneMesh.new()
	bg_plane.size           = Vector2(1750.0, 1100.0)
	bg_inst.mesh            = bg_plane
	var bg_mat              := StandardMaterial3D.new()
	bg_mat.albedo_color     = Color(0.15, 0.25, 0.12)
	bg_inst.material_override = bg_mat
	bg_inst.position        = Vector3(870.0, -1.0, 460.0)
	_scene_3d_root.add_child(bg_inst)

	# ── Path connection lines ──────────────────────────────────────────────────
	var drawn_lines: Dictionary = {}
	for i in range(SPACES.size()):
		for j in SPACES[i]["n"]:
			var key: String = "%d_%d" % [mini(i, j), maxi(i, j)]
			if drawn_lines.has(key):
				continue
			drawn_lines[key] = true
			var p1: Vector2    = SPACES[i]["p"]
			var p2: Vector2    = SPACES[j]["p"]
			var mid_2d: Vector2 = (p1 + p2) * 0.5
			var dist: float    = p1.distance_to(p2)
			var line_inst      := MeshInstance3D.new()
			var line_box       := BoxMesh.new()
			line_box.size      = Vector3(4.0, 1.0, dist)
			line_inst.mesh     = line_box
			var line_mat       := StandardMaterial3D.new()
			line_mat.albedo_color = Color(0.55, 0.55, 0.55)
			line_inst.material_override = line_mat
			line_inst.position  = Vector3(mid_2d.x + 100.0, 0.0, mid_2d.y)
			line_inst.rotation.y = atan2(p2.x - p1.x, p2.y - p1.y)
			_scene_3d_root.add_child(line_inst)

	# ── Board space tiles + labels ─────────────────────────────────────────────
	for idx in range(SPACES.size()):
		var sd: Dictionary = SPACES[idx]
		var p2d: Vector2   = sd["p"]
		var stype: BoardSpace.SpaceType = _str_to_type(sd["t"])
		var col: Color     = BoardSpace.TYPE_COLORS.get(stype, Color.WHITE)
		var pos3d          := Vector3(p2d.x + 100.0, TILE_H * 0.5, p2d.y)

		# Flat tile box — 33 wide leaves a 3-unit gap between adjacent tiles
		var tile_inst := MeshInstance3D.new()
		var tile_box  := BoxMesh.new()
		tile_box.size = Vector3(33.0, TILE_H, 33.0)
		tile_inst.mesh = tile_box
		var tile_mat  := StandardMaterial3D.new()
		tile_mat.albedo_color = col
		tile_inst.material_override = tile_mat
		tile_inst.position = pos3d
		_scene_3d_root.add_child(tile_inst)

		# Space-type label — billboard, always faces camera
		var type_lbl           := Label3D.new()
		type_lbl.text          = BoardSpace.TYPE_LABELS.get(stype, "?")
		type_lbl.font_size     = 16
		type_lbl.modulate      = Color.BLACK
		type_lbl.outline_size  = 0
		type_lbl.billboard     = BaseMaterial3D.BILLBOARD_ENABLED
		type_lbl.no_depth_test = true
		type_lbl.position      = pos3d + Vector3(0.0, 4.0, 0.0)
		_scene_3d_root.add_child(type_lbl)

		# City name label — larger, golden, billboard
		if idx in CITY_NAMES:
			var city_lbl              := Label3D.new()
			city_lbl.text             = CITY_NAMES[idx]
			city_lbl.font_size        = 22
			city_lbl.modulate         = Color(1.0, 1.0, 0.75)
			city_lbl.outline_modulate = Color.BLACK
			city_lbl.outline_size     = 5
			city_lbl.billboard        = BaseMaterial3D.BILLBOARD_ENABLED
			city_lbl.no_depth_test    = true
			city_lbl.position         = pos3d + Vector3(0.0, 16.0, 0.0)
			_scene_3d_root.add_child(city_lbl)

func _str_to_type(s: String) -> BoardSpace.SpaceType:
	match s:
		"POKEMON":        return BoardSpace.SpaceType.POKEMON
		"BATTLE":         return BoardSpace.SpaceType.BATTLE
		"ITEM":           return BoardSpace.SpaceType.ITEM
		"GYM":            return BoardSpace.SpaceType.GYM
		"POKE_CENTER":    return BoardSpace.SpaceType.POKE_CENTER
		"ELITE_FOUR":     return BoardSpace.SpaceType.ELITE_FOUR
		"GARY":           return BoardSpace.SpaceType.GARY
		"START":          return BoardSpace.SpaceType.START
		"CITY":           return BoardSpace.SpaceType.CITY
		"EVENT":          return BoardSpace.SpaceType.EVENT
		"START_CITY":     return BoardSpace.SpaceType.START_CITY
		"POKEMON_BASIC":  return BoardSpace.SpaceType.POKEMON_BASIC
		"POKEMON_STAGE1": return BoardSpace.SpaceType.POKEMON_STAGE1
		"POKEMON_STAGE2": return BoardSpace.SpaceType.POKEMON_STAGE2
		"POKEMON_STRONG": return BoardSpace.SpaceType.POKEMON_STRONG
		"CERULEAN_CITY":  return BoardSpace.SpaceType.CERULEAN_CITY
		"E4_ITEM":        return BoardSpace.SpaceType.E4_ITEM
		_:                return BoardSpace.SpaceType.REST

# ─── Game setup ───────────────────────────────────────────────────────────────
func _on_setup_start_pressed() -> void:
	var vbox = setup_screen.get_node("VBox")
	var all_names: Array = [
		_or(vbox.get_node("P1Input").text, "Player 1"),
		_or(vbox.get_node("P2Input").text, "Player 2"),
		_or(vbox.get_node("P3Input").text, "Player 3"),
	]
	var np: int = GameManager.num_players
	vbox.get_node("P3Input").visible = np >= 3
	var names: Array = all_names.slice(0, np)
	var cpu_data: Array
	if GameManager.adventure_mode:
		cpu_data = [0, 2, 3]
	else:
		cpu_data = setup_screen.cpu_levels.slice(0, np)

	setup_screen.hide()
	GameManager.setup_game(names, cpu_data)

	for i in range(GameManager.players.size()):
		var t: PlayerToken = TOKEN_SCENE.instantiate()
		t.setup(i)
		t.position = space_positions[0]
		tokens_node.add_child(t)
		tokens.append(t)

	# ── Spawn 3D tokens when 3D mode is active ────────────────────────────────
	if GameManager.mode_3d and _scene_3d_root != null:
		for i in range(GameManager.players.size()):
			var t2d: PlayerToken = tokens[i]
			t2d.hide()  # hide 2D token; 3D counterpart takes over visually

			var t3d: PlayerToken3D = TOKEN3D_SCENE.instantiate()
			_scene_3d_root.add_child(t3d)
			t3d.setup(i)

			# Position the 3D token at the start space (space 0).
			# board.gd shifts tokens_node by +100 on x, so add that offset.
			var off2d: Vector2 = PlayerToken.OFFSETS[i % PlayerToken.OFFSETS.size()]
			var sp0_2d: Vector2 = space_positions[0] + Vector2(100.0, 0.0) + off2d
			# Sit the token on top of the tile surface (TILE_H) + token's own base offset
			t3d.position = Vector3(sp0_2d.x, TILE_H + PlayerToken3D.TOKEN_GROUND_OFFSET, sp0_2d.y)

			tokens_3d.append(t3d)
			t2d._token_3d = t3d  # link so PlayerToken.move_to / teleport_to syncs 3D

	player_panel.show()
	view_pokemon_button.show()
	view_items_button.show()
	turn_log_button.show()

	# Each player picks a starter Pokemon before the game begins (no duplicates allowed)
	_claimed_starters.clear()
	for i in range(GameManager.players.size()):
		var player_i = GameManager.players[i]
		var pokemon: Dictionary
		if player_i.is_cpu:
			# Pick a random unclaimed starter
			var available: Array = []
			for s in PokemonData.STARTERS:
				if s["name"] not in _claimed_starters:
					available.append(s)
			if available.is_empty():
				available = PokemonData.STARTERS  # fallback (shouldn't happen with 5 starters)
			var pick = available[randi() % available.size()].duplicate()
			pick["current_hp"] = pick["hp"]
			pick["stars"] = 0
			pokemon = pick
		else:
			pokemon = await starter_popup.show_for_player(i, player_i.player_name, _claimed_starters)
		_claimed_starters.append(pokemon["name"])
		GameManager.add_pokemon_to_player(i, pokemon)

	player_panel.refresh(GameManager.players, 0)
	Events.turn_started.emit(0)

# ─── HUD button handlers ──────────────────────────────────────────────────────
func _on_view_pokemon_pressed() -> void:
	var pidx: int = GameManager.current_player_index
	var player = GameManager.players[pidx]
	var cur_space = space_nodes[player.board_position]
	var at_city: bool = _is_city(cur_space.space_type)
	await pokemon_viewer.show_pokemon(pidx, at_city)
	player_panel.refresh(GameManager.players, pidx)

func _on_view_items_pressed() -> void:
	await item_viewer.show_items(GameManager.current_player_index)
	player_panel.refresh(GameManager.players, GameManager.current_player_index)

# ─── Turn flow ────────────────────────────────────────────────────────────────
func _on_turn_started(player_index: int) -> void:
	end_turn_button.hide()
	fly_button.hide()
	dice_roller.hide()
	var player = GameManager.players[player_index]

	# Log a round-complete separator whenever a new full round begins
	if player_index == 0 and GameManager.turn_count > 0:
		turn_log_label.text += "\n━━━  Round %d  ━━━\n" % GameManager.turn_count

	_log_event(player.player_name, "— turn start —")

	# Final stretch: announce once when turn 20 is reached
	if GameManager.turn_count >= 20 and not _final_stretch_notified:
		_final_stretch_notified = true
		turn_log_label.text += "\n⚡⚡  FAST MODE ACTIVATED — ALL PLAYERS MOVE DOUBLE!  ⚡⚡\n"
		await _show_notification("⚡ FAST MODE! Round %d — everyone moves DOUBLE from now on!" % GameManager.turn_count)
		await _show_notification("⚡ Fast Mode: Gym challenges trigger when passing OR landing on cities!")

	# If ALL Pokemon fainted, warp to respawn city and heal
	if _check_all_fainted(player_index):
		var _fdn0: String = _faint_dest_name(player_index)
		_log_event(player.player_name, "all fainted — warped to %s!" % _fdn0)
		_send_to_cerulean(player_index)
		await _show_notification("%s's team fainted! Warped to %s — team healed!" % [player.player_name, _fdn0])
		player_panel.refresh(GameManager.players, player_index)

	# Reset per-turn flags
	player.has_flown_this_turn = false
	_battle_done_this_turn = false

	# Check if player is currently on a city (for fly/heal logic)
	var cur_space = space_nodes[player.board_position]
	var at_city: bool = _is_city(cur_space.space_type)

	# Heal at city if starting turn there (silent — no notification)
	if at_city:
		GameManager.heal_player_pokemon(player_index)

	player_panel.refresh(GameManager.players, player_index)
	dice_roller.show()
	dice_roller.get_node("VBox/PromptLabel").text = "%s's turn — Roll!" % player.player_name
	dice_roller.get_node("VBox/ResultLabel").text = ""
	dice_roller.get_node("VBox/RollButton").disabled = false
	# 3+ badges: fly from any city. 5 badges: fly from anywhere on the board.
	var can_fly: bool = (player.badges >= GameManager.MAX_BADGES) or \
		(player.badges >= GameManager.BADGES_NEEDED and at_city)
	if can_fly:
		fly_button.show()
	if player.is_cpu:
		dice_roller.get_node("VBox/RollButton").disabled = true
		_cpu_optimize_lineup(player_index)
		await get_tree().create_timer(CPU_DELAY).timeout
		await _cpu_use_item_before_roll(player_index)
		if can_fly and not player.has_flown_this_turn and player.cpu_difficulty >= 2:
			if _cpu_yes_no("fly to elite four"):
				await _on_fly_button_pressed()
				return
		await _on_roll_button_pressed()

func _on_roll_button_pressed() -> void:
	fly_button.hide()
	dice_roller.get_node("VBox/RollButton").disabled = true
	var result: int = randi_range(1, 6)
	if GameManager.turn_count >= 20:
		result = result * 2  # Final stretch: double movement
	dice_roller.get_node("VBox/ResultLabel").text = "Rolled: %d" % result
	await get_tree().create_timer(0.6).timeout
	dice_roller.hide()
	var needs_trigger: bool = await _move_token(GameManager.current_player_index, result)
	if needs_trigger:
		await _trigger_space(GameManager.current_player_index)

func _on_fly_button_pressed() -> void:
	fly_button.hide()
	dice_roller.hide()
	var dest: int = await _show_fly_picker(GameManager.current_player_index)
	if dest < 0:
		# Cancelled — restore dice roller
		dice_roller.show()
		var pidx: int = GameManager.current_player_index
		var pc = GameManager.players[pidx]
		var at_city_c: bool = _is_city(space_nodes[pc.board_position].space_type)
		if pc.badges >= GameManager.MAX_BADGES or (pc.badges >= GameManager.BADGES_NEEDED and at_city_c):
			fly_button.show()
		return
	var player_idx: int = GameManager.current_player_index
	var player = GameManager.players[player_idx]
	player.has_flown_this_turn = true
	# Flying to E4: land on a random E4_ITEM space and end turn there
	if dest >= E4_START:
		var e4_items: Array = []
		for i in range(E4_START, E4_START + E4_SIZE):
			if i < space_nodes.size() and space_nodes[i].space_type == BoardSpace.SpaceType.E4_ITEM:
				e4_items.append(i)
		dest = e4_items[randi() % e4_items.size()] if not e4_items.is_empty() else E4_GATE
		player.board_position = dest
		tokens[player_idx].teleport_to(space_positions[dest])
		await _show_notification("✈ %s flew to the Elite Four Zone! Turn ends here." % player.player_name)
		player_panel.refresh(GameManager.players, player_idx)
		await _do_end_turn()
		return
	player.board_position = dest
	tokens[player_idx].teleport_to(space_positions[dest])
	var dest_name: String = CITY_NAMES.get(dest, "City")
	await _show_notification("✈ %s flew to %s!" % [player.player_name, dest_name])
	player_panel.refresh(GameManager.players, player_idx)
	# If flew to a city, offer a gym challenge before the normal space trigger
	if _is_city(space_nodes[dest].space_type):
		var fly_gym: bool = await _show_yes_no("⚔ Challenge the Gym in %s?" % dest_name)
		if fly_gym:
			GameManager.heal_player_pokemon(player_idx)
			player.last_city_position = dest
			player_panel.refresh(GameManager.players, player_idx)
			await _trigger_gym(player_idx)
			return
	await _trigger_space(player_idx)

func _show_fly_picker(player_index: int, context_label: String = "") -> int:
	if GameManager.players[player_index].is_cpu:
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		return _cpu_fly_dest(player_index)
	var player = GameManager.players[player_index]
	for c in _fly_picker_list.get_children():
		c.queue_free()
	# Show remaining dice / context at the top
	var ctx_lbl := Label.new()
	ctx_lbl.add_theme_font_size_override("font_size", 11)
	if context_label != "":
		ctx_lbl.text = context_label
	else:
		ctx_lbl.text = "🎲 1 roll remaining after flying"
	ctx_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	ctx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fly_picker_list.add_child(ctx_lbl)
	# Build city destination list (main board only)
	for i in range(mini(E4_START, space_nodes.size())):
		var sp = space_nodes[i]
		if _is_city(sp.space_type):
			var city_name: String = CITY_NAMES.get(i, "City %d" % i)
			var btn := Button.new()
			btn.text = city_name
			btn.add_theme_font_size_override("font_size", 12)
			var cap_i: int = i
			btn.pressed.connect(func(): _fly_dest_chosen.emit(cap_i))
			_fly_picker_list.add_child(btn)
	# Add E4 entrance if player has enough badges (lands on E4 item gate, not fight space)
	if player.badges >= GameManager.BADGES_NEEDED:
		var e4_btn := Button.new()
		e4_btn.text = "★ Elite Four Entrance (Item Gate)"
		e4_btn.add_theme_font_size_override("font_size", 12)
		e4_btn.add_theme_color_override("font_color", Color(0.8, 0.4, 1.0))
		e4_btn.pressed.connect(func(): _fly_dest_chosen.emit(E4_START))
		_fly_picker_list.add_child(e4_btn)
	fly_picker_panel.show()
	var dest: int = await _fly_dest_chosen
	fly_picker_panel.hide()
	return dest

# ─── Token movement (graph-based) ────────────────────────────────────────────
# Returns true  → caller should invoke _trigger_space afterwards
# Returns false → a collision was handled; turn ends via that result
func _move_token(player_index: int, steps: int) -> bool:
	var player = GameManager.players[player_index]
	var token: PlayerToken = tokens[player_index]

	for step_i in range(steps):
		var cur: int      = player.board_position
		var is_last: bool = (step_i == steps - 1)
		var next: int

		if cur >= E4_START and cur < E4_START + E4_SIZE:
			# Inner E4 ring always cycles forward: 64→65→66→67→68→69→64
			next = ((cur - E4_START + 1) % E4_SIZE) + E4_START
		else:
			# Graph movement — avoid going back unless no other choice
			var neighbors: Array = SPACES[cur]["n"]
			var came: int = player.came_from_node
			var available: Array = []
			for nb in neighbors:
				if nb != came:
					available.append(nb)
			if available.is_empty():
				available = neighbors.duplicate()

			if available.size() == 1:
				next = available[0]
			else:
				# Junction! Show direction-choice arrows to player
				next = await _show_direction_choice(player_index, cur, available, steps - step_i)

		player.came_from_node = player.board_position
		player.board_position = next
		# Track first time player reaches Cerulean City
		if next == CERULEAN_POS:
			player.has_passed_cerulean = true
		await token.move_to(space_positions[next])

		# ── Fast mode: gym challenge when PASSING through a city ─────────────
		if not is_last and GameManager.turn_count >= 20:
			var fm_sp: BoardSpace = space_nodes[next]
			if _is_city(fm_sp.space_type):
				var fm_city: String = CITY_NAMES.get(next, "City")
				var want_gym: bool = await _show_yes_no("⚡ Fast Mode! Passing %s — challenge the Gym?" % fm_city)
				if want_gym:
					player.last_city_position = next
					GameManager.heal_player_pokemon(player_index)
					player_panel.refresh(GameManager.players, player_index)
					await _trigger_gym(player_index)
					return false  # turn handled by gym result

		# ── Mid-movement collision (passing): offer trade, battle, or skip ───
		if not is_last:
			for other_idx in range(GameManager.players.size()):
				if other_idx == player_index:
					continue
				if GameManager.players[other_idx].board_position == next:
					# No trade/battle while inside the Elite Four ring
					var pass_sp: BoardSpace.SpaceType = space_nodes[next].space_type
					if pass_sp == BoardSpace.SpaceType.ELITE_FOUR or pass_sp == BoardSpace.SpaceType.E4_ITEM:
						break
					var other = GameManager.players[other_idx]
					_log_event(player.player_name, "passed " + other.player_name + "!")
					await _show_notification("⚡ %s passed %s!" % [player.player_name, other.player_name])
					var pass_choice: String = await _show_trade_or_battle_choice(player, other)
					if pass_choice == "trade":
						await _trigger_trade(player_index, other_idx)
						return false
					elif pass_choice == "battle" and not _battle_done_this_turn:
						_battle_done_this_turn = true
						await _show_notification("⚔ %s challenges %s!" % [player.player_name, other.player_name])
						var ta = _player_team(player)
						var tb = _player_team(other)
						await battle_popup.show_battle(player.player_name, ta,
							other.player_name, tb, "PVP", player_index, other_idx, -1, -1, _is_cur_cpu())
						return false
					else:
						if player.is_cpu:
							await _show_notification("💨 %s kept moving past %s." % [player.player_name, other.player_name])
					break  # "skip" — keep moving

	# ── Trap check: did the player land on a trapped space? ──────────────────
	var landing_pos: int = player.board_position
	if landing_pos in trapped_spaces:
		var trapper_idx: int = trapped_spaces[landing_pos]
		if trapper_idx != player_index:
			var trapper_name: String = GameManager.players[trapper_idx].player_name
			_log_event(player.player_name, "triggered " + trapper_name + "'s trap!")
			await _show_notification("🪤 %s triggered %s's trap!" % [player.player_name, trapper_name])
			trapped_spaces.erase(landing_pos)
			GameManager.players[trapper_idx].active_trap_space = -1
			if not player.items.is_empty():
				var lost_item: String = player.items[randi() % player.items.size()]
				player.items.erase(lost_item)
				await _show_notification("Lost %s to the trap!" % lost_item.replace("_"," ").capitalize())
			elif not player.caught_pokemon.is_empty():
				var trap_victim = player.caught_pokemon[0]
				trap_victim["current_hp"] = max(0, trap_victim.get("current_hp", trap_victim["hp"]) - 20)
				await _show_notification("No items! %s took 20 trap damage!" % trap_victim["name"])
			player_panel.refresh(GameManager.players, player_index)

	# ── Landing collision: same space = AUTO battle ───────────────────────────
	for other_idx in range(GameManager.players.size()):
		if other_idx == player_index:
			continue
		if GameManager.players[other_idx].board_position == player.board_position:
			# No trade/battle while inside the Elite Four ring
			var land_sp: BoardSpace.SpaceType = space_nodes[player.board_position].space_type
			if land_sp == BoardSpace.SpaceType.ELITE_FOUR or land_sp == BoardSpace.SpaceType.E4_ITEM:
				continue
			if _battle_done_this_turn:
				break  # already battled this turn — skip auto-battle
			var other = GameManager.players[other_idx]
			_log_event(player.player_name, "landed on " + other.player_name + "! Auto-battle!")
			await _show_notification("⚔  %s landed on %s — AUTO-BATTLE!" % [player.player_name, other.player_name])
			_battle_done_this_turn = true
			var ta = _player_team(player)
			var tb = _player_team(other)
			await battle_popup.show_battle(player.player_name, ta,
				other.player_name, tb, "PVP", player_index, other_idx, -1, -1, _is_cur_cpu())
			return false

	return true

# ─── Wild encounter helpers ───────────────────────────────────────────────────
func _show_wild_choice(pokemon: Dictionary) -> String:
	if _is_cur_cpu():
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		var cpu_choice: String = _cpu_wild_choice(GameManager.current_player_index, pokemon)
		var player_name: String = GameManager.players[GameManager.current_player_index].player_name
		if cpu_choice == "fight":
			await _show_notification("⚔ %s chose to FIGHT %s!" % [player_name, pokemon.get("name","?")])
		else:
			await _show_notification("🎣 %s threw a Poké Ball at %s!" % [player_name, pokemon.get("name","?")])
		return cpu_choice
	_wild_panel_label.text = "A wild %s appeared!" % pokemon["name"]
	_wild_panel_info.text = "Type: %s  |  HP: %d  |  ATK: %d" % [
		pokemon.get("type","?"), pokemon["hp"], pokemon["attack"]]
	wild_choice_panel.show()
	var choice: String = await _wild_choice_done
	wild_choice_panel.hide()
	return choice

func _handle_wild_fight(player_index: int, pokemon: Dictionary) -> void:
	_pending_wild_pokemon = pokemon
	var player = GameManager.players[player_index]
	var wild_team: Array = _make_team([pokemon])
	var player_team: Array = _player_team(player)
	await battle_popup.show_battle(player.player_name, player_team,
		"Wild " + pokemon["name"], wild_team, "WILD_FIGHT", player_index, -1, -1, -1, _is_cur_cpu())

# ─── End turn helper ──────────────────────────────────────────────────────────
func _do_end_turn() -> void:
	if _is_cur_cpu():
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		GameManager.next_turn()
		return
	# Human: offer trap planting if they have a trap item
	var cur_player = GameManager.players[GameManager.current_player_index]
	var prev_space: int = cur_player.came_from_node
	var has_trap: bool = "trap" in cur_player.items
	var can_trap: bool = has_trap and (
		prev_space >= 0 and
		prev_space != cur_player.board_position and
		prev_space not in trapped_spaces and
		cur_player.board_position not in trapped_spaces)
	if can_trap:
		var do_trap: bool = await _show_yes_no("🪤 Use a Trap item on your previous space?")
		if do_trap:
			cur_player.items.erase("trap")   # consume the item
			# Remove old trap this player already had planted
			if cur_player.active_trap_space >= 0:
				trapped_spaces.erase(cur_player.active_trap_space)
			cur_player.active_trap_space = prev_space
			trapped_spaces[prev_space] = GameManager.current_player_index
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _show_notification("🪤 Trap planted! (Trap item used)")
	end_turn_button.show()
	await end_turn_button.pressed
	end_turn_button.hide()
	GameManager.next_turn()

# ─── Space events ─────────────────────────────────────────────────────────────
func _trigger_space(player_index: int) -> void:
	var player = GameManager.players[player_index]
	var space: BoardSpace = space_nodes[player.board_position]

	match space.space_type:
		# ── Rest / plain start ──────────────────────────────────────────────
		BoardSpace.SpaceType.REST, BoardSpace.SpaceType.START:
			# Revive 1 fainted Pokemon if the player has one
			var healed_name: String = ""
			for pkmn in player.caught_pokemon:
				if pkmn.get("current_hp", pkmn.get("hp", 1)) <= 0:
					pkmn["current_hp"] = pkmn.get("hp", 1)
					healed_name = pkmn["name"]
					break
			if healed_name != "":
				_log_event(player.player_name, "rested — %s recovered!" % healed_name)
				await _show_notification("Rest! %s recovered from faint!" % healed_name)
			else:
				_log_event(player.player_name, "rested.")
				await _show_notification("Nothing happened. Rest up!")
			player_panel.refresh(GameManager.players, player_index)
			await _do_end_turn()

		# ── Pallet Town (start city) ────────────────────────────────────────
		BoardSpace.SpaceType.START_CITY:
			player.last_city_position = player.board_position
			_log_event(player.player_name, "is at Pallet Town.")
			GameManager.heal_player_pokemon(player_index)
			var free_item: String = PokemonData.get_random_item()
			player.items.append(free_item)
			await _show_notification("🏠 Pallet Town! Found a %s!" % free_item.replace("_"," ").capitalize())
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			# 3+ badge bonus: offer fly to Elite Four
			if player.badges >= GameManager.BADGES_NEEDED:
				var fly_e4: bool = await _show_yes_no(
					"✈  %d badges! Fly to the Elite Four Gate?\n(Team will be fully healed on arrival!)" % player.badges)
				if fly_e4:
					player.board_position = E4_START
					tokens[player_index].teleport_to(space_positions[E4_START])
					player_panel.refresh(GameManager.players, GameManager.current_player_index)
					await _show_notification("✈ Flying to the Elite Four!")
					await _trigger_space(player_index)
					return
			await _do_end_turn()

		# ── Regular city (optional gym + heal) ──────────────────────────────
		BoardSpace.SpaceType.CITY:
			player.last_city_position = player.board_position
			GameManager.heal_player_pokemon(player_index)
			player_panel.refresh(GameManager.players, player_index)
			var city_n: String = CITY_NAMES.get(player.board_position, "City")
			# Lavender Town — gym first, then E4 gateway option
			if player.board_position == LAVENDER_POS:
				player_panel.refresh(GameManager.players, player_index)
				# Morty's gym is the last entry in GYM_LEADERS
				var morty_idx: int = PokemonData.GYM_LEADERS.size() - 1
				if morty_idx not in player.defeated_gyms:
					var fight_morty: bool
					if GameManager.turn_count >= 20:
						fight_morty = await _show_yes_no("⚡ Fast Mode! Lavender Tower — face Morty?")
					else:
						fight_morty = await _show_yes_no("🏚 Lavender Tower! Challenge Morty's Ghost Gym?")
					if fight_morty:
						await _trigger_gym_at_index(player_index, morty_idx)
						return
				var go_e4: bool = await _show_yes_no("🏛 Lavender Town! Proceed to the Elite Four ring?")
				if go_e4:
					# Land on a random E4 item space — fight happens next turn
					# when the player rolls and lands on an ELITE_FOUR space.
					var e4_item_spots: Array = []
					for _ei in range(E4_START, E4_START + E4_SIZE):
						if _ei < space_nodes.size() and space_nodes[_ei].space_type == BoardSpace.SpaceType.E4_ITEM:
							e4_item_spots.append(_ei)
					var e4_dest: int = e4_item_spots[randi() % e4_item_spots.size()] if not e4_item_spots.is_empty() else E4_GATE
					player.board_position = e4_dest
					tokens[player_index].teleport_to(space_positions[e4_dest])
					player_panel.refresh(GameManager.players, player_index)
					await _show_notification("⚡ %s entered the Elite Four Zone! Grab an item — roll next turn to fight!" % player.player_name)
					await _trigger_space(player_index)
					return
				else:
					await _show_notification("You stay in Lavender Town to rest.")
					await _do_end_turn()
					return
			var fight_gym: bool
			if GameManager.turn_count >= 20:
				# Fast mode: auto-prompt gym on city landing
				fight_gym = await _show_yes_no("⚡ Fast Mode! %s — challenge the Gym Leader?" % city_n)
			else:
				fight_gym = await _show_yes_no("🏙 %s! Challenge the Gym Leader?" % city_n)
			if fight_gym:
				await _trigger_gym(player_index)
				# _on_battle_result handles end turn and fly offer
			else:
				await _do_end_turn()

		# ── Cerulean City (junction + optional gym + heal + faint respawn) ──
		BoardSpace.SpaceType.CERULEAN_CITY:
			player.last_city_position = player.board_position
			player.has_passed_cerulean = true
			GameManager.heal_player_pokemon(player_index)
			player_panel.refresh(GameManager.players, player_index)
			var fight_cer: bool = await _show_yes_no("🏙 Cerulean City! Challenge the Gym Leader?")
			if fight_cer:
				await _trigger_gym(player_index)
				# _on_battle_result handles end turn and fly offer
			else:
				await _do_end_turn()

		# ── Red spaces — strong encounters (stage 2 + high-attack stage 1/0) ─
		BoardSpace.SpaceType.POKEMON_BASIC:
			if player.repel_active:
				player.repel_active = false
				await _show_notification("Repel kept wild Pokemon away!")
				await _do_end_turn()
				return
			var pkm_b: Dictionary
			if player.lure_active:
				player.lure_active = false
				pkm_b = PokemonData.get_random_legendary()
				await _show_notification("⚡ Lure! A legendary Pokemon appears!")
			else:
				pkm_b = PokemonData.get_random_strong_encounter()
				await _show_notification("⚠ A powerful wild Pokemon blocks the path!")
			var c_b: String = await _show_wild_choice(pkm_b)
			if c_b == "fight":
				await _handle_wild_fight(player_index, pkm_b)
			else:
				await catch_popup.show_catch(player_index, pkm_b)

		# ── Green spaces — good-stat basics (stage 0, decent attack) ─────────
		BoardSpace.SpaceType.POKEMON_STAGE1:
			if player.repel_active:
				player.repel_active = false
				await _show_notification("Repel kept wild Pokemon away!")
				await _do_end_turn()
				return
			var pkm_s1: Dictionary
			if player.lure_active:
				player.lure_active = false
				pkm_s1 = PokemonData.get_random_stage1_pokemon()
				await _show_notification("Lure! A Stage 1 Pokemon appears!")
			else:
				pkm_s1 = PokemonData.get_random_good_basic()
			var c_s1: String = await _show_wild_choice(pkm_s1)
			if c_s1 == "fight":
				await _handle_wild_fight(player_index, pkm_s1)
			else:
				await catch_popup.show_catch(player_index, pkm_s1)

		# ── Blue spaces — stage 2 Pokemon ─────────────────────────────────────
		BoardSpace.SpaceType.POKEMON_STAGE2:
			if player.repel_active:
				player.repel_active = false
				await _show_notification("Repel kept wild Pokemon away!")
				await _do_end_turn()
				return
			var pkm_s2: Dictionary
			if player.lure_active:
				player.lure_active = false
				pkm_s2 = PokemonData.get_random_strong_wild_pokemon()
				await _show_notification("Lure! A strong Pokemon appears!")
			else:
				pkm_s2 = PokemonData.get_random_stage2_pokemon()
			var c_s2: String = await _show_wild_choice(pkm_s2)
			if c_s2 == "fight":
				await _handle_wild_fight(player_index, pkm_s2)
			else:
				await catch_popup.show_catch(player_index, pkm_s2)

		# ── Pink spaces — weak evolving basics (low-stat stage 0 with evolutions)
		BoardSpace.SpaceType.POKEMON_STRONG:
			if player.repel_active:
				player.repel_active = false
				await _show_notification("Repel kept wild Pokemon away!")
				await _do_end_turn()
				return
			var pkm_str: Dictionary
			if player.lure_active:
				player.lure_active = false
				pkm_str = PokemonData.get_random_good_basic()
				await _show_notification("Lure! A strong basic Pokemon appears!")
			else:
				pkm_str = PokemonData.get_random_weak_evolving_basic()
			var c_str: String = await _show_wild_choice(pkm_str)
			if c_str == "fight":
				await _handle_wild_fight(player_index, pkm_str)
			else:
				await catch_popup.show_catch(player_index, pkm_str)

		# ── Legacy generic Pokemon space ──────────────────────────────────────
		BoardSpace.SpaceType.POKEMON:
			if player.repel_active:
				player.repel_active = false
				await _show_notification("Repel kept wild Pokemon away!")
				await _do_end_turn()
				return
			var pokemon: Dictionary
			if player.lure_active:
				player.lure_active = false
				pokemon = PokemonData.get_random_strong_pokemon()
				await _show_notification("Lure attracted a strong Pokemon!")
			else:
				pokemon = PokemonData.get_random_pokemon()
			var choice: String = await _show_wild_choice(pokemon)
			if choice == "fight":
				await _handle_wild_fight(player_index, pokemon)
			else:
				await catch_popup.show_catch(player_index, pokemon)

		# ── Item space ────────────────────────────────────────────────────────
		BoardSpace.SpaceType.ITEM:
			var item: String = PokemonData.get_random_item()
			player.items.append(item)
			_log_event(player.player_name, "found " + item.replace("_"," ").capitalize())
			await _show_notification("%s found a %s!" % [player.player_name, item.replace("_"," ").capitalize()])
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		# ── Event space ───────────────────────────────────────────────────────
		BoardSpace.SpaceType.EVENT:
			await _trigger_event(player_index)

		# ── Legacy gym space ──────────────────────────────────────────────────
		BoardSpace.SpaceType.GYM:
			await _trigger_gym(player_index)

		# ── Legacy battle space ───────────────────────────────────────────────
		BoardSpace.SpaceType.BATTLE:
			var team_a_check = _player_team(player)
			if team_a_check.is_empty():
				_log_event(player.player_name, "no Pokemon available — forfeit PVP!")
				await _show_notification("%s has no healthy Pokemon — forfeit!" % player.player_name)
				await _do_end_turn()
			else:
				var target_idx: int = (player_index + 1) % GameManager.players.size()
				var target = GameManager.players[target_idx]
				var team_b = _player_team(target)
				await battle_popup.show_battle(player.player_name, team_a_check,
					target.player_name, team_b, "PVP", player_index, target_idx, -1, -1, _is_cur_cpu())

		# ── Pokemon Center ────────────────────────────────────────────────────
		BoardSpace.SpaceType.POKE_CENTER:
			GameManager.heal_player_pokemon(player_index)
			await _show_notification("%s's Pokemon are fully healed!" % player.player_name)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		# ── Elite Four member ─────────────────────────────────────────────────
		BoardSpace.SpaceType.ELITE_FOUR:
			# Heal once when first entering at E4_START (entry point)
			if player.board_position == E4_START:
				GameManager.heal_player_pokemon(player_index)
				player_panel.refresh(GameManager.players, player_index)
				await _show_notification("⚡ Elite Four Entrance! Team fully healed!")
			await _trigger_e4_battle(player_index)

		# ── E4 item reward ────────────────────────────────────────────────────
		BoardSpace.SpaceType.E4_ITEM:
			var e4_i1: String = PokemonData.get_random_item()
			var e4_i2: String = PokemonData.get_random_item()
			player.items.append(e4_i1)
			player.items.append(e4_i2)
			_log_event(player.player_name, "E4 item reward: %s + %s" % [e4_i1, e4_i2])
			await _show_notification("⚡ E4 Zone: Found %s and %s!" % [
				e4_i1.replace("_"," ").capitalize(), e4_i2.replace("_"," ").capitalize()])
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

# ─── Gym handlers ─────────────────────────────────────────────────────────────
func _trigger_gym(player_index: int) -> void:
	var player = GameManager.players[player_index]
	var available: Array = []
	for i in range(PokemonData.GYM_LEADERS.size()):
		if i not in player.defeated_gyms:
			available.append(i)
	if available.is_empty():
		await _show_notification("You've defeated all gym leaders!")
		await _do_end_turn()
		return
	var gym_idx: int = available[randi() % available.size()]
	await _trigger_gym_at_index(player_index, gym_idx)

func _trigger_gym_at_index(player_index: int, gym_idx: int) -> void:
	var player = GameManager.players[player_index]
	var gym = PokemonData.GYM_LEADERS[gym_idx]
	var team_a = _player_team(player)
	var team_b = _make_team(gym["team"])
	await battle_popup.show_battle(player.player_name, team_a, gym["trainer"], team_b,
		"GYM", player_index, -1, -1, gym_idx, _is_cur_cpu())

# ─── Event card handler ───────────────────────────────────────────────────────
func _trigger_event(player_index: int) -> void:
	var player = GameManager.players[player_index]
	# Smoke Ball skips event entirely
	if player.smoke_ball_active:
		player.smoke_ball_active = false
		await _show_notification("Smoke Ball used — Event skipped!")
		await _do_end_turn()
		return
	# 20% chance to trigger a gym challenge when player has 1+ badge
	if player.badges >= 1 and randf() < 0.20:
		await _show_notification("⚔ A Gym Leader is spotted nearby!")
		await _trigger_gym(player_index)
		return
	var event: Dictionary = GameManager.draw_event_card(player)

	match event["type"]:
		"wild_pokemon":
			await _show_notification("Event: A wild Pokemon appeared!")
			var pokemon: Dictionary = PokemonData.get_random_weak_pokemon()
			await catch_popup.show_catch(player_index, pokemon)

		"trainer_battle":
			var npc = PokemonData.get_random_npc_trainer()
			await _show_notification("Event: Trainer %s wants to battle!" % npc["trainer"])
			var team_a = _player_team(player)
			var team_b = _make_team(npc["team"])
			await battle_popup.show_battle(player.player_name, team_a, npc["trainer"], team_b,
				"EVENT_NPC", player_index, -1, -1, -1, _is_cur_cpu())

		"gym_leader_event":
			if player.badges < 1:
				# No badges yet — reroll into a regular trainer battle instead
				await _show_notification("Event: A strong trainer wants to battle!")
				var npc = PokemonData.get_random_npc_trainer()
				var team_a2 = _player_team(player)
				var team_b2 = _make_team(npc["team"])
				await battle_popup.show_battle(player.player_name, team_a2, npc["trainer"], team_b2,
					"EVENT_NPC", player_index, -1, -1, -1, _is_cur_cpu())
			else:
				var team_total: int = player.caught_pokemon.size() + player.pc_pokemon.size()
				if team_total > 3:
					_pending_extra_gym = true
					await _show_notification("Event: Your large team draws TWO Gym Leader challenges!")
				else:
					await _show_notification("Event: A Gym Leader challenges you!")
				await _trigger_gym(player_index)
			return

		"free_pokemon":
			var pokemon: Dictionary = PokemonData.get_random_weak_pokemon()
			var was_full_fp: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
			GameManager.add_pokemon_to_player(player_index, pokemon)
			var dest_fp: String = "PC" if was_full_fp else "Team"
			await _show_notification("Event: Found %s!  →  %s" % [pokemon["name"], dest_fp])
			_award_points(player_index, 1, "free Pokemon")
			if await _check_points_win(player_index):
				return
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"find_item":
			var item: String = PokemonData.get_random_item()
			player.items.append(item)
			_log_event(player.player_name, "found " + item.replace("_"," ").capitalize() + " (event)")
			await _show_notification("Event: Found a %s!" % item.replace("_"," ").capitalize())
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"lose_item":
			if player.items.is_empty():
				await _show_notification("Event: No items to lose!")
			else:
				var lost: String = player.items[randi() % player.items.size()]
				player.items.erase(lost)
				await _show_notification("Event: Lost your %s!" % lost.replace("_"," ").capitalize())
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"heal":
			GameManager.heal_player_pokemon(player_index)
			await _show_notification("Event: Pokemon Center! All Pokemon healed!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"rare_candy":
			player.items.append("rare_candy")
			await _show_notification("Event: Found a Rare Candy!")
			await _do_end_turn()

		"move_forward":
			var steps: int = randi_range(1, 5)
			await _show_notification("Event: Move forward %d spaces!" % steps)
			await _move_token(player_index, steps)
			await _trigger_space(player_index)
			return

		"move_back":
			var steps: int = randi_range(1, 5)
			await _show_notification("Event: Move back %d spaces!" % steps)
			for _i in range(steps):
				var back: int = player.came_from_node
				if back >= 0 and back < space_positions.size():
					player.came_from_node = player.board_position
					player.board_position = back
					await tokens[player_index].move_to(space_positions[back])
			await _do_end_turn()

		"pokemon_faint":
			if not player.caught_pokemon.is_empty():
				var first = player.caught_pokemon[0]
				first["current_hp"] = 0
				await _show_notification("Event: %s fainted!" % first["name"])
			else:
				await _show_notification("Event: No Pokemon to affect.")
			await _do_end_turn()

		"star_boost":
			if not player.caught_pokemon.is_empty():
				player.caught_pokemon[0] = GameManager.award_battle_star(player.caught_pokemon[0])
				var p = player.caught_pokemon[0]
				await _show_notification("Event: %s gained a star! ★%d" % [p["name"], p.get("stars", 0)])
			else:
				await _show_notification("Event: No Pokemon for star boost.")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"steal_item":
			var victims: Array = []
			for i in range(GameManager.players.size()):
				if i != player_index and not GameManager.players[i].items.is_empty():
					victims.append(i)
			if victims.is_empty():
				await _show_notification("Event: No items to steal!")
			else:
				var victim_idx: int = victims[randi() % victims.size()]
				var victim = GameManager.players[victim_idx]
				var stolen: String = victim.items[randi() % victim.items.size()]
				victim.items.erase(stolen)
				player.items.append(stolen)
				await _show_notification("Event: Stole %s from %s!" % [
					stolen.replace("_"," ").capitalize(), victim.player_name])
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"swap_positions":
			var others: Array = []
			for i in range(GameManager.players.size()):
				if i != player_index:
					others.append(i)
			var swap_idx: int = others[randi() % others.size()]
			var other = GameManager.players[swap_idx]
			var my_pos: int = player.board_position
			var their_pos: int = other.board_position
			player.board_position = their_pos
			other.board_position = my_pos
			tokens[player_index].teleport_to(space_positions[their_pos])
			tokens[swap_idx].teleport_to(space_positions[my_pos])
			await _show_notification("Event: Swapped positions with %s!" % other.player_name)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"double_item":
			var i1: String = PokemonData.get_random_item()
			var i2: String = PokemonData.get_random_item()
			player.items.append(i1)
			player.items.append(i2)
			_log_event(player.player_name, "found " + i1.replace("_"," ").capitalize() + " + " + i2.replace("_"," ").capitalize())
			await _show_notification("Event: Found %s and %s!" % [
				i1.replace("_"," ").capitalize(), i2.replace("_"," ").capitalize()])
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"poison_trap":
			if not player.caught_pokemon.is_empty():
				var lead = player.caught_pokemon[0]
				var dmg: int = 15
				lead["current_hp"] = max(0, lead.get("current_hp", lead["hp"]) - dmg)
				if lead["current_hp"] <= 0:
					await _show_notification("Event: %s was poisoned and fainted!" % lead["name"])
				else:
					await _show_notification("Event: %s took %d poison damage! (%d HP left)" % [
						lead["name"], dmg, lead["current_hp"]])
			else:
				await _show_notification("Event: Poison trap! No Pokemon to affect.")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"badge_reward":
			if player.badges >= 2:
				var bonus: String = PokemonData.get_random_item()
				player.items.append(bonus)
				await _show_notification("Event: Badge power! Received %s!" % bonus.replace("_"," ").capitalize())
			else:
				player.items.append("pokeball")
				await _show_notification("Event: Earn 2 badges for better rewards! Got a Poke Ball.")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"legendary_encounter":
			if player.badges < GameManager.BADGES_NEEDED:
				await _show_notification("Event: A legendary stirs... but it fled! (Need %d badges)" % GameManager.BADGES_NEEDED)
				await _do_end_turn()
			else:
				var legendary: Dictionary = PokemonData.get_random_legendary()
				_log_event(player.player_name, "legendary " + legendary["name"] + " appeared!")
				await _show_notification("Event: A legendary %s appeared!" % legendary["name"])
				var choice: String = await _show_wild_choice(legendary)
				if choice == "fight":
					await _handle_wild_fight(player_index, legendary)
				else:
					await catch_popup.show_catch(player_index, legendary)

		"fly_anywhere":
			_log_event(player.player_name, "got Fly event — choose any city!")
			await _show_notification("Event: Fly! Choose any city to warp to, then roll again!")
			var fa_dest: int = await _show_fly_picker(player_index)
			if fa_dest >= 0:
				player.board_position = fa_dest
				tokens[player_index].teleport_to(space_positions[fa_dest])
				var fa_name: String = CITY_NAMES.get(fa_dest, "that city") if fa_dest < E4_START else "the Elite Four ★"
				_log_event(player.player_name, "flew to " + fa_name + " — bonus roll!")
				player_panel.refresh(GameManager.players, GameManager.current_player_index)
				var bonus_steps: int = randi_range(1, 6)
				await _show_notification("✈ Flew to %s! Bonus roll: %d!" % [fa_name, bonus_steps])
				await get_tree().create_timer(0.5).timeout
				var needs_trig: bool = await _move_token(player_index, bonus_steps)
				if needs_trig:
					await _trigger_space(player_index)
				return
			else:
				await _do_end_turn()

		"all_heal":
			GameManager.heal_player_pokemon(player_index)
			_log_event(player.player_name, "team fully healed by event!")
			await _show_notification("Event: Full Restore! Entire team healed!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"poke_center_event":
			if not player.caught_pokemon.is_empty():
				var lead = player.caught_pokemon[0]
				lead["current_hp"] = lead.get("hp", 10)
				_log_event(player.player_name, lead["name"] + " healed at Poke Center event.")
				await _show_notification("Event: %s was fully healed!" % lead["name"])
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"give_ball":
			var balls: Array = ["pokeball","great_ball","ultra_ball"]
			var ball: String = balls[randi() % balls.size()]
			player.items.append(ball)
			_log_event(player.player_name, "received " + ball.replace("_"," ").capitalize() + " from event.")
			await _show_notification("Event: Received a %s!" % ball.replace("_"," ").capitalize())
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"lose_pokemon_hp":
			if not player.caught_pokemon.is_empty():
				var target_p = player.caught_pokemon[randi() % player.caught_pokemon.size()]
				var dmg: int = 20
				target_p["current_hp"] = max(0, target_p.get("current_hp", target_p["hp"]) - dmg)
				_log_event(player.player_name, target_p["name"] + " took 20 damage from event!")
				if target_p["current_hp"] <= 0:
					await _show_notification("Event: %s fainted from the attack!" % target_p["name"])
				else:
					await _show_notification("Event: %s lost 20 HP! (%d left)" % [target_p["name"], target_p["current_hp"]])
			else:
				await _show_notification("Event: No Pokemon to damage!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"thief":
			var candidates: Array = []
			for i in range(GameManager.players.size()):
				if i == player_index:
					continue
				var op = GameManager.players[i]
				for pkmn in op.caught_pokemon:
					if not PokemonData.is_legendary(pkmn.get("id", 0)):
						candidates.append({"player_idx": i, "pokemon": pkmn})
			if candidates.is_empty():
				await _show_notification("Event: Nothing to steal!")
			else:
				var pick = candidates[randi() % candidates.size()]
				var victim = GameManager.players[pick["player_idx"]]
				var stolen_p: Dictionary = pick["pokemon"]
				victim.caught_pokemon.erase(stolen_p)
				GameManager.add_pokemon_to_player(player_index, stolen_p)
				_log_event(player.player_name, "stole " + stolen_p["name"] + " from " + victim.player_name + "!")
				await _show_notification("Event: Stole %s from %s!" % [stolen_p["name"], victim.player_name])
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"heal_at_city":
			var dest_hc: int = _find_nearest_city(player_index)
			player.board_position = dest_hc
			tokens[player_index].teleport_to(space_positions[dest_hc])
			player.last_city_position = dest_hc
			GameManager.heal_player_pokemon(player_index)
			_log_event(player.player_name, "healed and warped to City (space %d)!" % dest_hc)
			await _show_notification("Event: Team healed and warped to a City!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"teleport_city":
			var city_list: Array = []
			for ci in range(mini(E4_START, space_nodes.size())):
				var csp = space_nodes[ci]
				if _is_city(csp.space_type):
					city_list.append(ci)
			if not city_list.is_empty():
				var dest_tc: int = city_list[randi() % city_list.size()]
				player.board_position = dest_tc
				tokens[player_index].teleport_to(space_positions[dest_tc])
				player.last_city_position = dest_tc
				_log_event(player.player_name, "teleported to City (space %d)!" % dest_tc)
				await _show_notification("Event: Teleported to a City!")
			else:
				await _show_notification("Event: No cities found!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"pokemon_swarm":
			await _show_notification("Event: POKEMON SWARM! 3 Pokemon appeared!")
			var caught_sw: int = 0
			for sw_i in range(3):
				var sw_p: Dictionary = PokemonData.get_random_pokemon()
				var sw_caught: bool = GameManager.attempt_catch(sw_p, "pokeball", player_index)
				if sw_caught:
					var was_full_sw: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
					GameManager.add_pokemon_to_player(player_index, sw_p)
					var dest_sw: String = "PC" if was_full_sw else "Team"
					caught_sw += 1
					_award_points(player_index, 1, "swarm catch")
					_log_event(player.player_name, "swarm caught " + sw_p["name"] + " → " + dest_sw)
					await _show_notification("Swarm #%d: Caught %s!  →  %s" % [sw_i + 1, sw_p["name"], dest_sw])
				else:
					await _show_notification("Swarm #%d: %s escaped!" % [sw_i + 1, sw_p["name"]])
			await _show_notification("Swarm over! Caught %d Pokemon!" % caught_sw)
			if await _check_points_win(player_index):
				return
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"rare_pokemon_event":
			var rare_p: Dictionary = PokemonData.get_random_strong_pokemon()
			_pending_wild_pokemon = rare_p
			await _show_notification("Event: A rare %s appeared!" % rare_p["name"])
			var rare_choice: String = await _show_wild_choice(rare_p)
			if rare_choice == "fight":
				await _handle_wild_fight(player_index, rare_p)
			else:
				await catch_popup.show_catch(player_index, rare_p)

		"safari_event":
			player.items.append("great_ball")
			player.items.append("great_ball")
			_log_event(player.player_name, "safari event — got 2 Great Balls")
			var saf_p: Dictionary = PokemonData.get_random_pokemon()
			_pending_wild_pokemon = saf_p
			await _show_notification("Event: Safari Zone! Got 2 Great Balls! A %s appeared!" % saf_p["name"])
			await catch_popup.show_catch(player_index, saf_p)

		# ── Specific gym leader challenge events ──────────────────────────────
		"gym_brock", "gym_misty", "gym_surge", "gym_erika",\
		"gym_koga",  "gym_sabrina", "gym_blaine", "gym_giovanni", "gym_morty":
			var _gym_map: Dictionary = {
				"gym_brock": 0, "gym_misty": 1, "gym_surge": 2, "gym_erika": 3,
				"gym_koga":  4, "gym_sabrina": 5, "gym_blaine": 6, "gym_giovanni": 7,
				"gym_morty": 8
			}
			var specific_gi: int = _gym_map.get(event["type"], 0)
			var specific_trainer: String = PokemonData.GYM_LEADERS[specific_gi]["trainer"]
			_log_event(player.player_name, "event — %s challenge!" % specific_trainer)
			await _show_notification("Event: %s challenges you to a Gym battle!" % specific_trainer)
			await _trigger_gym_at_index(player_index, specific_gi)
			return

		# ── Team Rocket encounter ──────────────────────────────────────────────
		"team_rocket":
			var rocket: Dictionary = {"trainer":"Rocket Grunt","team":[]}
			for npc in PokemonData.NPC_TRAINERS:
				if npc["trainer"] == "Rocket Grunt":
					rocket = npc.duplicate(true)
					break
			_log_event(player.player_name, "Team Rocket appeared!")
			await _show_notification("🚀 Team Rocket Grunt blocks your way!")
			var tr_team_a = _player_team(player)
			var tr_team_b = _make_team(rocket["team"])
			await battle_popup.show_battle(player.player_name, tr_team_a,
				rocket["trainer"], tr_team_b, "TEAM_ROCKET", player_index, -1, -1, -1, _is_cur_cpu())
			return

		# ── Forced wild fight events (fight first, then offer catch) ──────────
		"wild_fight_basic":
			var wf_b: Dictionary = PokemonData.get_random_basic_pokemon()
			_pending_wild_pokemon = wf_b
			_log_event(player.player_name, "forced fight with wild " + wf_b["name"] + "!")
			await _show_notification("Event: Wild %s attacks! You must fight!" % wf_b["name"])
			await _handle_wild_fight(player_index, wf_b)
			return

		"wild_fight_stage1":
			var wf_s1: Dictionary = PokemonData.get_random_stage1_pokemon()
			_pending_wild_pokemon = wf_s1
			_log_event(player.player_name, "forced fight with wild " + wf_s1["name"] + "!")
			await _show_notification("Event: Wild %s attacks! You must fight!" % wf_s1["name"])
			await _handle_wild_fight(player_index, wf_s1)
			return

		"wild_fight_stage2":
			var wf_s2: Dictionary = PokemonData.get_random_stage2_pokemon()
			_pending_wild_pokemon = wf_s2
			_log_event(player.player_name, "forced fight with wild " + wf_s2["name"] + "!")
			await _show_notification("Event: A powerful wild %s attacks!" % wf_s2["name"])
			await _handle_wild_fight(player_index, wf_s2)
			return

		"wild_fight_strong":
			var wf_str: Dictionary = PokemonData.get_random_strong_encounter()
			_pending_wild_pokemon = wf_str
			_log_event(player.player_name, "forced fight with wild " + wf_str["name"] + "!")
			await _show_notification("Event: A fierce wild %s attacks!" % wf_str["name"])
			await _handle_wild_fight(player_index, wf_str)
			return

		# ── Found a Trap item ─────────────────────────────────────────────────
		"find_trap":
			player.items.append("trap")
			_log_event(player.player_name, "found a Trap item!")
			await _show_notification("🪤 Event: Found a Trap! Plant it at the end of your next turn.")
			await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		# ── Team Rocket raids ALL players ─────────────────────────────────────
		"team_rocket_raid":
			await _show_notification("🚀 TEAM ROCKET RAIDS EVERYONE! All players lose 1 item!")
			for i in range(GameManager.players.size()):
				var victim = GameManager.players[i]
				if not victim.items.is_empty():
					var stolen_rr: String = victim.items[randi() % victim.items.size()]
					victim.items.erase(stolen_rr)
					_log_event(victim.player_name, "Team Rocket stole " + stolen_rr.replace("_"," ").capitalize() + "!")
			player_panel.refresh(GameManager.players, player_index)
			await _do_end_turn()

		# ── Struggling trainer — big reward for the trailing player ───────────
		"struggling_trainer":
			var my_pts: int = player.points
			var any_ahead: bool = false
			for i in range(GameManager.players.size()):
				if i != player_index and GameManager.players[i].points > my_pts:
					any_ahead = true
					break
			if any_ahead:
				var bonus_p: Dictionary = PokemonData.get_random_stage1_pokemon()
				var was_full_st: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
				GameManager.add_pokemon_to_player(player_index, bonus_p)
				player.items.append("ultra_ball")
				_award_points(player_index, 1, "struggling trainer bonus")
				_log_event(player.player_name, "struggling trainer event — Ultra Ball + " + bonus_p["name"])
				await _show_notification("💪 Struggling Trainer! Got Ultra Ball + free %s! (+1 pt)" % bonus_p["name"])
				await _enforce_item_limit(player_index)
				if await _check_points_win(player_index):
					return
			else:
				var fb_ball: String = "pokeball"
				player.items.append(fb_ball)
				await _show_notification("Event: Found a Poke Ball!")
				await _enforce_item_limit(player_index)
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

# ─── Elite Four / Gary handlers ───────────────────────────────────────────────
func _trigger_e4_battle(player_index: int) -> void:
	var player = GameManager.players[player_index]
	var e4_idx: int = player.elite_four_defeated % PokemonData.ELITE_FOUR.size()
	var trainer = PokemonData.ELITE_FOUR[e4_idx]
	_log_event(player.player_name, "faces " + trainer["trainer"] + "!")
	await _show_notification("⚡ You face %s of the Elite Four!" % trainer["trainer"])
	var team_a = _player_team(player)
	var team_b = _make_team(trainer["team"])
	await battle_popup.show_battle(player.player_name, team_a, trainer["trainer"], team_b,
		"E4_MEMBER", player_index, -1, -1, e4_idx, _is_cur_cpu())

func _trigger_gary_fight(player_index: int) -> void:
	var player = GameManager.players[player_index]
	if not player.is_cpu:
		var want_review: bool = await _show_yes_no("👀 Review & rearrange your team before facing Gary?")
		if want_review:
			await pokemon_viewer.show_pokemon(player_index, false)
			player_panel.refresh(GameManager.players, player_index)
	GameManager.heal_player_pokemon(player_index)
	player_panel.refresh(GameManager.players, player_index)
	var badge_count: int = player.badges
	await _show_notification("⚔ Gary Oak — %d badge bonus! His team is ready!" % badge_count)
	var team_a = _player_team(player)
	var gary_team: Array = GameManager.get_scaled_gary_team(badge_count)
	await battle_popup.show_battle(player.player_name, team_a, "Gary Oak", gary_team,
		"GARY", player_index, -1, -1, -1, _is_cur_cpu())

# ─── Battle result ────────────────────────────────────────────────────────────
func _award_stars_from_result(result: Dictionary) -> void:
	var player_index: int = result["player_index"]
	var player = GameManager.players[player_index]
	# Killers always earn a star (win or lose).
	# On a win everyone still alive also earns a star.
	var star_targets: Array = result.get("killers_a", []).duplicate()
	if result["winner"] == "attacker":
		for idx in result.get("alive_a", []):
			if idx not in star_targets:
				star_targets.append(idx)
	for team_idx in star_targets:
		if team_idx >= 0 and team_idx < player.caught_pokemon.size():
			var before_name: String = player.caught_pokemon[team_idx].get("name", "")
			var before_stars: int   = player.caught_pokemon[team_idx].get("stars", 0)
			player.caught_pokemon[team_idx] = GameManager.award_battle_star(player.caught_pokemon[team_idx])
			var after = player.caught_pokemon[team_idx]
			var after_stars: int = after.get("stars", 0)
			if after.get("name","") != before_name:
				_log_event(player.player_name, before_name + " reached ★" + str(after_stars) + " and evolved into " + after.get("name","") + "!")
				await _show_notification("%s evolved into %s!" % [before_name, after.get("name","")])
			elif after.get("_boosted", false) and after_stars > before_stars:
				_log_event(player.player_name, after.get("name","") + " is at max ★" + str(after_stars) + " and got a stat boost!")
				await _show_notification("%s is maxed out — stat boost!" % after.get("name",""))
			elif after_stars > before_stars:
				_log_event(player.player_name, after.get("name","") + " earned a ★ (★" + str(after_stars) + ")")

func _on_battle_result(result: Dictionary) -> void:
	var player_index: int = result["player_index"]
	var player = GameManager.players[player_index]

	await _award_stars_from_result(result)
	_write_back_hp(player, result.get("_team_a_ref", []))

	match result["battle_type"]:
		"GYM", "EVENT_GYM":
			if result["winner"] == "attacker":
				var gidx: int = result["gym_index"]
				if gidx >= 0 and gidx not in player.defeated_gyms:
					player.defeated_gyms.append(gidx)
					if player.badges < GameManager.MAX_BADGES:
						player.badges += 1
						_award_points(player_index, 2, "badge")
						var badge: String = PokemonData.GYM_LEADERS[gidx]["badge"]
						_log_event(player.player_name, "won the " + badge + "! Badges: %d/%d" % [player.badges, GameManager.MAX_BADGES])
						await _show_notification("🏅 Won the %s!  Badges: %d/%d  (+2 pts)" % [badge, player.badges, GameManager.MAX_BADGES])
						if await _check_points_win(player_index):
							return
						if player.badges == GameManager.BADGES_NEEDED:
							await _show_notification("3 badges! ✈ You can now fly to the Elite Four!")
						# Badge 4 or 5: bonus items + gym leader's best Pokemon
						if player.badges > GameManager.BADGES_NEEDED:
							await _award_post_badge_bonus(player_index, gidx)
						# Badge 5 (MAX): legendary encounter!
						if player.badges == GameManager.MAX_BADGES:
							_pending_extra_gym = false
							player_panel.refresh(GameManager.players, GameManager.current_player_index)
							var leg: Dictionary = PokemonData.get_random_legendary()
							_pending_wild_pokemon = leg
							await _show_notification("✨ MAX BADGES! A legendary %s appeared!" % leg["name"])
							var leg_choice: String = await _show_wild_choice(leg)
							if leg_choice == "fight":
								await _handle_wild_fight(player_index, leg)
							else:
								await catch_popup.show_catch(player_index, leg)
							return
					else:
						await _show_notification("💪 Max badges! Bonus rewards for defeating %s!" % PokemonData.GYM_LEADERS[gidx]["trainer"])
						await _award_post_badge_bonus(player_index, gidx)
				# Extra gym battle when _pending_extra_gym is set
				if _pending_extra_gym and not _check_all_fainted(player_index):
					_pending_extra_gym = false
					player_panel.refresh(GameManager.players, GameManager.current_player_index)
					await _show_notification("Bonus! Another Gym Leader appears!")
					await _trigger_gym(player_index)
					return
			else:
				_log_event(player.player_name, "lost the gym battle!")
				await _show_notification("Lost the gym battle!")
			_pending_extra_gym = false
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			if _check_all_fainted(player_index):
				await _show_notification("All Pokemon fainted! Warped to %s!" % _faint_dest_name(player_index))
				_send_to_cerulean(player_index)
				player_panel.refresh(GameManager.players, GameManager.current_player_index)
			else:
				# At a city: offer fly after gym if player has enough badges
				var cur_gym_sp = space_nodes[player.board_position]
				var at_gym_city: bool = cur_gym_sp.space_type == BoardSpace.SpaceType.CITY or \
					cur_gym_sp.space_type == BoardSpace.SpaceType.CERULEAN_CITY
				if at_gym_city and player.badges >= GameManager.BADGES_NEEDED:
					var want_fly: bool = await _show_yes_no(
						"✈ %d badges! Fly from %s?" % [player.badges, CITY_NAMES.get(player.board_position, "this city")])
					if want_fly:
						var dest_g: int = await _show_fly_picker(player_index)
						if dest_g >= 0:
							player.board_position = dest_g
							tokens[player_index].teleport_to(space_positions[dest_g])
							var fn_g: String = CITY_NAMES.get(dest_g, "the Elite Four") if dest_g < E4_START else "the Elite Four"
							await _show_notification("✈ %s flew to %s!" % [player.player_name, fn_g])
							await _trigger_space(player_index)
							return
			await _do_end_turn()

		"PVP":
			if result["winner"] == "attacker":
				var tidx: int = result.get("target_index", -1)
				if tidx >= 0:
					_write_back_hp(GameManager.players[tidx], result.get("_team_b_ref", []))
					var target = GameManager.players[tidx]
					var taken: int = 0
					while taken < 2 and target.items.size() > 0:
						var stolen = target.items[randi() % target.items.size()]
						target.items.erase(stolen)
						player.items.append(stolen)
						taken += 1
					if taken > 0:
						_log_event(player.player_name, "won PVP and took %d item(s)!" % taken)
						await _show_notification("%s won and took %d item(s)!" % [player.player_name, taken])
					else:
						await _show_notification("%s won!" % player.player_name)
					# Loser moves back 1 space
					var loser_back: int = target.came_from_node
					if loser_back >= 0 and loser_back < space_positions.size():
						target.came_from_node = target.board_position
						target.board_position = loser_back
						tokens[tidx].teleport_to(space_positions[loser_back])
			else:
				_log_event(player.player_name, "lost PVP battle!")
				await _show_notification("%s lost! Moving back 1 space." % player.player_name)
				var pvp_back: int = player.came_from_node
				if pvp_back >= 0 and pvp_back < space_positions.size():
					player.came_from_node = player.board_position
					player.board_position = pvp_back
					tokens[player_index].teleport_to(space_positions[pvp_back])
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			if _check_all_fainted(player_index):
				await _show_notification("All Pokemon fainted! Warped to %s!" % _faint_dest_name(player_index))
				_send_to_cerulean(player_index)
				player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"EVENT_NPC":
			if result["winner"] == "attacker":
				var bonus: String = PokemonData.get_random_item()
				player.items.append(bonus)
				_log_event(player.player_name, "beat NPC trainer! Won " + bonus.replace("_"," ").capitalize())
				await _show_notification("Won! Prize: %s!" % bonus.replace("_"," ").capitalize())
				await _enforce_item_limit(player_index)
			else:
				_log_event(player.player_name, "lost to NPC trainer!")
				await _show_notification("Lost to the trainer!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			if _check_all_fainted(player_index):
				await _show_notification("All Pokemon fainted! Warped to %s!" % _faint_dest_name(player_index))
				_send_to_cerulean(player_index)
				player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

		"E4_MEMBER":
			if result["winner"] == "attacker":
				var e_idx: int = result.get("gym_index", 0)
				player.elite_four_defeated += 1
				_award_points(player_index, 3, "E4 win")
				var e_name: String = PokemonData.ELITE_FOUR[e_idx % PokemonData.ELITE_FOUR.size()]["trainer"]
				_log_event(player.player_name, "defeated " + e_name + "!")
				await _show_notification("⚡ %s defeated! 1 Elite Four beaten — face Gary!" % e_name)
				player_panel.refresh(GameManager.players, player_index)
				if await _check_points_win(player_index):
					return
				if player.elite_four_defeated >= 1:
					# 1 E4 beaten — team edit prompt then Gary
					await _show_notification("🏆 Elite Four defeated! Prepare for Gary Oak!")
					await _trigger_gary_fight(player_index)
				else:
					# Should not reach here, but keep cycling if so
					await _do_end_turn()
			else:
				_log_event(player.player_name, "lost in Elite Four — warped to %s!" % _faint_dest_name(player_index))
				await _show_notification("Defeated! Warped to %s!" % _faint_dest_name(player_index))
				_send_to_cerulean(player_index)
				player_panel.refresh(GameManager.players, GameManager.current_player_index)
				await _do_end_turn()

		"GARY":
			if result["winner"] == "attacker":
				player.gary_defeated = true
				_award_points(player_index, 5, "Gary defeated")
				_log_event(player.player_name, "defeated Gary Oak! Pokemon Master!")
				win_screen.show_win(player)
				Events.game_won.emit(player_index)
			else:
				_log_event(player.player_name, "lost to Gary — try again next time!")
				await _show_notification("😮 Gary wins! Heal up and battle again when ready!")
				GameManager.heal_player_pokemon(player_index)
				player_panel.refresh(GameManager.players, player_index)
				await _do_end_turn()

		"WILD_FIGHT":
			if result["winner"] == "attacker":
				_log_event(player.player_name, "defeated wild " + _pending_wild_pokemon.get("name","?") + "!")
				await _show_notification("You defeated the wild %s!" % _pending_wild_pokemon.get("name","?"))
				await _offer_catch_after_fight(player_index, _pending_wild_pokemon)
			else:
				_log_event(player.player_name, "lost to wild " + _pending_wild_pokemon.get("name","?") + "!")
				await _show_notification("The wild %s was too strong!" % _pending_wild_pokemon.get("name","Pokemon"))
				if _check_all_fainted(player_index):
					await _show_notification("All Pokemon fainted! Warped to Cerulean City!")
					_send_to_cerulean(player_index)
			player_panel.refresh(GameManager.players, player_index)
			await _do_end_turn()

		"TEAM_ROCKET":
			if result["winner"] == "attacker":
				var rkt_prize: String = PokemonData.get_random_item()
				player.items.append(rkt_prize)
				_log_event(player.player_name, "defeated Team Rocket! Won " + rkt_prize.replace("_"," ").capitalize())
				await _show_notification("🏆 Team Rocket defeated! They dropped a %s!" % rkt_prize.replace("_"," ").capitalize())
				await _enforce_item_limit(player_index)
			else:
				_log_event(player.player_name, "lost to Team Rocket!")
				await _show_notification("😱 Team Rocket wins! They steal one of your Pokemon!")
				# Find a non-fainted Pokemon to steal; fall back to any if all fainted
				var steal_idx: int = -1
				for ri in range(player.caught_pokemon.size()):
					var rp = player.caught_pokemon[ri]
					if rp.get("current_hp", rp.get("hp", 1)) > 0:
						steal_idx = ri
						break
				if steal_idx < 0 and not player.caught_pokemon.is_empty():
					steal_idx = 0
				if steal_idx >= 0 and player.caught_pokemon.size() > 1:
					var stolen_p: Dictionary = player.caught_pokemon[steal_idx]
					player.caught_pokemon.remove_at(steal_idx)
					_log_event(player.player_name, "Team Rocket stole " + stolen_p.get("name","?") + "!")
					await _show_notification("Team Rocket stole %s!" % stolen_p.get("name","?"))
				else:
					await _show_notification("You only have one Pokemon — they couldn't take it!")
			player_panel.refresh(GameManager.players, GameManager.current_player_index)
			if _check_all_fainted(player_index):
				await _show_notification("All Pokemon fainted! Warped to %s!" % _faint_dest_name(player_index))
				_send_to_cerulean(player_index)
				player_panel.refresh(GameManager.players, GameManager.current_player_index)
			await _do_end_turn()

# ─── Catch result ─────────────────────────────────────────────────────────────
func _on_catch_result(success: bool, pokemon: Dictionary, player_index: int) -> void:
	if success:
		var player = GameManager.players[player_index]
		var duplicate_idx: int = _find_pokemon_by_id(player, pokemon.get("id", -1))
		if duplicate_idx >= 1000:
			var pc_idx: int = duplicate_idx - 1000
			player.pc_pokemon[pc_idx] = GameManager.award_battle_star(player.pc_pokemon[pc_idx])
			var p = player.pc_pokemon[pc_idx]
			await _show_notification("Duplicate %s (in PC)! Free ★ (★%d)!" % [pokemon["name"], p.get("stars", 0)])
		elif duplicate_idx >= 0:
			player.caught_pokemon[duplicate_idx] = GameManager.award_battle_star(player.caught_pokemon[duplicate_idx])
			var p = player.caught_pokemon[duplicate_idx]
			await _show_notification("Duplicate %s! Free ★ (★%d)!" % [pokemon["name"], p.get("stars", 0)])
		else:
			var was_full_c: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
			GameManager.add_pokemon_to_player(player_index, pokemon)
			var dest_c: String = "PC" if was_full_c else "Team"
			await _show_notification("Caught %s!  →  %s" % [pokemon["name"], dest_c])
		_award_points(player_index, 1, "catch")
		if await _check_points_win(player_index):
			return
		player_panel.refresh(GameManager.players, GameManager.current_player_index)
	else:
		await _show_notification("%s escaped!" % pokemon["name"])
	await _do_end_turn()

func _find_pokemon_by_id(player, pokemon_id: int) -> int:
	if pokemon_id < 0:
		return -1
	for i in range(player.caught_pokemon.size()):
		if player.caught_pokemon[i].get("id", -1) == pokemon_id:
			return i
	for i in range(player.pc_pokemon.size()):
		if player.pc_pokemon[i].get("id", -1) == pokemon_id:
			return 1000 + i
	return -1

# ─── Helpers ──────────────────────────────────────────────────────────────────
func _is_city(space_type: BoardSpace.SpaceType) -> bool:
	return space_type == BoardSpace.SpaceType.CITY or \
		space_type == BoardSpace.SpaceType.START_CITY or \
		space_type == BoardSpace.SpaceType.CERULEAN_CITY

func _player_team(player) -> Array:
	var team: Array = []
	for i in range(player.caught_pokemon.size()):
		var src: Dictionary = player.caught_pokemon[i]
		if not src.has("current_hp"):
			src["current_hp"] = src["hp"]
		if src["current_hp"] <= 0:
			continue
		var p: Dictionary = src.duplicate()
		p["_team_idx"] = i
		team.append(p)
		if team.size() >= 3:
			break
	return team

func _make_team(pokemon_list: Array) -> Array:
	var team: Array = []
	for p in pokemon_list:
		var copy: Dictionary = p.duplicate()
		copy["current_hp"] = copy["hp"]
		if not copy.has("stars"):
			copy["stars"] = 0
		team.append(copy)
	return team

func _write_back_hp(player, battle_team: Array) -> void:
	for p in battle_team:
		var idx: int = p.get("_team_idx", -1)
		if idx >= 0 and idx < player.caught_pokemon.size():
			player.caught_pokemon[idx]["current_hp"] = p["current_hp"]

func _award_points(player_index: int, amount: int, reason: String) -> void:
	var player = GameManager.players[player_index]
	player.points += amount
	_log_event(player.player_name, "+%d pt(s) [%s] — Total: %d" % [amount, reason, player.points])
	player_panel.refresh(GameManager.players, player_index)

func _check_points_win(player_index: int) -> bool:
	if GameManager.check_win(player_index):
		var player = GameManager.players[player_index]
		win_screen.show_win(player)
		Events.game_won.emit(player_index)
		return true
	return false

func _check_all_fainted(player_index: int) -> bool:
	var player = GameManager.players[player_index]
	if player.caught_pokemon.is_empty():
		return false
	for p in player.caught_pokemon:
		if p.get("current_hp", p.get("hp", 1)) > 0:
			return false
	return true

func _send_to_last_city(player_index: int) -> void:
	var player = GameManager.players[player_index]
	var dest: int = player.last_city_position
	player.board_position = dest
	tokens[player_index].teleport_to(space_positions[dest])

func _faint_dest_name(player_index: int) -> String:
	return "Cerulean City" if GameManager.players[player_index].has_passed_cerulean else "Pallet Town"

func _send_to_cerulean(player_index: int) -> void:
	var player = GameManager.players[player_index]
	# Respawn at Cerulean only if player has reached it before; otherwise back to Pallet Town
	var dest: int = CERULEAN_POS if player.has_passed_cerulean else 0
	player.board_position = dest
	player.came_from_node = -1
	tokens[player_index].teleport_to(space_positions[dest])
	player.last_city_position = dest
	GameManager.heal_player_pokemon(player_index)

func _find_nearest_city(player_index: int) -> int:
	var player = GameManager.players[player_index]
	var start: int = player.board_position
	var visited: Dictionary = {}
	var queue: Array = [start]
	visited[start] = true
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		if cur >= E4_START and cur < E4_START + E4_SIZE:
			continue
		var sp = space_nodes[cur]
		if _is_city(sp.space_type) and cur != start:
			return cur
		for nb in SPACES[cur]["n"]:
			if not visited.has(nb) and (nb < E4_START or nb >= E4_START + E4_SIZE):
				visited[nb] = true
				queue.append(nb)
	return CERULEAN_POS

# Shows direction-choice panel when player hits a junction city mid-move
func _show_direction_choice(player_index: int, at_node: int, choices: Array, steps_left: int = 0) -> int:
	if GameManager.players[player_index].is_cpu:
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		return _cpu_choose_direction(player_index, choices)
	var at_name: String = CITY_NAMES.get(at_node, "Junction")
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var _dir_h: float = 80.0 + choices.size() * 46.0
	panel.custom_minimum_size = Vector2(320, _dir_h)
	panel.offset_left   = -160.0
	panel.offset_right  =  160.0
	panel.offset_top    = -_dir_h * 0.5
	panel.offset_bottom =  _dir_h * 0.5
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var lbl := Label.new()
	lbl.text = "📍 %s — Choose direction!" % at_name
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(lbl)
	var steps_lbl := Label.new()
	steps_lbl.text = "🎲 %d step%s remaining" % [steps_left, "s" if steps_left != 1 else ""]
	steps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	steps_lbl.add_theme_font_size_override("font_size", 11)
	steps_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	vb.add_child(steps_lbl)
	for choice_id in choices:
		var dest_city: String = _find_city_in_direction(at_node, choice_id)
		var btn := Button.new()
		btn.text = "➡ toward %s" % dest_city
		btn.add_theme_font_size_override("font_size", 12)
		var cap: int = choice_id
		btn.pressed.connect(func(): _dir_chosen.emit(cap))
		vb.add_child(btn)
	ui_layer.add_child(panel)
	var chosen: int = await _dir_chosen
	panel.queue_free()
	return chosen

# Walk the graph from 'from' toward 'toward' until a city is found
func _find_city_in_direction(from: int, toward: int) -> String:
	var prev: int = from
	var cur: int  = toward
	for _s in range(28):
		if cur in CITY_NAMES:
			return CITY_NAMES[cur]
		var nbs: Array = SPACES[cur]["n"]
		var next_opts: Array = []
		for nb in nbs:
			if nb != prev:
				next_opts.append(nb)
		if next_opts.is_empty():
			break
		prev = cur
		cur = next_opts[0]
	return CITY_NAMES.get(cur, "?")

func _log_event(player_name: String, msg: String) -> void:
	if turn_log_label == null:
		return
	turn_log_label.text += "[%s] %s\n" % [player_name, msg]
	turn_log_scroll.call_deferred("set", "scroll_vertical", 999999)

const MAX_ITEMS: int = 7
const CPU_DELAY: float = 0.8

func _is_cur_cpu() -> bool:
	var idx: int = GameManager.current_player_index
	if idx < 0 or idx >= GameManager.players.size():
		return false
	return GameManager.players[idx].is_cpu

func _cpu_diff() -> int:
	var idx: int = GameManager.current_player_index
	if idx < 0 or idx >= GameManager.players.size():
		return 1
	return GameManager.players[idx].cpu_difficulty

func _enforce_item_limit(player_index: int) -> void:
	var player = GameManager.players[player_index]
	if player.items.size() <= MAX_ITEMS:
		return
	if player.is_cpu:
		var to_discard: String = _cpu_pick_discard(player)
		player.items.erase(to_discard)
		_log_event(player.player_name, "discarded " + to_discard.replace("_"," ").capitalize())
		if player.items.size() > MAX_ITEMS:
			await _enforce_item_limit(player_index)
		return
	var discard_panel := PanelContainer.new()
	discard_panel.set_anchors_preset(Control.PRESET_CENTER)
	discard_panel.custom_minimum_size = Vector2(300, 220)
	discard_panel.offset_left   = -150.0
	discard_panel.offset_right  =  150.0
	discard_panel.offset_top    = -110.0
	discard_panel.offset_bottom =  110.0
	var dvb := VBoxContainer.new()
	discard_panel.add_child(dvb)
	var dtitle := Label.new()
	dtitle.text = "Too many items! Discard one (max %d)" % MAX_ITEMS
	dtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dtitle.add_theme_font_size_override("font_size", 12)
	dvb.add_child(dtitle)
	var dscroll := ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvb.add_child(dscroll)
	var dlist := VBoxContainer.new()
	dscroll.add_child(dlist)
	ui_layer.add_child(discard_panel)
	discard_panel.show()
	var counts: Dictionary = {}
	for it in player.items:
		counts[it] = counts.get(it, 0) + 1
	for ik in counts:
		var btn := Button.new()
		btn.text = "%s ×%d" % [ik.replace("_"," ").capitalize(), counts[ik]]
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func(): _discard_chosen.emit(ik))
		dlist.add_child(btn)
	var chosen: String = await _discard_chosen
	player.items.erase(chosen)
	discard_panel.queue_free()
	_log_event(player.player_name, "discarded " + chosen.replace("_"," ").capitalize())
	if player.items.size() > MAX_ITEMS:
		await _enforce_item_limit(player_index)

func _offer_catch_after_fight(player_index: int, pokemon: Dictionary) -> void:
	var player = GameManager.players[player_index]
	var balls: Array = []
	for it in player.items:
		if it in ["pokeball","great_ball","ultra_ball","master_ball"] and it not in balls:
			balls.append(it)
	if balls.is_empty():
		# No balls — offer a bare-handed catch at 40% base rate
		var try_bare: bool = false
		if player.is_cpu:
			await get_tree().create_timer(CPU_DELAY * 0.5).timeout
			try_bare = true
		else:
			try_bare = await _show_yes_no(
				"No Poké Balls!\nTry to catch %s bare-handed?\n(You fought it — +50 bonus!)" % pokemon.get("name","?"))
		if not try_bare:
			return
		var bare_caught: bool = GameManager.attempt_catch(pokemon, "", player_index, true)
		if bare_caught:
			var dup_idx: int = _find_pokemon_by_id(player, pokemon.get("id", -1))
			if dup_idx >= 1000:
				var pc_idx: int = dup_idx - 1000
				player.pc_pokemon[pc_idx] = GameManager.award_battle_star(player.pc_pokemon[pc_idx])
				var p = player.pc_pokemon[pc_idx]
				_log_event(player.player_name, "bare-hands caught duplicate " + pokemon["name"] + " → PC ★%d" % p.get("stars",0))
				await _show_notification("Bare-handed! Duplicate %s → PC ★%d!" % [pokemon["name"], p.get("stars",0)])
			elif dup_idx >= 0:
				player.caught_pokemon[dup_idx] = GameManager.award_battle_star(player.caught_pokemon[dup_idx])
				var p = player.caught_pokemon[dup_idx]
				_log_event(player.player_name, "bare-hands caught duplicate " + pokemon["name"] + " → ★%d" % p.get("stars",0))
				await _show_notification("Bare-handed! Duplicate %s ★%d!" % [pokemon["name"], p.get("stars",0)])
			else:
				var was_full: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
				GameManager.add_pokemon_to_player(player_index, pokemon)
				var dest: String = "PC" if was_full else "Team"
				_log_event(player.player_name, "bare-hands caught " + pokemon.get("name","?") + " → " + dest)
				await _show_notification("Caught %s bare-handed! → %s" % [pokemon.get("name","?"), dest])
			_award_points(player_index, 1, "catch")
			await _check_points_win(player_index)
			player_panel.refresh(GameManager.players, player_index)
		else:
			await _show_notification("%s broke free from bare hands!" % pokemon.get("name","?"))
		return
	for c in _catch_item_list.get_children():
		c.queue_free()
	_catch_item_title.text = "Catch %s?" % pokemon.get("name","?")
	for ball in balls:
		var btn := Button.new()
		btn.text = ball.replace("_"," ").capitalize()
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(func(): _catch_item_chosen.emit(ball))
		_catch_item_list.add_child(btn)
	var chosen: String
	if player.is_cpu:
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		chosen = _cpu_pick_catch_ball(player_index, pokemon)
	else:
		_catch_item_panel.show()
		chosen = await _catch_item_chosen
		_catch_item_panel.hide()
	if chosen == "skip":
		return
	player.items.erase(chosen)
	var caught: bool = GameManager.attempt_catch(pokemon, chosen, player_index, true)  # fought_first = true
	if caught:
		var dup_idx: int = _find_pokemon_by_id(player, pokemon.get("id", -1))
		if dup_idx >= 1000:
			var pc_idx: int = dup_idx - 1000
			player.pc_pokemon[pc_idx] = GameManager.award_battle_star(player.pc_pokemon[pc_idx])
			var p = player.pc_pokemon[pc_idx]
			_log_event(player.player_name, "duplicate " + pokemon["name"] + " → PC ★%d" % p.get("stars",0))
			await _show_notification("Duplicate %s! PC copy ★%d!" % [pokemon["name"], p.get("stars",0)])
		elif dup_idx >= 0:
			player.caught_pokemon[dup_idx] = GameManager.award_battle_star(player.caught_pokemon[dup_idx])
			var p = player.caught_pokemon[dup_idx]
			_log_event(player.player_name, "duplicate " + pokemon["name"] + " → ★%d" % p.get("stars",0))
			await _show_notification("Duplicate %s! ★%d!" % [pokemon["name"], p.get("stars",0)])
		else:
			var was_full_of: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
			GameManager.add_pokemon_to_player(player_index, pokemon)
			var dest_of: String = "PC" if was_full_of else "Team"
			_log_event(player.player_name, "caught " + pokemon.get("name","?") + " → " + dest_of)
			await _show_notification("Caught %s!  →  %s" % [pokemon.get("name","?"), dest_of])
		_award_points(player_index, 1, "catch")
		await _check_points_win(player_index)
		player_panel.refresh(GameManager.players, player_index)
	else:
		await _show_notification("%s broke free!" % pokemon.get("name","?"))

# ─── Trade / encounter choice panel ──────────────────────────────────────────
func _show_trade_or_battle_choice(player_a, player_b) -> String:
	if player_a.is_cpu:
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		return _cpu_battle_decision(player_a, player_b)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(360, 150)
	panel.offset_left   = -180.0
	panel.offset_right  =  180.0
	panel.offset_top    =  -75.0
	panel.offset_bottom =   75.0
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var lbl := Label.new()
	lbl.text = "%s met %s!\nWhat will you do?" % [player_a.player_name, player_b.player_name]
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	vb.add_child(lbl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	var battle_btn := Button.new()
	battle_btn.text = "⚔  Battle!"
	battle_btn.add_theme_font_size_override("font_size", 13)
	battle_btn.pressed.connect(func(): _trade_battle_chosen.emit("battle"))
	hb.add_child(battle_btn)
	var trade_btn := Button.new()
	trade_btn.text = "🔄  Trade"
	trade_btn.add_theme_font_size_override("font_size", 13)
	trade_btn.pressed.connect(func(): _trade_battle_chosen.emit("trade"))
	hb.add_child(trade_btn)
	var skip_btn := Button.new()
	skip_btn.text = "⏩  Skip"
	skip_btn.add_theme_font_size_override("font_size", 13)
	skip_btn.pressed.connect(func(): _trade_battle_chosen.emit("skip"))
	hb.add_child(skip_btn)
	ui_layer.add_child(panel)
	panel.show()
	var choice: String = await _trade_battle_chosen
	panel.queue_free()
	return choice

func _show_pokemon_picker(player, title: String) -> int:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(340, 260)
	panel.offset_left   = -170.0
	panel.offset_right  =  170.0
	panel.offset_top    = -130.0
	panel.offset_bottom =  130.0
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	var lbl := Label.new()
	lbl.text = title
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	for i in range(player.caught_pokemon.size()):
		var p = player.caught_pokemon[i]
		var btn := Button.new()
		var hp_cur: int = p.get("current_hp", p["hp"])
		btn.text = "%s  %s  HP:%d/%d  ★%d" % [
			p["name"], p.get("type","?"), hp_cur, p["hp"], p.get("stars",0)]
		btn.add_theme_font_size_override("font_size", 11)
		var cap_i: int = i
		btn.pressed.connect(func(): _trade_pokemon_chosen.emit(cap_i))
		list.add_child(btn)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel Trade"
	cancel_btn.add_theme_font_size_override("font_size", 11)
	cancel_btn.pressed.connect(func(): _trade_pokemon_chosen.emit(-1))
	vb.add_child(cancel_btn)
	ui_layer.add_child(panel)
	panel.show()
	var choice: int = await _trade_pokemon_chosen
	panel.queue_free()
	return choice

func _trigger_trade(player_a_idx: int, player_b_idx: int) -> void:
	var player_a = GameManager.players[player_a_idx]
	var player_b = GameManager.players[player_b_idx]
	if player_a.caught_pokemon.is_empty() or player_b.caught_pokemon.is_empty():
		await _show_notification("Both players need Pokemon to trade!")
		await _do_end_turn()
		return
	var a_pick: int = await _show_pokemon_picker(player_a,
		"%s — pick a Pokemon to trade" % player_a.player_name)
	if a_pick < 0:
		await _show_notification("Trade cancelled!")
		await _do_end_turn()
		return
	var b_pick: int = await _show_pokemon_picker(player_b,
		"%s — pick a Pokemon to trade" % player_b.player_name)
	if b_pick < 0:
		await _show_notification("Trade cancelled!")
		await _do_end_turn()
		return
	var pkmn_a: Dictionary = player_a.caught_pokemon[a_pick].duplicate()
	var pkmn_b: Dictionary = player_b.caught_pokemon[b_pick].duplicate()
	player_a.caught_pokemon[a_pick] = pkmn_b
	player_b.caught_pokemon[b_pick] = pkmn_a
	_log_event(player_a.player_name, "traded " + pkmn_a["name"] + " for " + pkmn_b["name"] + " with " + player_b.player_name + "!")
	await _show_notification("Trade! %s got %s   ↔   %s got %s!" % [
		player_a.player_name, pkmn_b["name"], player_b.player_name, pkmn_a["name"]])
	player_panel.refresh(GameManager.players, GameManager.current_player_index)
	await _do_end_turn()

# ─── Post-badge-3 bonus: 2 items + gym leader's best Pokemon ─────────────────
func _award_post_badge_bonus(player_index: int, gym_idx: int) -> void:
	var player = GameManager.players[player_index]
	var item1: String = PokemonData.get_random_item()
	var item2: String = PokemonData.get_random_item()
	player.items.append(item1)
	player.items.append(item2)
	_log_event(player.player_name, "badge bonus: %s + %s" % [item1, item2])
	await _show_notification("Badge bonus! Got %s + %s!" % [
		item1.replace("_"," ").capitalize(), item2.replace("_"," ").capitalize()])
	var best: Dictionary = _get_gym_best_pokemon(gym_idx)
	var was_full: bool = player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE
	GameManager.add_pokemon_to_player(player_index, best)
	var dest: String = "PC" if was_full else "Team"
	_log_event(player.player_name, "got %s's best Pokemon: %s → %s" % [
		PokemonData.GYM_LEADERS[gym_idx]["trainer"], best["name"], dest])
	await _show_notification("🎁 Got %s's best: %s  →  %s!" % [
		PokemonData.GYM_LEADERS[gym_idx]["trainer"], best["name"], dest])
	await _enforce_item_limit(player_index)
	player_panel.refresh(GameManager.players, GameManager.current_player_index)

func _get_gym_best_pokemon(gym_idx: int) -> Dictionary:
	var gym = PokemonData.GYM_LEADERS[gym_idx]
	var best: Dictionary = gym["team"][0].duplicate()
	for pk in gym["team"]:
		if pk.get("attack", 0) > best.get("attack", 0):
			best = pk.duplicate()
	best["current_hp"] = best.get("hp", 10)
	best["stars"] = 1
	return best

# ─── Yes / No confirmation panel ─────────────────────────────────────────────
func _show_yes_no(message: String) -> bool:
	if _is_cur_cpu():
		await get_tree().create_timer(CPU_DELAY * 0.5).timeout
		return _cpu_yes_no(message)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(360, 130)
	panel.offset_left   = -180
	panel.offset_right  =  180
	panel.offset_top    = -65
	panel.offset_bottom =  65
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var lbl := Label.new()
	lbl.text = message
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(lbl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	var yes_btn := Button.new()
	yes_btn.text = "✅  Yes!"
	yes_btn.add_theme_font_size_override("font_size", 14)
	yes_btn.custom_minimum_size = Vector2(120, 40)
	yes_btn.pressed.connect(func(): _yes_no_chosen.emit(true))
	hb.add_child(yes_btn)
	var no_btn := Button.new()
	no_btn.text = "❌  No"
	no_btn.add_theme_font_size_override("font_size", 14)
	no_btn.custom_minimum_size = Vector2(120, 40)
	no_btn.pressed.connect(func(): _yes_no_chosen.emit(false))
	hb.add_child(no_btn)
	ui_layer.add_child(panel)
	panel.show()
	var result: bool = await _yes_no_chosen
	panel.queue_free()
	return result

func _show_notification(text: String) -> void:
	notification_label.text = text
	notification_panel.show()
	await get_tree().create_timer(2.0).timeout
	notification_panel.hide()

func _or(text: String, fallback: String) -> String:
	var t: String = text.strip_edges()
	return t if t != "" else fallback

# ─── CPU AI decision functions ────────────────────────────────────────────────

func _cpu_yes_no(message: String) -> bool:
	var diff: int = _cpu_diff()
	var msg: String = message.to_lower()
	match diff:
		1:  # Easy — mostly random
			return randi() % 2 == 0
		2:  # Medium — say yes to gym, fly, E4, heal
			if "gym" in msg or "fly" in msg or "elite" in msg or "heal" in msg or "proceed" in msg:
				return true
			return randi() % 2 == 0
		3:  # Hard — strategic
			var player = GameManager.players[GameManager.current_player_index]
			if "gym" in msg and player.badges < GameManager.MAX_BADGES:
				return true
			if ("fly" in msg or "elite" in msg) and player.badges >= GameManager.BADGES_NEEDED:
				return _player_team(player).size() >= 2
			if "heal" in msg or "proceed" in msg:
				return true
			return randi() % 2 == 0
	return randi() % 2 == 0

func _cpu_wild_choice(player_index: int, pokemon: Dictionary) -> String:
	var diff: int = GameManager.players[player_index].cpu_difficulty
	var player = GameManager.players[player_index]
	var team_size: int = player.caught_pokemon.size()
	var stage: int = PokemonData.get_stage(pokemon.get("id", 0))
	var is_legendary: bool = pokemon.get("id", 0) in PokemonData.LEGENDARIES
	var has_balls: bool = false
	for it in player.items:
		if it in ["pokeball","great_ball","ultra_ball","master_ball"]:
			has_balls = true
			break
	# Team size overrides difficulty thresholds
	if team_size < 3:
		# Desperately need pokemon — 60% catch preference
		if has_balls:
			return "catch" if randi() % 10 < 6 else "fight"
		return "fight"  # no balls, have to fight
	if team_size > 6:
		# Already stacked — 60% fight preference
		return "catch" if (has_balls and randi() % 10 < 4) else "fight"
	match diff:
		1:  # Easy — fully random
			return "fight" if randi() % 2 == 0 else "catch"
		2, 3:  # Medium/Hard — battle more often, catch only if pokemon is easy (stage 0)
			if is_legendary:
				return "catch" if has_balls else "fight"
			if stage == 0:
				return "catch" if has_balls else "fight"
			# Stage 1+ — prefer battle (70% fight)
			return "catch" if (has_balls and randi() % 10 < 3) else "fight"
	return "fight"

func _cpu_fly_dest(player_index: int) -> int:
	var player = GameManager.players[player_index]
	var diff: int = player.cpu_difficulty
	var cities: Array = []
	for i in range(mini(E4_START, space_nodes.size())):
		if _is_city(space_nodes[i].space_type):
			cities.append(i)
	if cities.is_empty():
		return -1
	var can_e4: bool = player.badges >= GameManager.BADGES_NEEDED
	match diff:
		1:  # Easy — random city (sometimes E4)
			if can_e4 and randi() % 3 == 0:
				return E4_START
			return cities[randi() % cities.size()]
		2:  # Medium — target E4 if eligible, else random gym city
			if can_e4:
				return E4_START
			return cities[randi() % cities.size()]
		3:  # Hard — E4 if ready + strong team; else path forward
			if can_e4 and _player_team(player).size() >= 2:
				return E4_START
			var preferred: Array = [LAVENDER_POS, 27, 45, 36, 54, 18, 9, 0]
			for pref in preferred:
				if pref in cities and pref != player.board_position:
					return pref
			return cities[randi() % cities.size()]
	return cities[randi() % cities.size()]

func _cpu_choose_direction(player_index: int, choices: Array) -> int:
	var player = GameManager.players[player_index]
	var diff: int = player.cpu_difficulty
	# Easy: always random
	if diff == 1:
		return choices[randi() % choices.size()]
	# Medium: 35% chance to go random anyway
	if diff == 2 and randi() % 100 < 35:
		return choices[randi() % choices.size()]
	# Low team size: wander randomly toward encounters rather than racing to E4
	if player.caught_pokemon.size() < 3:
		return choices[randi() % choices.size()]
	# Medium/Hard with enough pokemon: head toward Lavender (E4 gateway)
	var best: int = choices[0]
	var best_dist: int = 9999
	for choice in choices:
		var dist: int = _bfs_dist(choice, LAVENDER_POS)
		if dist < best_dist:
			best_dist = dist
			best = choice
	return best

func _bfs_dist(from: int, to: int) -> int:
	if from == to:
		return 0
	var visited: Dictionary = {}
	var queue: Array = [[from, 0]]
	visited[from] = true
	while not queue.is_empty():
		var pair = queue.pop_front()
		var cur: int = pair[0]
		var dist: int = pair[1]
		for nb in SPACES[cur]["n"]:
			if visited.has(nb) or nb >= E4_START:
				continue
			if nb == to:
				return dist + 1
			visited[nb] = true
			queue.append([nb, dist + 1])
	return 9999

func _cpu_pick_catch_ball(player_index: int, pokemon: Dictionary) -> String:
	var player = GameManager.players[player_index]
	var diff: int = player.cpu_difficulty
	var is_legendary: bool = pokemon.get("id", 0) in PokemonData.LEGENDARIES
	var stage: int = PokemonData.get_stage(pokemon.get("id", 0))
	var priority: Array = ["master_ball","ultra_ball","great_ball","pokeball"]
	var available: Array = []
	for b in priority:
		if b in player.items:
			available.append(b)
	if available.is_empty():
		return "skip"
	match diff:
		1:  # Easy — pokeball only or skip
			if "pokeball" in player.items:
				return "pokeball"
			return "skip"
		2:  # Medium — best ball for strong pokemon
			if is_legendary or stage >= 2:
				return available[0]
			return available[-1]
		3:  # Hard — save master ball for legendaries
			if is_legendary:
				return available[0]
			if stage == 0:
				return available[-1]
			for b in ["great_ball","ultra_ball"]:
				if b in player.items:
					return b
			return available[-1]
	return available[-1]

func _cpu_pick_discard(player) -> String:
	# Discard in order of least value: pokeball first, master_ball last
	var order: Array = ["pokeball","repel","lure","smoke_ball",
		"great_ball","ultra_ball","rare_candy","master_ball"]
	for item_key in order:
		if item_key in player.items:
			return item_key
	return player.items[0]

func _cpu_battle_decision(cpu_player, opponent) -> String:
	var diff: int = cpu_player.cpu_difficulty
	var cpu_team_size: int = cpu_player.caught_pokemon.size()
	# Never battle if CPU has fewer than 3 pokemon
	if cpu_team_size < 3:
		return "skip"
	# Never battle if any pokemon is not at full HP
	for pkm in cpu_player.caught_pokemon:
		if pkm.get("current_hp", pkm.get("hp", 0)) < pkm.get("hp", 1):
			return "skip"
	match diff:
		1:  # Easy — rarely battle (20%)
			return "battle" if randi() % 5 == 0 else "skip"
		2:  # Medium — random 50%
			return "battle" if randi() % 2 == 0 else "skip"
		3:  # Hard — battle if opponent has lots of items or CPU has strong team
			var opp_items: int = opponent.items.size()
			if opp_items >= 3:
				return "battle"
			return "skip"
	return "skip"

func _cpu_optimize_lineup(player_index: int) -> void:
	var player = GameManager.players[player_index]
	# Sort: healthy pokemon by attack descending, fainted ones to the back
	player.caught_pokemon.sort_custom(func(a, b) -> bool:
		var a_faint: bool = a.get("current_hp", a.get("hp", 0)) <= 0
		var b_faint: bool = b.get("current_hp", b.get("hp", 0)) <= 0
		if a_faint != b_faint:
			return not a_faint  # healthy first
		return a.get("attack", 0) > b.get("attack", 0)
	)

func _cpu_use_item_before_roll(player_index: int) -> void:
	var player = GameManager.players[player_index]
	var diff: int = player.cpu_difficulty

	# ── Heal injured lead pokemon first (highest priority) ───────────────────
	if not player.caught_pokemon.is_empty():
		var lead = player.caught_pokemon[0]
		var max_hp: int = lead.get("hp", 1)
		var cur_hp: int = lead.get("current_hp", max_hp)
		var hp_pct: float = float(cur_hp) / float(max_hp)
		# Threshold: Easy=50%, Medium=35%, Hard=25%
		var heal_thresh: float = [0.0, 0.5, 0.35, 0.25][diff]
		if hp_pct < heal_thresh:
			if "max_potion" in player.items:
				player.items.erase("max_potion")
				lead["current_hp"] = max_hp
				_log_event(player.player_name, "used Max Potion!")
				await _show_notification("💊 %s used a Max Potion! Lead fully healed!" % player.player_name)
				return
			elif "super_potion" in player.items:
				player.items.erase("super_potion")
				lead["current_hp"] = mini(max_hp, cur_hp + 50)
				_log_event(player.player_name, "used Super Potion!")
				await _show_notification("💊 %s used a Super Potion! Lead +50 HP!" % player.player_name)
				return
			elif "potion" in player.items:
				player.items.erase("potion")
				lead["current_hp"] = mini(max_hp, cur_hp + 20)
				_log_event(player.player_name, "used Potion!")
				await _show_notification("💊 %s used a Potion! Lead +20 HP!" % player.player_name)
				return

	# ── Revive a fainted pokemon if Hard and team has fainted members ─────────
	if diff >= 3 and "revive" in player.items:
		for pkm in player.caught_pokemon:
			if pkm.get("current_hp", 0) <= 0:
				player.items.erase("revive")
				pkm["current_hp"] = pkm.get("hp", 1) / 2
				_log_event(player.player_name, "used Revive on " + pkm.get("name","?"))
				await _show_notification("✨ %s used a Revive! %s is back!" % [player.player_name, pkm.get("name","?")])
				return

	# ── Utility items based on difficulty chance ──────────────────────────────
	var use_chance: float = [0.0, 0.2, 0.5, 1.0][diff]
	if randf() > use_chance:
		return
	# Priority: lure (get better pokemon) > smoke_ball (skip bad event) > repel (skip pokemon)
	if "lure" in player.items and not player.lure_active:
		player.items.erase("lure")
		player.lure_active = true
		_log_event(player.player_name, "used Lure!")
		await _show_notification("🎣 %s used a Lure! Better Pokémon ahead!" % player.player_name)
		return
	if "smoke_ball" in player.items and not player.smoke_ball_active:
		player.items.erase("smoke_ball")
		player.smoke_ball_active = true
		_log_event(player.player_name, "used Smoke Ball!")
		await _show_notification("💨 %s used a Smoke Ball! Next event skipped!" % player.player_name)
		return
	if "repel" in player.items and not player.repel_active and diff >= 3:
		player.items.erase("repel")
		player.repel_active = true
		_log_event(player.player_name, "used Repel!")
		await _show_notification("🚫 %s used a Repel! Wild Pokémon avoided!" % player.player_name)
