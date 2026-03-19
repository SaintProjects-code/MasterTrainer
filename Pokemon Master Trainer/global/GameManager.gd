extends Node

const BADGES_NEEDED: int = 3  # badges required before entering Elite Four path
const MAX_BADGES: int    = 5  # maximum badges a player can earn (extra gyms give items instead)
const MAX_TEAM_SIZE: int = 6   # max Pokemon a player can carry (rest go to PC)

var players: Array = []
var current_player_index: int = 0
var phase: String = "SETUP"
var battle_speed: float = 1.0  # 1.0 = normal, 2.0 = 2x, 3.0 = 3x
var turn_count: int = 0        # increments each full round (all players have gone once)

# ─── Game settings (set from MainMenu) ───────────────────────────────────────
var num_players: int = 3                  # 2 or 3
var starting_items: String = "none"       # "none", "basic", "full"
var adventure_mode: bool = false          # true = 1 human vs 2 CPU opponents
var mode_3d: bool = false                 # true = 3D token overlay on the board

func setup_game(player_names: Array, cpu_data: Array = []) -> void:
	players.clear()
	var names_to_use: Array = player_names.slice(0, num_players)
	for i in range(names_to_use.size()):
		var p = PlayerData.new()
		p.player_name = names_to_use[i]
		p.board_position = 0
		p.caught_pokemon = []
		p.pc_pokemon = []
		p.items = _make_starting_items()
		p.badges = 0
		p.defeated_gyms = []
		p.elite_four_defeated = 0
		p.gary_defeated = false
		p.points = 0
		p.active_trap_space = -1
		p.color_index = i
		if i < cpu_data.size():
			p.is_cpu = cpu_data[i] > 0
			p.cpu_difficulty = cpu_data[i]
		players.append(p)
	current_player_index = 0
	turn_count = 0
	phase = "ROLL"
	# NOTE: board.gd emits Events.turn_started.emit(0) after full setup (tokens + starters).
	# Do NOT emit here — that would cause a double-emit and skip players.

func _make_starting_items() -> Array:
	# Start with 3 Poke Balls; extra settings add bonus items
	var base: Array = ["pokeball", "pokeball", "pokeball"]
	match starting_items:
		"basic": base.append("pokeball")
		"full":
			base.append("pokeball")
			base.append("great_ball")
	return base

func get_current_player() -> Resource:
	return players[current_player_index]

func next_turn() -> void:
	current_player_index = (current_player_index + 1) % players.size()
	if current_player_index == 0:
		turn_count += 1
	phase = "ROLL"
	Events.turn_started.emit(current_player_index)

func check_win(player_index: int) -> bool:
	return players[player_index].points >= 25

func can_challenge_elite_four(player_index: int) -> bool:
	return players[player_index].badges >= BADGES_NEEDED

func get_scaled_gary_team(badge_count: int) -> Array:
	# Gary gets stronger based on how many badges the challenger has
	var boost: int = badge_count * 10
	var scaled: Array = []
	for p in PokemonData.GARY["team"]:
		var sp: Dictionary = p.duplicate()
		sp["hp"]         = p["hp"] + boost
		sp["attack"]     = p["attack"] + boost
		sp["stars"]      = 2
		sp["current_hp"] = sp["hp"]
		scaled.append(sp)
	return scaled

func attempt_catch(pokemon: Dictionary, item: String = "", player_index: int = -1, fought_first: bool = false) -> bool:
	# Catch difficulty based on evolutionary stage (no level — stars handle progression)
	# Stage 0 basics: easy — Pokéball works fine.
	# Stage 1: needs a Great Ball reliably.
	# Stage 2: needs Ultra Ball; bare Pokéball only ~22% chance.
	# Legendary: needs Master Ball; Ultra Ball is still a long shot.
	var is_legendary: bool = pokemon.get("id", 0) in PokemonData.LEGENDARIES
	var stage: int = PokemonData.get_stage(pokemon.get("id", 0))
	var threshold: int
	if is_legendary:
		threshold = 93          # Pokéball ~8%, Great ~24%, Ultra ~40%, Master always
	else:
		match stage:
			0: threshold = 20   # Pokéball ~81% — basics are easy pickings
			1: threshold = 55   # Pokéball ~46%, Great ~62%
			2: threshold = 79   # Pokéball ~22%, Great ~38%, Ultra ~62%
			_: threshold = 55
	var roll: int = randi_range(1, 100)
	# Ball bonuses — wider gap to reward using the right ball
	var bonus_map: Dictionary = {
		"": 0, "pokeball": 0, "great_ball": 16, "ultra_ball": 41, "master_ball": 100
	}
	# Badge bonus: each badge gives +2 to catch roll (smaller than before)
	var badge_bonus: int = 0
	if player_index >= 0 and player_index < players.size():
		badge_bonus = players[player_index].badges * 2
	# Fight bonus: battling a wild Pokemon first makes it easier to catch
	# fought_first = +50 bonus,  no fight = +30 bonus
	var fight_bonus: int = 50 if fought_first else 30
	return (roll + bonus_map.get(item, 0) + badge_bonus + fight_bonus) >= threshold

# ─── Pokemon management ─────────────────────────────────────────────────────
func add_pokemon_to_player(player_index: int, pokemon: Dictionary) -> void:
	var p = players[player_index]
	if not pokemon.has("stars"):
		pokemon["stars"] = 0
	# Auto-assign an ability if this Pokemon doesn't have one yet
	if not pokemon.has("ability") or pokemon.get("ability", "") == "":
		pokemon["ability"] = PokemonData.pick_ability(pokemon.get("id", -1))
	if p.caught_pokemon.size() < MAX_TEAM_SIZE:
		p.caught_pokemon.append(pokemon)
	else:
		p.pc_pokemon.append(pokemon)

func try_evolve_or_boost(pokemon: Dictionary) -> Dictionary:
	var evo: Dictionary = PokemonData.get_evolution(pokemon)
	if not evo.is_empty():
		evo["stars"] = 0
		return evo
	else:
		# No evolution — one-time stat boost, stay at 3 stars max
		var boosted: Dictionary = pokemon.duplicate()
		if not boosted.get("_boosted", false):
			boosted["hp"] = pokemon["hp"] + 10
			boosted["attack"] = pokemon["attack"] + 10
			boosted["_boosted"] = true
		boosted["stars"] = 3
		return boosted

func award_battle_star(pokemon: Dictionary) -> Dictionary:
	var p: Dictionary = pokemon.duplicate()
	# Already maxed with no evolution — no-op (cap is 3 stars)
	if p.get("stars", 0) >= 3 and PokemonData.get_evolution(p).is_empty():
		return p
	p["stars"] = p.get("stars", 0) + 1
	if p["stars"] >= 3:
		p = try_evolve_or_boost(p)
	return p

# ─── Healing ────────────────────────────────────────────────────────────────
func heal_player_pokemon(player_index: int) -> void:
	var p = players[player_index]
	for pokemon in p.caught_pokemon:
		pokemon["current_hp"] = pokemon["hp"]

# ─── Event card system ──────────────────────────────────────────────────────
# Returns a dict describing the event to handle.
# Pass the current player to get context-aware weighting.
func draw_event_card(player = null) -> Dictionary:
	# Count total Pokemon the player has (team + PC)
	var pokemon_count: int = 0
	if player != null:
		pokemon_count = player.caught_pokemon.size() + player.pc_pokemon.size()

	# If player has >3 Pokemon, boost gym battle and Pokemon encounter weights
	var gym_weight:         int = 16 if pokemon_count > 3 else 8
	var swarm_weight:       int = 14 if pokemon_count > 3 else 8
	var rare_pkmn_weight:   int = 14 if pokemon_count > 3 else 8
	var free_pkmn_weight:   int = 14 if pokemon_count > 3 else 10

	var events: Array = [
		{"type": "wild_pokemon",          "weight": 20},
		{"type": "trainer_battle",        "weight": 15},
		{"type": "gym_leader_event",      "weight": gym_weight},
		{"type": "free_pokemon",          "weight": free_pkmn_weight},
		{"type": "find_item",             "weight": 15},
		{"type": "lose_item",             "weight": 8},
		{"type": "heal",                  "weight": 10},
		{"type": "rare_candy",            "weight": 6},
		{"type": "move_forward",          "weight": 6},
		{"type": "move_back",             "weight": 6},
		{"type": "pokemon_faint",         "weight": 8},
		{"type": "star_boost",            "weight": 5},
		{"type": "steal_item",            "weight": 7},
		{"type": "swap_positions",        "weight": 5},
		{"type": "double_item",           "weight": 8},
		{"type": "poison_trap",           "weight": 8},
		{"type": "badge_reward",          "weight": 6},
		{"type": "legendary_encounter",   "weight": 4},
		{"type": "fly_anywhere",          "weight": 5},
		{"type": "all_heal",              "weight": 7},
		{"type": "poke_center_event",     "weight": 6},
		{"type": "give_ball",             "weight": 8},
		{"type": "lose_pokemon_hp",       "weight": 6},
		{"type": "thief",                 "weight": 5},
		{"type": "heal_at_city",          "weight": 7},
		{"type": "teleport_city",         "weight": 6},
		# Pokemon-getting events
		{"type": "pokemon_swarm",         "weight": swarm_weight},   # 3 auto-catch attempts
		{"type": "rare_pokemon_event",    "weight": rare_pkmn_weight}, # strong wild encounter
		{"type": "safari_event",          "weight": 8},              # 2 Great Balls + wild encounter
		# Specific gym leader challenges
		{"type": "gym_brock",    "weight": 4},
		{"type": "gym_misty",    "weight": 4},
		{"type": "gym_surge",    "weight": 4},
		{"type": "gym_erika",    "weight": 4},
		{"type": "gym_koga",     "weight": 4},
		{"type": "gym_sabrina",  "weight": 4},
		{"type": "gym_blaine",   "weight": 4},
		{"type": "gym_giovanni",         "weight": 4},
		{"type": "gym_morty",            "weight": 4},
		# Team Rocket encounter — fight or flee; lose = lose a Pokemon
		{"type": "team_rocket",          "weight": 10},
		# Team Rocket raids ALL players — everyone loses 1 item
		{"type": "team_rocket_raid",     "weight": 6},
		# Struggling trainer — big reward for the player with fewest points
		{"type": "struggling_trainer",   "weight": 8},
		# Find a trap item
		{"type": "find_trap",            "weight": 7},
		# Extra wild fight events (fight first, then offer catch)
		{"type": "wild_fight_basic",     "weight": 12},
		{"type": "wild_fight_stage1",    "weight": 10},
		{"type": "wild_fight_stage2",    "weight": 8},
		{"type": "wild_fight_strong",    "weight": 10},
	]
	var total: int = 0
	for e in events:
		total += e["weight"]
	var roll: int = randi_range(0, total - 1)
	var acc: int = 0
	for e in events:
		acc += e["weight"]
		if roll < acc:
			return e.duplicate()
	return {"type": "heal", "weight": 0}

func set_battle_speed(multiplier: float) -> void:
	battle_speed = multiplier

func get_battle_delay() -> float:
	# 1x = 1.0s/round (slow, readable), 2x = 0.4s, 3x = 0.1s (fast)
	match battle_speed:
		1.0: return 1.0
		2.0: return 0.4
		3.0: return 0.1
		_:   return 0.5
