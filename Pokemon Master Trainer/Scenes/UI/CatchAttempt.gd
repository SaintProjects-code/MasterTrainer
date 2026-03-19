extends PanelContainer

@onready var title_label: Label      = $VBox/TitleLabel
@onready var pokemon_label: Label    = $VBox/PokemonLabel
@onready var stats_label: Label      = $VBox/StatsLabel
@onready var item_button: OptionButton = $VBox/HBox/ItemButton
@onready var catch_button: Button    = $VBox/HBox/CatchButton
@onready var result_label: Label     = $VBox/ResultLabel

signal catch_resolved(success: bool, pokemon: Dictionary, player_index: int)

var _current_pokemon: Dictionary = {}
var _current_player_index: int = 0

func show_catch(player_index: int, pokemon: Dictionary) -> void:
	_current_pokemon = pokemon
	_current_player_index = player_index
	var player = GameManager.players[player_index]

	title_label.text = "%s encountered a wild Pokemon!" % player.player_name
	pokemon_label.text = pokemon["name"]
	stats_label.text = "Type: %s  |  HP: %d  |  ATK: %d  |  ★%d  (+30 catch bonus — fight first for +50!)" % [
		pokemon["type"], pokemon["hp"], pokemon["attack"], pokemon.get("stars", 0)]
	result_label.text = ""
	catch_button.disabled = false

	# Populate item dropdown
	item_button.clear()
	item_button.add_item("No Item")
	var item_counts: Dictionary = {}
	for item in player.items:
		item_counts[item] = item_counts.get(item, 0) + 1
	for k in item_counts:
		item_button.add_item("%s ×%d" % [k.replace("_"," ").capitalize(), item_counts[k]])
	item_button.set_meta("item_keys", item_counts.keys())

	# CPU auto-catch: pick best ball and resolve without showing UI
	if player.is_cpu:
		var chosen_ball: String = _cpu_pick_ball(player, pokemon)
		if chosen_ball != "":
			player.items.erase(chosen_ball)
		var success: bool = GameManager.attempt_catch(pokemon, chosen_ball, player_index)
		result_label.text = "Caught!" if success else "Escaped..."
		show()
		await get_tree().create_timer(0.8).timeout
		hide()
		catch_resolved.emit(success, pokemon, player_index)
		return

	show()
	await catch_resolved

func _cpu_pick_ball(player, pokemon: Dictionary) -> String:
	var is_legendary: bool = false
	if pokemon.has("id"):
		var leg_ids: Array = [144,145,146,150,151]
		is_legendary = pokemon["id"] in leg_ids
	var stage: int = pokemon.get("stage", 0)
	var priority: Array = ["master_ball","ultra_ball","great_ball","pokeball"]
	var available: Array = []
	for b in priority:
		if b in player.items:
			available.append(b)
	if available.is_empty():
		return ""
	match player.cpu_difficulty:
		1:  # Easy — pokeball only
			return "pokeball" if "pokeball" in player.items else ""
		2:  # Medium — best ball for strong/legendary
			if is_legendary or stage >= 2:
				return available[0]
			return available[-1]
		3:  # Hard — master ball for legendaries, great/ultra otherwise
			if is_legendary:
				return available[0]
			if stage == 0:
				return available[-1]
			for b in ["great_ball", "ultra_ball"]:
				if b in player.items:
					return b
			return available[-1]
	return available[-1]

func _on_catch_button_pressed() -> void:
	catch_button.disabled = true
	var player = GameManager.players[_current_player_index]

	# Determine used item
	var item_keys: Array = item_button.get_meta("item_keys") if item_button.has_meta("item_keys") else []
	var selected_item: String = ""
	var selected_idx: int = item_button.selected - 1  # -1 because index 0 = "No Item"
	if selected_idx >= 0 and selected_idx < item_keys.size():
		selected_item = item_keys[selected_idx]
		player.items.erase(selected_item)  # consume item

	var success: bool = GameManager.attempt_catch(_current_pokemon, selected_item, _current_player_index)
	result_label.text = "Caught!" if success else "Escaped..."

	await get_tree().create_timer(1.2).timeout
	hide()
	catch_resolved.emit(success, _current_pokemon, _current_player_index)
