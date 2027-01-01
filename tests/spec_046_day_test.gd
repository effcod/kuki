extends GdUnitTestSuite
## Delší den ze zadání docs/specs/046-long-day-and-finger.md a 061-night-without-sleep.md.
## Čísla jsou schválně napsaná doslova.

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


func test_day_is_ten_minutes_long() -> void:
	assert_float(DayClock.DAY_SECONDS).is_equal(600.0)
	for difficulty in DifficultyData.ALL:
		_open(difficulty)
		assert_float(_game.clock.day_seconds).is_equal(600.0)
		var dusk := _seconds_until(_game.clock.is_dusk)
		assert_float(dusk).is_equal_approx(420.0, 0.2)
		var night := dusk + _seconds_until(_game.clock.is_night)
		assert_float(night).is_equal_approx(480.0, 0.2)
		var morning := night + _seconds_until(func() -> bool: return _game.clock.day == 2)
		assert_float(morning).is_equal_approx(600.0, 0.2)


## Tma i lucerna se řídí stejnou částí dne jako šero. Kdo je vzhůru, vidí i svítání.
func test_light_follows_the_longer_day() -> void:
	_open(DifficultyData.EASY)
	var fades := _seconds_until(func() -> bool: return _game.darkness() > 0.0)
	assert_float(fades).is_equal_approx(420.0, 0.3)
	var dark := fades + _seconds_until(func() -> bool: return _game.darkness() >= 1.0)
	assert_float(dark).is_equal_approx(480.0, 0.3)
	var dawn := dark + _seconds_until(func() -> bool: return _game.darkness() < 1.0)
	assert_float(dawn).is_equal_approx(580.0, 0.3)


## Plná energie vydrží přes deset minut chůze, v těžší hře o šestinu míň (zadání 060).
func test_full_energy_lasts_long() -> void:
	var lasts: Dictionary[StringName, float] = {&"easy": 641.0, &"hard": 534.0}
	for difficulty in lasts:
		_open(difficulty)
		_game.clock.day_seconds = 100000.0
		var is_empty := func() -> bool: return _game.chick.energy.value <= 0.0
		assert_float(_seconds_until(is_empty, true)).is_equal_approx(lasts[difficulty], 6.0)


func test_worms_are_the_same_as_in_the_shorter_day() -> void:
	_open(DifficultyData.EASY)
	_game.visit(&"web_meadow")
	var most := 0
	var least := 9
	for _day in 60:
		_game._prepare_morning()
		for worms in _game.worms:
			most = maxi(most, worms)
			least = mini(least, worms)
	assert_int(least).is_equal(1)
	assert_int(most).is_equal(2)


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
	assert_float(noon).is_between(270.0, 278.0)
