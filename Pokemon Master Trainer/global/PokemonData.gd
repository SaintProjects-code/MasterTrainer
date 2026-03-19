extends Node

# HP doubled from base values to account for ability-driven extra damage
const POKEMON: Array = [
	{"id":1,  "name":"Bulbasaur",   "hp":120,"attack":58, "defense":49, "speed":45, "type":"Grass"},
	{"id":2,  "name":"Ivysaur",     "hp":160,"attack":75, "defense":63, "speed":60, "type":"Grass"},
	{"id":3,  "name":"Venusaur",    "hp":210,"attack":100,"defense":83, "speed":80, "type":"Grass"},
	{"id":4,  "name":"Charmander",  "hp":110,"attack":62, "defense":43, "speed":65, "type":"Fire"},
	{"id":5,  "name":"Charmeleon",  "hp":144,"attack":80, "defense":58, "speed":80, "type":"Fire"},
	{"id":6,  "name":"Charizard",   "hp":190,"attack":110,"defense":78, "speed":100,"type":"Fire"},
	{"id":7,  "name":"Squirtle",    "hp":120,"attack":58, "defense":65, "speed":43, "type":"Water"},
	{"id":8,  "name":"Wartortle",   "hp":152,"attack":74, "defense":80, "speed":58, "type":"Water"},
	{"id":9,  "name":"Blastoise",   "hp":194,"attack":98, "defense":100,"speed":78, "type":"Water"},
	{"id":10, "name":"Caterpie",    "hp":90, "attack":30, "defense":35, "speed":45, "type":"Bug"},
	{"id":11, "name":"Metapod",     "hp":100,"attack":25, "defense":55, "speed":30, "type":"Bug"},
	{"id":12, "name":"Butterfree",  "hp":120,"attack":45, "defense":50, "speed":70, "type":"Bug"},
	{"id":13, "name":"Weedle",      "hp":80, "attack":35, "defense":30, "speed":50, "type":"Poison"},
	{"id":14, "name":"Kakuna",      "hp":90, "attack":25, "defense":50, "speed":35, "type":"Poison"},
	{"id":15, "name":"Beedrill",    "hp":130,"attack":90, "defense":40, "speed":75, "type":"Poison"},
	{"id":16, "name":"Pidgey",      "hp":80, "attack":45, "defense":40, "speed":56, "type":"Normal"},
	{"id":17, "name":"Pidgeotto",   "hp":126,"attack":60, "defense":55, "speed":71, "type":"Normal"},
	{"id":18, "name":"Pidgeot",     "hp":166,"attack":80, "defense":75, "speed":101,"type":"Normal"},
	{"id":19, "name":"Rattata",     "hp":60, "attack":56, "defense":35, "speed":72, "type":"Normal"},
	{"id":20, "name":"Raticate",    "hp":110,"attack":81, "defense":60, "speed":97, "type":"Normal"},
	{"id":21, "name":"Spearow",     "hp":80, "attack":60, "defense":30, "speed":70, "type":"Normal"},
	{"id":22, "name":"Fearow",      "hp":130,"attack":90, "defense":65, "speed":100,"type":"Normal"},
	{"id":23, "name":"Ekans",       "hp":70, "attack":60, "defense":44, "speed":55, "type":"Poison"},
	{"id":24, "name":"Arbok",       "hp":120,"attack":85, "defense":69, "speed":80, "type":"Poison"},
	{"id":25, "name":"Pikachu",     "hp":130,"attack":75, "defense":30, "speed":90, "type":"Electric"},
	{"id":26, "name":"Raichu",      "hp":170,"attack":105,"defense":55, "speed":110,"type":"Electric"},
	{"id":27, "name":"Sandshrew",   "hp":100,"attack":75, "defense":85, "speed":40, "type":"Ground"},
	{"id":28, "name":"Sandslash",   "hp":150,"attack":100,"defense":110,"speed":65, "type":"Ground"},
	{"id":29, "name":"Nidoran-F",   "hp":110,"attack":47, "defense":52, "speed":41, "type":"Poison"},
	{"id":30, "name":"Nidorina",    "hp":140,"attack":62, "defense":67, "speed":56, "type":"Poison"},
	{"id":31, "name":"Nidoqueen",   "hp":180,"attack":82, "defense":87, "speed":76, "type":"Poison"},
	{"id":32, "name":"Nidoran-M",   "hp":92, "attack":57, "defense":40, "speed":50, "type":"Poison"},
	{"id":33, "name":"Nidorino",    "hp":122,"attack":72, "defense":57, "speed":65, "type":"Poison"},
	{"id":34, "name":"Nidoking",    "hp":162,"attack":92, "defense":77, "speed":85, "type":"Poison"},
	{"id":35, "name":"Clefairy",    "hp":140,"attack":45, "defense":48, "speed":35, "type":"Normal"},
	{"id":36, "name":"Clefable",    "hp":190,"attack":70, "defense":73, "speed":60, "type":"Normal"},
	{"id":37, "name":"Vulpix",      "hp":76, "attack":41, "defense":40, "speed":65, "type":"Fire"},
	{"id":38, "name":"Ninetales",   "hp":146,"attack":76, "defense":75, "speed":100,"type":"Fire"},
	{"id":39, "name":"Jigglypuff",  "hp":230,"attack":45, "defense":20, "speed":20, "type":"Normal"},
	{"id":40, "name":"Wigglytuff",  "hp":280,"attack":70, "defense":45, "speed":45, "type":"Normal"},
	{"id":41, "name":"Zubat",       "hp":80, "attack":45, "defense":35, "speed":55, "type":"Poison"},
	{"id":42, "name":"Golbat",      "hp":150,"attack":80, "defense":70, "speed":90, "type":"Poison"},
	{"id":43, "name":"Oddish",      "hp":90, "attack":50, "defense":55, "speed":30, "type":"Grass"},
	{"id":44, "name":"Gloom",       "hp":120,"attack":65, "defense":70, "speed":40, "type":"Grass"},
	{"id":45, "name":"Vileplume",   "hp":150,"attack":80, "defense":85, "speed":50, "type":"Grass"},
	{"id":46, "name":"Paras",       "hp":70, "attack":70, "defense":55, "speed":25, "type":"Bug"},
	{"id":47, "name":"Parasect",    "hp":120,"attack":95, "defense":80, "speed":30, "type":"Bug"},
	{"id":48, "name":"Venonat",     "hp":120,"attack":55, "defense":50, "speed":45, "type":"Bug"},
	{"id":49, "name":"Venomoth",    "hp":140,"attack":65, "defense":60, "speed":90, "type":"Bug"},
	{"id":50, "name":"Diglett",     "hp":20, "attack":55, "defense":25, "speed":95, "type":"Ground"},
	{"id":51, "name":"Dugtrio",     "hp":70, "attack":100,"defense":50, "speed":120,"type":"Ground"},
	{"id":52, "name":"Meowth",      "hp":80, "attack":45, "defense":35, "speed":90, "type":"Normal"},
	{"id":53, "name":"Persian",     "hp":130,"attack":70, "defense":60, "speed":115,"type":"Normal"},
	{"id":54, "name":"Psyduck",     "hp":100,"attack":52, "defense":48, "speed":55, "type":"Water"},
	{"id":55, "name":"Golduck",     "hp":160,"attack":82, "defense":78, "speed":85, "type":"Water"},
	{"id":56, "name":"Mankey",      "hp":80, "attack":80, "defense":35, "speed":70, "type":"Fighting"},
	{"id":57, "name":"Primeape",    "hp":130,"attack":105,"defense":60, "speed":95, "type":"Fighting"},
	{"id":58, "name":"Growlithe",   "hp":110,"attack":70, "defense":45, "speed":60, "type":"Fire"},
	{"id":59, "name":"Arcanine",    "hp":180,"attack":110,"defense":80, "speed":95, "type":"Fire"},
	{"id":60, "name":"Poliwag",     "hp":80, "attack":50, "defense":40, "speed":90, "type":"Water"},
	{"id":61, "name":"Poliwhirl",   "hp":130,"attack":65, "defense":65, "speed":90, "type":"Water"},
	{"id":62, "name":"Poliwrath",   "hp":180,"attack":95, "defense":95, "speed":70, "type":"Water"},
	{"id":63, "name":"Abra",        "hp":70, "attack":65, "defense":15, "speed":90, "type":"Psychic"},
	{"id":64, "name":"Kadabra",     "hp":110,"attack":90, "defense":30, "speed":105,"type":"Psychic"},
	{"id":65, "name":"Alakazam",    "hp":140,"attack":125,"defense":45, "speed":120,"type":"Psychic"},
	{"id":66, "name":"Machop",      "hp":140,"attack":80, "defense":50, "speed":35, "type":"Fighting"},
	{"id":67, "name":"Machoke",     "hp":160,"attack":100,"defense":70, "speed":45, "type":"Fighting"},
	{"id":68, "name":"Machamp",     "hp":180,"attack":130,"defense":80, "speed":55, "type":"Fighting"},
	{"id":69, "name":"Bellsprout",  "hp":100,"attack":75, "defense":35, "speed":40, "type":"Grass"},
	{"id":70, "name":"Weepinbell",  "hp":130,"attack":90, "defense":50, "speed":55, "type":"Grass"},
	{"id":71, "name":"Victreebel",  "hp":160,"attack":105,"defense":65, "speed":70, "type":"Grass"},
	{"id":72, "name":"Tentacool",   "hp":80, "attack":40, "defense":35, "speed":70, "type":"Water"},
	{"id":73, "name":"Tentacruel",  "hp":160,"attack":70, "defense":65, "speed":100,"type":"Water"},
	{"id":74, "name":"Geodude",     "hp":80, "attack":80, "defense":100,"speed":20, "type":"Rock"},
	{"id":75, "name":"Graveler",    "hp":110,"attack":95, "defense":115,"speed":35, "type":"Rock"},
	{"id":76, "name":"Golem",       "hp":160,"attack":120,"defense":130,"speed":45, "type":"Rock"},
	{"id":77, "name":"Ponyta",      "hp":100,"attack":85, "defense":55, "speed":90, "type":"Fire"},
	{"id":78, "name":"Rapidash",    "hp":130,"attack":100,"defense":70, "speed":105,"type":"Fire"},
	{"id":79, "name":"Slowpoke",    "hp":180,"attack":65, "defense":65, "speed":15, "type":"Water"},
	{"id":80, "name":"Slowbro",     "hp":190,"attack":75, "defense":110,"speed":30, "type":"Water"},
	{"id":81, "name":"Magnemite",   "hp":50, "attack":35, "defense":70, "speed":45, "type":"Electric"},
	{"id":82, "name":"Magneton",    "hp":100,"attack":60, "defense":95, "speed":70, "type":"Electric"},
	{"id":83, "name":"Farfetchd",   "hp":104,"attack":65, "defense":55, "speed":60, "type":"Normal"},
	{"id":84, "name":"Doduo",       "hp":70, "attack":85, "defense":45, "speed":75, "type":"Normal"},
	{"id":85, "name":"Dodrio",      "hp":120,"attack":110,"defense":70, "speed":100,"type":"Normal"},
	{"id":86, "name":"Seel",        "hp":130,"attack":45, "defense":45, "speed":45, "type":"Water"},
	{"id":87, "name":"Dewgong",     "hp":180,"attack":70, "defense":80, "speed":70, "type":"Water"},
	{"id":88, "name":"Grimer",      "hp":160,"attack":80, "defense":50, "speed":25, "type":"Poison"},
	{"id":89, "name":"Muk",         "hp":210,"attack":105,"defense":75, "speed":50, "type":"Poison"},
	{"id":90, "name":"Shellder",    "hp":60, "attack":65, "defense":100,"speed":40, "type":"Water"},
	{"id":91, "name":"Cloyster",    "hp":100,"attack":95, "defense":180,"speed":70, "type":"Water"},
	{"id":92, "name":"Gastly",      "hp":60, "attack":35, "defense":30, "speed":80, "type":"Ghost"},
	{"id":93, "name":"Haunter",     "hp":90, "attack":50, "defense":45, "speed":95, "type":"Ghost"},
	{"id":94, "name":"Gengar",      "hp":120,"attack":110,"defense":60, "speed":110,"type":"Ghost"},
	{"id":95, "name":"Onix",        "hp":140,"attack":65, "defense":160,"speed":70, "type":"Rock"},
	{"id":96, "name":"Drowzee",     "hp":120,"attack":48, "defense":45, "speed":42, "type":"Psychic"},
	{"id":97, "name":"Hypno",       "hp":170,"attack":73, "defense":70, "speed":67, "type":"Psychic"},
	{"id":98, "name":"Krabby",      "hp":60, "attack":105,"defense":90, "speed":50, "type":"Water"},
	{"id":99, "name":"Kingler",     "hp":110,"attack":130,"defense":115,"speed":75, "type":"Water"},
	{"id":100,"name":"Voltorb",     "hp":80, "attack":30, "defense":50, "speed":100,"type":"Electric"},
	{"id":101,"name":"Electrode",   "hp":120,"attack":50, "defense":70, "speed":140,"type":"Electric"},
	{"id":102,"name":"Exeggcute",   "hp":120,"attack":40, "defense":80, "speed":40, "type":"Grass"},
	{"id":103,"name":"Exeggutor",   "hp":190,"attack":95, "defense":85, "speed":55, "type":"Grass"},
	{"id":104,"name":"Cubone",      "hp":100,"attack":50, "defense":95, "speed":35, "type":"Ground"},
	{"id":105,"name":"Marowak",     "hp":120,"attack":80, "defense":110,"speed":45, "type":"Ground"},
	{"id":106,"name":"Hitmonlee",   "hp":100,"attack":120,"defense":53, "speed":87, "type":"Fighting"},
	{"id":107,"name":"Hitmonchan",  "hp":100,"attack":105,"defense":79, "speed":76, "type":"Fighting"},
	{"id":108,"name":"Lickitung",   "hp":180,"attack":55, "defense":75, "speed":30, "type":"Normal"},
	{"id":109,"name":"Koffing",     "hp":80, "attack":65, "defense":95, "speed":35, "type":"Poison"},
	{"id":110,"name":"Weezing",     "hp":130,"attack":90, "defense":120,"speed":60, "type":"Poison"},
	{"id":111,"name":"Rhyhorn",     "hp":160,"attack":85, "defense":95, "speed":25, "type":"Rock"},
	{"id":112,"name":"Rhydon",      "hp":210,"attack":130,"defense":120,"speed":40, "type":"Rock"},
	{"id":113,"name":"Chansey",     "hp":500,"attack":5,  "defense":5,  "speed":50, "type":"Normal"},
	{"id":114,"name":"Tangela",     "hp":130,"attack":55, "defense":115,"speed":60, "type":"Grass"},
	{"id":115,"name":"Kangaskhan",  "hp":210,"attack":95, "defense":80, "speed":90, "type":"Normal"},
	{"id":116,"name":"Horsea",      "hp":60, "attack":40, "defense":70, "speed":60, "type":"Water"},
	{"id":117,"name":"Seadra",      "hp":110,"attack":65, "defense":95, "speed":85, "type":"Water"},
	{"id":118,"name":"Goldeen",     "hp":90, "attack":67, "defense":60, "speed":63, "type":"Water"},
	{"id":119,"name":"Seaking",     "hp":160,"attack":92, "defense":65, "speed":68, "type":"Water"},
	{"id":120,"name":"Staryu",      "hp":60, "attack":45, "defense":55, "speed":85, "type":"Water"},
	{"id":121,"name":"Starmie",     "hp":120,"attack":75, "defense":85, "speed":115,"type":"Water"},
	{"id":122,"name":"Mr. Mime",    "hp":80, "attack":45, "defense":65, "speed":90, "type":"Psychic"},
	{"id":123,"name":"Scyther",     "hp":140,"attack":110,"defense":80, "speed":105,"type":"Bug"},
	{"id":124,"name":"Jynx",        "hp":130,"attack":50, "defense":35, "speed":95, "type":"Ice"},
	{"id":125,"name":"Electabuzz",  "hp":130,"attack":83, "defense":57, "speed":105,"type":"Electric"},
	{"id":126,"name":"Magmar",      "hp":130,"attack":95, "defense":57, "speed":93, "type":"Fire"},
	{"id":127,"name":"Pinsir",      "hp":130,"attack":125,"defense":100,"speed":85, "type":"Bug"},
	{"id":128,"name":"Tauros",      "hp":150,"attack":100,"defense":95, "speed":110,"type":"Normal"},
	{"id":129,"name":"Magikarp",    "hp":40, "attack":10, "defense":55, "speed":80, "type":"Water"},
	{"id":130,"name":"Gyarados",    "hp":190,"attack":125,"defense":79, "speed":81, "type":"Water"},
	{"id":131,"name":"Lapras",      "hp":260,"attack":85, "defense":80, "speed":60, "type":"Water"},
	{"id":132,"name":"Ditto",       "hp":96, "attack":48, "defense":48, "speed":48, "type":"Normal"},
	{"id":133,"name":"Eevee",       "hp":110,"attack":55, "defense":50, "speed":55, "type":"Normal"},
	{"id":134,"name":"Vaporeon",    "hp":260,"attack":65, "defense":60, "speed":65, "type":"Water"},
	{"id":135,"name":"Jolteon",     "hp":130,"attack":65, "defense":60, "speed":130,"type":"Electric"},
	{"id":136,"name":"Flareon",     "hp":130,"attack":130,"defense":60, "speed":65, "type":"Fire"},
	{"id":137,"name":"Porygon",     "hp":130,"attack":60, "defense":70, "speed":40, "type":"Normal"},
	{"id":138,"name":"Omanyte",     "hp":70, "attack":40, "defense":100,"speed":35, "type":"Rock"},
	{"id":139,"name":"Omastar",     "hp":140,"attack":60, "defense":125,"speed":55, "type":"Rock"},
	{"id":140,"name":"Kabuto",      "hp":60, "attack":80, "defense":90, "speed":55, "type":"Rock"},
	{"id":141,"name":"Kabutops",    "hp":120,"attack":115,"defense":105,"speed":80, "type":"Rock"},
	{"id":142,"name":"Aerodactyl",  "hp":160,"attack":105,"defense":65, "speed":130,"type":"Rock"},
	{"id":143,"name":"Snorlax",     "hp":320,"attack":110,"defense":65, "speed":30, "type":"Normal"},
	{"id":144,"name":"Articuno",    "hp":180,"attack":85, "defense":100,"speed":85, "type":"Ice"},
	{"id":145,"name":"Zapdos",      "hp":180,"attack":90, "defense":85, "speed":100,"type":"Electric"},
	{"id":146,"name":"Moltres",     "hp":180,"attack":100,"defense":90, "speed":90, "type":"Fire"},
	{"id":147,"name":"Dratini",     "hp":82, "attack":64, "defense":45, "speed":50, "type":"Dragon"},
	{"id":148,"name":"Dragonair",   "hp":122,"attack":84, "defense":65, "speed":70, "type":"Dragon"},
	{"id":149,"name":"Dragonite",   "hp":182,"attack":134,"defense":95, "speed":80, "type":"Dragon"},
	{"id":150,"name":"Mewtwo",      "hp":212,"attack":150,"defense":90, "speed":130,"type":"Psychic"},
	{"id":151,"name":"Mew",         "hp":200,"attack":100,"defense":100,"speed":100,"type":"Psychic"},
]

# ─── Type effectiveness chart ──────────────────────────────────────────────────
# attacker_type → {defender_type → multiplier}
# 1.35 = super effective (+35% dmg),  0.67 = not very effective (-33% dmg),  0.0 = immune
# Only non-neutral entries listed; missing = 1.0
const TYPE_CHART: Dictionary = {
	"Fire":     {"Grass":1.35,"Bug":1.35,"Ice":1.35,   "Fire":0.67,"Water":0.67,"Rock":0.67,"Dragon":0.67},
	"Water":    {"Fire":1.35,"Ground":1.35,"Rock":1.35, "Water":0.67,"Grass":0.67,"Dragon":0.67},
	"Grass":    {"Water":1.35,"Ground":1.35,"Rock":1.35,"Fire":0.67,"Poison":0.67,"Bug":0.67,"Grass":0.67,"Dragon":0.67},
	"Electric": {"Water":1.35,                          "Ground":0.0,"Electric":0.67,"Grass":0.67,"Dragon":0.67},
	"Ground":   {"Fire":1.35,"Electric":1.35,"Poison":1.35,"Rock":1.35, "Grass":0.67,"Bug":0.67},
	"Rock":     {"Fire":1.35,"Bug":1.35,"Ice":1.35,    "Fighting":0.67,"Ground":0.67},
	"Ice":      {"Grass":1.35,"Ground":1.35,"Dragon":1.35, "Water":0.67,"Ice":0.67},
	"Fighting": {"Normal":1.35,"Rock":1.35,"Ice":1.35, "Poison":0.67,"Bug":0.67,"Psychic":0.67},
	"Poison":   {"Grass":1.35,                          "Poison":0.67,"Ground":0.67,"Rock":0.67,"Ghost":0.67},
	"Psychic":  {"Fighting":1.35,"Poison":1.35,         "Psychic":0.67},
	"Bug":      {"Grass":1.35,"Psychic":1.35,           "Fire":0.67,"Fighting":0.67,"Ghost":0.67},
	"Ghost":    {"Ghost":1.35,"Psychic":1.35,           "Normal":0.0},
	"Dragon":   {"Dragon":1.35},
	"Normal":   {                                        "Rock":0.67,"Ghost":0.0},
}

# ─── Ability definitions ───────────────────────────────────────────────────────
const ABILITY_DATA: Dictionary = {
	# Passive (P) — react to hits / HP thresholds
	"blaze":        {"name":"Blaze",        "cat":"P",   "desc":"Below 25% HP: permanently gain +20 ATK"},
	"torrent":      {"name":"Torrent",      "cat":"P",   "desc":"Below 25% HP: permanently gain +20 ATK"},
	"overgrow":     {"name":"Overgrow",     "cat":"P",   "desc":"Below 25% HP: gain +15 ATK and heal 8 HP each round"},
	"static":       {"name":"Static",       "cat":"P",   "desc":"30% chance to Stun the attacker on every hit received"},
	"poison_point": {"name":"Poison Point", "cat":"P",   "desc":"25% chance to Poison the attacker on every hit received"},
	"flame_body":   {"name":"Flame Body",   "cat":"P",   "desc":"30% chance to Burn the attacker on every hit received"},
	"rough_skin":   {"name":"Rough Skin",   "cat":"P",   "desc":"Attacker takes 10% of their own ATK as recoil on every hit"},
	"thick_fat":    {"name":"Thick Fat",    "cat":"P",   "desc":"Reduce all incoming damage by 20%"},
	"multiscale":   {"name":"Multiscale",   "cat":"P",   "desc":"First hit at full HP deals only 50% damage"},
	"sturdy":       {"name":"Sturdy",       "cat":"P",   "desc":"Survive one killing blow per battle at 1 HP"},
	"guts":         {"name":"Guts",         "cat":"P",   "desc":"If Burned/Poisoned/Stunned: gain +25 ATK instead of penalty"},
	"wonder_guard": {"name":"Wonder Guard", "cat":"P",   "desc":"Attacks dealing less than 20 damage deal 0 instead"},
	"hunger":       {"name":"Hunger",       "cat":"P",   "desc":"Heal 12% of damage dealt as HP on every hit landed"},
	"thief":        {"name":"Thief",        "cat":"P",   "desc":"On hit: 30% chance to steal +8 ATK from opponent (triggers up to 3 times)"},
	"dynasty":      {"name":"Dynasty",      "cat":"P",   "desc":"After this Pokemon KOs an opponent, the next ally enters with +20 ATK bonus"},
	# Match-start (M) — trigger once when battle begins
	"intimidate":   {"name":"Intimidate",   "cat":"M",   "desc":"Opponent lead loses -15 ATK at match start"},
	"hypnosis":     {"name":"Hypnosis",     "cat":"M",   "desc":"Opponent lead falls Asleep 1-2 rounds at match start"},
	"drought":      {"name":"Drought",      "cat":"M",   "desc":"Your whole team gains +10 ATK for the full match"},
	"snow_warning": {"name":"Snow Warning", "cat":"M",   "desc":"Opponent team takes 5 chip damage every round"},
	"pressure":     {"name":"Pressure",     "cat":"M",   "desc":"Opponent lead loses -10 ATK at match start"},
	"thunder_wave": {"name":"Thunder Wave", "cat":"M",   "desc":"Opponent lead is Stunned for the first 2 rounds"},
	"veteran":      {"name":"Veteran",      "cat":"M",   "desc":"Match start: if this Pokemon has 2+ stars, gain +20 ATK and become immune to Stun and Freeze"},
	"mirror":       {"name":"Mirror",       "cat":"M",   "desc":"Match start: copy the opponent lead's current ATK buff as your own"},
	"jinx":         {"name":"Jinx",         "cat":"M",   "desc":"Match start: inflict a random status (Burn, Poison, or Stun) on the opponent lead"},
	"pack_leader":  {"name":"Pack Leader",  "cat":"M",   "desc":"Match start: all allies gain +6 ATK for each other living teammate"},
	"star_power":   {"name":"Star Power",   "cat":"M",   "desc":"Match start: gain +12 ATK per star this Pokemon has earned"},
	"underdog":     {"name":"Underdog",     "cat":"M",   "desc":"Match start: if opponent lead has higher ATK, gain +25 ATK and +15 flat DEF"},
	"rivalry":      {"name":"Rivalry",      "cat":"M",   "desc":"Match start: if opponent lead shares a type, both sides deal +20% more damage"},
	"confuse_ray":  {"name":"Confuse Ray",  "cat":"M",   "desc":"Match start: inflict Confusion (2-3 rounds) on the opponent lead — 25% chance to hurt itself each round"},
	"grassy_surge": {"name":"Grassy Surge", "cat":"M",   "desc":"Match start: summon Grassy Terrain for 4 rounds — Grass types +25% damage, all Pokémon heal 5 HP/round"},
	"electric_surge":{"name":"Electric Surge","cat":"M", "desc":"Match start: summon Electric Terrain for 4 rounds — Electric types +25% damage, sleep immunity"},
	"psychic_surge":{"name":"Psychic Surge","cat":"M",   "desc":"Match start: summon Psychic Terrain for 4 rounds — Psychic types +25% damage, Flinch immunity"},
	# Turn-start (T) — trigger at the start of each round
	"leech_seed":   {"name":"Leech Seed",   "cat":"T",   "desc":"Steal 8 HP from the current opponent at start of each round"},
	"speed_boost":  {"name":"Speed Boost",  "cat":"T",   "desc":"Gain +6 ATK at start of each round (stacks, max +30)"},
	"regenerator":  {"name":"Regenerator",  "cat":"T",   "desc":"Heal 10% of max HP at start of each round"},
	"moxie":        {"name":"Moxie",        "cat":"T",   "desc":"Gain +12 ATK each time this Pokemon KOs an opponent"},
	"soul_heart":   {"name":"Soul Heart",   "cat":"T",   "desc":"Gain +8 ATK whenever any Pokemon on either side faints"},
	"hoard":        {"name":"Hoard",        "cat":"T",   "desc":"Round start: gain +4 ATK; bonus doubles to +8 if opponent has a status condition"},
	# Death (D) — trigger when this Pokemon faints
	"explosion":    {"name":"Explosion",    "cat":"D",   "desc":"On death: deal 60% of max HP as damage to current opponent"},
	"aftermath":    {"name":"Aftermath",    "cat":"D",   "desc":"On death: Burn AND Poison the current opponent"},
	"cursed_body":  {"name":"Cursed Body",  "cat":"D",   "desc":"On death: Stun the opponent's next Pokemon for 2 rounds"},
	"healing_wish": {"name":"Healing Wish", "cat":"D",   "desc":"On death: the next ally comes in at full HP"},
	"baton_pass":   {"name":"Baton Pass",   "cat":"D",   "desc":"On death: pass all ATK buffs earned this battle to next ally"},
	"destiny_bond": {"name":"Destiny Bond", "cat":"D",   "desc":"On death: the opponent's active Pokemon also faints instantly"},
	"echo":         {"name":"Echo",         "cat":"D",   "desc":"On death: deal damage equal to 50% of this Pokemon's total ATK to the opponent"},
	"relay":        {"name":"Relay",        "cat":"D",   "desc":"On death: pass all ATK gained this battle to next ally as a permanent buff"},
	"cascade":      {"name":"Cascade",      "cat":"D",   "desc":"On death: the next ally's first attack deals double damage"},
	# Lead slot (L) — only active while this Pokemon is in the lead position
	"battle_armor": {"name":"Battle Armor", "cat":"L",   "desc":"Incoming damage halved for the first 2 rounds"},
	"rallying_cry": {"name":"Rallying Cry", "cat":"L+D", "desc":"When the Lead faints, all remaining allies gain +15 ATK permanently"},
	"bodyguard":    {"name":"Bodyguard",    "cat":"L",   "desc":"Lead slot: take 15% less damage; on lead death, next ally gains +15 ATK"},
	"shield_bearer":{"name":"Shield Bearer","cat":"L",   "desc":"Lead slot: all allies take 10% less damage for the entire match"},
	"sniper":       {"name":"Sniper",       "cat":"L",   "desc":"Lead slot: first attack each round deals +35% bonus damage"},
	# Middle slot (MID) — only active while in middle position
	"surge":        {"name":"Surge",        "cat":"MID", "desc":"On switch-in: deal a free hit at 75% ATK before combat begins"},
	"pivot":        {"name":"Pivot",        "cat":"MID", "desc":"While in mid slot, the lead Pokemon heals 8 HP per round"},
	# Last alive (END) — only active when this is the last Pokemon standing
	"ace":          {"name":"Ace",          "cat":"END", "desc":"Last Pokemon: permanently gain +30 ATK and +20 flat DEF on entering"},
	"closer":       {"name":"Closer",       "cat":"END", "desc":"Last Pokemon: all attacks deal +30% bonus damage"},
	"cleanup_crew": {"name":"Cleanup Crew", "cat":"END", "desc":"Gain +12 ATK for every teammate that fainted before entering"},
	"last_stand":   {"name":"Last Stand",   "cat":"END", "desc":"At 1 HP: ATK triples for that round only"},
	"payback":      {"name":"Payback",      "cat":"END", "desc":"Gain +8 ATK/round per total team HP lost before entering (max +48)"},
}

# ─── Held item definitions ─────────────────────────────────────────────────────
const HELD_ITEM_DATA: Dictionary = {
	"sitrus_berry":   {"name":"Sitrus Berry",   "one_time":true,  "desc":"Restore 30% max HP when HP falls below 50% (consumed once)"},
	"shell_bell":     {"name":"Shell Bell",     "one_time":false, "desc":"Heal 10% of damage dealt as HP on every hit"},
	"choice_band":    {"name":"Choice Band",    "one_time":false, "desc":"Gain +25 ATK permanently at match start"},
	"rocky_helmet":   {"name":"Rocky Helmet",   "one_time":false, "desc":"Attacker takes 15 flat damage each time they hit the holder"},
	"life_orb":       {"name":"Life Orb",       "one_time":false, "desc":"+30% damage on all hits, but holder takes 8 recoil per attack"},
	"focus_sash":     {"name":"Focus Sash",     "one_time":true,  "desc":"Survive one knockout blow at 1 HP (consumed once)"},
	"kings_rock":     {"name":"King's Rock",    "one_time":false, "desc":"25% chance to Stun opponent for 1 round on each hit landed"},
	"toxic_plate":    {"name":"Toxic Plate",    "one_time":false, "desc":"If holder inflicts Poison, it deals +5 damage per tick"},
	"lum_berry":      {"name":"Lum Berry",      "one_time":true,  "desc":"Automatically cure any status condition (consumed once)"},
	"expert_belt":    {"name":"Expert Belt",    "one_time":false, "desc":"+20% bonus damage on all attacks"},
	"safety_goggles": {"name":"Safety Goggles", "one_time":false, "desc":"Immune to Snow Warning chip damage and other weather effects"},
	"flame_orb":      {"name":"Flame Orb",      "one_time":false, "desc":"Holder is Burned at match start (great for Guts users)"},
	"assault_vest":   {"name":"Assault Vest",   "one_time":false, "desc":"Reduce all incoming damage by 15%"},
	"eject_button":   {"name":"Eject Button",   "one_time":true,  "desc":"Auto-switch to next ally when HP drops below 50% (consumed once)"},
	"grassy_seed":    {"name":"Grassy Seed",    "one_time":true,  "desc":"+15 ATK at entry if Grassy Terrain is active (consumed once)"},
	"electric_seed":  {"name":"Electric Seed",  "one_time":true,  "desc":"+15 DEF at entry if Electric Terrain is active (consumed once)"},
	"psychic_seed":   {"name":"Psychic Seed",   "one_time":true,  "desc":"+15 ATK at entry if Psychic Terrain is active (consumed once)"},
}

# ─── Ability pools: each Pokemon ID maps to up to 3 possible abilities.
# One is chosen at random when the Pokemon is encountered/assigned. ─────────────
const POKEMON_ABILITY_POOLS: Dictionary = {
	1:   ["overgrow",    "regenerator",  "leech_seed"],
	2:   ["overgrow",    "regenerator",  "leech_seed"],
	3:   ["overgrow",    "regenerator",  "grassy_surge"],
	4:   ["blaze",       "drought",      "veteran"],
	5:   ["blaze",       "drought",      "veteran"],
	6:   ["blaze",       "drought",      "speed_boost"],
	7:   ["torrent",     "sturdy",       "bodyguard"],
	8:   ["torrent",     "sturdy",       "bodyguard"],
	9:   ["torrent",     "thick_fat",    "battle_armor"],
	10:  ["wonder_guard", "leech_seed"],
	11:  ["sturdy",       "battle_armor"],
	12:  ["speed_boost",  "hypnosis",    "leech_seed"],
	13:  ["poison_point"],
	14:  ["sturdy",       "battle_armor"],
	15:  ["poison_point", "speed_boost", "moxie"],
	16:  ["speed_boost",  "relay"],
	17:  ["speed_boost",  "relay"],
	18:  ["relay",       "speed_boost",  "rallying_cry"],
	19:  ["speed_boost",  "guts"],
	20:  ["guts",        "speed_boost",  "rough_skin"],
	21:  ["moxie",       "speed_boost"],
	22:  ["relay",       "moxie",        "speed_boost"],
	23:  ["poison_point","intimidate"],
	24:  ["poison_point","intimidate",   "cursed_body"],
	25:  ["static",      "thunder_wave", "speed_boost"],
	26:  ["static",      "thunder_wave", "speed_boost"],
	27:  ["rough_skin",  "sturdy",       "battle_armor"],
	28:  ["rough_skin",  "battle_armor", "guts"],
	29:  ["poison_point"],
	30:  ["poison_point","rough_skin"],
	31:  ["poison_point","rough_skin",   "guts"],
	32:  ["poison_point"],
	33:  ["poison_point","rough_skin"],
	34:  ["poison_point","rough_skin",   "guts"],
	35:  ["regenerator", "healing_wish"],
	36:  ["regenerator", "healing_wish", "wonder_guard"],
	37:  ["drought",     "hypnosis"],
	38:  ["drought",     "speed_boost",  "hypnosis"],
	39:  ["hypnosis",    "thick_fat",    "regenerator"],
	40:  ["hypnosis",    "thick_fat",    "regenerator"],
	41:  ["intimidate"],
	42:  ["intimidate",  "hypnosis",     "leech_seed"],
	43:  ["leech_seed"],
	44:  ["leech_seed",  "poison_point"],
	45:  ["overgrow",    "grassy_surge", "poison_point"],
	46:  ["leech_seed"],
	47:  ["wonder_guard","leech_seed",   "overgrow"],
	48:  ["hypnosis",    "speed_boost"],
	49:  ["speed_boost", "hypnosis",     "leech_seed"],
	50:  ["rough_skin",  "relay"],
	51:  ["rough_skin",  "relay",        "speed_boost"],
	52:  ["intimidate",  "speed_boost"],
	53:  ["intimidate",  "speed_boost",  "moxie"],
	54:  ["hypnosis",    "regenerator"],
	55:  ["hypnosis",    "regenerator",  "mirror"],
	56:  ["guts",        "moxie"],
	57:  ["guts",        "moxie",        "closer"],
	58:  ["intimidate",  "blaze"],
	59:  ["drought",     "intimidate",   "veteran"],
	60:  ["torrent"],
	61:  ["torrent",     "hypnosis",     "regenerator"],
	62:  ["torrent",     "battle_armor", "guts"],
	63:  ["hypnosis",    "thunder_wave"],
	64:  ["hypnosis",    "pressure",     "thunder_wave"],
	65:  ["pressure",    "psychic_surge","wonder_guard"],
	66:  ["guts",        "moxie"],
	67:  ["guts",        "moxie",        "veteran"],
	68:  ["guts",        "moxie",        "cleanup_crew"],
	69:  ["leech_seed"],
	70:  ["leech_seed",  "poison_point"],
	71:  ["leech_seed",  "grassy_surge", "overgrow"],
	72:  ["poison_point"],
	73:  ["poison_point","regenerator",  "leech_seed"],
	74:  ["sturdy",      "rough_skin",   "battle_armor"],
	75:  ["sturdy",      "rough_skin",   "explosion"],
	76:  ["sturdy",      "battle_armor", "explosion"],
	77:  ["flame_body",  "speed_boost"],
	78:  ["flame_body",  "speed_boost",  "blaze"],
	79:  ["regenerator", "thick_fat"],
	80:  ["regenerator", "thick_fat",    "battle_armor"],
	81:  ["static",      "thunder_wave"],
	82:  ["static",      "thunder_wave", "sturdy"],
	83:  ["relay",       "veteran",      "moxie"],
	84:  ["speed_boost"],
	85:  ["speed_boost", "relay",        "moxie"],
	86:  ["thick_fat",   "regenerator"],
	87:  ["thick_fat",   "snow_warning", "regenerator"],
	88:  ["poison_point","rough_skin"],
	89:  ["poison_point","rough_skin",   "aftermath"],
	90:  ["sturdy",      "battle_armor"],
	91:  ["sturdy",      "battle_armor", "veteran"],
	92:  ["hypnosis",    "cursed_body"],
	93:  ["hypnosis",    "cursed_body",  "confuse_ray"],
	94:  ["cursed_body", "destiny_bond", "hypnosis"],
	95:  ["sturdy",      "battle_armor", "rough_skin"],
	96:  ["hypnosis",    "thick_fat"],
	97:  ["hypnosis",    "confuse_ray",  "regenerator"],
	98:  ["moxie",       "battle_armor", "veteran"],
	99:  ["moxie",       "battle_armor", "relay"],
	100: ["aftermath",   "thunder_wave", "static"],
	101: ["aftermath",   "explosion",    "thunder_wave"],
	102: ["leech_seed",  "hypnosis"],
	103: ["leech_seed",  "grassy_surge", "regenerator"],
	104: ["guts",        "battle_armor"],
	105: ["guts",        "battle_armor", "veteran"],
	106: ["guts",        "moxie",        "closer"],
	107: ["guts",        "moxie",        "relay"],
	108: ["regenerator", "thick_fat",    "guts"],
	109: ["aftermath",   "poison_point", "battle_armor"],
	110: ["aftermath",   "poison_point", "destiny_bond"],
	111: ["sturdy",      "rough_skin"],
	112: ["sturdy",      "rough_skin",   "closer"],
	113: ["regenerator", "thick_fat",    "healing_wish"],
	114: ["battle_armor","leech_seed",   "regenerator"],
	115: ["intimidate",  "veteran",      "guts"],
	116: ["speed_boost"],
	117: ["speed_boost", "battle_armor", "poison_point"],
	118: ["speed_boost",  "relay"],
	119: ["moxie",       "speed_boost",  "relay"],
	120: ["regenerator",  "speed_boost"],
	121: ["regenerator", "speed_boost",  "mirror"],
	122: ["wonder_guard","hypnosis",     "pivot"],
	123: ["relay",       "speed_boost",  "moxie"],
	124: ["hypnosis",    "thick_fat",    "speed_boost"],
	125: ["static",      "thunder_wave", "speed_boost"],
	126: ["flame_body",  "blaze",        "drought"],
	127: ["moxie",       "battle_armor", "veteran"],
	128: ["intimidate",  "guts",         "moxie"],
	129: ["relay",        "baton_pass"],
	130: ["moxie",        "intimidate",  "veteran"],
	131: ["thick_fat",   "bodyguard",    "regenerator"],
	132: ["baton_pass",  "mirror",       "pivot"],
	133: ["bodyguard",   "baton_pass"],
	134: ["regenerator", "bodyguard",    "thick_fat"],
	135: ["static",      "electric_surge","speed_boost"],
	136: ["blaze",       "guts",         "veteran"],
	137: ["battle_armor","veteran",      "wonder_guard"],
	138: ["sturdy",      "regenerator"],
	139: ["sturdy",      "battle_armor", "regenerator"],
	140: ["relay",       "battle_armor", "rough_skin"],
	141: ["relay",       "rough_skin",   "speed_boost"],
	142: ["relay",       "speed_boost",  "moxie"],
	143: ["thick_fat",   "guts",         "bodyguard"],
	144: ["snow_warning","thick_fat",    "regenerator"],
	145: ["pressure",    "electric_surge","thunder_wave"],
	146: ["drought",     "flame_body",   "veteran"],
	147: ["regenerator", "speed_boost"],
	148: ["regenerator", "speed_boost",  "leech_seed"],
	149: ["multiscale",  "veteran",      "closer"],
	150: ["pressure",    "psychic_surge","speed_boost"],
	151: ["wonder_guard","mirror",       "soul_heart"],
}

func pick_ability(pokemon_id: int) -> String:
	var pool: Array = POKEMON_ABILITY_POOLS.get(pokemon_id, [])
	if pool.is_empty():
		return ""
	return pool[randi() % pool.size()]

func pick_ability_by_name(pokemon_name: String) -> String:
	for p in POKEMON:
		if p["name"] == pokemon_name:
			return pick_ability(p["id"])
	return ""

# ─── Gym Leaders (8 total — hardcoded synergy builds) ─────────────────────────
const GYM_LEADERS: Array = [
	{
		"trainer":"Brock",    "badge":"Boulder Badge",
		"team":[
			{"name":"Geodude",   "hp":80,  "attack":80, "type":"Rock",    "ability":"rough_skin"},
			{"name":"Onix",      "hp":140, "attack":65, "type":"Rock",    "ability":"battle_armor"},
			{"name":"Graveler",  "hp":110, "attack":95, "type":"Rock",    "ability":"explosion"},
		]
	},
	{
		"trainer":"Misty",    "badge":"Cascade Badge",
		"team":[
			{"name":"Staryu",    "hp":60,  "attack":45, "type":"Water",   "ability":"pivot"},
			{"name":"Horsea",    "hp":60,  "attack":40, "type":"Water",   "ability":"speed_boost"},
			{"name":"Starmie",   "hp":120, "attack":75, "type":"Water",   "ability":"regenerator"},
		]
	},
	{
		"trainer":"Lt. Surge","badge":"Thunder Badge",
		"team":[
			{"name":"Voltorb",   "hp":80,  "attack":30, "type":"Electric","ability":"thunder_wave"},
			{"name":"Pikachu",   "hp":70,  "attack":55, "type":"Electric","ability":"static"},
			{"name":"Raichu",    "hp":120, "attack":90, "type":"Electric","ability":"speed_boost"},
		]
	},
	{
		"trainer":"Erika",    "badge":"Rainbow Badge",
		"team":[
			{"name":"Tangela",   "hp":130, "attack":55, "type":"Grass",   "ability":"leech_seed"},
			{"name":"Gloom",     "hp":120, "attack":65, "type":"Grass",   "ability":"pivot"},
			{"name":"Vileplume", "hp":150, "attack":80, "type":"Grass",   "ability":"overgrow"},
		]
	},
	{
		"trainer":"Koga",     "badge":"Soul Badge",
		"team":[
			{"name":"Koffing",   "hp":80,  "attack":65, "type":"Poison",  "ability":"aftermath"},
			{"name":"Muk",       "hp":210, "attack":105,"type":"Poison",  "ability":"poison_point"},
			{"name":"Weezing",   "hp":130, "attack":90, "type":"Poison",  "ability":"destiny_bond"},
		]
	},
	{
		"trainer":"Sabrina",  "badge":"Marsh Badge",
		"team":[
			{"name":"Kadabra",   "hp":80,  "attack":90, "type":"Psychic", "ability":"hypnosis"},
			{"name":"Mr. Mime",  "hp":80,  "attack":45, "type":"Psychic", "ability":"wonder_guard"},
			{"name":"Alakazam",  "hp":140, "attack":125,"type":"Psychic", "ability":"speed_boost"},
		]
	},
	{
		"trainer":"Blaine",   "badge":"Volcano Badge",
		"team":[
			{"name":"Growlithe", "hp":110, "attack":70, "type":"Fire",    "ability":"intimidate"},
			{"name":"Ponyta",    "hp":100, "attack":85, "type":"Fire",    "ability":"flame_body"},
			{"name":"Arcanine",  "hp":180, "attack":110,"type":"Fire",    "ability":"drought"},
		]
	},
	{
		"trainer":"Giovanni", "badge":"Earth Badge",
		"team":[
			{"name":"Sandslash", "hp":150, "attack":100,"type":"Ground",  "ability":"rough_skin"},
			{"name":"Rhyhorn",   "hp":160, "attack":85, "type":"Rock",    "ability":"sturdy"},
			{"name":"Rhydon",    "hp":210, "attack":130,"type":"Rock",    "ability":"closer"},
		]
	},
	{
		"trainer":"Morty",    "badge":"Hollow Badge",
		"team":[
			{"name":"Gastly",    "hp":80,  "attack":55, "type":"Ghost",   "ability":"aftermath"},
			{"name":"Haunter",   "hp":110, "attack":70, "type":"Ghost",   "ability":"hypnosis"},
			{"name":"Gengar",    "hp":160, "attack":100,"type":"Ghost",   "ability":"destiny_bond"},
		]
	},
]

# ─── Elite Four (hardcoded synergy builds, stars:2 on all) ────────────────────
const ELITE_FOUR: Array = [
	{
		"trainer":"Lorelei",
		"team":[
			{"name":"Dewgong",   "hp":180,"attack":70, "type":"Water",   "stars":2,"ability":"snow_warning"},
			{"name":"Cloyster",  "hp":100,"attack":95, "type":"Water",   "stars":2,"ability":"battle_armor"},
			{"name":"Lapras",    "hp":260,"attack":85, "type":"Ice",     "stars":2,"ability":"bodyguard"},
		]
	},
	{
		"trainer":"Bruno",
		"team":[
			{"name":"Hitmonchan","hp":100,"attack":105,"type":"Fighting","stars":2,"ability":"guts"},
			{"name":"Hitmonlee", "hp":100,"attack":120,"type":"Fighting","stars":2,"ability":"moxie"},
			{"name":"Machamp",   "hp":180,"attack":130,"type":"Fighting","stars":2,"ability":"cleanup_crew"},
		]
	},
	{
		"trainer":"Agatha",
		"team":[
			{"name":"Haunter",   "hp":90, "attack":50, "type":"Ghost",  "stars":2,"ability":"hypnosis"},
			{"name":"Arbok",     "hp":120,"attack":85, "type":"Poison", "stars":2,"ability":"poison_point"},
			{"name":"Gengar",    "hp":120,"attack":110,"type":"Ghost",  "stars":2,"ability":"destiny_bond"},
		]
	},
	{
		"trainer":"Lance",
		"team":[
			{"name":"Gyarados",  "hp":190,"attack":125,"type":"Water",  "stars":2,"ability":"intimidate"},
			{"name":"Dragonair", "hp":122,"attack":84, "type":"Dragon", "stars":2,"ability":"speed_boost"},
			{"name":"Dragonite", "hp":182,"attack":134,"type":"Dragon", "stars":2,"ability":"multiscale"},
		]
	},
]

const GARY: Dictionary = {
	"trainer":"Gary",
	"team":[
		{"name":"Pidgeot",   "hp":166,"attack":80, "type":"Normal","ability":"rallying_cry"},
		{"name":"Rhydon",    "hp":210,"attack":130,"type":"Rock",  "ability":"rough_skin"},
		{"name":"Blastoise", "hp":194,"attack":95, "type":"Water", "ability":"bodyguard"},
	]
}

# ─── Starters (ability assigned randomly from pool when player picks one) ──────
const STARTERS: Array = [
	{"id":1,   "name":"Bulbasaur",  "hp":120,"attack":58,"type":"Grass",    "stars":0},
	{"id":4,   "name":"Charmander", "hp":110,"attack":62,"type":"Fire",     "stars":0},
	{"id":7,   "name":"Squirtle",   "hp":120,"attack":58,"type":"Water",    "stars":0},
	{"id":25,  "name":"Pikachu",    "hp":100,"attack":70,"type":"Electric", "stars":0},
	{"id":133, "name":"Eevee",      "hp":110,"attack":60,"type":"Normal",   "stars":0},
]

# ─── Legendary Pokemon ────────────────────────────────────────────────────────
const LEGENDARIES: Array = [144, 145, 146, 150, 151]

# ─── Pokemon icons ────────────────────────────────────────────────────────────
const ICONS: Dictionary = {
	1:   "",  2:   "",  3:   "",  4:   "",  5:   "",  6:   "",
	7:   "",  8:   "",  9:   "",  10:  "",  11:  "",  12:  "",
	13:  "",  14:  "",  15:  "",  16:  "",  17:  "",  18:  "",
	19:  "",  20:  "",  21:  "",  22:  "",  23:  "",  24:  "",
	25:  "",  26:  "",  27:  "",  28:  "",  29:  "",  30:  "",
	31:  "",  32:  "",  33:  "",  34:  "",  35:  "",  36:  "",
	37:  "",  38:  "",  39:  "",  40:  "",  41:  "",  42:  "",
	43:  "",  44:  "",  45:  "",  46:  "",  47:  "",  48:  "",
	49:  "",  50:  "",  51:  "",  52:  "",  53:  "",  54:  "",
	55:  "",  56:  "",  57:  "",  58:  "",  59:  "",  60:  "",
	61:  "",  62:  "",  63:  "",  64:  "",  65:  "",  66:  "",
	67:  "",  68:  "",  69:  "",  70:  "",  71:  "",  72:  "",
	73:  "",  74:  "",  75:  "",  76:  "",  77:  "",  78:  "",
	79:  "",  80:  "",  81:  "",  82:  "",  83:  "",  84:  "",
	85:  "",  86:  "",  87:  "",  88:  "",  89:  "",  90:  "",
	91:  "",  92:  "",  93:  "",  94:  "",  95:  "",  96:  "",
	97:  "",  98:  "",  99:  "",  100: "",  101: "",  102: "",
	103: "",  104: "",  105: "",  106: "",  107: "",  108: "",
	109: "",  110: "",  111: "",  112: "",  113: "",  114: "",
	115: "",  116: "",  117: "",  118: "",  119: "",  120: "",
	121: "",  122: "",  123: "",  124: "",  125: "",  126: "",
	127: "",  128: "",  129: "",  130: "",  131: "",  132: "",
	133: "",  134: "",  135: "",  136: "",  137: "",  138: "",
	139: "",  140: "",  141: "",  142: "",  143: "",  144: "",
	145: "",  146: "",  147: "",  148: "",  149: "",  150: "",
	151: "",
}

# ─── Evolution chains ─────────────────────────────────────────────────────────
const EVOLUTION_CHAINS: Dictionary = {
	1:2, 2:3,    4:5, 5:6,    7:8, 8:9,
	10:11, 11:12, 13:14, 14:15, 16:17, 17:18,
	19:20, 21:22, 23:24, 25:26, 27:28,
	29:30, 30:31, 32:33, 33:34, 35:36, 37:38,
	39:40, 41:42, 43:44, 44:45, 46:47, 48:49,
	50:51, 52:53, 54:55, 56:57, 58:59,
	60:61, 61:62, 63:64, 64:65, 66:67, 67:68,
	69:70, 70:71, 72:73, 74:75, 75:76, 77:78,
	79:80, 81:82, 84:85, 86:87, 88:89, 90:91,
	92:93, 93:94, 96:97, 98:99, 100:101, 102:103,
	104:105, 109:110, 111:112, 116:117, 118:119,
	120:121, 129:130, 133:134, 138:139, 140:141,
	147:148, 148:149,
}

# ─── NPC Trainer teams (abilities assigned randomly from pool at runtime) ──────
const NPC_TRAINERS: Array = [
	{"trainer":"Bug Catcher", "team":[
		{"name":"Caterpie","hp":90, "attack":30,"type":"Bug"},
		{"name":"Weedle",  "hp":80, "attack":35,"type":"Poison"},
		{"name":"Beedrill","hp":130,"attack":90,"type":"Poison"},
	]},
	{"trainer":"Hiker", "team":[
		{"name":"Geodude", "hp":80, "attack":80,"type":"Rock"},
		{"name":"Graveler","hp":110,"attack":95,"type":"Rock"},
		{"name":"Onix",    "hp":140,"attack":65,"type":"Rock"},
	]},
	{"trainer":"Lass", "team":[
		{"name":"Pidgey",    "hp":80, "attack":45,"type":"Normal"},
		{"name":"Rattata",   "hp":60, "attack":56,"type":"Normal"},
		{"name":"Jigglypuff","hp":230,"attack":45,"type":"Normal"},
	]},
	{"trainer":"Youngster", "team":[
		{"name":"Rattata", "hp":60, "attack":56,"type":"Normal"},
		{"name":"Spearow", "hp":80, "attack":60,"type":"Normal"},
		{"name":"Ekans",   "hp":70, "attack":60,"type":"Poison"},
	]},
	{"trainer":"Rocket Grunt", "team":[
		{"name":"Koffing", "hp":80, "attack":65,"type":"Poison"},
		{"name":"Grimer",  "hp":160,"attack":80,"type":"Poison"},
		{"name":"Arbok",   "hp":120,"attack":85,"type":"Poison"},
	]},
]

# ─── Stage / legendary helpers ────────────────────────────────────────────────
func is_legendary(pokemon_id: int) -> bool:
	return pokemon_id in LEGENDARIES

func get_stage(pokemon_id: int) -> int:
	if pokemon_id in LEGENDARIES:
		return 3
	var pre_evo: int = -1
	for base in EVOLUTION_CHAINS:
		if EVOLUTION_CHAINS[base] == pokemon_id:
			pre_evo = base
			break
	if pre_evo == -1:
		return 0
	for grandbase in EVOLUTION_CHAINS:
		if EVOLUTION_CHAINS[grandbase] == pre_evo:
			return 2
	return 1

func get_stage_label(pokemon_id: int) -> String:
	match get_stage(pokemon_id):
		0: return "Basic"
		1: return "Stg.1"
		2: return "Stg.2"
		3: return "★LEG"
		_: return "?"

# ─── Item weights ─────────────────────────────────────────────────────────────
const ITEM_WEIGHTS: Dictionary = {
	"pokeball":      30,
	"great_ball":    20,
	"ultra_ball":    10,
	"potion":        20,
	"super_potion":  12,
	"full_restore":  4,
	"revive":        8,
	"rare_candy":    6,
	"x_attack":      8,
	"repel":         6,
	"master_ball":   1,
	"elixir":        8,
	"max_potion":    5,
	"smoke_ball":    6,
	"lure":          7,
	"full_heal":     5,
	"trap":          6,
	# Held items (rare — given to a Pokemon from inventory)
	"sitrus_berry":  5,
	"shell_bell":    4,
	"choice_band":   4,
	"rocky_helmet":  4,
	"life_orb":      3,
	"focus_sash":    4,
	"kings_rock":    4,
	"toxic_plate":   3,
	"lum_berry":     5,
	"expert_belt":   4,
	"safety_goggles":3,
	"flame_orb":     3,
	"assault_vest":  4,
	"eject_button":  4,
	"grassy_seed":   4,
	"electric_seed": 4,
	"psychic_seed":  4,
}

func get_random_item() -> String:
	var total: int = 0
	for w in ITEM_WEIGHTS.values():
		total += w
	var roll: int = randi_range(0, total - 1)
	var acc: int = 0
	for item in ITEM_WEIGHTS:
		acc += ITEM_WEIGHTS[item]
		if roll < acc:
			return item
	return "pokeball"

# ─── Pokemon helper: stamp ability from pool ──────────────────────────────────
func _stamp(p: Dictionary) -> Dictionary:
	if not p.has("stars"):    p["stars"] = 0
	if not p.has("ability") or p.get("ability","") == "":
		p["ability"] = pick_ability(p.get("id", -1))
	return p

func get_random_pokemon() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if not (p["id"] in LEGENDARIES):
			pool.append(p)
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_weak_pokemon() -> Dictionary:
	return get_random_basic_pokemon()

func get_random_strong_pokemon() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if not (p["id"] in LEGENDARIES) and get_stage(p["id"]) >= 1:
			pool.append(p)
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_basic_pokemon() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if not (p["id"] in LEGENDARIES) and get_stage(p["id"]) == 0:
			pool.append(p)
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_good_basic() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if get_stage(p["id"]) == 0 and p["attack"] >= 55 and not (p["id"] in LEGENDARIES):
			pool.append(p)
	if pool.is_empty():
		return get_random_basic_pokemon()
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_weak_evolving_basic() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if get_stage(p["id"]) == 0 and EVOLUTION_CHAINS.has(p["id"]) \
				and p["attack"] < 65 and not (p["id"] in LEGENDARIES):
			pool.append(p)
	if pool.is_empty():
		return get_random_basic_pokemon()
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_strong_encounter() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if p["id"] in LEGENDARIES: continue
		var stage: int = get_stage(p["id"])
		if stage == 2 or (stage >= 1 and p["attack"] >= 85) or (stage == 0 and p["attack"] >= 85):
			pool.append(p)
	if pool.is_empty():
		return get_random_stage2_pokemon()
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_stage1_pokemon() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if not (p["id"] in LEGENDARIES) and get_stage(p["id"]) == 1:
			pool.append(p)
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_stage2_pokemon() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if not (p["id"] in LEGENDARIES) and get_stage(p["id"]) == 2:
			pool.append(p)
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_random_strong_wild_pokemon() -> Dictionary:
	return get_random_stage2_pokemon()

func get_random_legendary() -> Dictionary:
	var pool: Array = []
	for p in POKEMON:
		if p["id"] in LEGENDARIES:
			pool.append(p)
	return _stamp(pool[randi() % pool.size()].duplicate())

func get_evolution(pokemon: Dictionary) -> Dictionary:
	var evo_id: int = EVOLUTION_CHAINS.get(pokemon.get("id", -1), -1)
	if evo_id == -1:
		return {}
	for p in POKEMON:
		if p["id"] == evo_id:
			var evo: Dictionary = p.duplicate()
			evo["stars"]   = 0
			evo["ability"] = pick_ability(evo_id)
			return evo
	return {}

func get_strongest_pokemon(collection: Array) -> Dictionary:
	if collection.is_empty():
		return {"name":"No Pokemon","hp":10,"attack":1,"type":"None"}
	var best: Dictionary = collection[0]
	for p in collection:
		if p["attack"] > best["attack"]:
			best = p
	return best

func get_random_npc_trainer() -> Dictionary:
	var trainer: Dictionary = NPC_TRAINERS[randi() % NPC_TRAINERS.size()].duplicate(true)
	# Assign random ability from pool for each NPC team member
	for p in trainer["team"]:
		if not p.has("ability") or p.get("ability","") == "":
			p["ability"] = pick_ability_by_name(p["name"])
	return trainer
