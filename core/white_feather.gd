class_name WhiteFeather
extends RefCounted
## Bílé pírko (docs/specs/071-one-white-feather.md): kde na mapě leží, ví MapData.white_feather.
## Kdo je sebral, pozná se podle skutku, proto se ukládá s ním. Kolik má kuřátko za letu mávnutí,
## je v Leap.feathers.

const FOUND := &"white_feather_found"
const DEED := "white_feather_%s"
## Kuřátko už někdy mávlo. Do té doby hráči napovídá tlačítko.
const FLAPPED := &"flapped"
## Jak blízko kolem pírka kuřátko musí být.
const REACH := 0.9
## Jak vysoko nad zemí začíná jeho obrázek.
const STANDS := 0.3


static func deed(map: MapData) -> StringName:
	return StringName(DEED % map.id())


static func is_there(map: MapData, chick: Character) -> bool:
	return map.white_feather.is_finite() and not chick.deeds.has(deed(map))


## Kuřátko, které je u pírka, si ho vezme, i když letí.
static func take(map: MapData, chick: Character) -> Array[WorldEvent]:
	if not is_there(map, chick) or chick.position.distance_to(map.white_feather) > REACH:
		return []
	chick.remember(deed(map))
	chick.leap.feathers = count(chick.deeds)
	# Otočí se k hráči, aby mu bylo vidět do obličeje.
	return [WorldEvent.new(FOUND, chick.position, Friend.LOST, chick.position + Vector2.DOWN)]


## Kolik jich kuřátko s těmihle skutky našlo.
static func count(deeds: Array[StringName]) -> int:
	var found := 0
	for done in deeds:
		if done.begins_with(DEED % ""):
			found += 1
	return mini(found, Tuning.WHITE_FEATHERS)
