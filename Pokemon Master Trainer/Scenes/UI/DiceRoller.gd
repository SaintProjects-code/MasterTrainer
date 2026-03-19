extends PanelContainer

@onready var prompt_label: Label  = $VBox/PromptLabel
@onready var roll_button: Button  = $VBox/RollButton
@onready var result_label: Label  = $VBox/ResultLabel

signal dice_rolled(result: int)

func reset(player_name: String) -> void:
	prompt_label.text = "%s's turn — Roll the dice!" % player_name
	result_label.text = ""
	roll_button.disabled = false

func _on_roll_button_pressed() -> void:
	roll_button.disabled = true
	var result: int = randi_range(1, 6) + randi_range(1, 6)  # 2d6 like the board game
	result_label.text = "Rolled: %d" % result
	await get_tree().create_timer(0.6).timeout
	dice_rolled.emit(result)
