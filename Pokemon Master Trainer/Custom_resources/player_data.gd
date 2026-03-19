extends Resource
class_name PlayerData

@export var player_name: String = "Player"
@export var board_position: int = 0
@export var caught_pokemon: Array = []   # active team (max 6), array of Pokemon dicts
@export var pc_pokemon: Array = []       # PC storage (overflow beyond 6)
@export var items: Array = []            # item strings
@export var badges: int = 0             # gym badges earned (need 3 for Elite Four)
@export var defeated_gyms: Array = []   # indices into PokemonData.GYM_LEADERS
@export var elite_four_defeated: int = 0 # 0-4
@export var gary_defeated: bool = false
@export var color_index: int = 0
@export var repel_active: bool = false      # skip next POKEMON space if true
@export var smoke_ball_active: bool = false # skip next EVENT card draw
@export var lure_active: bool = false       # next POKEMON space gives stronger Pokemon
@export var last_city_position: int = 0    # last CITY or START_CITY visited (respawn here if all faint)
@export var came_from_node: int = -1       # last space the player moved FROM (for graph traversal)
@export var has_passed_cerulean: bool = false  # true once player has reached Cerulean City
@export var has_flown_this_turn: bool = false   # reset each turn; prevents flying twice
@export var is_cpu: bool = false                # true if controlled by AI
@export var cpu_difficulty: int = 0            # 0=human, 1=easy, 2=medium, 3=hard
@export var points: int = 0                    # score: 1=catch, 2=badge, 3=E4 win
@export var active_trap_space: int = -1        # board node where this player planted a trap (-1 = none)
