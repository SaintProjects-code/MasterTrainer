extends PanelContainer

@onready var title_label: Label  = $VBox/TitleLabel
@onready var winner_label: Label = $VBox/WinnerLabel
@onready var pokemon_label: Label = $VBox/PokemonLabel

func show_win(player) -> void:
	title_label.text = "Pokemon Master!"
	winner_label.text = "%s is the Pokemon Master!" % player.player_name
	pokemon_label.text = "%d Pokemon  |  %d Badges  |  %d pts" % [
		player.caught_pokemon.size() + player.pc_pokemon.size(),
		player.badges,
		player.points]
	show()
