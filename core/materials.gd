class_name Materials
extends RefCounted
## Every block material as data. To add one: a row here, a drawing in game/block_art.gd and a
## sound in tools/make_sounds.gd. Numbers that need tuning live in core/tuning.gd: the entries
## speed, hold, radius and bonus hold the name of the tuning value.
##
## hits      hits needed (not used for solid ones)
## tint      true: the level picks the colour. false: the colour is part of its identity
## through   the ball flies on without bouncing
## effect    what happens when it is activated, see core/reactions.gd
## conducts  lightning prefers it
## debris    kind of particles
## frames    animation pictures

## These can be bigger in any shape. The others only grow evenly, or their symbol would look wrong.
const STRETCHES: Array[String] = ["classic", "plated", "glass", "gummy"]
const TABLE: Dictionary[String, Dictionary] = {
	"classic": {"name": "Zwykły klocek", "text": "jedno trafienie i gotowe", "hits": 1, "color": "5a8cff", "tint": true, "debris": "chip"},
	"plated": {"name": "Okuty klocek", "text": "najpierw odpada blacha", "hits": 2, "color": "5a8cff", "tint": true, "debris": "spark"},
	"wood": {"name": "Drewno", "text": "trzeba trafić dwa razy", "hits": 2, "color": "a8642c", "debris": "splinter"},
	"clay": {"name": "Cegła", "text": "najpierw pęka na pół", "hits": 2, "color": "b8442c", "debris": "chip"},
	"concrete": {"name": "Beton", "text": "najtwardszy, cztery trafienia", "hits": 4, "color": "a0a098", "debris": "dust"},
	"steel": {"name": "Stal", "text": "nie da się jej rozbić", "hits": 1, "color": "4c5c7c", "solid": true, "conducts": true, "debris": "spark"},
	"glass": {"name": "Szkło", "text": "piłka przelatuje!", "hits": 1, "color": "8cd8f0", "tint": true, "through": true, "debris": "shard"},
	"balloon": {"name": "Balonik", "text": "pęka, a piłka leci dalej", "hits": 1, "color": "f05090", "tint": true, "through": true, "debris": "rag"},
	"ice": {"name": "Lód", "text": "przyspiesza piłkę", "hits": 2, "color": "b8ecfc", "speed": "ice_speed", "debris": "shard"},
	"sand": {"name": "Piasek", "text": "spowalnia piłkę", "hits": 2, "color": "ecd8a0", "speed": "sand_speed", "debris": "dust"},
	"gummy": {"name": "Żelek", "text": "sprężyście odbija piłkę", "hits": 2, "color": "58d060", "tint": true, "speed": "gummy_speed", "debris": "drop"},
	"honey": {"name": "Miód", "text": "przykleja piłkę na chwilę", "hits": 1, "color": "e89818", "hold": "honey_time", "debris": "drop"},
	"explosive": {"name": "Bomba", "text": "wybucha i rozbija sąsiadów", "hits": 1, "color": "d82c20", "effect": "explode",
		"radius": "explosive_radius", "debris": "spark", "frames": 2},
	"firework": {"name": "Fajerwerk", "text": "rakieta leci prosto w górę", "hits": 1, "color": "202c70", "effect": "rocket", "debris": "spark"},
	"electric": {"name": "Prąd", "text": "piorun trafia sąsiednie klocki", "hits": 1, "color": "7038c0", "effect": "lightning",
		"radius": "electric_radius", "conducts": true, "debris": "spark", "frames": 3},
	"water": {"name": "Woda", "text": "gasi ogień i przewodzi prąd", "hits": 1, "color": "1c50c0", "through": true, "effect": "splash",
		"radius": "water_radius", "conducts": true, "debris": "drop", "frames": 4},
	"fire": {"name": "Ogień", "text": "podpala drewno i topi lód", "hits": 1, "color": "f07818", "effect": "ignite",
		"radius": "fire_radius", "debris": "spark", "frames": 3},
	"bell": {"name": "Dzwon", "text": "jego dźwięk osłabia klocki", "hits": 2, "color": "b87838", "effect": "ring",
		"radius": "bell_radius", "conducts": true, "debris": "chip"},
	"gold": {"name": "Złoto", "text": "dużo punktów!", "hits": 3, "color": "ffd020", "bonus": "gold_points", "conducts": true, "debris": "coin", "frames": 4},
	"gift": {"name": "Prezent", "text": "zawsze coś z niego wypada", "hits": 1, "color": "d828a0", "drop": "any", "debris": "rag"},
	"rainbow": {"name": "Tęcza", "text": "zawsze daje coś dobrego", "hits": 1, "color": "f4f4fa", "drop": "good", "debris": "confetti", "frames": 6}}

## Names used by older level files.
const ALIASES: Dictionary[String, String] = {"normal": "classic", "solid": "steel"}


static func canonical(id: String) -> String:
	return ALIASES.get(id, id)


## All real materials in display order.
static func all() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(TABLE.keys())
	return ids


static func has(id: String, property: String) -> bool:
	return TABLE[id].has(property)


static func hits(id: String) -> int:
	return TABLE[id].hits


static func is_solid(id: String) -> bool:
	return TABLE[id].has("solid")


static func color_for(id: String, wanted: Color) -> Color:
	return wanted if TABLE[id].has("tint") else Color(TABLE[id].color as String)


## The tuning value behind a property such as "radius", or the fallback.
static func value(id: String, property: String, tuning: Tuning, fallback: float) -> float:
	return tuning.get(TABLE[id][property]) if TABLE[id].has(property) else fallback
