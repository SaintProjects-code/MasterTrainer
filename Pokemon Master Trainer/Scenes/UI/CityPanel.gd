extends PanelContainer

signal city_closed(action: String, gym_index: int)

var _player_index: int = 0
var _gym_index: int = -1

@onready var title_label: Label  = $VBox/TitleLabel
@onready var info_label: Label   = $VBox/InfoLabel
@onready var gym_button: Button  = $VBox/BtnBox/GymButton
@onready var fly_button: Button  = $VBox/BtnBox/FlyButton
@onready var leave_button: Button = $VBox/LeaveButton

# Returns the action chosen: "gym", "fly", or "leave"
func show_city(player_index: int) -> String:
	_player_index = player_index
	var player = GameManager.players[player_index]

	# Heal is performed by board.gd before calling show_city — don't double-heal here.

	# Give 1 random item
	var item1: String = PokemonData.get_random_item()
	player.items.append(item1)

	# Pick an available gym
	_gym_index = -1
	for i in range(PokemonData.GYM_LEADERS.size()):
		if i not in player.defeated_gyms:
			_gym_index = i
			break

	title_label.text = "Welcome to the City!"
	var fly_hint: String = "\n✈ You have %d badges — Fly option available!" % player.badges \
		if player.badges >= GameManager.BADGES_NEEDED else ""
	info_label.text = (
		"All Pokemon healed!\n" +
		"Received: %s%s" % [item1.replace("_", " ").capitalize(), fly_hint]
	)

	if _gym_index >= 0:
		var gym = PokemonData.GYM_LEADERS[_gym_index]
		gym_button.text = "Challenge %s (Gym)" % gym["trainer"]
		gym_button.disabled = false
	else:
		gym_button.text = "All Gyms Defeated!"
		gym_button.disabled = true

	# Fly button visible only with 3+ badges
	fly_button.visible = player.badges >= GameManager.BADGES_NEEDED

	show()
	# await on a 2-arg signal returns [action, gym_index]
	var result: Array = await city_closed
	return result[0]

func _on_gym_button_pressed() -> void:
	hide()
	city_closed.emit("gym", _gym_index)

func _on_fly_button_pressed() -> void:
	hide()
	city_closed.emit("fly", -1)

func _on_leave_button_pressed() -> void:
	hide()
	city_closed.emit("leave", -1)
