extends GdUnitTestSuite
## Krmení vlka: poslední tři řádky tabulky ze zadání docs/specs/015-rod-and-fish.md.

const WOLF := Vector2(3.2, -1.5)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
	_watch(GameFixture.load_game())
	_game.visit(&"wolf_forest")


func after() -> void:
	GameFixture.forget_save()


func _watch(game: Game) -> void:
	_game = game
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _forest() -> ForestLevel:
	return _game.level as ForestLevel


func _wolf() -> Character:
	return _forest().wolf.character


func _things() -> Array[StringName]:
	return _game.chick.things


## Postaví kuřátko tak daleko od vlka, ve směru way od něj.
func _stand(distance: float, way: Vector2 = Vector2.LEFT) -> void:
	_game.chick.position = WOLF + way.normalized() * distance


func _wait_for(event: StringName, seconds: float) -> bool:
	for _i in roundi(seconds / GameFixture.TICK):
		if _seen.has(event):
			return true
		_game.tick(GameFixture.TICK)
	return _seen.has(event)


func _feed() -> void:
	_things().append_array([&"rod", &"fish"])
	_stand(4.4)
	_game.act()
	assert_bool(_wait_for(&"wolf_calmed", 5.0)).is_true()


func test_fish_is_offered_and_thrown_from_four_and_a_half_meters() -> void:
	_stand(4.4)
	assert_str(String(_game.context())).is_empty()
	_things().append_array([&"rod", &"fish"])
	assert_str(String(_game.context())).is_equal("fish")
	_stand(4.6)
	assert_str(String(_game.context())).is_empty()
	_stand(4.499)
	_game.act()
	assert_str(String(_game.chick.action())).is_equal("throw")
	assert_array(_things()).contains([&"fish"])
	assert_bool(_wait_for(&"fish_thrown", 0.6)).is_true()
	# Prut už není na co, zmizí s rybou.
	assert_array(_things()).contains_exactly([&"sickle"])
	assert_str(String(_wolf().carrying)).is_empty()
	assert_bool(_wait_for(&"wolf_eats", 0.8)).is_true()
	assert_str(String(_wolf().action())).is_equal("eat")
	assert_str(String(_wolf().carrying)).is_equal("fish")
	assert_bool(_wait_for(&"wolf_calmed", 3.0)).is_true()
	assert_str(String(_wolf().carrying)).is_empty()
	assert_str(String(_game.context())).is_empty()


func test_fed_wolf_is_calm_for_good_and_wants_the_key() -> void:
	_things().append(&"key")
	_feed()
	for _i in 2:
		_stand(1.7)
		for _step in 100:
			_game.tick(GameFixture.TICK)
			assert_str(String(_wolf().action())).is_equal("calm")
			assert_str(String(_wolf().icon())).is_equal("key")
		assert_array(_seen).not_contains([&"wolf_growled", &"bitten"])
		_game._save()
		_watch(GameFixture.load_game())


func test_without_the_key_the_wolf_shows_the_key_and_the_mouse_in_turns() -> void:
	_feed()
	var shown: Array[StringName] = []
	for _i in roundi(8.0 / GameFixture.TICK):
		_game.tick(GameFixture.TICK)
		if shown.is_empty() or shown[-1] != _wolf().icon():
			shown.append(_wolf().icon())
	assert_array(shown.slice(0, 4)).is_equal([&"key", &"mouse", &"key", &"mouse"])
	_things().append(&"key")
	_game.tick(GameFixture.TICK)
	assert_str(String(_wolf().icon())).is_equal("key")
