extends Control

const BOARD_SCENE:   String = "res://Scenes/Board/board.tscn"
const BOARD3D_SCENE: String = "res://Scenes/Board/Board3D.tscn"

var _pages: Dictionary = {}
var _settings_labels: Dictionary = {}

func _ready() -> void:
	_build()
	_show_page("main")

# ─── Helpers ──────────────────────────────────────────────────────────────────
func _make_button(txt: String, size: int = 16) -> Button:
	var b = Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(310, 52)
	return b

func _make_label(txt: String, size: int = 14, color: Color = Color.WHITE) -> Label:
	var l = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _make_page(width: float = 360.0, height: float = 440.0) -> VBoxContainer:
	var p = VBoxContainer.new()
	p.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_theme_constant_override("separation", 14)
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.custom_minimum_size = Vector2(width, height)
	p.offset_left  = -width  * 0.5
	p.offset_right =  width  * 0.5
	p.offset_top   = 60.0   # below title block
	p.offset_bottom = 60.0 + height
	return p

# ─── Build all UI ─────────────────────────────────────────────────────────────
func _build() -> void:
	# Full-screen gradient background
	var bg = ColorRect.new()
	bg.color = Color(0.06, 0.06, 0.18, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Decorative top banner
	var banner = ColorRect.new()
	banner.color = Color(0.12, 0.12, 0.32, 1.0)
	banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	banner.custom_minimum_size = Vector2(0, 160)
	banner.offset_bottom = 160
	add_child(banner)

	# Title
	var title = _make_label("Pokemon Master Trainer", 38, Color(1.0, 0.85, 0.0))
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.custom_minimum_size = Vector2(640, 60)
	title.offset_left   = -320
	title.offset_right  =  320
	title.offset_top    =  30
	title.offset_bottom =  90
	add_child(title)

	var sub = _make_label("Board Game", 18, Color(0.65, 0.85, 1.0))
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.custom_minimum_size = Vector2(300, 30)
	sub.offset_left   = -150
	sub.offset_right  =  150
	sub.offset_top    =  100
	sub.offset_bottom =  135
	add_child(sub)

	# Pages
	_pages["main"]     = _build_main_page()
	_pages["single"]   = _build_single_page()
	_pages["multi"]    = _build_multi_page()
	_pages["settings"] = _build_settings_page()

	for p in _pages.values():
		add_child(p)

func _show_page(name: String) -> void:
	for k in _pages:
		_pages[k].visible = (k == name)

# ─── Main page ────────────────────────────────────────────────────────────────
func _build_main_page() -> VBoxContainer:
	var page = _make_page()

	var sp_btn = _make_button("🎮  Single Player")
	sp_btn.pressed.connect(func(): _show_page("single"))
	page.add_child(sp_btn)

	var mp_btn = _make_button("🌐  Multiplayer")
	mp_btn.pressed.connect(func(): _show_page("multi"))
	page.add_child(mp_btn)

	var set_btn = _make_button("⚙  Settings")
	set_btn.pressed.connect(func(): _show_page("settings"))
	page.add_child(set_btn)

	var quit_btn = _make_button("✕  Quit")
	quit_btn.pressed.connect(func(): get_tree().quit())
	page.add_child(quit_btn)

	return page

# ─── Single Player page ───────────────────────────────────────────────────────
func _build_single_page() -> VBoxContainer:
	var page = _make_page()

	page.add_child(_make_label("Single Player", 22, Color(1.0, 0.85, 0.0)))
	page.add_child(HSeparator.new())

	var local_btn = _make_button("🧑‍🤝‍🧑  Local  (Pass & Play)")
	local_btn.pressed.connect(func():
		GameManager.adventure_mode = false
		GameManager.mode_3d = false
		get_tree().change_scene_to_file(BOARD_SCENE)
	)
	page.add_child(local_btn)

	var local_hint = _make_label("Play on one device, pass the controller between turns", 11, Color(0.7, 0.7, 0.7))
	page.add_child(local_hint)

	var local3d_btn = _make_button("✨  Local 3D Mode  (Pass & Play)")
	local3d_btn.pressed.connect(func():
		GameManager.adventure_mode = false
		GameManager.mode_3d = true
		get_tree().change_scene_to_file(BOARD3D_SCENE)
	)
	page.add_child(local3d_btn)

	var local3d_hint = _make_label("Same game — player tokens rendered as 3D chess-piece models!", 11, Color(0.65, 0.85, 1.0))
	page.add_child(local3d_hint)

	var adv_btn = _make_button("🗺  Roguelite Mode  — Soon to Come!")
	adv_btn.disabled = true
	adv_btn.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	adv_btn.tooltip_text = "Coming soon — a full roguelite adventure!"
	page.add_child(adv_btn)

	var adv_hint = _make_label("A roguelite adventure mode is in development!", 11, Color(0.5, 0.5, 0.5))
	page.add_child(adv_hint)

	page.add_child(HSeparator.new())
	var back_btn = _make_button("← Back", 14)
	back_btn.pressed.connect(func(): _show_page("main"))
	page.add_child(back_btn)

	return page

# ─── Multiplayer page ─────────────────────────────────────────────────────────
func _build_multi_page() -> VBoxContainer:
	var page = _make_page()

	page.add_child(_make_label("Multiplayer", 22, Color(1.0, 0.85, 0.0)))
	page.add_child(_make_label("Online play is coming soon!", 13, Color(0.7, 0.7, 0.7)))
	page.add_child(HSeparator.new())

	var host_btn = _make_button("🖥  Host a Game")
	host_btn.disabled = true
	host_btn.tooltip_text = "Coming soon!"
	page.add_child(host_btn)

	var join_btn = _make_button("🔌  Join a Game")
	join_btn.disabled = true
	join_btn.tooltip_text = "Coming soon!"
	page.add_child(join_btn)

	page.add_child(HSeparator.new())
	var back_btn = _make_button("← Back", 14)
	back_btn.pressed.connect(func(): _show_page("main"))
	page.add_child(back_btn)

	return page

# ─── Settings page ────────────────────────────────────────────────────────────
func _build_settings_page() -> VBoxContainer:
	var page = _make_page(440.0, 520.0)

	page.add_child(_make_label("Settings", 22, Color(1.0, 0.85, 0.0)))
	page.add_child(HSeparator.new())

	# ── Battle Speed ──────────────────────────────────────────────────────────
	page.add_child(_make_label("Battle Speed", 14, Color(0.85, 0.85, 0.85)))
	var speed_hb = HBoxContainer.new()
	speed_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	speed_hb.add_theme_constant_override("separation", 10)
	page.add_child(speed_hb)
	for opt in [["1x (Slow)", 1.0], ["2x", 2.0], ["3x (Fast)", 3.0]]:
		var b = Button.new()
		b.text = opt[0]
		b.add_theme_font_size_override("font_size", 13)
		b.custom_minimum_size = Vector2(120, 40)
		var v: float = opt[1]
		b.pressed.connect(func():
			GameManager.set_battle_speed(v)
			_refresh_settings()
		)
		speed_hb.add_child(b)
	var speed_lbl = _make_label("", 12, Color(0.6, 1.0, 0.6))
	_settings_labels["speed"] = speed_lbl
	page.add_child(speed_lbl)

	page.add_child(HSeparator.new())

	# ── Number of Players ─────────────────────────────────────────────────────
	page.add_child(_make_label("Number of Players", 14, Color(0.85, 0.85, 0.85)))
	var np_hb = HBoxContainer.new()
	np_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	np_hb.add_theme_constant_override("separation", 10)
	page.add_child(np_hb)
	for n in [2, 3]:
		var b = Button.new()
		b.text = "%d Players" % n
		b.add_theme_font_size_override("font_size", 14)
		b.custom_minimum_size = Vector2(145, 44)
		var nv: int = n
		b.pressed.connect(func():
			GameManager.num_players = nv
			_refresh_settings()
		)
		np_hb.add_child(b)
	var np_lbl = _make_label("", 12, Color(0.6, 1.0, 0.6))
	_settings_labels["players"] = np_lbl
	page.add_child(np_lbl)

	page.add_child(HSeparator.new())

	# ── Starting Items ────────────────────────────────────────────────────────
	page.add_child(_make_label("Starting Items per Player", 14, Color(0.85, 0.85, 0.85)))
	var si_hb = HBoxContainer.new()
	si_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	si_hb.add_theme_constant_override("separation", 10)
	page.add_child(si_hb)
	var item_opts: Array = [
		["None",  "none"],
		["Basic\n(2 Pokéballs)", "basic"],
		["Full\n(Ball + Great Ball)", "full"],
	]
	for opt in item_opts:
		var b = Button.new()
		b.text = opt[0]
		b.add_theme_font_size_override("font_size", 12)
		b.custom_minimum_size = Vector2(120, 50)
		var ov: String = opt[1]
		b.pressed.connect(func():
			GameManager.starting_items = ov
			_refresh_settings()
		)
		si_hb.add_child(b)
	var si_lbl = _make_label("", 12, Color(0.6, 1.0, 0.6))
	_settings_labels["items"] = si_lbl
	page.add_child(si_lbl)

	page.add_child(HSeparator.new())

	var back_btn = _make_button("← Back  (settings saved)", 14)
	back_btn.pressed.connect(func(): _show_page("main"))
	page.add_child(back_btn)

	_refresh_settings()
	return page

func _refresh_settings() -> void:
	var speed_names: Dictionary = {1.0: "1x (Slow)", 2.0: "2x", 3.0: "3x (Fast)"}
	if _settings_labels.has("speed"):
		_settings_labels["speed"].text = "Selected: %s" % speed_names.get(GameManager.battle_speed, "?")
	if _settings_labels.has("players"):
		_settings_labels["players"].text = "Selected: %d Players" % GameManager.num_players
	var item_names: Dictionary = {
		"none":  "None",
		"basic": "Basic  (2× Pokéball)",
		"full":  "Full  (Pokéball + Great Ball)",
	}
	if _settings_labels.has("items"):
		_settings_labels["items"].text = "Selected: %s" % item_names.get(GameManager.starting_items, "?")
