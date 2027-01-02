class_name ScatteredRocksSuite
extends GdUnitTestSuite
## Společná příprava sad scattered_rocks_*: kameny v levelech 2 až 4.

const MAPS: Array[StringName] = [&"web_meadow", &"wolf_forest", &"bear_forest"]
const JULI := &"red"
const MAJA := &"rainbow"
const RADIUS := 0.4

var _game: Game


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	Game.rocks_dice = func() -> int: return GameFixture.ROCKS_SEED


func after() -> void:
	Main.chosen = JULI
	GameFixture.forget_save()


func _open(id: StringName, map: StringName, number: int = 1) -> WormRocks:
	Game.rocks_dice = func() -> int: return number
	return _load(id, map)


func _load(id: StringName, map: StringName) -> WormRocks:
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as ChickData)
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.visit(map)
	var web := _game.level as WebLevel
	if web:
		# Kdo pustil vlka z pasti, má klíč od myšky dávno u sebe a ta už nikoho nevede.
		web.nest_shown = true
		web.key_given = true
		web.life.lose()
		# Pavouk by se spustil za náhodných 20 až 60 vteřin. Kuřátko se za ním otočí a druhé si pak
		# po právu stoupne jinam.
		web.repair.settle()
	_rocks().luck = func() -> float: return 0.0
	return _rocks()


func _rocks() -> WormRocks:
	return _game.level.rocks


func _stand_by(index: int) -> void:
	var rock := _rocks().rocks[index]
	for i in 24:
		_game.chick.position = rock.position
		_game.chick.position += Vector2.from_angle(TAU * i / 24.0) * (rock.radius + 0.5)
		if _rocks().rock_here() == index and _game.context() == &"push":
			return
	fail("Ke kameni %d se nedá postavit." % index)


func _roll(index: int) -> void:
	_stand_by(index)
	for _i in WormRocks.needed(_rocks().rocks[index]):
		assert_str(String(_game.context())).is_equal("push")
		_game.act()
		GameFixture.run(_game, Level.PUSH_SECONDS + 1.7)
	assert_bool(_rocks().is_rolled(index)).is_true()


func _eat(index: int) -> void:
	_game.chick.position = _rocks().rocks[index].worm + Vector2(0, 0.3)
	assert_str(String(_game.context())).is_equal("dig")
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 1.5)
