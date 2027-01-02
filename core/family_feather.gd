class_name FamilyFeather
extends RefCounted
## Mámino rezavohnědé pírko. Jako věc u kuřátka je to Reunion.FEATHER. Poblíž toho z rodiny, koho
## kuřátko ještě nenašlo, ožije, ale směr k němu neukazuje.

## Skutek a událost: kuřátko má mámino pírko.
const FOUND := &"feather_found"
## Kuřátko si na maminku vzpomnělo a teď radostí zpívá.
const SUNG := &"feather_sung"


## Kuřátko ho má odteď u sebe.
static func give(chick: Character) -> void:
	chick.remember(FOUND)
	if not chick.things.has(Reunion.FEATHER):
		chick.things.append(Reunion.FEATHER)


## Jak silně pírko cítí někoho z rodiny, od 0.0 do 1.0 těsně u něj.
static func pull(level: Level, chick: Character) -> float:
	if not chick.things.has(Reunion.FEATHER):
		return 0.0
	var distance := chick.position.distance_to(_seeks(level, chick))
	return clampf(1.0 - distance / Tuning.FAMILY_FEATHER_FROM, 0.0, 1.0)


## Kde na mapě je někdo, koho kuřátko ještě nenašlo. INF znamená, že nikde.
static func _seeks(level: Level, chick: Character) -> Vector2:
	if level is ForestLevel and not chick.deeds.has(Friend.FREE):
		return level.map.places[Friend.HIDEOUT]
	if level is BearLevel and not chick.deeds.has(BearLevel.MOTHER):
		return level.map.places[&"tree"]
	return Vector2.INF
