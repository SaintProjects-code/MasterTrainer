extends PanelContainer

signal starter_chosen(player_index: int, pokemon: Dictionary)

var _player_index: int = 0
var _player_name: String = ""

@onready var title_label: Label     = $VBox/TitleLabel
@onready var desc_label: Label      = $VBox/DescLabel
@onready var btn_box: HBoxContainer = $VBox/BtnBox

# Returns the chosen pokemon Dictionary after the player picks.
# Pass `claimed` — an Array of starter names already chosen by earlier players.
func show_for_player(player_index: int, player_name: String, claimed: Array = []) -> Dictionary:
	_player_index = player_index
	_player_name = player_name
	title_label.text = "%s — Choose Your Starter!" % player_name
	desc_label.text = "Pick one Pokemon to begin your journey.\n(Greyed-out starters are already taken!)"

	for c in btn_box.get_children():
		btn_box.remove_child(c)
		c.queue_free()

	for starter in PokemonData.STARTERS:
		var btn = Button.new()
		var is_claimed: bool = starter["name"] in claimed
		btn.text = "%s%s\nType: %s\nHP: %d  ATK: %d" % [
			starter["name"],
			"  ✗" if is_claimed else "",
			starter["type"], starter["hp"], starter["attack"]
		]
		btn.custom_minimum_size = Vector2(140, 80)
		btn.add_theme_font_size_override("font_size", 12)
		btn.disabled = is_claimed
		if is_claimed:
			btn.modulate = Color(0.5, 0.5, 0.5, 0.7)
		var s = starter.duplicate()
		btn.pressed.connect(_on_starter_picked.bind(s))
		btn_box.add_child(btn)

	show()
	# In Godot 4: awaiting a 2-arg signal returns [arg0, arg1]
	var result = await starter_chosen
	return result[1]  # result[0] = player_index, result[1] = pokemon

func _on_starter_picked(pokemon: Dictionary) -> void:
	hide()
	starter_chosen.emit(_player_index, pokemon)
