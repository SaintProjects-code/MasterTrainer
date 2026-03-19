extends PanelContainer

signal battle_resolved(result: Dictionary)

# ─── Battle state ──────────────────────────────────────────────────────────────
var team_a: Array = []
var team_b: Array = []
var idx_a: int = 0
var idx_b: int = 0
var name_a: String = ""
var name_b: String = ""
var battle_type: String = ""
var player_index: int = 0
var target_index: int = -1
var e4_index: int = -1
var gym_index: int = -1
var battle_active: bool = false
var _winner: String = ""
var _killers_a: Array = []
var _alive_a: Array = []

# ─── Ability / Status state ────────────────────────────────────────────────────
# Per-slot battle state for each team (indexed same as team arrays)
# Each entry: {atk_mod, def_mod, burn, poison, poison_rounds, sleep, freeze,
#              stun, stun_perm_rounds, sturdy_used, multiscale_used,
#              speed_boost_stacks, guts_active, entry_done,
#              pending_stun_rounds, pending_heal_wish, pending_baton_pass_atk}
var bst_a: Array = []
var bst_b: Array = []

# Field / match-wide state
var field: Dictionary = {}
# field keys: drought_a, drought_b, snow_warning_a, snow_warning_b

var round_count: int = 0
var initial_size_a: int = 0
var initial_size_b: int = 0

# ─── UI refs ───────────────────────────────────────────────────────────────────
@onready var title_label: Label          = $VBox/TitleLabel
@onready var team_a_box: VBoxContainer   = $VBox/TeamsHBox/TeamABox
@onready var team_b_box: VBoxContainer   = $VBox/TeamsHBox/TeamBBox
@onready var log_label: RichTextLabel    = $VBox/LogScroll/LogLabel
@onready var log_scroll: ScrollContainer = $VBox/LogScroll
@onready var next_button: Button         = $VBox/BtnHBox/NextButton
@onready var auto_button: Button         = $VBox/BtnHBox/AutoButton
@onready var speed_box: HBoxContainer    = $VBox/BtnHBox/SpeedBox
@onready var close_button: Button        = $VBox/CloseButton

# ─── Log color helpers ─────────────────────────────────────────────────────────
# _log_text is a write-only pseudo-property — assigning appends plain text.
# Use direct log_label.append_text() with BBCode tags for colored lines.
var _log_text: String:
	set(v): log_label.append_text(v)
	get: return ""

func _log_player(t: String) -> void:
	# Player (team_a) actions — soft blue
	log_label.append_text("[color=#9cddff]%s[/color]" % t)
func _log_enemy(t: String) -> void:
	# Opponent (team_b) actions — soft orange
	log_label.append_text("[color=#ffb07a]%s[/color]" % t)
func _log_round_hdr(t: String) -> void:
	log_label.append_text("[color=#888888]%s[/color]" % t)
func _log_faint(t: String) -> void:
	log_label.append_text("[color=#ff8080]%s[/color]" % t)
func _log_win(t: String) -> void:
	log_label.append_text("[color=#ffd700]%s[/color]" % t)
func _log_terrain(t: String) -> void:
	log_label.append_text("[color=#90ee90]%s[/color]" % t)

# ─── Public API ────────────────────────────────────────────────────────────────
func show_battle(a_name: String, a_team: Array,
				 b_name: String, b_team: Array,
				 btype: String, pidx: int,
				 tidx: int = -1, e4idx: int = -1, gymidx: int = -1,
				 cpu_auto: bool = false) -> void:
	name_a = a_name
	name_b = b_name
	team_a = a_team
	team_b = b_team
	battle_type = btype
	player_index = pidx
	target_index = tidx
	e4_index = e4idx
	gym_index = gymidx
	idx_a = 0
	idx_b = 0
	round_count = 0
	battle_active = true
	_winner = ""
	_killers_a = []
	_alive_a = []

	initial_size_a = team_a.size()
	initial_size_b = team_b.size()

	# Skip pre-fainted Pokemon
	while idx_a < team_a.size() and team_a[idx_a]["current_hp"] <= 0:
		idx_a += 1
	while idx_b < team_b.size() and team_b[idx_b]["current_hp"] <= 0:
		idx_b += 1

	# Init per-slot battle state
	bst_a = []
	bst_b = []
	for _i in range(team_a.size()):
		bst_a.append(_new_slot_state())
	for _i in range(team_b.size()):
		bst_b.append(_new_slot_state())

	field = {
		"drought_a": false, "drought_b": false,
		"snow_warning_a": false, "snow_warning_b": false,
		"shield_bearer_a": false, "shield_bearer_b": false,
		"rivalry_active": false,
		"terrain": "none",      # "grassy" | "electric" | "psychic" | "none"
		"terrain_rounds": 0,    # rounds remaining
		"terrain_setter": "",   # "a" or "b" — who set the terrain
	}

	title_label.text = _get_title()

	if idx_a >= team_a.size():
		log_label.clear(); log_label.append_text("Battle start!\n%s has no healthy Pokemon!\n" % name_a)
		close_button.show()
		next_button.disabled = true
		auto_button.disabled = true
		_winner = "defender"
		show()
		if cpu_auto:
			await get_tree().create_timer(0.4).timeout
			_on_close_button_pressed()
		await battle_resolved
		return
	if idx_b >= team_b.size():
		log_label.clear(); log_label.append_text("Battle start!\n%s has no healthy Pokemon!\n" % name_b)
		close_button.show()
		next_button.disabled = true
		auto_button.disabled = true
		_winner = "attacker"
		show()
		if cpu_auto:
			await get_tree().create_timer(0.4).timeout
			_on_close_button_pressed()
		await battle_resolved
		return

	# ── Match-start abilities ──────────────────────────────────────────────
	log_label.clear()
	log_label.append_text("Battle start!\n%s sends out %s!\n%s sends out %s!\n" % [
		name_a, team_a[idx_a]["name"], name_b, team_b[idx_b]["name"]])
	_apply_match_start_abilities()

	close_button.hide()
	if cpu_auto:
		next_button.disabled = true
		auto_button.disabled = true
	else:
		next_button.disabled = false
		auto_button.disabled = false
	_refresh_teams()
	show()
	if cpu_auto:
		_run_battle_auto()
	await battle_resolved

func _new_slot_state() -> Dictionary:
	return {
		"atk_mod": 0,
		"def_mod": 0,
		"burn": false,
		"poison": false,
		"poison_rounds": 0,
		"sleep": 0,
		"freeze": 0,
		"stun": false,
		"stun_perm_rounds": 0,
		"sturdy_used": false,
		"multiscale_used": false,
		"speed_boost_stacks": 0,
		"guts_active": false,
		"entry_done": false,
		"pending_stun_rounds": 0,
		"pending_heal_wish": false,
		"pending_baton_pass_atk": 0,
		# New ability tracking
		"veteran_immune": false,     # Veteran: immune to Stun/Freeze (2+ stars)
		"thief_count": 0,            # Thief: stolen ATK count (max 3)
		"cascade_ready": false,      # Cascade: next ally's first attack doubled
		"relay_pending": 0,          # Relay: ATK to pass to next ally on entry
		"dynasty_pending": 0,        # Dynasty: ATK bonus queued from ally's KO
		# Held item one-time use tracking
		"sitrus_used": false,        # Sitrus Berry: consumed flag
		"focus_used": false,         # Focus Sash: consumed flag
		"lum_used": false,           # Lum Berry: consumed flag
		"eject_used": false,         # Eject Button: consumed flag
		# New statuses
		"flinch": false,             # Flinch: skip next attack 100% (then cleared)
		"confusion": 0,              # Confusion: rounds remaining (25% self-hit per round)
	}

func _run_battle_auto() -> void:
	next_button.disabled = true
	auto_button.disabled = true
	while battle_active:
		_do_round()
		await get_tree().create_timer(GameManager.get_battle_delay()).timeout
	close_button.hide()
	await get_tree().create_timer(0.4).timeout
	_on_close_button_pressed()

# ─── Match-start abilities ─────────────────────────────────────────────────────
func _apply_match_start_abilities() -> void:
	var ab_a: String = _get_ability(team_a[idx_a])
	var ab_b: String = _get_ability(team_b[idx_b])

	match ab_a:
		"intimidate":
			bst_b[idx_b]["atk_mod"] -= 15
			_log_text +="  ⚔ [Intimidate] %s: %s ATK -15!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
		"hypnosis":
			bst_b[idx_b]["sleep"] = randi_range(1, 2)
			_log_text +="  💤 [Hypnosis] %s: %s falls Asleep (%d rounds)!\n" % [
				team_a[idx_a]["name"], team_b[idx_b]["name"], bst_b[idx_b]["sleep"]]
		"drought":
			field["drought_a"] = true
			for i in range(team_a.size()):
				bst_a[i]["atk_mod"] += 10
			_log_text +="  ☀ [Drought] %s: Sunlight! %s's team ATK +10!\n" % [team_a[idx_a]["name"], name_a]
		"snow_warning":
			field["snow_warning_a"] = true
			_log_text +="  ❄ [Snow Warning] %s: Hail! %s's team takes 5 chip dmg/round!\n" % [team_a[idx_a]["name"], name_b]
		"pressure":
			bst_b[idx_b]["atk_mod"] -= 10
			_log_text +="  👁 [Pressure] %s: %s ATK -10!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
		"thunder_wave":
			bst_b[idx_b]["stun_perm_rounds"] = 2
			bst_b[idx_b]["stun"] = true
			_log_text +="  ⚡ [Thunder Wave] %s: %s Stunned for 2 rounds!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
		"veteran":
			if team_a[idx_a].get("stars", 0) >= 2:
				bst_a[idx_a]["atk_mod"] += 20
				bst_a[idx_a]["veteran_immune"] = true
				_log_text +="  🎖 [Veteran] %s: battle-hardened! ATK +20, immune to Stun/Freeze!\n" % team_a[idx_a]["name"]
		"jinx":
			var jinx_roll: int = randi() % 3
			if jinx_roll == 0 and not bst_b[idx_b]["burn"]:
				bst_b[idx_b]["burn"] = true
				_log_text +="  🎃 [Jinx] %s: cursed %s with Burn!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
			elif jinx_roll == 1 and not bst_b[idx_b]["poison"]:
				bst_b[idx_b]["poison"] = true
				_log_text +="  🎃 [Jinx] %s: cursed %s with Poison!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
			else:
				bst_b[idx_b]["stun"] = true
				_log_text +="  🎃 [Jinx] %s: cursed %s with Stun!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
		"pack_leader":
			var alive_a: int = 0
			for p in team_a:
				if p.get("current_hp", 0) > 0:
					alive_a += 1
			var pack_bonus: int = maxi(0, alive_a - 1) * 6
			if pack_bonus > 0:
				for i in range(team_a.size()):
					bst_a[i]["atk_mod"] += pack_bonus
				_log_text +="  🐺 [Pack Leader] %s: pack of %d! Team ATK +%d!\n" % [team_a[idx_a]["name"], alive_a, pack_bonus]
		"star_power":
			var stars_a: int = team_a[idx_a].get("stars", 0)
			if stars_a > 0:
				bst_a[idx_a]["atk_mod"] += stars_a * 12
				_log_text +="  ✨ [Star Power] %s: %d stars → ATK +%d!\n" % [team_a[idx_a]["name"], stars_a, stars_a * 12]
		"underdog":
			var eff_a: int = _effective_atk(team_a[idx_a], bst_a[idx_a])
			var eff_b: int = team_b[idx_b]["attack"] + bst_b[idx_b]["atk_mod"]
			if eff_b > eff_a:
				bst_a[idx_a]["atk_mod"] += 25
				bst_a[idx_a]["def_mod"] += 15
				_log_text +="  💪 [Underdog] %s: outmatched but defiant! ATK +25, DEF +15!\n" % team_a[idx_a]["name"]
		"rivalry":
			if team_a[idx_a].get("type", "") == team_b[idx_b].get("type", "") and team_a[idx_a].get("type", "") != "":
				field["rivalry_active"] = true
				_log_text +="  ⚔ [Rivalry] %s vs %s: shared type intensifies battle! Both +20%% dmg!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"]]
		"confuse_ray":
			bst_b[idx_b]["confusion"] = randi_range(2, 3)
			_log_text +="  🌀 [Confuse Ray] %s: confused %s for %d rounds!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"], bst_b[idx_b]["confusion"]]
		"grassy_surge":
			if field["terrain"] == "none":
				field["terrain"] = "grassy"; field["terrain_rounds"] = 4; field["terrain_setter"] = "a"
				_log_terrain("  🌿 [Grassy Surge] %s: Grassy Terrain for 4 rounds! Grass types +25%% dmg, +5 HP/round!\n" % team_a[idx_a]["name"])
		"electric_surge":
			if field["terrain"] == "none":
				field["terrain"] = "electric"; field["terrain_rounds"] = 4; field["terrain_setter"] = "a"
				_log_terrain("  ⚡ [Electric Surge] %s: Electric Terrain for 4 rounds! Electric types +25%% dmg, sleep immunity!\n" % team_a[idx_a]["name"])
		"psychic_surge":
			if field["terrain"] == "none":
				field["terrain"] = "psychic"; field["terrain_rounds"] = 4; field["terrain_setter"] = "a"
				_log_terrain("  🔮 [Psychic Surge] %s: Psychic Terrain for 4 rounds! Psychic types +25%% dmg, Flinch immunity!\n" % team_a[idx_a]["name"])

	match ab_b:
		"intimidate":
			bst_a[idx_a]["atk_mod"] -= 15
			_log_text +="  ⚔ [Intimidate] %s: %s ATK -15!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
		"hypnosis":
			bst_a[idx_a]["sleep"] = randi_range(1, 2)
			_log_text +="  💤 [Hypnosis] %s: %s falls Asleep (%d rounds)!\n" % [
				team_b[idx_b]["name"], team_a[idx_a]["name"], bst_a[idx_a]["sleep"]]
		"drought":
			field["drought_b"] = true
			for i in range(team_b.size()):
				bst_b[i]["atk_mod"] += 10
			_log_text +="  ☀ [Drought] %s: Sunlight! %s's team ATK +10!\n" % [team_b[idx_b]["name"], name_b]
		"snow_warning":
			field["snow_warning_b"] = true
			_log_text +="  ❄ [Snow Warning] %s: Hail! %s's team takes 5 chip dmg/round!\n" % [team_b[idx_b]["name"], name_a]
		"pressure":
			bst_a[idx_a]["atk_mod"] -= 10
			_log_text +="  👁 [Pressure] %s: %s ATK -10!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
		"thunder_wave":
			bst_a[idx_a]["stun_perm_rounds"] = 2
			bst_a[idx_a]["stun"] = true
			_log_text +="  ⚡ [Thunder Wave] %s: %s Stunned for 2 rounds!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
		"veteran":
			if team_b[idx_b].get("stars", 0) >= 2:
				bst_b[idx_b]["atk_mod"] += 20
				bst_b[idx_b]["veteran_immune"] = true
				_log_text +="  🎖 [Veteran] %s: battle-hardened! ATK +20, immune to Stun/Freeze!\n" % team_b[idx_b]["name"]
		"jinx":
			var jinx_roll: int = randi() % 3
			if jinx_roll == 0 and not bst_a[idx_a]["burn"]:
				bst_a[idx_a]["burn"] = true
				_log_text +="  🎃 [Jinx] %s: cursed %s with Burn!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
			elif jinx_roll == 1 and not bst_a[idx_a]["poison"]:
				bst_a[idx_a]["poison"] = true
				_log_text +="  🎃 [Jinx] %s: cursed %s with Poison!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
			else:
				bst_a[idx_a]["stun"] = true
				_log_text +="  🎃 [Jinx] %s: cursed %s with Stun!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
		"pack_leader":
			var alive_b: int = 0
			for p in team_b:
				if p.get("current_hp", 0) > 0:
					alive_b += 1
			var pack_bonus_b: int = maxi(0, alive_b - 1) * 6
			if pack_bonus_b > 0:
				for i in range(team_b.size()):
					bst_b[i]["atk_mod"] += pack_bonus_b
				_log_text +="  🐺 [Pack Leader] %s: pack of %d! Team ATK +%d!\n" % [team_b[idx_b]["name"], alive_b, pack_bonus_b]
		"star_power":
			var stars_b: int = team_b[idx_b].get("stars", 0)
			if stars_b > 0:
				bst_b[idx_b]["atk_mod"] += stars_b * 12
				_log_text +="  ✨ [Star Power] %s: %d stars → ATK +%d!\n" % [team_b[idx_b]["name"], stars_b, stars_b * 12]
		"underdog":
			var eff_b2: int = _effective_atk(team_b[idx_b], bst_b[idx_b])
			var eff_a2: int = team_a[idx_a]["attack"] + bst_a[idx_a]["atk_mod"]
			if eff_a2 > eff_b2:
				bst_b[idx_b]["atk_mod"] += 25
				bst_b[idx_b]["def_mod"] += 15
				_log_text +="  💪 [Underdog] %s: outmatched but defiant! ATK +25, DEF +15!\n" % team_b[idx_b]["name"]
		"rivalry":
			if team_b[idx_b].get("type", "") == team_a[idx_a].get("type", "") and team_b[idx_b].get("type", "") != "":
				field["rivalry_active"] = true
				_log_text +="  ⚔ [Rivalry] %s vs %s: shared type intensifies battle! Both +20%% dmg!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"]]
		"confuse_ray":
			bst_a[idx_a]["confusion"] = randi_range(2, 3)
			_log_text +="  🌀 [Confuse Ray] %s: confused %s for %d rounds!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"], bst_a[idx_a]["confusion"]]
		"grassy_surge":
			if field["terrain"] == "none":
				field["terrain"] = "grassy"; field["terrain_rounds"] = 4; field["terrain_setter"] = "b"
				_log_terrain("  🌿 [Grassy Surge] %s: Grassy Terrain for 4 rounds! Grass types +25%% dmg, +5 HP/round!\n" % team_b[idx_b]["name"])
		"electric_surge":
			if field["terrain"] == "none":
				field["terrain"] = "electric"; field["terrain_rounds"] = 4; field["terrain_setter"] = "b"
				_log_terrain("  ⚡ [Electric Surge] %s: Electric Terrain for 4 rounds! Electric types +25%% dmg, sleep immunity!\n" % team_b[idx_b]["name"])
		"psychic_surge":
			if field["terrain"] == "none":
				field["terrain"] = "psychic"; field["terrain_rounds"] = 4; field["terrain_setter"] = "b"
				_log_terrain("  🔮 [Psychic Surge] %s: Psychic Terrain for 4 rounds! Psychic types +25%% dmg, Flinch immunity!\n" % team_b[idx_b]["name"])

	# ── Mirror: copy opponent's current ATK buff (runs after other M abilities) ──
	if ab_a == "mirror" and bst_b[idx_b]["atk_mod"] > 0:
		bst_a[idx_a]["atk_mod"] += bst_b[idx_b]["atk_mod"]
		_log_text +="  🪞 [Mirror] %s: copied %s's ATK buff +%d!\n" % [team_a[idx_a]["name"], team_b[idx_b]["name"], bst_b[idx_b]["atk_mod"]]
	if ab_b == "mirror" and bst_a[idx_a]["atk_mod"] > 0:
		bst_b[idx_b]["atk_mod"] += bst_a[idx_a]["atk_mod"]
		_log_text +="  🪞 [Mirror] %s: copied %s's ATK buff +%d!\n" % [team_b[idx_b]["name"], team_a[idx_a]["name"], bst_a[idx_a]["atk_mod"]]

	# Note: choice_band and flame_orb are applied in _apply_entry_abilities
	# to avoid double-triggering for the initial lead.

# ─── Entry abilities (called when a new Pokemon enters) ───────────────────────
func _apply_entry_abilities(side: String) -> void:
	var team: Array    = team_a   if side == "a" else team_b
	var bst: Array     = bst_a    if side == "a" else bst_b
	var opp_bst: Array = bst_b    if side == "a" else bst_a
	var idx: int       = idx_a    if side == "a" else idx_b
	var opp_idx: int   = idx_b    if side == "a" else idx_a
	var opp_team: Array = team_b  if side == "a" else team_a
	var my_name: String = name_a  if side == "a" else name_b

	if idx >= team.size():
		return
	if bst[idx]["entry_done"]:
		return
	bst[idx]["entry_done"] = true

	var pokemon: Dictionary = team[idx]
	var ab: String = _get_ability(pokemon)

	# Position detection
	var alive_count: int = 0
	for p in team:
		if p.get("current_hp", 0) > 0:
			alive_count += 1
	var is_last: bool = (alive_count == 1)

	# ── Apply pending effects from previous slot's death ──
	if bst[idx]["pending_heal_wish"]:
		bst[idx]["pending_heal_wish"] = false
		pokemon["current_hp"] = pokemon["hp"]
		_log_text +="  💛 [Healing Wish] Wish fulfilled: %s enters at full HP!\n" % pokemon["name"]

	if bst[idx]["pending_baton_pass_atk"] > 0:
		var pass_amt: int = bst[idx]["pending_baton_pass_atk"]
		bst[idx]["atk_mod"] += pass_amt
		_log_text +="  🏃 [Baton Pass] %s inherits ATK +%d boost from ally!\n" % [pokemon["name"], pass_amt]
		bst[idx]["pending_baton_pass_atk"] = 0

	if bst[idx]["pending_stun_rounds"] > 0:
		bst[idx]["stun"] = true
		bst[idx]["stun_perm_rounds"] = bst[idx]["pending_stun_rounds"]
		bst[idx]["pending_stun_rounds"] = 0
		_log_text +="  👻 [Cursed Body] %s enters Stunned for %d rounds!\n" % [pokemon["name"], bst[idx]["stun_perm_rounds"]]

	if bst[idx]["relay_pending"] > 0:
		bst[idx]["atk_mod"] += bst[idx]["relay_pending"]
		_log_text +="  🔗 [Relay] %s: inherited ally's fighting spirit! ATK +%d!\n" % [pokemon["name"], bst[idx]["relay_pending"]]
		bst[idx]["relay_pending"] = 0

	if bst[idx]["dynasty_pending"] > 0:
		bst[idx]["atk_mod"] += bst[idx]["dynasty_pending"]
		_log_text +="  👑 [Dynasty] %s: empowered by ally's victory! ATK +%d!\n" % [pokemon["name"], bst[idx]["dynasty_pending"]]
		bst[idx]["dynasty_pending"] = 0

	# ── Held item entry effects (choice_band, flame_orb) ──
	var held_e: String = pokemon.get("held_item", "")
	if held_e == "choice_band" and not bst[idx].get("choice_band_applied", false):
		bst[idx]["atk_mod"] += 25
		bst[idx]["choice_band_applied"] = true
		_log_text +="  🎽 [Choice Band] %s: ATK +25!\n" % pokemon["name"]
	if held_e == "flame_orb" and not bst[idx]["burn"]:
		bst[idx]["burn"] = true
		_log_text +="  🔥 [Flame Orb] %s: burned by held orb!\n" % pokemon["name"]
	# Terrain seeds: activate if matching terrain is active
	var terrain: String = field.get("terrain", "none")
	if held_e == "grassy_seed" and terrain == "grassy" and not bst[idx].get("grassy_seed_used", false):
		bst[idx]["grassy_seed_used"] = true
		bst[idx]["atk_mod"] += 15
		_log_terrain("  🌿 [Grassy Seed] %s: terrain boost! ATK +15!\n" % pokemon["name"])
	if held_e == "electric_seed" and terrain == "electric" and not bst[idx].get("electric_seed_used", false):
		bst[idx]["electric_seed_used"] = true
		bst[idx]["def_mod"] += 15
		_log_terrain("  ⚡ [Electric Seed] %s: terrain boost! DEF +15!\n" % pokemon["name"])
	if held_e == "psychic_seed" and terrain == "psychic" and not bst[idx].get("psychic_seed_used", false):
		bst[idx]["psychic_seed_used"] = true
		bst[idx]["atk_mod"] += 15
		_log_terrain("  🔮 [Psychic Seed] %s: terrain boost! ATK +15!\n" % pokemon["name"])

	# ── Match-start abilities for new lead ──
	match ab:
		"intimidate":
			if opp_idx < opp_bst.size():
				opp_bst[opp_idx]["atk_mod"] -= 15
				_log_text +="  ⚔ [Intimidate] %s: %s ATK -15!\n" % [pokemon["name"], opp_team[opp_idx]["name"]]
		"hypnosis":
			if opp_idx < opp_bst.size():
				opp_bst[opp_idx]["sleep"] = randi_range(1, 2)
				_log_text +="  💤 [Hypnosis] %s: %s falls Asleep (%d rounds)!\n" % [
					pokemon["name"], opp_team[opp_idx]["name"], opp_bst[opp_idx]["sleep"]]
		"pressure":
			if opp_idx < opp_bst.size():
				opp_bst[opp_idx]["atk_mod"] -= 10
				_log_text +="  👁 [Pressure] %s: %s ATK -10!\n" % [pokemon["name"], opp_team[opp_idx]["name"]]
		"surge":
			if opp_idx < opp_team.size():
				var surge_atk: int = _effective_atk(pokemon, bst[idx])
				var surge_dmg: int = max(1, int(surge_atk * 0.75))
				opp_team[opp_idx]["current_hp"] = max(0, opp_team[opp_idx]["current_hp"] - surge_dmg)
				_log_text +="  ⚡ [Surge] %s: entry free hit! %d dmg → %s HP:%d\n" % [
					pokemon["name"], surge_dmg, opp_team[opp_idx]["name"], opp_team[opp_idx]["current_hp"]]
		"shield_bearer":
			# Shield Bearer: all allies take 10% less damage for the match
			if side == "a":
				field["shield_bearer_a"] = true
			else:
				field["shield_bearer_b"] = true
			_log_text +="  🛡 [Shield Bearer] %s: protective lead! Team damage reduced 10%%!\n" % pokemon["name"]

	# ── Position-based entry abilities (last alive) ──
	if is_last:
		match ab:
			"ace":
				bst[idx]["atk_mod"] += 30
				bst[idx]["def_mod"] += 20
				_log_text +="  🃏 [Ace] %s: last standing! ATK +30, DEF +20!\n" % pokemon["name"]
			"closer":
				_log_text +="  🎯 [Closer] %s: last standing! All attacks deal +30%% dmg!\n" % pokemon["name"]
			"cleanup_crew":
				var dead_count: int = 0
				for p in team:
					if p.get("current_hp", 0) <= 0:
						dead_count += 1
				var bonus: int = dead_count * 12
				bst[idx]["atk_mod"] += bonus
				_log_text +="  💀 [Cleanup Crew] %s: %d KOs → ATK +%d!\n" % [pokemon["name"], dead_count, bonus]

# ─── Round resolution ──────────────────────────────────────────────────────────
func _on_next_button_pressed() -> void:
	_do_round()

func _on_auto_button_pressed() -> void:
	next_button.disabled = true
	auto_button.disabled = true
	while battle_active:
		_do_round()
		await get_tree().create_timer(GameManager.get_battle_delay()).timeout

func _do_round() -> void:
	if not battle_active:
		return

	round_count += 1
	var pa: Dictionary = team_a[idx_a]
	var pb: Dictionary = team_b[idx_b]
	var sa: Dictionary = bst_a[idx_a]
	var sb: Dictionary = bst_b[idx_b]

	_log_round_hdr("── Round %d ──\n" % round_count)

	# ── Terrain countdown ─────────────────────────────────────────────────
	if field["terrain"] != "none" and field["terrain_rounds"] > 0:
		field["terrain_rounds"] -= 1
		if field["terrain_rounds"] <= 0:
			_log_terrain("  🍃 %s Terrain faded!\n" % field["terrain"].capitalize())
			field["terrain"] = "none"

	# ── Entry abilities (first time this slot is active) ──────────────────
	if not sa["entry_done"]:
		_apply_entry_abilities("a")
	if not sb["entry_done"]:
		_apply_entry_abilities("b")

	# ── Turn-start abilities ──────────────────────────────────────────────
	_apply_turn_start(pa, sa, pb, sb)

	# ── Snow Warning chip damage ──────────────────────────────────────────
	if field["snow_warning_a"]:
		if pb.get("held_item", "") == "safety_goggles":
			_log_text +="  🥽 [Safety Goggles] %s: immune to hail!\n" % pb["name"]
		else:
			pb["current_hp"] = max(0, pb["current_hp"] - 5)
			_log_text +="  ❄ [Snow Warning] Hail: %s took 5 dmg → %d HP\n" % [pb["name"], pb["current_hp"]]
	if field["snow_warning_b"]:
		if pa.get("held_item", "") == "safety_goggles":
			_log_text +="  🥽 [Safety Goggles] %s: immune to hail!\n" % pa["name"]
		else:
			pa["current_hp"] = max(0, pa["current_hp"] - 5)
			_log_text +="  ❄ [Snow Warning] Hail: %s took 5 dmg → %d HP\n" % [pa["name"], pa["current_hp"]]

	# ── Stun perm-rounds countdown ────────────────────────────────────────
	if sa["stun_perm_rounds"] > 0:
		sa["stun_perm_rounds"] -= 1
		if sa["stun_perm_rounds"] <= 0:
			sa["stun"] = false
			_log_text +="  ⚡ %s's Stun wore off!\n" % pa["name"]
	if sb["stun_perm_rounds"] > 0:
		sb["stun_perm_rounds"] -= 1
		if sb["stun_perm_rounds"] <= 0:
			sb["stun"] = false
			_log_text +="  ⚡ %s's Stun wore off!\n" % pb["name"]

	# ── Check for wins after chip damage ─────────────────────────────────
	if pa["current_hp"] <= 0 or pb["current_hp"] <= 0:
		_handle_faints()
		return

	# ── Status: can they attack? ──────────────────────────────────────────
	var a_can_attack: bool = _check_can_attack(pa, sa, "a")
	var b_can_attack: bool = _check_can_attack(pb, sb, "b")

	# ── Pre-damage HP snapshot (for Eject Button trigger) ────────────────
	var pre_hp_a: int = pa["current_hp"]
	var pre_hp_b: int = pb["current_hp"]

	# ── Damage calculation ────────────────────────────────────────────────
	var dmg_a: int = 0
	var dmg_b: int = 0
	var ab_a: String = _get_ability(pa)
	var ab_b: String = _get_ability(pb)

	var held_a: String = pa.get("held_item", "")
	var held_b: String = pb.get("held_item", "")

	# ── Type effectiveness ────────────────────────────────────────────────
	var type_a: String = pa.get("type", "Normal")
	var type_b: String = pb.get("type", "Normal")
	var type_mult_a: float = PokemonData.TYPE_CHART.get(type_a, {}).get(type_b, 1.0)
	var type_mult_b: float = PokemonData.TYPE_CHART.get(type_b, {}).get(type_a, 1.0)
	# Active terrain bonuses for each attacker
	var cur_terrain: String = field.get("terrain", "none")
	var terrain_mult_a: float = 1.0
	var terrain_mult_b: float = 1.0
	if cur_terrain == "grassy" and type_a == "Grass":   terrain_mult_a = 1.25
	if cur_terrain == "electric" and type_a == "Electric": terrain_mult_a = 1.25
	if cur_terrain == "psychic" and type_a == "Psychic":  terrain_mult_a = 1.25
	if cur_terrain == "grassy" and type_b == "Grass":   terrain_mult_b = 1.25
	if cur_terrain == "electric" and type_b == "Electric": terrain_mult_b = 1.25
	if cur_terrain == "psychic" and type_b == "Psychic":  terrain_mult_b = 1.25

	if a_can_attack:
		var raw_atk_a: int = _effective_atk(pa, sa)
		dmg_a = max(1, int(raw_atk_a * 0.3) + randi_range(0, max(1, int(raw_atk_a * 0.15))))
		# Type effectiveness
		if type_mult_a == 0.0:
			dmg_a = 0
			_log_text +="  🛡 No effect! %s's %s doesn't affect %s (%s)!\n" % [pa["name"], type_a, pb["name"], type_b]
		elif type_mult_a != 1.0:
			var pre_t: int = dmg_a
			dmg_a = int(dmg_a * type_mult_a)
			if type_mult_a > 1.0:
				_log_text +="  💥 Super effective! (%s vs %s) %d→%d dmg!\n" % [type_a, type_b, pre_t, dmg_a]
			else:
				_log_text +="  💨 Not very effective... (%s vs %s) %d→%d dmg\n" % [type_a, type_b, pre_t, dmg_a]
		# Terrain bonus
		if terrain_mult_a > 1.0:
			dmg_a = int(dmg_a * terrain_mult_a)
		# Sniper: lead slot first attack +35%
		if ab_a == "sniper" and idx_a == 0:
			dmg_a = int(dmg_a * 1.35)
			_log_text +="  🎯 [Sniper] %s: scoped shot +35%% dmg!\n" % pa["name"]
		# Cascade: first attack after ally's death deals double
		if sa["cascade_ready"]:
			sa["cascade_ready"] = false
			dmg_a *= 2
			_log_text +="  💫 [Cascade] %s: inherited momentum! First attack doubled!\n" % pa["name"]
		# Rivalry: shared-type bonus
		if field.get("rivalry_active", false):
			dmg_a = int(dmg_a * 1.20)
		if ab_a == "closer" and _is_last_alive(team_a):
			dmg_a = int(dmg_a * 1.30)
		if ab_a == "last_stand" and pa["current_hp"] == 1:
			dmg_a *= 3
			_log_text +="  🔥 [Last Stand] %s: at 1 HP! Damage ×3!\n" % pa["name"]
		# Held item damage boosts (attacker)
		if held_a == "life_orb":
			dmg_a = int(dmg_a * 1.30)
		if held_a == "expert_belt":
			dmg_a = int(dmg_a * 1.20)
		dmg_a = _apply_defensive_abilities(dmg_a, pb, sb, ab_b, idx_b == 0)
		# Shield Bearer: team damage reduction
		if field.get("shield_bearer_b", false):
			dmg_a = int(dmg_a * 0.90)
		# Assault Vest: -15% damage reduction (defender)
		if held_b == "assault_vest":
			dmg_a = int(dmg_a * 0.85)

	if b_can_attack:
		var raw_atk_b: int = _effective_atk(pb, sb)
		dmg_b = max(1, int(raw_atk_b * 0.3) + randi_range(0, max(1, int(raw_atk_b * 0.15))))
		# Type effectiveness
		if type_mult_b == 0.0:
			dmg_b = 0
			_log_text +="  🛡 No effect! %s's %s doesn't affect %s (%s)!\n" % [pb["name"], type_b, pa["name"], type_a]
		elif type_mult_b != 1.0:
			var pre_t2: int = dmg_b
			dmg_b = int(dmg_b * type_mult_b)
			if type_mult_b > 1.0:
				_log_text +="  💥 Super effective! (%s vs %s) %d→%d dmg!\n" % [type_b, type_a, pre_t2, dmg_b]
			else:
				_log_text +="  💨 Not very effective... (%s vs %s) %d→%d dmg\n" % [type_b, type_a, pre_t2, dmg_b]
		# Terrain bonus
		if terrain_mult_b > 1.0:
			dmg_b = int(dmg_b * terrain_mult_b)
		# Sniper: lead slot first attack +35%
		if ab_b == "sniper" and idx_b == 0:
			dmg_b = int(dmg_b * 1.35)
			_log_text +="  🎯 [Sniper] %s: scoped shot +35%% dmg!\n" % pb["name"]
		# Cascade: first attack after ally's death deals double
		if sb["cascade_ready"]:
			sb["cascade_ready"] = false
			dmg_b *= 2
			_log_text +="  💫 [Cascade] %s: inherited momentum! First attack doubled!\n" % pb["name"]
		# Rivalry: shared-type bonus
		if field.get("rivalry_active", false):
			dmg_b = int(dmg_b * 1.20)
		if ab_b == "closer" and _is_last_alive(team_b):
			dmg_b = int(dmg_b * 1.30)
		if ab_b == "last_stand" and pb["current_hp"] == 1:
			dmg_b *= 3
			_log_text +="  🔥 [Last Stand] %s: at 1 HP! Damage ×3!\n" % pb["name"]
		# Held item damage boosts (attacker)
		if held_b == "life_orb":
			dmg_b = int(dmg_b * 1.30)
		if held_b == "expert_belt":
			dmg_b = int(dmg_b * 1.20)
		dmg_b = _apply_defensive_abilities(dmg_b, pa, sa, ab_a, idx_a == 0)
		# Shield Bearer: team damage reduction
		if field.get("shield_bearer_a", false):
			dmg_b = int(dmg_b * 0.90)
		# Assault Vest: -15% damage reduction (defender)
		if held_a == "assault_vest":
			dmg_b = int(dmg_b * 0.85)

	# ── Apply damage (with Sturdy / Focus Sash check) ────────────────────
	if a_can_attack and dmg_a > 0:
		var new_hp_b: int = pb["current_hp"] - dmg_a
		if _get_ability(pb) == "sturdy" and not sb["sturdy_used"] and pb["current_hp"] > 0 and new_hp_b <= 0:
			sb["sturdy_used"] = true
			pb["current_hp"] = 1
			_log_text +="  🛡 [Sturdy] %s: survived a killing blow at 1 HP!\n" % pb["name"]
		elif held_b == "focus_sash" and not sb["focus_used"] and pb["current_hp"] > 0 and new_hp_b <= 0:
			sb["focus_used"] = true
			pb["current_hp"] = 1
			_log_text +="  🔮 [Focus Sash] %s: held on at 1 HP! (consumed)\n" % pb["name"]
		else:
			pb["current_hp"] = max(0, new_hp_b)
		_log_player("  %s ► %s: %d dmg (HP:%d)\n" % [pa["name"], pb["name"], dmg_a, pb["current_hp"]])
	if b_can_attack and dmg_b > 0:
		var new_hp_a: int = pa["current_hp"] - dmg_b
		if _get_ability(pa) == "sturdy" and not sa["sturdy_used"] and pa["current_hp"] > 0 and new_hp_a <= 0:
			sa["sturdy_used"] = true
			pa["current_hp"] = 1
			_log_text +="  🛡 [Sturdy] %s: survived a killing blow at 1 HP!\n" % pa["name"]
		elif held_a == "focus_sash" and not sa["focus_used"] and pa["current_hp"] > 0 and new_hp_a <= 0:
			sa["focus_used"] = true
			pa["current_hp"] = 1
			_log_text +="  🔮 [Focus Sash] %s: held on at 1 HP! (consumed)\n" % pa["name"]
		else:
			pa["current_hp"] = max(0, new_hp_a)
		_log_enemy("  %s ► %s: %d dmg (HP:%d)\n" % [pb["name"], pa["name"], dmg_b, pa["current_hp"]])

	# ── Attacker-side on-hit effects ──────────────────────────────────────
	if a_can_attack and dmg_a > 0:
		# Hunger: heal 12% of damage dealt
		if ab_a == "hunger":
			var hunger_heal: int = max(1, int(dmg_a * 0.12))
			pa["current_hp"] = mini(pa["hp"], pa["current_hp"] + hunger_heal)
			_log_text +="  🍖 [Hunger] %s: drained HP! +%d → %d HP\n" % [pa["name"], hunger_heal, pa["current_hp"]]
		# Thief: steal +8 ATK (max 3 times)
		if ab_a == "thief" and sa["thief_count"] < 3 and randf() < 0.30:
			sa["thief_count"] += 1
			sa["atk_mod"] += 8
			sb["atk_mod"] -= 8
			_log_text +="  🦹 [Thief] %s: stole +8 ATK from %s! (%d/3)\n" % [pa["name"], pb["name"], sa["thief_count"]]
		# Shell Bell: heal 10% of damage dealt
		if held_a == "shell_bell":
			var bell_heal: int = max(1, int(dmg_a * 0.10))
			pa["current_hp"] = mini(pa["hp"], pa["current_hp"] + bell_heal)
			_log_text +="  🔔 [Shell Bell] %s: +%d HP → %d HP\n" % [pa["name"], bell_heal, pa["current_hp"]]
		# Life Orb recoil
		if held_a == "life_orb":
			pa["current_hp"] = max(0, pa["current_hp"] - 8)
			_log_text +="  💔 [Life Orb] %s: recoil -8 HP → %d HP\n" % [pa["name"], pa["current_hp"]]
		# King's Rock: 25% flinch (100% skip next attack)
		if held_a == "kings_rock" and not sb.get("flinch", false) and randf() < 0.25:
			sb["flinch"] = true
			_log_text +="  🪨 [King's Rock] %s: caused %s to Flinch!\n" % [pa["name"], pb["name"]]

	if b_can_attack and dmg_b > 0:
		if ab_b == "hunger":
			var hunger_heal: int = max(1, int(dmg_b * 0.12))
			pb["current_hp"] = mini(pb["hp"], pb["current_hp"] + hunger_heal)
			_log_text +="  🍖 [Hunger] %s: drained HP! +%d → %d HP\n" % [pb["name"], hunger_heal, pb["current_hp"]]
		if ab_b == "thief" and sb["thief_count"] < 3 and randf() < 0.30:
			sb["thief_count"] += 1
			sb["atk_mod"] += 8
			sa["atk_mod"] -= 8
			_log_text +="  🦹 [Thief] %s: stole +8 ATK from %s! (%d/3)\n" % [pb["name"], pa["name"], sb["thief_count"]]
		if held_b == "shell_bell":
			var bell_heal: int = max(1, int(dmg_b * 0.10))
			pb["current_hp"] = mini(pb["hp"], pb["current_hp"] + bell_heal)
			_log_text +="  🔔 [Shell Bell] %s: +%d HP → %d HP\n" % [pb["name"], bell_heal, pb["current_hp"]]
		if held_b == "life_orb":
			pb["current_hp"] = max(0, pb["current_hp"] - 8)
			_log_text +="  💔 [Life Orb] %s: recoil -8 HP → %d HP\n" % [pb["name"], pb["current_hp"]]
		if held_b == "kings_rock" and not sa.get("flinch", false) and randf() < 0.25:
			sa["flinch"] = true
			_log_text +="  🪨 [King's Rock] %s: caused %s to Flinch!\n" % [pb["name"], pa["name"]]

	# ── On-hit passive abilities (defender-side: static, rough skin, etc.) ──
	if a_can_attack and dmg_a > 0:
		_apply_on_hit_abilities(pa, sa, pb, sb, ab_b, held_b, dmg_a)
	if b_can_attack and dmg_b > 0:
		_apply_on_hit_abilities(pb, sb, pa, sa, ab_a, held_a, dmg_b)

	# ── Sitrus Berry: restore 30% HP below 50% ───────────────────────────
	_check_sitrus_berry(pa, sa)
	_check_sitrus_berry(pb, sb)

	# ── Eject Button: auto-switch when HP drops below 50% ────────────────
	_check_eject_button("a", pre_hp_a)
	_check_eject_button("b", pre_hp_b)

	# ── Grassy Terrain heal ───────────────────────────────────────────────
	if field.get("terrain", "none") == "grassy":
		if pa["current_hp"] > 0:
			pa["current_hp"] = mini(pa["hp"], pa["current_hp"] + 5)
		if pb["current_hp"] > 0:
			pb["current_hp"] = mini(pb["hp"], pb["current_hp"] + 5)

	# ── HP threshold passives (blaze/torrent/overgrow) ────────────────────
	_check_threshold_passives(pa, sa)
	_check_threshold_passives(pb, sb)

	# ── Pivot support: lead heals if mid slot Pokemon has pivot ───────────
	_apply_pivot_support()

	# ── Status damage (burn, poison) ──────────────────────────────────────
	_apply_status_damage(pa, sa)
	_apply_status_damage(pb, sb)

	# ── Faint handling ────────────────────────────────────────────────────
	_handle_faints()

	_refresh_teams()
	_scroll_log()

# ─── Turn-start abilities ──────────────────────────────────────────────────────
func _apply_turn_start(pa: Dictionary, sa: Dictionary,
					   pb: Dictionary, sb: Dictionary) -> void:
	var ab_a: String = _get_ability(pa)
	var ab_b: String = _get_ability(pb)

	match ab_a:
		"speed_boost":
			if sa["speed_boost_stacks"] < 5:
				sa["atk_mod"] += 6
				sa["speed_boost_stacks"] += 1
				_log_text +="  ⚡ [Speed Boost] %s: ATK +6 (stack %d/5)!\n" % [pa["name"], sa["speed_boost_stacks"]]
		"regenerator":
			var regen: int = max(1, int(pa["hp"] * 0.10))
			pa["current_hp"] = mini(pa["hp"], pa["current_hp"] + regen)
			_log_text +="  💚 [Regenerator] %s: healed +%d HP → %d HP\n" % [pa["name"], regen, pa["current_hp"]]
		"leech_seed":
			var steal: int = 8
			pb["current_hp"] = max(0, pb["current_hp"] - steal)
			pa["current_hp"] = mini(pa["hp"], pa["current_hp"] + steal)
			_log_text +="  🌱 [Leech Seed] %s: drained %d HP from %s! (%s HP:%d)\n" % [
				pa["name"], steal, pb["name"], pb["name"], pb["current_hp"]]
		"payback":
			var total_hp_lost: int = 0
			for p in team_a:
				total_hp_lost += p["hp"] - p.get("current_hp", p["hp"])
			var pb_bonus: int = mini(48, int(total_hp_lost / 10.0) * 8)
			if pb_bonus > 0 and pb_bonus != sa.get("_last_payback", 0):
				sa["atk_mod"] = sa["atk_mod"] - sa.get("_last_payback", 0) + pb_bonus
				sa["_last_payback"] = pb_bonus
				_log_text +="  😤 [Payback] %s: team pain fuels rage! ATK +%d total!\n" % [pa["name"], pb_bonus]
		"hoard":
			var hoard_gain: int = 4
			var opp_has_status: bool = sb["burn"] or sb["poison"] or sb["sleep"] > 0 or sb["stun"] or sb["freeze"] > 0
			if opp_has_status:
				hoard_gain = 8
			sa["atk_mod"] += hoard_gain
			_log_text +="  🎒 [Hoard] %s: stockpiling! ATK +%d%s!\n" % [pa["name"], hoard_gain, " (doubled!)" if opp_has_status else ""]

	match ab_b:
		"speed_boost":
			if sb["speed_boost_stacks"] < 5:
				sb["atk_mod"] += 6
				sb["speed_boost_stacks"] += 1
				_log_text +="  ⚡ [Speed Boost] %s: ATK +6 (stack %d/5)!\n" % [pb["name"], sb["speed_boost_stacks"]]
		"regenerator":
			var regen: int = max(1, int(pb["hp"] * 0.10))
			pb["current_hp"] = mini(pb["hp"], pb["current_hp"] + regen)
			_log_text +="  💚 [Regenerator] %s: healed +%d HP → %d HP\n" % [pb["name"], regen, pb["current_hp"]]
		"leech_seed":
			var steal: int = 8
			pa["current_hp"] = max(0, pa["current_hp"] - steal)
			pb["current_hp"] = mini(pb["hp"], pb["current_hp"] + steal)
			_log_text +="  🌱 [Leech Seed] %s: drained %d HP from %s! (%s HP:%d)\n" % [
				pb["name"], steal, pa["name"], pa["name"], pa["current_hp"]]
		"payback":
			var total_hp_lost: int = 0
			for p in team_b:
				total_hp_lost += p["hp"] - p.get("current_hp", p["hp"])
			var pb_bonus: int = mini(48, int(total_hp_lost / 10.0) * 8)
			if pb_bonus > 0 and pb_bonus != sb.get("_last_payback", 0):
				sb["atk_mod"] = sb["atk_mod"] - sb.get("_last_payback", 0) + pb_bonus
				sb["_last_payback"] = pb_bonus
				_log_text +="  😤 [Payback] %s: team pain fuels rage! ATK +%d total!\n" % [pb["name"], pb_bonus]
		"hoard":
			var hoard_gain: int = 4
			var opp_has_status: bool = sa["burn"] or sa["poison"] or sa["sleep"] > 0 or sa["stun"] or sa["freeze"] > 0
			if opp_has_status:
				hoard_gain = 8
			sb["atk_mod"] += hoard_gain
			_log_text +="  🎒 [Hoard] %s: stockpiling! ATK +%d%s!\n" % [pb["name"], hoard_gain, " (doubled!)" if opp_has_status else ""]

# ─── Can attack check ─────────────────────────────────────────────────────────
func _check_can_attack(pokemon: Dictionary, s: Dictionary, _side: String) -> bool:
	var has_guts: bool = _get_ability(pokemon) == "guts"

	# ── Flinch: always skips attack, then clears ──────────────────────────
	if s.get("flinch", false):
		s["flinch"] = false
		# Psychic Terrain grants Flinch immunity
		if field.get("terrain", "none") == "psychic":
			_log_text +="  🔮 [Psychic Terrain] %s: Flinch immunity!\n" % pokemon["name"]
		else:
			_log_text +="  😖 [Flinch] %s flinched and couldn't move!\n" % pokemon["name"]
			return false

	# ── Confusion: 25% chance to hurt self ────────────────────────────────
	if s.get("confusion", 0) > 0:
		s["confusion"] -= 1
		if s["confusion"] <= 0:
			_log_text +="  🌀 %s snapped out of confusion!\n" % pokemon["name"]
		elif randf() < 0.25:
			var self_dmg: int = max(1, int(pokemon["attack"] * 0.5))
			pokemon["current_hp"] = max(0, pokemon["current_hp"] - self_dmg)
			_log_text +="  🌀 [Confusion] %s hurt itself! -%d HP → %d HP\n" % [pokemon["name"], self_dmg, pokemon["current_hp"]]
			return false
		else:
			_log_text +="  🌀 [Confusion] %s is confused but attacked!\n" % pokemon["name"]

	if s["sleep"] > 0:
		# Electric Terrain blocks sleep
		if field.get("terrain", "none") == "electric":
			s["sleep"] = 0
			_log_text +="  ⚡ [Electric Terrain] %s: electric charge prevents sleep!\n" % pokemon["name"]
		else:
			s["sleep"] -= 1
			if not has_guts:
				_log_text +="  💤 [Sleep] %s can't move! (%d rounds left)\n" % [pokemon["name"], s["sleep"]]
				return false
			else:
				s["burn"] = false; s["poison"] = false; s["sleep"] = 0; s["stun"] = false
				s["guts_active"] = true
				_log_text +="  💪 [Guts] %s: status → fury! ATK +25!\n" % pokemon["name"]
	if s["freeze"] > 0:
		s["freeze"] -= 1
		if s.get("veteran_immune", false):
			_log_text +="  🎖 [Veteran] %s: immune to Freeze!\n" % pokemon["name"]
		elif not has_guts:
			_log_text +="  🧊 [Freeze] %s is frozen! (%d rounds left)\n" % [pokemon["name"], s["freeze"]]
			return false
		else:
			s["freeze"] = 0
			s["guts_active"] = true
			_log_text +="  💪 [Guts] %s: status → fury! ATK +25!\n" % pokemon["name"]
	if s["stun"]:
		if s.get("veteran_immune", false):
			_log_text +="  🎖 [Veteran] %s: immune to Stun!\n" % pokemon["name"]
		elif not has_guts:
			if randf() < 0.50:
				_log_text +="  ⚡ [Stun] %s can't move!\n" % pokemon["name"]
				return false
		else:
			s["stun"] = false
			s["guts_active"] = true
			_log_text +="  💪 [Guts] %s: status → fury! ATK +25!\n" % pokemon["name"]
	return true

# ─── Effective ATK calculation ────────────────────────────────────────────────
func _effective_atk(pokemon: Dictionary, s: Dictionary) -> int:
	var base: int = pokemon["attack"]
	var mod: int  = s["atk_mod"]
	if s["guts_active"]:
		mod += 25
	return maxi(1, base + mod)

# ─── Defensive ability modifier ───────────────────────────────────────────────
func _apply_defensive_abilities(dmg: int, target: Dictionary,
								ts: Dictionary, target_ab: String,
								is_lead: bool = false) -> int:
	match target_ab:
		"thick_fat":
			var reduced: int = int(dmg * 0.80)
			_log_text +="  🧱 [Thick Fat] %s: damage reduced %d → %d!\n" % [target["name"], dmg, reduced]
			dmg = reduced
		"wonder_guard":
			if dmg < 20:
				_log_text +="  🛡 [Wonder Guard] %s: blocked weak hit (%d dmg < 20)!\n" % [target["name"], dmg]
				return 0
		"multiscale":
			if not ts["multiscale_used"] and target["current_hp"] >= target["hp"]:
				ts["multiscale_used"] = true
				var halved: int = int(dmg * 0.50)
				_log_text +="  🌟 [Multiscale] %s: full HP shield! Damage %d → %d!\n" % [target["name"], dmg, halved]
				dmg = halved
		"battle_armor":
			if round_count <= 2:
				var halved: int = int(dmg * 0.50)
				_log_text +="  🛡 [Battle Armor] %s: early-round armor! Damage %d → %d!\n" % [target["name"], dmg, halved]
				dmg = halved
		"bodyguard":
			if is_lead:
				var reduced: int = int(dmg * 0.85)
				_log_text +="  🛡 [Bodyguard] %s: lead shield -15%% dmg! %d → %d!\n" % [target["name"], dmg, reduced]
				dmg = reduced
	return maxi(0, dmg)

# ─── On-hit passive abilities ─────────────────────────────────────────────────
# defender = the Pokemon that was hit; attacker = the Pokemon that made contact
func _apply_on_hit_abilities(attacker: Dictionary, as_: Dictionary,
							 defender: Dictionary, _ds: Dictionary,
							 def_ab: String, def_held: String, _dmg: int) -> void:
	match def_ab:
		"static":
			if randf() < 0.30 and not as_["stun"]:
				as_["stun"] = true
				_log_text +="  ⚡ [Static] %s: contact stunned %s!\n" % [defender["name"], attacker["name"]]
		"poison_point":
			if randf() < 0.25 and not as_["poison"] and not as_["burn"]:
				as_["poison"] = true
				_log_text +="  ☠ [Poison Point] %s: contact poisoned %s!\n" % [defender["name"], attacker["name"]]
		"flame_body":
			if randf() < 0.30 and not as_["burn"] and not as_["poison"]:
				as_["burn"] = true
				_log_text +="  🔥 [Flame Body] %s: contact burned %s!\n" % [defender["name"], attacker["name"]]
		"rough_skin":
			var recoil: int = max(1, int(attacker["attack"] * 0.10))
			attacker["current_hp"] = max(0, attacker["current_hp"] - recoil)
			_log_text +="  🔪 [Rough Skin] %s: recoil! %s took %d dmg → %d HP\n" % [
				defender["name"], attacker["name"], recoil, attacker["current_hp"]]
	# Rocky Helmet (held item): attacker takes 15 flat recoil
	if def_held == "rocky_helmet":
		attacker["current_hp"] = max(0, attacker["current_hp"] - 15)
		_log_text +="  ⛑ [Rocky Helmet] %s: contact! %s took 15 recoil → %d HP\n" % [
			defender["name"], attacker["name"], attacker["current_hp"]]

# ─── HP threshold passives ────────────────────────────────────────────────────
func _check_threshold_passives(pokemon: Dictionary, s: Dictionary) -> void:
	if pokemon["current_hp"] <= 0:
		return
	var ab: String = _get_ability(pokemon)
	var threshold: float = float(pokemon["hp"]) * 0.25
	if pokemon["current_hp"] <= threshold:
		match ab:
			"blaze", "torrent":
				if not s.get("_threshold_fired", false):
					s["_threshold_fired"] = true
					s["atk_mod"] += 20
					_log_text +="  🔥 [%s] %s: below 25%% HP! ATK +20 → %d total!\n" % [
						ab.capitalize(), pokemon["name"], pokemon["attack"] + s["atk_mod"]]
			"overgrow":
				if not s.get("_threshold_fired", false):
					s["_threshold_fired"] = true
					s["atk_mod"] += 15
					_log_text +="  🌿 [Overgrow] %s: below 25%% HP! ATK +15 + heals 8/round!\n" % pokemon["name"]
				pokemon["current_hp"] = mini(pokemon["hp"], pokemon["current_hp"] + 8)

# ─── Pivot support ────────────────────────────────────────────────────────────
func _apply_pivot_support() -> void:
	# Pivot only heals a lead that is still alive — prevents reviving 0-HP Pokemon
	if idx_a < team_a.size() and idx_a == 0 and team_a[idx_a].get("current_hp", 0) > 0:
		var mid_idx: int = 1
		if mid_idx < team_a.size() and team_a[mid_idx].get("current_hp", 0) > 0:
			if _get_ability(team_a[mid_idx]) == "pivot":
				team_a[idx_a]["current_hp"] = mini(team_a[idx_a]["hp"], team_a[idx_a]["current_hp"] + 8)
				_log_text +="  🔄 [Pivot] %s's support: %s healed +8 HP → %d HP\n" % [
					team_a[mid_idx]["name"], team_a[idx_a]["name"], team_a[idx_a]["current_hp"]]
	if idx_b < team_b.size() and idx_b == 0 and team_b[idx_b].get("current_hp", 0) > 0:
		var mid_idx: int = 1
		if mid_idx < team_b.size() and team_b[mid_idx].get("current_hp", 0) > 0:
			if _get_ability(team_b[mid_idx]) == "pivot":
				team_b[idx_b]["current_hp"] = mini(team_b[idx_b]["hp"], team_b[idx_b]["current_hp"] + 8)
				_log_text +="  🔄 [Pivot] %s's support: %s healed +8 HP → %d HP\n" % [
					team_b[mid_idx]["name"], team_b[idx_b]["name"], team_b[idx_b]["current_hp"]]

# ─── Status damage ────────────────────────────────────────────────────────────
func _apply_status_damage(pokemon: Dictionary, s: Dictionary) -> void:
	if pokemon["current_hp"] <= 0:
		return
	if _get_ability(pokemon) == "guts":
		return
	if s["burn"]:
		pokemon["current_hp"] = max(0, pokemon["current_hp"] - 8)
		_log_text +="  🔥 [Burn] %s: -8 HP → %d HP\n" % [pokemon["name"], pokemon["current_hp"]]
	if s["poison"]:
		s["poison_rounds"] += 1
		var pdmg: int = 10 if s["poison_rounds"] >= 3 else 5
		pokemon["current_hp"] = max(0, pokemon["current_hp"] - pdmg)
		_log_text +="  ☠ [Poison] %s: -%d HP → %d HP%s\n" % [
			pokemon["name"], pdmg, pokemon["current_hp"],
			" (deadly!)" if s["poison_rounds"] >= 3 else ""]

# ─── Faint handling ───────────────────────────────────────────────────────────
func _handle_faints() -> void:
	var pa: Dictionary = team_a[idx_a]
	var pb: Dictionary = team_b[idx_b]
	var sa: Dictionary = bst_a[idx_a]
	var sb: Dictionary = bst_b[idx_b]

	var a_fainted: bool = pa["current_hp"] <= 0
	var b_fainted: bool = pb["current_hp"] <= 0

	# Track kill credit
	if b_fainted and pa.has("_team_idx"):
		if pa["_team_idx"] not in _killers_a:
			_killers_a.append(pa["_team_idx"])

	# Soul Heart: both sides gain ATK on any faint
	if a_fainted or b_fainted:
		_apply_soul_heart(a_fainted, b_fainted)

	if a_fainted:
		_log_faint("  ✖ %s fainted!\n" % pa["name"])
		_apply_death_abilities(pa, sa, pb, sb, "a")
		if idx_a == 0 and _get_ability(pa) == "rallying_cry":
			for i in range(1, team_a.size()):
				bst_a[i]["atk_mod"] += 15
			_log_text +="  📣 [Rallying Cry] %s's final cry: remaining allies ATK +15!\n" % pa["name"]
		idx_a += 1
		while idx_a < team_a.size() and team_a[idx_a]["current_hp"] <= 0:
			idx_a += 1
		if idx_b < team_b.size() and _get_ability(team_b[idx_b]) == "moxie":
			bst_b[idx_b]["atk_mod"] += 12
			_log_text +="  💥 [Moxie] %s: got a KO! ATK +12 → %d total!\n" % [
				team_b[idx_b]["name"], team_b[idx_b]["attack"] + bst_b[idx_b]["atk_mod"]]
		# Dynasty: killer's next ally gets +20 ATK
		if idx_b < team_b.size() and _get_ability(team_b[idx_b]) == "dynasty":
			var dyn_next: int = idx_b + 1
			while dyn_next < team_b.size() and team_b[dyn_next].get("current_hp", 0) <= 0:
				dyn_next += 1
			if dyn_next < team_b.size():
				bst_b[dyn_next]["dynasty_pending"] += 20
				_log_text +="  👑 [Dynasty] %s: victory empowers next ally!\n" % team_b[idx_b]["name"]

	if b_fainted:
		_log_faint("  ✖ %s fainted!\n" % pb["name"])
		_apply_death_abilities(pb, sb, pa, sa, "b")
		if idx_b == 0 and _get_ability(pb) == "rallying_cry":
			for i in range(1, team_b.size()):
				bst_b[i]["atk_mod"] += 15
			_log_text +="  📣 [Rallying Cry] %s's final cry: remaining allies ATK +15!\n" % pb["name"]
		idx_b += 1
		while idx_b < team_b.size() and team_b[idx_b]["current_hp"] <= 0:
			idx_b += 1
		if idx_a < team_a.size() and _get_ability(team_a[idx_a]) == "moxie":
			bst_a[idx_a]["atk_mod"] += 12
			_log_text +="  💥 [Moxie] %s: got a KO! ATK +12 → %d total!\n" % [
				team_a[idx_a]["name"], team_a[idx_a]["attack"] + bst_a[idx_a]["atk_mod"]]
		# Dynasty: killer's next ally gets +20 ATK
		if idx_a < team_a.size() and _get_ability(team_a[idx_a]) == "dynasty":
			var dyn_next: int = idx_a + 1
			while dyn_next < team_a.size() and team_a[dyn_next].get("current_hp", 0) <= 0:
				dyn_next += 1
			if dyn_next < team_a.size():
				bst_a[dyn_next]["dynasty_pending"] += 20
				_log_text +="  👑 [Dynasty] %s: victory empowers next ally!\n" % team_a[idx_a]["name"]

	# Check win
	if idx_a >= team_a.size() and idx_b >= team_b.size():
		_end_battle("attacker")
		return
	elif idx_a >= team_a.size():
		_end_battle("defender")
		return
	elif idx_b >= team_b.size():
		_end_battle("attacker")
		return

	# Announce new Pokemon
	if a_fainted and idx_a < team_a.size():
		_log_text +="  %s sends out %s!\n" % [name_a, team_a[idx_a]["name"]]
		_apply_entry_abilities("a")
	if b_fainted and idx_b < team_b.size():
		_log_text +="  %s sends out %s!\n" % [name_b, team_b[idx_b]["name"]]
		_apply_entry_abilities("b")

	_refresh_teams()
	_scroll_log()

# ─── Death abilities ──────────────────────────────────────────────────────────
func _apply_death_abilities(dead: Dictionary, ds: Dictionary,
							opp: Dictionary, os: Dictionary, side: String) -> void:
	var ab: String = _get_ability(dead)
	var next_idx: int = (idx_a + 1) if side == "a" else (idx_b + 1)
	var my_bst: Array = bst_a if side == "a" else bst_b

	match ab:
		"explosion":
			var exp_dmg: int = int(dead["hp"] * 0.60)
			opp["current_hp"] = max(0, opp["current_hp"] - exp_dmg)
			_log_text +="  💥 [Explosion] %s: final blast! %d dmg → %s HP:%d!\n" % [
				dead["name"], exp_dmg, opp["name"], opp["current_hp"]]
		"aftermath":
			os["burn"] = true
			os["poison"] = true
			_log_text +="  💀 [Aftermath] %s: death curse! %s is now Burned + Poisoned!\n" % [dead["name"], opp["name"]]
		"cursed_body":
			if next_idx < my_bst.size():
				my_bst[next_idx]["pending_stun_rounds"] = 2
				_log_text +="  👻 [Cursed Body] %s: next ally enters Stunned!\n" % dead["name"]
		"healing_wish":
			if next_idx < my_bst.size():
				my_bst[next_idx]["pending_heal_wish"] = true
				_log_text +="  💛 [Healing Wish] %s: sacrificed HP for next ally's full heal!\n" % dead["name"]
		"baton_pass":
			var pass_atk: int = maxi(0, ds["atk_mod"])
			if pass_atk > 0 and next_idx < my_bst.size():
				my_bst[next_idx]["pending_baton_pass_atk"] = pass_atk
				_log_text +="  🏃 [Baton Pass] %s: passing ATK +%d boost to next ally!\n" % [dead["name"], pass_atk]
		"destiny_bond":
			opp["current_hp"] = 0
			_log_text +="  💀 [Destiny Bond] %s: takes %s down with it!\n" % [dead["name"], opp["name"]]
		"sturdy":
			pass  # Handled inline during damage application
		"echo":
			var echo_dmg: int = int((dead["attack"] + maxi(0, ds["atk_mod"])) * 0.50)
			opp["current_hp"] = max(0, opp["current_hp"] - echo_dmg)
			_log_text +="  📣 [Echo] %s: final resonance! %d dmg → %s HP:%d!\n" % [
				dead["name"], echo_dmg, opp["name"], opp["current_hp"]]
		"relay":
			var relay_atk: int = ds["atk_mod"]
			if relay_atk > 0 and next_idx < my_bst.size():
				my_bst[next_idx]["relay_pending"] = relay_atk
				_log_text +="  🔗 [Relay] %s: passing fighting spirit (ATK +%d) to next ally!\n" % [dead["name"], relay_atk]
		"cascade":
			if next_idx < my_bst.size():
				my_bst[next_idx]["cascade_ready"] = true
				_log_text +="  💫 [Cascade] %s: momentum flows to next ally! First attack doubled!\n" % dead["name"]
		"bodyguard":
			# On lead death: next ally gains +15 ATK
			if next_idx < my_bst.size():
				my_bst[next_idx]["atk_mod"] += 15
				_log_text +="  🛡 [Bodyguard] %s: fell protecting the team! Next ally ATK +15!\n" % dead["name"]

# ─── Sitrus Berry HP threshold ────────────────────────────────────────────────
func _check_sitrus_berry(pokemon: Dictionary, s: Dictionary) -> void:
	if pokemon.get("held_item", "") != "sitrus_berry":
		return
	if s.get("sitrus_used", false):
		return
	if pokemon["current_hp"] <= 0:
		return
	if float(pokemon["current_hp"]) / float(pokemon["hp"]) < 0.50:
		s["sitrus_used"] = true
		var heal: int = int(pokemon["hp"] * 0.30)
		pokemon["current_hp"] = mini(pokemon["hp"], pokemon["current_hp"] + heal)
		_log_text +="  🍊 [Sitrus Berry] %s: ate berry! +%d HP → %d HP (consumed)\n" % [pokemon["name"], heal, pokemon["current_hp"]]

# ─── Eject Button ─────────────────────────────────────────────────────────────
func _check_eject_button(side: String, prev_hp: int) -> void:
	var team: Array = team_a if side == "a" else team_b
	var bst: Array  = bst_a  if side == "a" else bst_b
	var cur_idx: int = idx_a if side == "a" else idx_b
	if cur_idx >= team.size(): return
	var pokemon: Dictionary = team[cur_idx]
	var s: Dictionary       = bst[cur_idx]
	if pokemon.get("held_item", "") != "eject_button": return
	if s.get("eject_used", false): return
	if pokemon["current_hp"] <= 0: return
	# Trigger when HP crosses from above 50% to below/at 50%
	var max_hp: float = float(pokemon["hp"])
	if not (float(prev_hp) / max_hp > 0.50 and float(pokemon["current_hp"]) / max_hp <= 0.50):
		return
	# Find the next healthy slot
	for j in range(cur_idx + 1, team.size()):
		if team[j]["current_hp"] > 0:
			s["eject_used"] = true
			# Swap positions in team and bst arrays
			var tmp_p: Dictionary = team[cur_idx]
			team[cur_idx] = team[j]
			team[j] = tmp_p
			var tmp_s: Dictionary = bst[cur_idx]
			bst[cur_idx] = bst[j]
			bst[j] = tmp_s
			var ejected_name: String = team[j]["name"]
			var new_name: String     = team[cur_idx]["name"]
			_log_text +="  ⏏ [Eject Button] %s ejected at low HP! %s switches in!\n" % [ejected_name, new_name]
			_apply_entry_abilities(side)
			return

# ─── Soul Heart ───────────────────────────────────────────────────────────────
func _apply_soul_heart(_a_fainted: bool, _b_fainted: bool) -> void:
	if idx_a < team_a.size() and _get_ability(team_a[idx_a]) == "soul_heart":
		bst_a[idx_a]["atk_mod"] += 8
		_log_text +="  💜 [Soul Heart] %s: ally fainted! ATK +8 → %d total!\n" % [
			team_a[idx_a]["name"], team_a[idx_a]["attack"] + bst_a[idx_a]["atk_mod"]]
	if idx_b < team_b.size() and _get_ability(team_b[idx_b]) == "soul_heart":
		bst_b[idx_b]["atk_mod"] += 8
		_log_text +="  💜 [Soul Heart] %s: ally fainted! ATK +8 → %d total!\n" % [
			team_b[idx_b]["name"], team_b[idx_b]["attack"] + bst_b[idx_b]["atk_mod"]]

# ─── Battle end ────────────────────────────────────────────────────────────────
func _end_battle(winner: String) -> void:
	battle_active = false
	_winner = winner
	for p in team_a:
		if p.get("current_hp", 0) > 0 and p.has("_team_idx"):
			if p["_team_idx"] not in _alive_a:
				_alive_a.append(p["_team_idx"])
	var wname: String = name_a if winner == "attacker" else name_b
	_log_win("\n>>> %s wins!\n" % wname)
	next_button.disabled = true
	auto_button.disabled = true
	close_button.show()
	_refresh_teams()
	_scroll_log()

func _on_close_button_pressed() -> void:
	hide()
	battle_resolved.emit({
		"winner":        _winner,
		"battle_type":   battle_type,
		"player_index":  player_index,
		"target_index":  target_index,
		"e4_index":      e4_index,
		"gym_index":     gym_index,
		"killers_a":     _killers_a,
		"alive_a":       _alive_a,
		"_team_a_ref":   team_a,
		"_team_b_ref":   team_b,
	})

# ─── Speed buttons ────────────────────────────────────────────────────────────
func _on_speed_1x_pressed() -> void: GameManager.set_battle_speed(1.0)
func _on_speed_2x_pressed() -> void: GameManager.set_battle_speed(2.0)
func _on_speed_3x_pressed() -> void: GameManager.set_battle_speed(3.0)

# ─── Helpers ──────────────────────────────────────────────────────────────────
func _get_ability(pokemon: Dictionary) -> String:
	return pokemon.get("ability", "")

func _is_last_alive(team: Array) -> bool:
	var alive: int = 0
	for p in team:
		if p.get("current_hp", 0) > 0:
			alive += 1
	return alive == 1

func _get_slot_position(pokemon: Dictionary, side_a: bool) -> int:
	var team: Array = team_a if side_a else team_b
	var idx: int    = idx_a  if side_a else idx_b
	for i in range(team.size()):
		if team[i] == pokemon:
			return i
	return idx

# ─── UI helpers ───────────────────────────────────────────────────────────────
func _refresh_teams() -> void:
	_build_team_box(team_a_box, name_a, team_a, idx_a, false)
	_build_team_box(team_b_box, name_b, team_b, idx_b, true)

func _build_team_box(box: VBoxContainer, trainer: String, team: Array,
					  active_idx: int, right_align: bool) -> void:
	for c in box.get_children():
		c.queue_free()

	var header = Label.new()
	header.text = trainer
	header.add_theme_font_size_override("font_size", 13)
	if right_align:
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(header)

	for i in range(team.size()):
		var p: Dictionary = team[i]
		if p["current_hp"] <= 0:
			continue
		var lbl = Label.new()
		lbl.add_theme_font_size_override("font_size", 11)
		if right_align:
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

		var stars: int = p.get("stars", 0)
		var star_str: String = "★".repeat(stars) + "☆".repeat(maxi(0, 3 - stars))

		# Status tag
		var status_tag: String = ""
		var s_arr: Array = bst_a if (not right_align) else bst_b
		if i < s_arr.size():
			var s: Dictionary = s_arr[i]
			if s["burn"]:                status_tag += "🔥"
			if s["poison"]:              status_tag += "☠"
			if s["sleep"] > 0:           status_tag += "💤"
			if s["stun"]:                status_tag += "⚡"
			if s["freeze"] > 0:          status_tag += "🧊"
			if s.get("flinch", false):   status_tag += "😖"
			if s.get("confusion", 0) > 0:status_tag += "🌀"

		if i == active_idx and battle_active:
			var pct: float = float(p["current_hp"]) / float(p["hp"])
			var s_ref: Dictionary = s_arr[i] if i < s_arr.size() else {}
			var eff_atk: int = p["attack"] + s_ref.get("atk_mod", 0)
			lbl.text = "> %s %s%s\n  %s %d/%d HP  ATK:%d" % [p["name"], star_str, status_tag, _hp_bar(pct), p["current_hp"], p["hp"], eff_atk]
			lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.2))
		else:
			var pct: float = float(p["current_hp"]) / float(p["hp"])
			lbl.text = "  %s %s%s\n  %s %d/%d HP" % [p["name"], star_str, status_tag, _hp_bar(pct), p["current_hp"], p["hp"]]

		box.add_child(lbl)

func _hp_bar(pct: float) -> String:
	var n: int = int(clampf(pct, 0.0, 1.0) * 8)
	return "[" + "=".repeat(n) + "-".repeat(8 - n) + "]"

func _scroll_log() -> void:
	await get_tree().process_frame
	log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)

func _get_title() -> String:
	match battle_type:
		"GYM":        return "Gym Battle vs %s!" % name_b
		"PVP":        return "%s vs %s!" % [name_a, name_b]
		"ELITE_FOUR": return "Elite Four -- %s!" % name_b
		"GARY":       return "Final Battle vs Gary!"
		"EVENT_GYM":  return "Event: Gym Leader %s!" % name_b
		"EVENT_NPC":  return "Event: Trainer Battle vs %s!" % name_b
		"WILD_FIGHT": return "Wild Battle vs %s!" % name_b
		_:            return "Battle!"
