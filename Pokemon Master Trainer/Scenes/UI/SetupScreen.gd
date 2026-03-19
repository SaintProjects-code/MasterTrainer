extends PanelContainer

@onready var p1_input: LineEdit = $VBox/P1Input
@onready var p2_input: LineEdit = $VBox/P2Input
@onready var p3_input: LineEdit = $VBox/P3Input
@onready var start_button: Button = $VBox/StartButton

signal start_game(player_names: Array)

# cpu_levels[i]: 0=Human, 1=Easy, 2=Medium, 3=Hard
var cpu_levels: Array = [0, 0, 0]
var _cpu_btns: Array  = []

const _CPU_LABELS: Array = ["Human", "CPU 1 (Easy)", "CPU 2 (Med)", "CPU 3 (Hard)"]
const _CPU_COLORS: Array = [
	Color(0.85, 0.85, 0.85),  # Human  — light grey
	Color(0.3,  0.85, 0.3),   # Easy   — green
	Color(0.95, 0.75, 0.1),   # Medium — yellow
	Color(0.95, 0.25, 0.25),  # Hard   — red
]

func _ready() -> void:
	_inject_cpu_rows()

func _inject_cpu_rows() -> void:
	var vbox := $VBox
	var inputs: Array = [p1_input, p2_input, p3_input]
	# Insert each CPU-row HBox right after its LineEdit.
	# get_index() returns the live position (already shifted by prior insertions),
	# so we query it fresh each iteration without any manual offset.
	for i in range(3):
		var li_idx: int = inputs[i].get_index()
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)

		var btn := Button.new()
		btn.text = _CPU_LABELS[0]
		btn.add_theme_font_size_override("font_size", 11)
		btn.custom_minimum_size = Vector2(130, 28)
		btn.add_theme_color_override("font_color", _CPU_COLORS[0])
		var cap := i
		btn.pressed.connect(func(): _cycle_cpu(cap))
		hb.add_child(btn)
		_cpu_btns.append(btn)

		vbox.add_child(hb)
		vbox.move_child(hb, li_idx + 1)

func _cycle_cpu(i: int) -> void:
	cpu_levels[i] = (cpu_levels[i] + 1) % 4
	var lvl: int = cpu_levels[i]
	_cpu_btns[i].text = _CPU_LABELS[lvl]
	_cpu_btns[i].add_theme_color_override("font_color", _CPU_COLORS[lvl])
	# Auto-fill name when switching to CPU; clear "CPU …" prefix when switching back
	var inputs: Array = [p1_input, p2_input, p3_input]
	var t: String = inputs[i].text.strip_edges()
	if lvl > 0 and t == "":
		inputs[i].text = "CPU%d" % (i + 1)
	elif lvl == 0 and t.begins_with("CPU"):
		inputs[i].text = ""

func _on_start_button_pressed() -> void:
	var names: Array = [
		p1_input.text.strip_edges() if p1_input.text.strip_edges() != "" else "Player 1",
		p2_input.text.strip_edges() if p2_input.text.strip_edges() != "" else "Player 2",
		p3_input.text.strip_edges() if p3_input.text.strip_edges() != "" else "Player 3",
	]
	start_game.emit(names)
