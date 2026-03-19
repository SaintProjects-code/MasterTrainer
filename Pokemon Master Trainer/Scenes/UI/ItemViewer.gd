extends PanelContainer

signal item_viewer_closed

# Item descriptions and effects
const ITEM_INFO: Dictionary = {
	"pokeball":     {"label":"Poke Ball",      "desc":"Catch Pokemon (standard)"},
	"great_ball":   {"label":"Great Ball",     "desc":"Catch Pokemon (+15 bonus)"},
	"ultra_ball":   {"label":"Ultra Ball",     "desc":"Catch Pokemon (+30 bonus)"},
	"master_ball":  {"label":"Master Ball",    "desc":"Catch any Pokemon (guaranteed)"},
	"potion":       {"label":"Potion",         "desc":"Restore 20 HP to one Pokemon"},
	"super_potion": {"label":"Super Potion",   "desc":"Restore 50 HP to one Pokemon"},
	"full_restore": {"label":"Full Restore",   "desc":"Fully heal one Pokemon"},
	"revive":       {"label":"Revive",         "desc":"Restore fainted Pokemon to 50% HP"},
	"rare_candy":   {"label":"Rare Candy",     "desc":"Add a star to one Pokemon"},
	"x_attack":     {"label":"X Attack",       "desc":"Next battle: +20 ATK to your team"},
	"repel":        {"label":"Repel",          "desc":"Skip next wild Pokemon encounter"},
	"elixir":       {"label":"Elixir",         "desc":"Restore 30 HP to ALL team Pokemon"},
	"max_potion":   {"label":"Max Potion",     "desc":"Restore 100 HP to most injured Pokemon"},
	"smoke_ball":   {"label":"Smoke Ball",     "desc":"Skip your next Event card draw"},
	"lure":         {"label":"Lure",           "desc":"Next Pokemon space gives a stronger Pokemon"},
	"full_heal":    {"label":"Full Heal",      "desc":"Revive all fainted Pokemon to 1 HP"},
}

var _player_index: int = 0
var _mode: String = "view"  # "view" or "use" (for heal items)

@onready var title_label: Label         = $VBox/TitleLabel
@onready var item_list: VBoxContainer   = $VBox/ScrollBox/ItemList
@onready var close_button: Button       = $VBox/CloseButton

func show_items(player_index: int) -> void:
	_player_index = player_index
	_mode = "view"
	title_label.text = "Your Items"
	_refresh()
	show()
	await item_viewer_closed

func _refresh() -> void:
	for c in item_list.get_children():
		c.queue_free()

	var player = GameManager.players[_player_index]

	if player.items.is_empty():
		var lbl = Label.new()
		lbl.text = "No items."
		lbl.add_theme_font_size_override("font_size", 12)
		item_list.add_child(lbl)
		return

	# Count items
	var counts: Dictionary = {}
	for item in player.items:
		counts[item] = counts.get(item, 0) + 1

	for item_key in counts:
		var info = ITEM_INFO.get(item_key, {"label": item_key, "desc": ""})
		var row = HBoxContainer.new()

		var name_lbl = Label.new()
		name_lbl.text = "%s ×%d — %s" % [info["label"], counts[item_key], info["desc"]]
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)

		# Use button for heal/utility items
		if item_key in ["potion", "super_potion", "full_restore", "revive", "rare_candy",
						"x_attack", "repel", "elixir", "max_potion", "smoke_ball", "lure", "full_heal"]:
			var use_btn = Button.new()
			use_btn.text = "Use"
			use_btn.add_theme_font_size_override("font_size", 10)
			use_btn.pressed.connect(_on_use_item.bind(item_key))
			row.add_child(use_btn)

		item_list.add_child(row)

func _on_use_item(item_key: String) -> void:
	var player = GameManager.players[_player_index]

	match item_key:
		"repel":
			player.repel_active = true
			player.items.erase(item_key)
			_refresh()

		"x_attack":
			# Apply +20 attack to all current team members for next battle
			for pokemon in player.caught_pokemon:
				pokemon["attack"] = pokemon.get("attack", 0) + 20
			player.items.erase(item_key)
			_refresh()

		"potion":
			_apply_heal(item_key, 20)

		"super_potion":
			_apply_heal(item_key, 50)

		"full_restore":
			_apply_heal(item_key, 9999)

		"revive":
			_apply_revive(item_key)

		"rare_candy":
			_apply_rare_candy(item_key)

		"elixir":
			# Restore 30 HP to all team Pokemon
			for pokemon in player.caught_pokemon:
				var max_hp: int = pokemon.get("hp", 0)
				pokemon["current_hp"] = mini(max_hp, pokemon.get("current_hp", max_hp) + 30)
			player.items.erase(item_key)
			_refresh()

		"max_potion":
			_apply_heal(item_key, 100)

		"smoke_ball":
			player.smoke_ball_active = true
			player.items.erase(item_key)
			_refresh()

		"lure":
			player.lure_active = true
			player.items.erase(item_key)
			_refresh()

		"full_heal":
			# Revive ALL fainted Pokemon to 1 HP
			for pokemon in player.caught_pokemon:
				if pokemon.get("current_hp", 1) <= 0:
					pokemon["current_hp"] = 1
			player.items.erase(item_key)
			_refresh()

func _apply_heal(item_key: String, amount: int) -> void:
	var player = GameManager.players[_player_index]
	# Heal most injured Pokemon automatically
	var target: Dictionary = {}
	var best_deficit: int = 0
	for pokemon in player.caught_pokemon:
		var deficit: int = pokemon.get("hp", 0) - pokemon.get("current_hp", pokemon.get("hp", 0))
		if deficit > best_deficit:
			best_deficit = deficit
			target = pokemon
	if not target.is_empty():
		var max_hp: int = target.get("hp", 0)
		target["current_hp"] = mini(max_hp, target.get("current_hp", max_hp) + amount)
	player.items.erase(item_key)
	_refresh()

func _apply_revive(item_key: String) -> void:
	var player = GameManager.players[_player_index]
	for pokemon in player.caught_pokemon:
		if pokemon.get("current_hp", 1) <= 0:
			pokemon["current_hp"] = maxi(1, pokemon.get("hp", 10) / 2)
			break
	player.items.erase(item_key)
	_refresh()

func _apply_rare_candy(item_key: String) -> void:
	var player = GameManager.players[_player_index]
	if not player.caught_pokemon.is_empty():
		var idx: int = 0
		player.caught_pokemon[idx] = GameManager.award_battle_star(player.caught_pokemon[idx])
	player.items.erase(item_key)
	_refresh()

func _on_close_button_pressed() -> void:
	hide()
	item_viewer_closed.emit()
