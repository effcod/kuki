class_name MotherHome
extends RefCounted
## Máma po závěru hry: bydlí u domečku. Přes den stojí vedle cesty a kvokne na kuřátko,
## které za ní přijde, večer si sedne a spí. Projít skrz ni nejde.

const MOTHER := "res://content/animals/mother/animal.tres"
const PLACE := &"mother"
const PRIORITY := 10
## Na kuřátko, které přijde blízko, kvokne jednou. Znovu, až když odejde a vrátí se.
const GREETS_AT := 2.4
const FORGETS_AT := 3.6
const GREETS_SECONDS := 2.0
## Odkud se za ním dívá.
const SEES := 7.0
const HEARD_TO := 9.0
const FACING := Vector2(-0.6, 0.8)

var character: Character
var _chick: Character
var _at: Vector2
var _obstacle: ObstacleData
var _has_greeted: bool = false


func _init(map: MapData, chick: Character) -> void:
	_chick = chick
	_at = map.places[PLACE]
	character = Character.new(load(MOTHER) as CharacterData, _at)
	_obstacle = ObstacleData.create(PLACE, _at, character.data.radius)


func is_home() -> bool:
	return _chick.deeds.has(Finale.SEEN)


func obstacles() -> Array[ObstacleData]:
	return [_obstacle] if is_home() else []


## Ráno stojí na svém místě a je vzhůru.
func start_day() -> void:
	character.position = _at
	character.facing = FACING
	character.walking = false
	character.brain.stop()


## Běží, i když kuřátko spí. Když si lehlo dřív než máma, usne taky.
func rest(delta: float) -> void:
	character.brain.tick(delta)
	var chicks := _chick.brain.current
	if is_home() and chicks != null and chicks.kind == &"sleep":
		_sleep()


func tick(day_time: float) -> Array[WorldEvent]:
	if not is_home():
		return []
	if day_time >= DayClock.DUSK:
		_sleep()
		return []
	var far := _chick.position.distance_to(_at)
	character.facing = _at.direction_to(_chick.position) if far < SEES else FACING
	if far > FORGETS_AT:
		_has_greeted = false
	if far > GREETS_AT or _has_greeted:
		return []
	_has_greeted = true
	character.brain.start(Intent.new(&"cluck", PRIORITY, GREETS_SECONDS))
	return [WorldEvent.new(&"mother_greeted", _at, HEARD_TO)]


## Co má rozdělané, nejdřív dodělá.
func _sleep() -> void:
	if character.brain.current == null:
		character.brain.start(Intent.new(&"sleep", PRIORITY, INF))
