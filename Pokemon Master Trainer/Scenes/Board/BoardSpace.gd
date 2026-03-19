extends Node2D
class_name BoardSpace

enum SpaceType {
	POKEMON,
	BATTLE,
	ITEM,
	GYM,
	POKE_CENTER,
	REST,
	ELITE_FOUR,
	GARY,
	START,
	CITY,
	EVENT,
	START_CITY,
	POKEMON_BASIC,   # red   — strong encounters (stage 2 + high-attack stage 1/0)
	POKEMON_STAGE1,  # green — good-stat basics (stage 0, attack >= 55)
	POKEMON_STAGE2,  # blue  — stage 2 Pokemon
	POKEMON_STRONG,  # pink  — weak evolving basics (stage 0 with evolutions, low stats)
	CERULEAN_CITY,   # cyan  — city + choose next travel direction
	E4_ITEM,         # purple — item space inside the Elite Four ring
}

# Color per space type
const TYPE_COLORS: Dictionary = {
	SpaceType.POKEMON:        Color(1.0, 0.2, 0.2),    # red (legacy)
	SpaceType.BATTLE:         Color(0.9, 0.5, 0.0),    # orange
	SpaceType.ITEM:           Color(1.0, 0.55, 0.0),    # orange
	SpaceType.GYM:            Color(0.2, 0.4, 1.0),    # blue
	SpaceType.POKE_CENTER:    Color(1.0, 0.5, 0.8),    # pink
	SpaceType.REST:           Color(0.7, 0.7, 0.7),    # grey
	SpaceType.ELITE_FOUR:     Color(0.6, 0.0, 0.8),    # purple
	SpaceType.GARY:           Color(1.0, 0.8, 0.0),    # gold
	SpaceType.START:          Color(0.3, 1.0, 0.3),    # bright green
	SpaceType.CITY:           Color(0.2, 0.8, 1.0),    # cyan
	SpaceType.EVENT:          Color(1.0, 0.9, 0.2),    # yellow
	SpaceType.START_CITY:     Color(0.0, 1.0, 0.5),    # teal
	SpaceType.POKEMON_BASIC:  Color(0.9, 0.1, 0.1),    # bright red
	SpaceType.POKEMON_STAGE1: Color(0.2, 0.85, 0.2),   # bright green
	SpaceType.POKEMON_STAGE2: Color(0.2, 0.45, 1.0),   # blue
	SpaceType.POKEMON_STRONG: Color(1.0, 0.4, 0.8),    # hot pink
	SpaceType.CERULEAN_CITY:  Color(0.0, 0.85, 1.0),   # cyan
	SpaceType.E4_ITEM:        Color(0.7, 0.3, 0.9),    # purple
}

const TYPE_LABELS: Dictionary = {
	SpaceType.POKEMON:        "PKM",
	SpaceType.BATTLE:         "BTL",
	SpaceType.ITEM:           "ITM",
	SpaceType.GYM:            "GYM",
	SpaceType.POKE_CENTER:    "PC",
	SpaceType.REST:           "REST",
	SpaceType.ELITE_FOUR:     "E4",
	SpaceType.GARY:           "GARY",
	SpaceType.START:          "GO",
	SpaceType.CITY:           "CITY",
	SpaceType.EVENT:          "EVT",
	SpaceType.START_CITY:     "HOME",
	SpaceType.POKEMON_BASIC:  "PKMN",
	SpaceType.POKEMON_STAGE1: "PKMN",
	SpaceType.POKEMON_STAGE2: "PKMN",
	SpaceType.POKEMON_STRONG: "PKMN",
	SpaceType.CERULEAN_CITY:  "CER",
	SpaceType.E4_ITEM:        "E4IT",
}

@export var space_type: SpaceType = SpaceType.REST
@export var space_index: int = 0

const SIZE: float = 36.0

func _draw() -> void:
	var col: Color = TYPE_COLORS.get(space_type, Color.WHITE)
	draw_rect(Rect2(-SIZE/2, -SIZE/2, SIZE, SIZE), col)
	draw_rect(Rect2(-SIZE/2, -SIZE/2, SIZE, SIZE), Color.BLACK, false, 1.5)

func get_label_text() -> String:
	return TYPE_LABELS.get(space_type, "?")
