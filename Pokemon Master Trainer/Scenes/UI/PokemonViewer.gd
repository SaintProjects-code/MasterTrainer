extends PanelContainer

signal viewer_closed

# Whether PC tab is available (only at cities)
var _show_pc: bool = false
var _player_index: int = 0
var _viewing_pc: bool = false

@onready var title_label: Label         = $VBox/TitleLabel
@onready var tab_box: HBoxContainer     = $VBox/TabBox
@onready var team_tab_btn: Button       = $VBox/TabBox/TeamTabBtn
@onready var pc_tab_btn: Button         = $VBox/TabBox/PCTabBtn
@onready var scroll: ScrollContainer    = $VBox/Scroll
@onready var list: VBoxContainer        = $VBox/Scroll/List
@onready var hint_label: Label          = $VBox/HintLabel
@onready var close_button: Button       = $VBox/CloseButton

func show_pokemon(player_index: int, show_pc: bool = false) -> void:
	_player_index = player_index
	_show_pc = show_pc   # true when at a city — enables →PC deposit button
	_viewing_pc = false
	var player = GameManager.players[player_index]
	title_label.text = "%s's Pokemon" % player.player_name
	pc_tab_btn.visible = true  # PC tab always visible; pull anytime, deposit only at cities
	hint_label.text = "Team: first 3 slots battle. ↑↓ reorder. PC tab: pull to team anytime."
	_refresh_list()
	show()
	await viewer_closed

func _refresh_list() -> void:
	for c in list.get_children():
		c.queue_free()

	var player = GameManager.players[_player_index]
	var source: Array = player.pc_pokemon if _viewing_pc else player.caught_pokemon

	if source.is_empty():
		var empty = Label.new()
		empty.text = "No Pokemon here!" if _viewing_pc else "No Pokemon caught yet!"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_size_override("font_size", 12)
		list.add_child(empty)
		return

	for i in range(source.size()):
		var p: Dictionary = source[i]
		var row = _make_row(p, i, source.size())
		list.add_child(row)

func _make_row(p: Dictionary, idx: int, total: int) -> Control:
	var cur_hp: int = p.get("current_hp", p.get("hp", 0))
	var max_hp: int = p.get("hp", 0)
	var is_fainted: bool = cur_hp <= 0

	var row = PanelContainer.new()
	var style = StyleBoxFlat.new()
	var base_col: Color = _type_color(p.get("type", "Normal"))
	style.bg_color = base_col.darkened(0.5) if is_fainted else base_col
	if not _viewing_pc and idx < 3 and not is_fainted:
		# Highlight battle team slots
		style.border_color = Color(1, 1, 0)
		style.border_width_top = 2
		style.border_width_bottom = 2
		style.border_width_left = 2
		style.border_width_right = 2
	style.corner_radius_top_left    = 4
	style.corner_radius_top_right   = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	row.add_theme_stylebox_override("panel", style)

	var hbox = HBoxContainer.new()
	row.add_child(hbox)

	# Slot indicator
	var slot_lbl = Label.new()
	if not _viewing_pc:
		slot_lbl.text = "[%d]" % (idx + 1)
		if idx < 3:
			slot_lbl.add_theme_color_override("font_color", Color(1, 1, 0))
	else:
		slot_lbl.text = "PC"
	slot_lbl.custom_minimum_size = Vector2(32, 0)
	slot_lbl.add_theme_font_size_override("font_size", 11)
	hbox.add_child(slot_lbl)

	# Stars
	var stars: int = p.get("stars", 0)
	var star_lbl = Label.new()
	star_lbl.text = "★".repeat(stars) + "☆".repeat(maxi(0, 3 - stars))
	star_lbl.add_theme_font_size_override("font_size", 11)
	star_lbl.custom_minimum_size = Vector2(48, 0)
	hbox.add_child(star_lbl)

	# Stage label (Basic / Stg.1 / Stg.2 / ★LEG)
	var stage_lbl = Label.new()
	stage_lbl.text = PokemonData.get_stage_label(p.get("id", 0))
	stage_lbl.add_theme_font_size_override("font_size", 10)
	stage_lbl.custom_minimum_size = Vector2(44, 0)
	if p.get("id", 0) in PokemonData.LEGENDARIES:
		stage_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.1))
	hbox.add_child(stage_lbl)

	# Name
	var name_lbl = Label.new()
	name_lbl.text = "#%d %s" % [p.get("id", 0), p.get("name", "?")]
	name_lbl.custom_minimum_size = Vector2(110, 0)
	name_lbl.add_theme_font_size_override("font_size", 12)
	hbox.add_child(name_lbl)

	# Type
	var type_lbl = Label.new()
	type_lbl.text = p.get("type", "?")
	type_lbl.custom_minimum_size = Vector2(65, 0)
	type_lbl.add_theme_font_size_override("font_size", 11)
	hbox.add_child(type_lbl)

	# Status + HP/ATK
	var stats_lbl = Label.new()
	if is_fainted:
		stats_lbl.text = "FAINTED | ATK:%d" % p.get("attack", 0)
		stats_lbl.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	else:
		stats_lbl.text = "HP:%d/%d ATK:%d" % [cur_hp, max_hp, p.get("attack", 0)]
	# Held item indicator on the stats line
	var held: String = p.get("held_item", "")
	if held != "" and PokemonData.HELD_ITEM_DATA.has(held):
		stats_lbl.text += "  🎒%s" % PokemonData.HELD_ITEM_DATA[held]["name"]
	stats_lbl.add_theme_font_size_override("font_size", 11)
	stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(stats_lbl)

	# View Stats button
	var vs_btn = Button.new()
	vs_btn.text = "📊"
	vs_btn.add_theme_font_size_override("font_size", 11)
	vs_btn.tooltip_text = "View Stats"
	vs_btn.pressed.connect(_on_view_stats.bind(p))
	hbox.add_child(vs_btn)

	# Held item buttons (team tab only, not PC)
	if not _viewing_pc:
		if held != "":
			var rem_btn = Button.new()
			rem_btn.text = "✕"
			rem_btn.add_theme_font_size_override("font_size", 10)
			rem_btn.tooltip_text = "Remove held item"
			rem_btn.pressed.connect(_on_remove_item.bind(p))
			rem_btn.modulate = Color(1.0, 0.5, 0.5)
			hbox.add_child(rem_btn)
		else:
			var give_btn = Button.new()
			give_btn.text = "🎒"
			give_btn.add_theme_font_size_override("font_size", 10)
			give_btn.tooltip_text = "Give item"
			give_btn.pressed.connect(_on_give_item.bind(p))
			hbox.add_child(give_btn)

	# Reorder / PC swap buttons
	if _viewing_pc:
		var pull_btn = Button.new()
		pull_btn.text = "→Team"
		pull_btn.add_theme_font_size_override("font_size", 10)
		pull_btn.pressed.connect(_on_pull_from_pc.bind(idx))
		hbox.add_child(pull_btn)
	else:
		# Move up
		if idx > 0:
			var up_btn = Button.new()
			up_btn.text = "↑"
			up_btn.add_theme_font_size_override("font_size", 11)
			up_btn.pressed.connect(_on_move_up.bind(idx))
			hbox.add_child(up_btn)
		else:
			var spacer = Control.new()
			spacer.custom_minimum_size = Vector2(24, 0)
			hbox.add_child(spacer)

		# Move down
		if idx < total - 1:
			var down_btn = Button.new()
			down_btn.text = "↓"
			down_btn.add_theme_font_size_override("font_size", 11)
			down_btn.pressed.connect(_on_move_down.bind(idx))
			hbox.add_child(down_btn)
		else:
			var spacer = Control.new()
			spacer.custom_minimum_size = Vector2(24, 0)
			hbox.add_child(spacer)

		# Send to PC (only if at city with PC access and team > 1)
		if _show_pc:
			var pc_btn = Button.new()
			pc_btn.text = "→PC"
			pc_btn.add_theme_font_size_override("font_size", 10)
			pc_btn.pressed.connect(_on_send_to_pc.bind(idx))
			hbox.add_child(pc_btn)

	return row

func _on_move_up(idx: int) -> void:
	var player = GameManager.players[_player_index]
	var team: Array = player.caught_pokemon
	var tmp = team[idx - 1]
	team[idx - 1] = team[idx]
	team[idx] = tmp
	_refresh_list()

func _on_move_down(idx: int) -> void:
	var player = GameManager.players[_player_index]
	var team: Array = player.caught_pokemon
	var tmp = team[idx + 1]
	team[idx + 1] = team[idx]
	team[idx] = tmp
	_refresh_list()

func _on_send_to_pc(idx: int) -> void:
	var player = GameManager.players[_player_index]
	if player.caught_pokemon.size() <= 1:
		return  # keep at least one
	var pokemon = player.caught_pokemon[idx]
	player.caught_pokemon.remove_at(idx)
	player.pc_pokemon.append(pokemon)
	_refresh_list()

func _on_pull_from_pc(idx: int) -> void:
	var player = GameManager.players[_player_index]
	if player.caught_pokemon.size() >= GameManager.MAX_TEAM_SIZE:
		# Team full — displace the last team slot to PC to make room
		var last_idx: int = player.caught_pokemon.size() - 1
		var displaced = player.caught_pokemon[last_idx]
		player.caught_pokemon.remove_at(last_idx)
		player.pc_pokemon.append(displaced)
	var pokemon = player.pc_pokemon[idx]
	player.pc_pokemon.remove_at(idx)
	player.caught_pokemon.append(pokemon)
	_refresh_list()

func _on_team_tab_btn_pressed() -> void:
	_viewing_pc = false
	_refresh_list()

func _on_pc_tab_btn_pressed() -> void:
	_viewing_pc = true
	_refresh_list()

func _on_close_button_pressed() -> void:
	hide()
	viewer_closed.emit()

func _on_view_stats(p: Dictionary) -> void:
	# Build a simple modal overlay showing HP and ATK
	var overlay = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.15, 0.97)
	style.border_color = Color(1, 1, 0, 0.9)
	style.border_width_top    = 2
	style.border_width_bottom = 2
	style.border_width_left   = 2
	style.border_width_right  = 2
	style.corner_radius_top_left    = 6
	style.corner_radius_top_right   = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	overlay.add_theme_stylebox_override("panel", style)
	overlay.custom_minimum_size = Vector2(220, 0)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	overlay.add_child(vb)

	# Title
	var title = Label.new()
	title.text = "#%d  %s" % [p.get("id", 0), p.get("name", "?")]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1, 1, 0))
	vb.add_child(title)

	# Separator
	var sep = HSeparator.new()
	vb.add_child(sep)

	# HP stat
	var cur_hp: int = p.get("current_hp", p.get("hp", 0))
	var max_hp: int = p.get("hp", 0)
	var hp_lbl = Label.new()
	hp_lbl.text = "❤ HP:    %d / %d" % [cur_hp, max_hp]
	hp_lbl.add_theme_font_size_override("font_size", 13)
	if cur_hp <= 0:
		hp_lbl.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	vb.add_child(hp_lbl)

	# ATK stat
	var atk_lbl = Label.new()
	atk_lbl.text = "⚔ ATK:  %d" % p.get("attack", 0)
	atk_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(atk_lbl)

	# DEF stat
	var def_lbl = Label.new()
	def_lbl.text = "🛡 DEF:  %d" % p.get("defense", 0)
	def_lbl.add_theme_font_size_override("font_size", 13)
	def_lbl.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	vb.add_child(def_lbl)

	# SPD stat
	var spd_lbl = Label.new()
	spd_lbl.text = "💨 SPD:  %d" % p.get("speed", 0)
	spd_lbl.add_theme_font_size_override("font_size", 13)
	spd_lbl.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	vb.add_child(spd_lbl)

	# Stars
	var stars: int = p.get("stars", 0)
	var star_lbl = Label.new()
	star_lbl.text = "★ Stars: " + "★".repeat(stars) + "☆".repeat(maxi(0, 3 - stars))
	star_lbl.add_theme_font_size_override("font_size", 13)
	vb.add_child(star_lbl)

	# Held item
	var held_key: String = p.get("held_item", "")
	if held_key != "" and PokemonData.HELD_ITEM_DATA.has(held_key):
		var hi_data: Dictionary = PokemonData.HELD_ITEM_DATA[held_key]
		var sep_hi = HSeparator.new()
		vb.add_child(sep_hi)
		var hi_title = Label.new()
		hi_title.text = "🎒 Held: %s%s" % [hi_data["name"], "  (one-time)" if hi_data["one_time"] else ""]
		hi_title.add_theme_font_size_override("font_size", 12)
		hi_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
		vb.add_child(hi_title)
		var hi_desc = Label.new()
		hi_desc.text = hi_data["desc"]
		hi_desc.add_theme_font_size_override("font_size", 11)
		hi_desc.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
		hi_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hi_desc.custom_minimum_size = Vector2(220, 0)
		vb.add_child(hi_desc)
		overlay.custom_minimum_size = Vector2(260, 0)

	# Ability
	var ability_key: String = p.get("ability", "")
	if ability_key != "" and PokemonData.ABILITY_DATA.has(ability_key):
		var ab_data: Dictionary = PokemonData.ABILITY_DATA[ability_key]
		var sep2 = HSeparator.new()
		vb.add_child(sep2)
		var ab_title = Label.new()
		ab_title.text = "✦ Ability: %s  [%s]" % [ab_data["name"], ab_data["cat"]]
		ab_title.add_theme_font_size_override("font_size", 12)
		ab_title.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
		vb.add_child(ab_title)
		var ab_desc = Label.new()
		ab_desc.text = ab_data["desc"]
		ab_desc.add_theme_font_size_override("font_size", 11)
		ab_desc.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
		ab_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ab_desc.custom_minimum_size = Vector2(220, 0)
		vb.add_child(ab_desc)
		# Category legend
		var cat_sep = HSeparator.new()
		vb.add_child(cat_sep)
		var cat_legend = Label.new()
		cat_legend.text = "Ability Types:\nP=Passive  M=Match-start  T=Turn-start\nD=On-death  L=Lead slot  MID=Slot 2  END=Last alive"
		cat_legend.add_theme_font_size_override("font_size", 10)
		cat_legend.add_theme_color_override("font_color", Color(0.55, 0.55, 0.65))
		cat_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cat_legend.custom_minimum_size = Vector2(220, 0)
		vb.add_child(cat_legend)
		overlay.custom_minimum_size = Vector2(260, 0)

	# Close button
	var close = Button.new()
	close.text = "Close"
	close.add_theme_font_size_override("font_size", 12)
	vb.add_child(close)

	# Center the overlay over the viewer
	overlay.position = Vector2(
		(size.x - 220) * 0.5,
		(size.y - 180) * 0.5
	)
	add_child(overlay)
	close.pressed.connect(overlay.queue_free)

func _on_remove_item(p: Dictionary) -> void:
	var player = GameManager.players[_player_index]
	var item: String = p.get("held_item", "")
	if item == "":
		return
	p.erase("held_item")
	player.items.append(item)
	_refresh_list()

func _on_give_item(p: Dictionary) -> void:
	var player = GameManager.players[_player_index]
	# Gather holdable items from player's inventory
	var holdable: Array = []
	for item in player.items:
		if PokemonData.HELD_ITEM_DATA.has(item) and item not in holdable:
			holdable.append(item)

	if holdable.is_empty():
		_show_no_items_popup()
		return

	_show_item_picker(p, holdable)

func _show_no_items_popup() -> void:
	var overlay = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color            = Color(0.1, 0.1, 0.15, 0.97)
	style.border_color        = Color(1, 0.6, 0.1, 0.9)
	style.border_width_top    = 2; style.border_width_bottom = 2
	style.border_width_left   = 2; style.border_width_right  = 2
	style.corner_radius_top_left = 6; style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6; style.corner_radius_bottom_right = 6
	overlay.add_theme_stylebox_override("panel", style)
	overlay.custom_minimum_size = Vector2(200, 0)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	overlay.add_child(vb)
	var lbl = Label.new()
	lbl.text = "No holdable items\nin inventory!"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	vb.add_child(lbl)
	var close = Button.new()
	close.text = "OK"
	vb.add_child(close)
	overlay.position = Vector2((size.x - 200) * 0.5, (size.y - 80) * 0.5)
	add_child(overlay)
	close.pressed.connect(overlay.queue_free)

func _show_item_picker(p: Dictionary, holdable: Array) -> void:
	var overlay = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color            = Color(0.08, 0.08, 0.14, 0.97)
	style.border_color        = Color(1.0, 0.75, 0.1, 0.9)
	style.border_width_top    = 2; style.border_width_bottom = 2
	style.border_width_left   = 2; style.border_width_right  = 2
	style.corner_radius_top_left = 6; style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6; style.corner_radius_bottom_right = 6
	overlay.add_theme_stylebox_override("panel", style)
	overlay.custom_minimum_size = Vector2(270, 0)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	overlay.add_child(vb)

	var title = Label.new()
	title.text = "Give Item to %s" % p.get("name", "?")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0))
	vb.add_child(title)
	vb.add_child(HSeparator.new())

	for item_key in holdable:
		var hi = PokemonData.HELD_ITEM_DATA[item_key]
		var row = HBoxContainer.new()
		var info = Label.new()
		info.text = "🎒 %s%s\n   %s" % [
			hi["name"],
			"  ★1x" if hi["one_time"] else "",
			hi["desc"]
		]
		info.add_theme_font_size_override("font_size", 10)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(200, 0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var give_btn = Button.new()
		give_btn.text = "Give"
		give_btn.add_theme_font_size_override("font_size", 10)
		var item_ref: String = item_key  # capture for lambda
		give_btn.pressed.connect(func():
			var player = GameManager.players[_player_index]
			p["held_item"] = item_ref
			player.items.erase(item_ref)
			overlay.queue_free()
			_refresh_list()
		)
		row.add_child(give_btn)
		vb.add_child(row)
		vb.add_child(HSeparator.new())

	var cancel = Button.new()
	cancel.text = "Cancel"
	cancel.add_theme_font_size_override("font_size", 11)
	vb.add_child(cancel)
	overlay.position = Vector2((size.x - 270) * 0.5, maxi(20, int((size.y - 300) * 0.5)))
	add_child(overlay)
	cancel.pressed.connect(overlay.queue_free)

func _type_color(type: String) -> Color:
	match type:
		"Fire":     return Color(0.9, 0.35, 0.2, 0.7)
		"Water":    return Color(0.2, 0.5, 0.9, 0.7)
		"Grass":    return Color(0.2, 0.7, 0.3, 0.7)
		"Electric": return Color(0.9, 0.8, 0.1, 0.7)
		"Psychic":  return Color(0.9, 0.3, 0.6, 0.7)
		"Ice":      return Color(0.5, 0.85, 0.95, 0.7)
		"Dragon":   return Color(0.4, 0.2, 0.9, 0.7)
		"Ghost":    return Color(0.4, 0.3, 0.6, 0.7)
		"Rock":     return Color(0.6, 0.55, 0.35, 0.7)
		"Ground":   return Color(0.8, 0.65, 0.35, 0.7)
		"Bug":      return Color(0.5, 0.7, 0.2, 0.7)
		"Poison":   return Color(0.6, 0.2, 0.65, 0.7)
		"Fighting": return Color(0.75, 0.25, 0.2, 0.7)
		_:          return Color(0.4, 0.4, 0.4, 0.7)
