extends GdUnitTestSuite
## Společná příprava sad spec_017_*: vlk je volný a kuřátko je tam, kde ho test potřebuje.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const BED := Vector2(-10.2, 0.3)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _start(id: StringName) -> void:
	GameFixture.forget_save()
	_load(id)


func _load(id: StringName) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()))
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


## Vlk je volný, kuřátko má píšťalku a stojí na začátku mapy.
func _be_friends(id: StringName, map: StringName = &"meadow") -> void:
	_start(id)
	_game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open", &"wolf_free"]
	_game.chick.things = [&"whistle"]
	_game.visit(map)


## Přenese kuřátko i jeho kamaráda. Vlk o tom neví, dělá dál svoje.
func _stand(place: Vector2) -> void:
	_game.chick.position = place
	_game.chick.brain.stop()
	_game.chick.energy.value = 1.0
	_game.friend.arrive()


func _wolf() -> FreeWolf:
	return _game.wolf


func _action() -> String:
	return String(_wolf().character.action())


func _has_bed() -> bool:
	return _game.meadow.obstacles().any(
		func(obstacle: ObstacleData) -> bool: return obstacle.kind == &"wolf_bed"
	)


func _is_asleep() -> bool:
	return _wolf().phase == &"sleeping" and _action() == "sleep"


func _sees_bed() -> bool:
	return Sight.shows(_game.map, _game.chick.position, BED)


## Za kolik vteřin se to stane, -1.0, když se to nestane.
func _wait_until(happens: Callable, seconds: float, way: Vector2 = Vector2.ZERO) -> float:
	for i in roundi(seconds / GameFixture.TICK) + 1:
		if happens.call():
			return i * GameFixture.TICK
		_game.tick(GameFixture.TICK, way)
	return -1.0


func _wait_for(event: StringName, seconds: float = 5.0) -> float:
	return _wait_until(func() -> bool: return _seen.has(event), seconds)


func _wolf_is_away() -> bool:
	return _wolf().phase == &"away"


## Vlkovi u kuřátka dojde čas a rozběhne se domů.
func _send_home() -> void:
	_wolf().stays_left = 0.0
	var leaves := func() -> bool: return _wolf().phase == &"leaving"
	assert_float(_wait_until(leaves, 2.0)).is_greater_equal(0.0)


## Zapíská a řekne, odkud vlk vyrazil.
func _call_wolf() -> Vector2:
	_seen.clear()
	_game.whistle()
	return _wolf().character.position


## Volná místa na louce po dvou metrech.
func _places() -> Array[Vector2]:
	var walkable := Walkable.new(_game.map)
	var places: Array[Vector2] = []
	for x in range(-14, 15, 2):
		for y in range(-10, 11, 2):
			var is_in_gate := Vector2(x, y).distance_to(_game.map.gates[0].place) < 1.0
			if walkable.is_free(Vector2(x, y), 0.4, _game.level.obstacles()) and not is_in_gate:
				places.append(Vector2(x, y))
	return places
