extends Resource
class_name PokemonCard

@export var pokemon_id: int = 1
@export var pokemon_name: String = ""
@export var hp: int = 50
@export var attack: int = 50
@export var pokemon_type: String = "Normal"

static func from_dict(d: Dictionary) -> PokemonCard:
	var card = PokemonCard.new()
	card.pokemon_id   = d.get("id", 0)
	card.pokemon_name = d.get("name", "Unknown")
	card.hp           = d.get("hp", 50)
	card.attack       = d.get("attack", 50)
	card.pokemon_type = d.get("type", "Normal")
	return card

func to_dict() -> Dictionary:
	return {"id": pokemon_id, "name": pokemon_name,
			"hp": hp, "attack": attack, "type": pokemon_type}
