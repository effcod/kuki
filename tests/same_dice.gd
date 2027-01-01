class_name SameDice
extends RefCounted
## Stejná náhoda pro celou hru. Kdo v core/ hází kostkou, má vlastní RandomNumberGenerator
## a namíchá si ho podle hodin. Tady každý dostane stejné semínko a co si stihl vylosovat dřív,
## vylosuje znovu. Generátory se hledají v celé hře, takže nezáleží na tom, ve které třídě jsou.

const SEED := 4242

var _game: Game
## Kdo už semínko má. Podruhé by ho nedostal, házel by pořád totéž.
var _known: Dictionary[Object, bool] = {}


## Zavolej hned po založení hry, dřív než se v ní něco pohne.
func _init(game: Game) -> void:
	_game = game
	game.travelled.connect(settle)
	settle()


## Nová mapa přibude při prvním příchodu a po ztrátě všech srdíček.
func settle() -> void:
	var levels: Array[Level] = []
	var passed: Dictionary[Object, bool] = {}
	_search(_game, passed, levels)
	for level in levels:
		level.perceive(WorldEvent.new(Level.LEFT, Vector2.ZERO))
		# Kdo ráno na mapě ještě neměl, na toho hra zapomněla. Tady by se to jen zakrylo.
		if not level.worms.is_empty():
			level.start_day()


func _search(object: Object, passed: Dictionary[Object, bool], levels: Array[Level]) -> void:
	if passed.has(object):
		return
	passed[object] = true
	var is_new := not _known.has(object)
	if object is RandomNumberGenerator:
		if is_new:
			(object as RandomNumberGenerator).seed = SEED
			_known[object] = true
		return
	if object is Level and is_new:
		levels.append(object as Level)
		_known[object] = true
	for property in object.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var name: StringName = property["name"]
			_search_in(object.get(name), passed, levels)


## Mapy a jiná data jsou Resource, ty náhodu nemají.
func _search_in(value: Variant, passed: Dictionary[Object, bool], levels: Array[Level]) -> void:
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			_search_in(item, passed, levels)
	elif value is Dictionary:
		var pairs: Dictionary = value
		_search_in(pairs.values(), passed, levels)
	elif value is RefCounted and not value is Resource:
		var object: RefCounted = value
		_search(object, passed, levels)
