class_name SpiderSuite
extends GdUnitTestSuite
## Společná příprava sad spec_030_spider_*: pavouk v pelíšku a kuřátko před ním.

const TICK := GameFixture.TICK
const JULI := &"red"
const DEN := Vector2(8, -5)
const AWAY := Vector2(-2.0, 0.3)
const SPIDER_RADIUS := 0.85
const SAFE := 3.7

var _game: Game
var _level: WebLevel
var _spider: Character
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	GameFixture.forget_save()
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.key_given = true
	_level.nest_shown = true
	_spider = _level.spider
	_level.repair.settle()
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_put(AWAY)


func _put(at: Vector2) -> void:
	_game.chick.brain.stop()
	_game.chick.position = at
	_game.tick(TICK)


## Čeká nejvýš deset vteřin, ať test bez kousnutí zčervená a nezasekne se.
func _wait_for_the_bite() -> void:
	for _i in roundi(10.0 / TICK):
		if _seen.has(&"spider_bit"):
			return
		_game.tick(TICK)
	fail("Pavouk nekousl.")


func _around(distance: float, ways: int = 16) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i in ways:
		var place := DEN + Vector2.from_angle(TAU * i / ways) * distance
		if Walkable.new(_game.map).is_free(place, 0.4, _level.obstacles()):
			places.append(place)
	return places


## Měsíček nad ním by vypadal jako výzva ke spaní (H249).
func _check_sleeping_without_a_bubble() -> void:
	assert_str(String(_level.den.phase)).is_equal("sleeping")
	assert_array([&"sleep", &"laze"]).contains([_spider.action()])
	assert_str(String(_spider.icon())).is_empty()
