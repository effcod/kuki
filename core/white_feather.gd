class_name WhiteFeather
extends RefCounted
## Bílá pírka (docs/specs/065-white-feathers.md): na mapě je nejvýš jedno, kde, to ví
## MapData.white_feather. Kdo je sebral, pozná se podle skutku, proto se ukládají s ním.
## Kolik má kuřátko za letu mávnutí, je v Leap.feathers.

const FOUND := &"white_feather_found"
const DEED := "white_feather_%s"
## Kuřátko už někdy mávlo. Do té doby hráči napovídá tlačítko.
const FLAPPED := &"flapped"
## Jak blízko kolem pírka kuřátko musí být.
const REACH := 0.9
## Jak vysoko začíná obrázek pírka, které se sebere ze země, a toho, pro které se musí vyletět.
## Kdo letí bez mávnutí, toho druhého se ani hlavou nedotkne, jinak by čekal, že ho dostane.
const STANDS := 0.3
const HANGS := 2.6


static func deed(map: MapData) -> StringName:
	return StringName(DEED % map.id())


static func is_there(map: MapData, chick: Character) -> bool:
	return map.white_feather.is_finite() and not chick.deeds.has(deed(map))


## Kuřátko, které je u pírka dost vysoko, si ho vezme, i když letí.
static func take(map: MapData, chick: Character) -> Array[WorldEvent]:
	var place := map.white_feather
	if not is_there(map, chick) or chick.leap.height < place.z:
		return []
	if chick.position.distance_to(Vector2(place.x, place.y)) > REACH:
		return []
	chick.remember(deed(map))
	chick.leap.feathers += 1
	# Otočí se k hráči, aby mu bylo vidět do obličeje.
	return [WorldEvent.new(FOUND, chick.position, Friend.LOST, chick.position + Vector2.DOWN)]


## Kolik jich kuřátko s těmihle skutky našlo.
static func count(deeds: Array[StringName]) -> int:
	var found := 0
	for done in deeds:
		if done.begins_with(DEED % ""):
			found += 1
	return mini(found, Tuning.WHITE_FEATHERS)
