class_name Levels
extends RefCounted
## Otevírá mapy podle jména složky v content/maps/. Mapa bez vlastních úkolů si vystačí s Level.

const FIRST := &"meadow"
const FOLDER := "res://content/maps/%s/map.tres"


## Jméno může být z poškozené uložené hry, cesta jinam ("../") mapa není.
static func exists(id: String) -> bool:
	return id.is_valid_filename() and ResourceLoader.exists(FOLDER % id)


## rocks_seed určuje, kde v téhle hře leží kameny, viz SaveData.rocks_seed, a která strana
## pavučiny padne první.
static func open(id: StringName, chick: Character, rocks_seed: int = 0) -> Level:
	var map := WormRocks.copy_of(load(FOLDER % id) as MapData, rocks_seed)
	match id:
		&"meadow":
			return MeadowLevel.new(map, chick)
		&"web_meadow":
			return WebLevel.new(map, chick, rocks_seed)
		&"wolf_forest":
			return ForestLevel.new(map, chick)
		&"bear_forest":
			return BearLevel.new(map, chick)
		_:
			return Level.new(map, chick)
