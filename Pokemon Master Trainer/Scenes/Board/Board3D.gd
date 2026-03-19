extends Node3D
## Standalone 3D board — pure visual, no game loop.
## Uses raw 2D pixel coordinates as 3D world units (same as board.gd).

const TILE_H: float = 2.5
const OX:     float = 100.0   # x-offset applied to all spaces

const MAIN_MENU: String = "res://Scenes/UI/MainMenu.tscn"

const SPACES: Array = [
	{"t":"START_CITY",     "p":Vector2( 100, 870), "n":[1]},
	{"t":"POKEMON_STRONG", "p":Vector2( 111, 780), "n":[0,  2]},
	{"t":"EVENT",          "p":Vector2( 122, 690), "n":[1,  3]},
	{"t":"ITEM",           "p":Vector2( 133, 600), "n":[2,  4]},
	{"t":"POKEMON_STRONG", "p":Vector2( 144, 510), "n":[3,  5]},
	{"t":"ITEM",           "p":Vector2( 156, 420), "n":[4,  6]},
	{"t":"POKEMON_STRONG", "p":Vector2( 167, 330), "n":[5,  7]},
	{"t":"EVENT",          "p":Vector2( 178, 240), "n":[6,  8]},
	{"t":"POKEMON_STRONG", "p":Vector2( 189, 150), "n":[7,  9]},
	{"t":"CITY",           "p":Vector2( 200,  60), "n":[8, 10]},
	{"t":"POKEMON_STRONG", "p":Vector2( 271,  60), "n":[9, 11]},
	{"t":"EVENT",          "p":Vector2( 342,  60), "n":[10,12]},
	{"t":"ITEM",           "p":Vector2( 413,  60), "n":[11,13]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 484,  60), "n":[12,14]},
	{"t":"ITEM",           "p":Vector2( 556,  60), "n":[13,15]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 627,  60), "n":[14,16]},
	{"t":"EVENT",          "p":Vector2( 698,  60), "n":[15,17]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 769,  60), "n":[16,18]},
	{"t":"CERULEAN_CITY",  "p":Vector2( 840,  60), "n":[17,19,77,86]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 900,  45), "n":[18,20]},
	{"t":"EVENT",          "p":Vector2( 928,  89), "n":[19,21]},
	{"t":"ITEM",           "p":Vector2( 956, 133), "n":[20,22]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 984, 177), "n":[21,23]},
	{"t":"ITEM",           "p":Vector2(1012, 221), "n":[22,24]},
	{"t":"POKEMON_STAGE1", "p":Vector2(1040, 265), "n":[23,25]},
	{"t":"EVENT",          "p":Vector2(1068, 309), "n":[24,26]},
	{"t":"POKEMON_STAGE1", "p":Vector2(1096, 353), "n":[25,27]},
	{"t":"CITY",           "p":Vector2(1121, 400), "n":[26,28]},
	{"t":"EVENT",          "p":Vector2(1116, 450), "n":[27,29]},
	{"t":"POKEMON_BASIC",  "p":Vector2(1111, 500), "n":[28,30]},
	{"t":"POKEMON_STAGE2", "p":Vector2(1107, 550), "n":[29,31]},
	{"t":"ITEM",           "p":Vector2(1102, 600), "n":[30,32]},
	{"t":"POKEMON_BASIC",  "p":Vector2(1098, 650), "n":[31,33]},
	{"t":"ITEM",           "p":Vector2(1093, 700), "n":[32,34]},
	{"t":"EVENT",          "p":Vector2(1089, 750), "n":[33,35]},
	{"t":"POKEMON_BASIC",  "p":Vector2(1084, 800), "n":[34,36]},
	{"t":"CITY",           "p":Vector2(1060, 870), "n":[35,37,85]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 984, 870), "n":[36,38]},
	{"t":"EVENT",          "p":Vector2( 908, 870), "n":[37,39]},
	{"t":"ITEM",           "p":Vector2( 832, 870), "n":[38,40]},
	{"t":"POKEMON_BASIC",  "p":Vector2( 756, 870), "n":[39,41]},
	{"t":"ITEM",           "p":Vector2( 680, 870), "n":[40,42]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 604, 870), "n":[41,43]},
	{"t":"EVENT",          "p":Vector2( 528, 870), "n":[42,44]},
	{"t":"POKEMON_BASIC",  "p":Vector2( 452, 870), "n":[43,45]},
	{"t":"CITY",           "p":Vector2( 380, 870), "n":[44,46,70]},
	{"t":"EVENT",          "p":Vector2( 404, 831), "n":[45,47]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 428, 792), "n":[46,48]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 453, 753), "n":[47,49]},
	{"t":"ITEM",           "p":Vector2( 477, 714), "n":[48,50]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 502, 675), "n":[49,51]},
	{"t":"ITEM",           "p":Vector2( 526, 636), "n":[50,52]},
	{"t":"EVENT",          "p":Vector2( 551, 597), "n":[51,53]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 575, 558), "n":[52,54]},
	{"t":"CITY",           "p":Vector2( 600, 520), "n":[53,55,78,93]},
	{"t":"EVENT",          "p":Vector2( 698, 442), "n":[54,56]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 736, 450), "n":[55,57]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 774, 457), "n":[56,58]},
	{"t":"ITEM",           "p":Vector2( 812, 464), "n":[57,59]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 850, 472), "n":[58,60]},
	{"t":"ITEM",           "p":Vector2( 888, 480), "n":[59,61]},
	{"t":"EVENT",          "p":Vector2( 926, 487), "n":[60,62]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 960, 495), "n":[61,63]},
	{"t":"CITY",           "p":Vector2( 980, 545), "n":[62]},
	{"t":"ELITE_FOUR",     "p":Vector2(1360, 487), "n":[]},
	{"t":"E4_ITEM",        "p":Vector2(1441, 533), "n":[]},
	{"t":"ELITE_FOUR",     "p":Vector2(1441, 627), "n":[]},
	{"t":"ELITE_FOUR",     "p":Vector2(1360, 673), "n":[]},
	{"t":"E4_ITEM",        "p":Vector2(1279, 627), "n":[]},
	{"t":"ELITE_FOUR",     "p":Vector2(1279, 533), "n":[]},
	{"t":"EVENT",          "p":Vector2( 320, 780), "n":[45, 71]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 362, 690), "n":[70, 72]},
	{"t":"ITEM",           "p":Vector2( 404, 600), "n":[71, 73]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 443, 514), "n":[72, 74]},
	{"t":"ITEM",           "p":Vector2( 478, 420), "n":[73, 75]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 510, 328), "n":[74, 76]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 542, 238), "n":[75, 77]},
	{"t":"EVENT",          "p":Vector2( 600, 145), "n":[76, 18]},
	{"t":"EVENT",          "p":Vector2( 636, 562), "n":[54, 79]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 689, 601), "n":[78, 80]},
	{"t":"ITEM",           "p":Vector2( 742, 640), "n":[79, 81]},
	{"t":"ITEM",           "p":Vector2( 795, 679), "n":[80, 82]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 848, 718), "n":[81, 83]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 901, 757), "n":[82, 84]},
	{"t":"EVENT",          "p":Vector2( 954, 796), "n":[83, 85]},
	{"t":"POKEMON_STAGE2", "p":Vector2(1012, 828), "n":[84, 36]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 840, 105), "n":[18, 87]},
	{"t":"EVENT",          "p":Vector2( 810, 157), "n":[86, 88]},
	{"t":"ITEM",           "p":Vector2( 780, 209), "n":[87, 89]},
	{"t":"POKEMON_STAGE1", "p":Vector2( 750, 261), "n":[88, 90]},
	{"t":"ITEM",           "p":Vector2( 720, 313), "n":[89, 91]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 690, 365), "n":[90, 92]},
	{"t":"EVENT",          "p":Vector2( 660, 417), "n":[91, 93]},
	{"t":"POKEMON_STAGE2", "p":Vector2( 630, 469), "n":[92, 54]},
]

const CITY_NAMES: Dictionary = {
	0:"Pallet Town", 9:"Pewter City", 18:"Cerulean City",
	27:"Fuschia City", 36:"Vermilion City", 45:"Celadon City",
	54:"Viridian City", 63:"Lavender Town",
}

const TYPE_COLORS: Dictionary = {
	"START_CITY":Color(0.0,1.0,0.5), "CITY":Color(0.2,0.8,1.0),
	"CERULEAN_CITY":Color(0.0,0.85,1.0), "POKEMON_STRONG":Color(1.0,0.4,0.8),
	"POKEMON_STAGE1":Color(0.2,0.85,0.2), "POKEMON_STAGE2":Color(0.2,0.45,1.0),
	"POKEMON_BASIC":Color(0.9,0.1,0.1), "ITEM":Color(1.0,0.55,0.0),
	"EVENT":Color(1.0,0.9,0.2), "ELITE_FOUR":Color(0.6,0.0,0.8),
	"E4_ITEM":Color(0.7,0.3,0.9),
}

const TYPE_LABELS: Dictionary = {
	"START_CITY":"HOME","CITY":"CITY","CERULEAN_CITY":"CITY",
	"POKEMON_STRONG":"PKM","POKEMON_STAGE1":"PKM",
	"POKEMON_STAGE2":"PKM","POKEMON_BASIC":"PKM",
	"ITEM":"ITM","EVENT":"EVT","ELITE_FOUR":"E4","E4_ITEM":"E4",
}

func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_ui()
	_build_ground()
	_build_paths()
	_build_tiles()
	_build_e4_ring()

# ── Environment ────────────────────────────────────────────────────────────────
func _setup_environment() -> void:
	var env_node := WorldEnvironment.new()
	var env      := Environment.new()
	env.background_mode      = Environment.BG_COLOR
	env.background_color     = Color(0.04, 0.04, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color  = Color(0.82, 0.88, 1.0)
	env.ambient_light_energy = 0.70
	env_node.environment     = env
	add_child(env_node)

# ── Lighting ───────────────────────────────────────────────────────────────────
func _setup_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy     = 1.8
	sun.shadow_enabled   = false
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, 150.0, 0.0)
	fill.light_energy     = 0.5
	fill.shadow_enabled   = false
	add_child(fill)

# ── UI ─────────────────────────────────────────────────────────────────────────
func _setup_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	var back := Button.new()
	back.text = "<  Main Menu"
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	back.offset_right  = 160.0
	back.offset_bottom =  40.0
	back.pressed.connect(func(): get_tree().change_scene_to_file(MAIN_MENU))
	canvas.add_child(back)

# ── Ground ─────────────────────────────────────────────────────────────────────
func _build_ground() -> void:
	var inst    := MeshInstance3D.new()
	var mesh    := PlaneMesh.new()
	mesh.size   = Vector2(2000.0, 1400.0)
	inst.mesh   = mesh
	var mat     := StandardMaterial3D.new()
	mat.albedo_color = Color(0.10, 0.20, 0.08)
	mat.roughness    = 0.9
	inst.material_override = mat
	inst.position = Vector3(920.0, -1.0, 457.0)
	add_child(inst)

# ── Paths ──────────────────────────────────────────────────────────────────────
func _build_paths() -> void:
	var drawn: Dictionary = {}
	for i in range(SPACES.size()):
		for j in SPACES[i]["n"]:
			var key: String = "%d_%d" % [mini(i, j), maxi(i, j)]
			if drawn.has(key):
				continue
			drawn[key] = true
			var p1: Vector2    = SPACES[i]["p"]
			var p2: Vector2    = SPACES[j]["p"]
			var mid: Vector2   = (p1 + p2) * 0.5
			var dist: float    = p1.distance_to(p2)

			var inst   := MeshInstance3D.new()
			var box    := BoxMesh.new()
			box.size   = Vector3(5.0, 1.5, dist)
			inst.mesh  = box
			var mat    := StandardMaterial3D.new()
			mat.albedo_color = Color(0.55, 0.55, 0.55)
			inst.material_override = mat
			inst.position   = Vector3(mid.x + OX, 0.0, mid.y)
			inst.rotation.y = atan2(p2.x - p1.x, p2.y - p1.y)
			add_child(inst)

# ── Tiles ──────────────────────────────────────────────────────────────────────
func _build_tiles() -> void:
	for idx in range(SPACES.size()):
		if idx >= 64 and idx <= 69:
			continue   # E4 ring drawn separately

		var sd:    Dictionary = SPACES[idx]
		var p2d:   Vector2    = sd["p"]
		var stype: String     = sd["t"]
		var col:   Color      = TYPE_COLORS.get(stype, Color(0.5, 0.5, 0.5))
		var is_city: bool     = stype in ["CITY", "START_CITY", "CERULEAN_CITY"]
		var th:    float      = TILE_H * (2.0 if is_city else 1.0)
		var tw:    float      = 33.0  * (1.3 if is_city else 1.0)
		var pos3d: Vector3    = Vector3(p2d.x + OX, th * 0.5, p2d.y)

		var tile  := MeshInstance3D.new()
		var box   := BoxMesh.new()
		box.size  = Vector3(tw, th, tw)
		tile.mesh = box
		var mat   := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness    = 0.55
		tile.material_override = mat
		tile.position = pos3d
		add_child(tile)

		# Type label
		var lbl           := Label3D.new()
		lbl.text           = TYPE_LABELS.get(stype, "?")
		lbl.font_size      = 32
		lbl.pixel_size     = 0.25
		lbl.modulate       = Color.BLACK if not is_city else Color.WHITE
		lbl.outline_size   = 0
		lbl.billboard      = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test  = true
		lbl.position       = pos3d + Vector3(0.0, th * 0.5 + 2.0, 0.0)
		add_child(lbl)

		# City name
		if idx in CITY_NAMES:
			var clbl          := Label3D.new()
			clbl.text          = CITY_NAMES[idx]
			clbl.font_size     = 36
			clbl.pixel_size    = 0.35
			clbl.modulate      = Color(1.0, 1.0, 0.7)
			clbl.outline_modulate = Color.BLACK
			clbl.outline_size  = 5
			clbl.billboard     = BaseMaterial3D.BILLBOARD_ENABLED
			clbl.no_depth_test = true
			clbl.position      = pos3d + Vector3(0.0, th + 10.0, 0.0)
			add_child(clbl)

# ── Elite Four ring ────────────────────────────────────────────────────────────
func _build_e4_ring() -> void:
	var ring: Array = [64, 65, 66, 67, 68, 69]

	# Connections
	for i in range(ring.size()):
		var a: int = ring[i]
		var b: int = ring[(i + 1) % ring.size()]
		var p1: Vector2  = SPACES[a]["p"]
		var p2: Vector2  = SPACES[b]["p"]
		var mid: Vector2 = (p1 + p2) * 0.5
		var dist: float  = p1.distance_to(p2)

		var inst   := MeshInstance3D.new()
		var box    := BoxMesh.new()
		box.size   = Vector3(6.0, 2.0, dist)
		inst.mesh  = box
		var mat    := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.0, 0.6)
		inst.material_override = mat
		inst.position   = Vector3(mid.x + OX, 0.5, mid.y)
		inst.rotation.y = atan2(p2.x - p1.x, p2.y - p1.y)
		add_child(inst)

	# Tiles
	for idx in ring:
		var sd:    Dictionary = SPACES[idx]
		var p2d:   Vector2    = sd["p"]
		var stype: String     = sd["t"]
		var col:   Color      = TYPE_COLORS.get(stype, Color(0.6, 0.0, 0.8))
		var pos3d: Vector3    = Vector3(p2d.x + OX, TILE_H * 0.75, p2d.y)

		var tile  := MeshInstance3D.new()
		var box   := BoxMesh.new()
		box.size  = Vector3(38.0, TILE_H * 1.5, 38.0)
		tile.mesh = box
		var mat   := StandardMaterial3D.new()
		mat.albedo_color = col
		mat.metallic     = 0.25
		mat.roughness    = 0.4
		tile.material_override = mat
		tile.position = pos3d
		add_child(tile)

		var lbl           := Label3D.new()
		lbl.text           = TYPE_LABELS.get(stype, "E4")
		lbl.font_size      = 32
		lbl.pixel_size     = 0.25
		lbl.modulate       = Color.WHITE
		lbl.outline_size   = 4
		lbl.outline_modulate = Color.BLACK
		lbl.billboard      = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test  = true
		lbl.position       = pos3d + Vector3(0.0, TILE_H + 2.0, 0.0)
		add_child(lbl)
