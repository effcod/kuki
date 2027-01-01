extends GdUnitTestSuite
## Delší den ze zadání docs/specs/046-long-day-and-finger.md. Čísla jsou schválně napsaná doslova.

const TICK := GameFixture.TICK
const MEADOW := Vector2(-4, 1.2)

var _game: Game


func after() -> void:
	GameFixture.forget_everything()


func _open(difficulty: StringName) -> void:
	GameFixture.forget_save()
	_game = Game.new(GameFixture.chick(), SaveFile.new(GameFixture.save_path()), difficulty)
	_game.chick.position = MEADOW


## Kolik vteřin hry uplyne, než začne platit is_done.
func _seconds_until(is_done: Callable, walks: bool = false) -> float:
	var passed := 0.0
	while not is_done.call() and passed < 1000.0:
		# Sem a tam, ať kuřátko nikam nedojde.
		var way := Vector2.RIGHT if fmod(passed, 4.0) < 2.0 else Vector2.LEFT
		_game.tick(TICK, way if walks else Vector2.ZERO)
		passed += TICK
	return passed


func test_day_is_six_minutes_long() -> void:
	assert_float(DayClock.DAY_SECONDS).is_equal(360.0)
	for difficulty in DifficultyData.ALL:
		_open(difficulty)
		assert_float(_game.clock.day_seconds).is_equal(360.0)
		var dusk := _seconds_until(_game.clock.is_dusk)
		assert_float(dusk).is_equal_approx(252.0, 0.2)
		var night := dusk + _seconds_until(_game.is_sleeping)
		assert_float(night).is_equal_approx(309.6, 0.2)


## Tma i lucerna se řídí stejnou částí dne jako šero, začne tedy 29 vteřin před ním.
func test_light_follows_the_longer_day() -> void:
	_open(DifficultyData.EASY)
	var fades := _seconds_until(func() -> bool: return _game.darkness() > 0.0)
	assert_float(fades).is_equal_approx(223.2, 0.2)


func test_walking_tires_a_third_less() -> void:
	var lasts: Dictionary[StringName, float] = {&"easy": 214.0, &"hard": 178.0}
	for difficulty in lasts:
		_open(difficulty)
		var walked := _seconds_until(_game.is_sleeping, true)
		assert_float(_game.chick.energy.value).is_equal(0.0)
		assert_float(walked).is_equal_approx(lasts[difficulty], 2.0)


## Dřív unavila vteřina chůze o 0,7 %, v těžší hře o pětinu víc.
func test_both_difficulties_are_a_third_cheaper_than_before() -> void:
	var before: Dictionary[StringName, float] = {&"easy": 0.007, &"hard": 0.0084}
	for difficulty in before:
		for chick: StringName in [&"red", &"rainbow"]:
			var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
			var cost := data.energy_per_walking_second
			cost *= DifficultyData.open(difficulty).walking_cost
			assert_float(cost / before[difficulty]).is_equal_approx(2.0 / 3.0, 0.001)


func test_worms_are_the_same_as_in_the_shorter_day() -> void:
	_open(DifficultyData.EASY)
	var most := 0
	var least := 9
	for _day in 60:
		_game._prepare_morning()
		for worms in _game.worms:
			most = maxi(most, worms)
			least = mini(least, worms)
	assert_int(least).is_equal(1)
	assert_int(most).is_equal(2)
	assert_float(ChickActions.WORM_ENERGY).is_equal(0.33)


func test_squirrel_drinks_at_noon_of_the_longer_day() -> void:
	_open(DifficultyData.EASY)
	_game.chick.position = Vector2(12, 0)
	_game.meadow.water.cups = 3
	_game.meadow.errands.start_day()
	var drinks: Array[bool] = [false]
	_game.happened.connect(
		func(event: WorldEvent) -> void: drinks[0] = drinks[0] or event.kind == &"squirrel_drinks"
	)
	var noon := _seconds_until(func() -> bool: return drinks[0])
	assert_float(noon).is_between(162.0, 170.0)
