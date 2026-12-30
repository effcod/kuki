class_name Letter
extends RefCounted
## Zelené pírko ve schránce u domečku. Přijde ráno po závěru hry a je pozvánkou na příště.

## Jméno věci i její ikony mezi věcmi.
const FEATHER := &"feather_green"
const TAKEN := &"green_feather"
const FOUND := &"green_feather_found"
## Bublina s fotografií zmizela, příběh se uzavře obrazovkou ui/end_screen.gd. Jen jednou.
const ENDED := &"story_ended"
## Schránka na mapě. Stejně se jmenuje i její otevření a ikona na tlačítku (H330).
const MAILBOX := &"mailbox"
const REACH := 0.7
## Kdo hru vypnul s pírkem a ještě před koncem příběhu, tomu kuřátko fotografii po načtení ukáže
## znovu. Tolik vteřin předtím nic jiného nedělá, aby se hráč rozkoukal.
const LOOKS_ROUND := 2.0

var at: Vector2 = Vector2.INF
var _chick: Character
var _near: float = 0.0
## Fotografie už se od spuštění hry ukázala.
var _is_shown: bool = false
var _calm: float = 0.0


func _init(map: MapData, chick: Character) -> void:
	_chick = chick
	for obstacle in map.obstacles:
		if obstacle.kind == MAILBOX:
			at = obstacle.position
			_near = obstacle.radius + chick.data.radius + REACH


## Ve schránce něco je.
func is_waiting() -> bool:
	return _chick.deeds.has(Finale.SEEN) and not _chick.deeds.has(TAKEN)


func can_take() -> bool:
	return is_waiting() and _chick.position.distance_to(at) <= _near


func take() -> WorldEvent:
	_chick.remember(TAKEN)
	_chick.things.append(FEATHER)
	_is_shown = true
	return WorldEvent.new(FOUND, _chick.position, 0.0, at)


## Dokud kuřátko fotografii ukazuje nebo dělá cokoli jiného, počká se.
func tick(delta: float) -> Array[WorldEvent]:
	if not _chick.deeds.has(TAKEN) or _chick.deeds.has(ENDED):
		return []
	if _chick.brain.current != null or _chick.leap.is_airborne():
		_calm = 0.0
		return []
	if not _is_shown:
		_calm += delta
		if _calm >= LOOKS_ROUND:
			_show_again()
		return []
	_chick.remember(ENDED)
	return [WorldEvent.new(ENDED, _chick.position)]


## Stejná bublina jako po vyzvednutí. Pírko podruhé nepřiletí, kuřátko ho už má.
func _show_again() -> void:
	_is_shown = true
	_chick.facing = Vector2.DOWN
	_chick.brain.notice(WorldEvent.new(FOUND, _chick.position))
