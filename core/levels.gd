class_name Levels
extends RefCounted
## Otevírá mapy podle jména složky v content/maps/. Mapa bez vlastních úkolů si vystačí s Level.

const FIRST := &"meadow"
const FOLDER := "res://content/maps/%s/map.tres"


## Jméno může být z poškozené uložené hry, cesta jinam ("../") mapa není.
static func exists(id: String) -> bool:
	return id.is_valid_filename() and ResourceLoader.exists(FOLDER % id)


static func open(id: StringName, chick: Character) -> Level:
	var map: MapData = load(FOLDER % id)
	match id:
		&"meadow":
			return MeadowLevel.new(map, chick)
		&"web_meadow":
			return WebLevel.new(map, chick)
		&"wolf_forest":
			return ForestLevel.new(map, chick)
		&"bear_forest":
			return BearLevel.new(map, chick)
		_:
			return Level.new(map, chick)
