class_name HeadDunk
extends RefCounted
## Chytání ryb hlavou: kuřátko se ze břehu nakloní nad vodu, potopí hlavu a zkusí štěstí. Komu
## ryba patří, ví mapa, viz Level.finish(). Prut a splávek jsou jinde, viz Fishing.

const KIND := &"dunk"
const SECONDS := 0.9
## Jak daleko od kraje vody smí kuřátko být, měřeno od jeho těla.
const REACH := 0.35
## Kde se hlava potopí: kolik metrů za krajem vody.
const INTO_WATER := 0.5
const DUNKED := &"head_dunked"
const MISSED := &"fish_slipped"
const EATEN := &"fish_eaten"

## Náhoda od 0.0 do 1.0, podle které kuřátko rybu chytí. Má vlastní kostku, ať se kvůli ní
## nezmění jiná náhoda na mapě. Testy si nastaví svou.
var luck: Callable
var _chick: Character
var _random := RandomNumberGenerator.new()


func _init(chick: Character) -> void:
	_chick = chick
	_random.randomize()
	luck = _random.randf


## Stojí kuřátko na břehu tak, že hlavou na vodu dosáhne, a je mu ryba k něčemu?
func is_by_water(level: Level) -> bool:
	if not _chick.carrying.is_empty() or _chick.things.has(&"fish") or not level.allows_dunk:
		return false
	var radius := _chick.data.radius
	var is_near := level.map.water_distance(_chick.position) - radius <= REACH
	return is_near and level.map.is_dry(_chick.position, radius)


## Otočí se k vodě a potopí hlavu.
func start(level: Level) -> WorldEvent:
	var spot := _spot(level.map)
	_chick.look_at(spot)
	_chick.brain.start(Intent.new(KIND, Level.ACT_PRIORITY, SECONDS))
	return WorldEvent.new(DUNKED, _chick.position, 0.0, spot)


## Vynoří se. Vrátí, co se stalo: bez ryby, s rybou pro někoho, nebo s rybou v bříšku.
func finish(level: Level) -> Array[WorldEvent]:
	_chick.energy.spend(Tuning.DUNK_ENERGY)
	var spot := _spot(level.map)
	var chance: float = luck.call()
	if chance >= Tuning.DUNK_FISH_CHANCE:
		return [WorldEvent.new(MISSED, _chick.position, 0.0, spot)]
	# Když mapa o chycené rybě něco řekne, kuřátko ji nese tomu, kdo ji potřebuje víc.
	var kept := level.finish(KIND)
	if not kept.is_empty():
		kept[0].position = spot
		return kept
	_chick.energy.gain(Tuning.FISH_ENERGY)
	return [WorldEvent.new(EATEN, _chick.position, 0.0, spot)]


## Místo na hladině kousek za nejbližším břehem.
func _spot(map: MapData) -> Vector2:
	var nearest: ObstacleData = null
	var best := INF
	for thing in map.obstacles:
		var gap := _chick.position.distance_to(thing.position) - thing.radius
		if thing.kind == MapData.WATER and gap < best:
			nearest = thing
			best = gap
	return _chick.position.move_toward(nearest.position, best + INTO_WATER)
