extends PanelContainer

@onready var vbox: VBoxContainer = $VBox

func refresh(players: Array, current_index: int) -> void:
	# Clear existing player rows (except title)
	for child in vbox.get_children():
		child.queue_free()

	var title = Label.new()
	title.text = "Players"
	title.add_theme_font_size_override("font_size", 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	for i in range(players.size()):
		var p = players[i]
		var row = PanelContainer.new()
		var inner = VBoxContainer.new()
		inner.add_theme_constant_override("separation", 1)
		row.add_child(inner)

		# Highlight current player
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.3, 0.3, 0.8, 0.5) if i == current_index else Color(0.2, 0.2, 0.2, 0.4)
		style.corner_radius_top_left = 4
		style.corner_radius_top_right = 4
		style.corner_radius_bottom_left = 4
		style.corner_radius_bottom_right = 4
		row.add_theme_stylebox_override("panel", style)

		var name_lbl = Label.new()
		name_lbl.text = ("▶ " if i == current_index else "  ") + p.player_name
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_lbl.clip_text = true
		inner.add_child(name_lbl)

		var badge_lbl = Label.new()
		var badge_icons: String = "★".repeat(p.badges) + "·".repeat(GameManager.MAX_BADGES - p.badges)
		badge_lbl.text = " B:%d/%d [%s]" % [p.badges, GameManager.MAX_BADGES, badge_icons]
		badge_lbl.add_theme_font_size_override("font_size", 10)
		if p.badges >= GameManager.BADGES_NEEDED:
			badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.0))
		if p.badges >= GameManager.MAX_BADGES:
			badge_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.4))
		inner.add_child(badge_lbl)

		var pts_lbl = Label.new()
		pts_lbl.text = " ⭐ Points: %d / 30" % p.points
		pts_lbl.add_theme_font_size_override("font_size", 10)
		if p.points >= 20:
			pts_lbl.add_theme_color_override("font_color", Color(1.0, 0.6, 0.1))
		inner.add_child(pts_lbl)

		var info_lbl = Label.new()
		info_lbl.text = " Pkmn:%d  E4:%d%s" % [
			p.caught_pokemon.size(),
			p.elite_four_defeated,
			" ★Gary" if p.gary_defeated else ""]
		info_lbl.add_theme_font_size_override("font_size", 10)
		inner.add_child(info_lbl)

		var item_lbl = Label.new()
		var item_counts: Dictionary = {}
		for item in p.items:
			item_counts[item] = item_counts.get(item, 0) + 1
		var item_str: String = ""
		for k in item_counts:
			item_str += "%s×%d " % [k.replace("_", ""), item_counts[k]]
		item_lbl.text = " " + (item_str.strip_edges() if item_str else "—")
		item_lbl.add_theme_font_size_override("font_size", 9)
		item_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
		item_lbl.clip_text = true
		inner.add_child(item_lbl)

		vbox.add_child(row)
