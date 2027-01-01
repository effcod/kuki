extends GdUnitTestSuite
## Noc bez povinného spánku, docs/specs/061-night-without-sleep.md. Že se dá probdít celý příběh,
## zkouší spec_061_awake_test.gd.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const MEADOW := Vector2(-4, 1.2)
const PET_ENERGY := 0.05

var _game: Game
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName = &"red", map: StringName = &"meadow") -> void:
	GameFixture.forget_save()
	_load(id)
	if map != &"meadow":
		_game.visit(map)


func _load(id: StringName) -> void:
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	GameFixture.run(_game, seconds, wanted)


## Kousek před ránem. Kuřátko má dost energie, aby neusnulo.
func _wait_before_dawn(energy: float = 0.5) -> void:
	_game.clock.time = 1.0 - 1.0 / DayClock.DAY_SECONDS
	_game.chick.energy.value = energy


func _pet() -> float:
	var before := _game.chick.energy.value
	_game.pet()
	_run(3.0)
	return _game.chick.energy.value - before


# --- kdy kuřátko usne


func test_rested_chick_stands_the_whole_night_and_the_day_comes_by_itself() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.position = MEADOW
		_game.clock.time = DayClock.DUSK
		_game.chick.energy.value = 0.21
		for _i in roundi((Tuning.DUSK_SECONDS + Tuning.NIGHT_SECONDS + 1.0) / TICK):
			_game.tick(TICK)
			assert_bool(_game.is_sleeping()).is_false()
		assert_int(_game.clock.day).is_equal(2)
		assert_float(_game.clock.time).is_less(0.01)


func test_tired_chick_falls_asleep_only_after_it_stands_for_a_while() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.position = MEADOW
		_game.clock.time = DayClock.NIGHT
		_game.chick.energy.value = 0.19
		_run(1.0, Vector2.RIGHT)
		_run(Night.DOZES_AFTER - 0.2)
		assert_bool(_game.is_sleeping()).is_false()
		_run(0.3, Vector2.LEFT)
		_run(Night.DOZES_AFTER - 0.2)
		assert_bool(_game.is_sleeping()).is_false()
		_run(0.4)
		assert_bool(_game.is_sleeping()).is_true()


func test_nobody_falls_asleep_on_the_way() -> void:
	_open()
	_game.chick.position = Vector2(-6, 1.2)
	_game.clock.time = DayClock.NIGHT
	_game.chick.energy.value = 0.05
	for i in roundi(8.0 / TICK):
		_game.tick(TICK, Vector2.RIGHT if (i / 60) % 2 == 0 else Vector2.LEFT)
		assert_bool(_game.is_sleeping()).is_false()


func test_digging_is_finished_before_the_sleep() -> void:
	_open()
	_game.chick.position = FoodFixture.tuft(_game)
	_game.clock.time = DayClock.NIGHT
	_game.chick.energy.value = 0.1
	_run(Night.DOZES_AFTER - 0.2)
	_game.act()
	_run(0.3)
	assert_bool(_game.is_sleeping()).is_false()
	while _game.chick.brain.is_holding():
		assert_bool(_game.is_sleeping()).is_false()
		_game.tick(TICK)
	assert_array(_seen).contains([&"worm_found"])


## Ve dne ani za šera samo neusne, ani úplně bez energie.
func test_empty_chick_stays_awake_until_the_night() -> void:
	for time: float in [0.3, DayClock.DUSK]:
		_open()
		_game.chick.position = MEADOW
		_game.clock.time = time
		_game.chick.energy.value = 0.0
		for _i in roundi(20.0 / TICK):
			_game.tick(TICK)
			assert_bool(_game.is_sleeping()).is_false()


func test_sleep_is_offered_at_any_time() -> void:
	for time: float in [0.3, DayClock.DUSK, DayClock.NIGHT]:
		_open()
		GameFixture.go_out(_game)
		_game.clock.time = time
		_game.chick.energy.value = 1.0
		GameFixture.stand_by_nest(_game)
		assert_str(String(_game.context())).is_equal("sleep")
		_game.act()
		_run(0.2)
		assert_bool(_game.is_sleeping()).is_true()
		_run(Game.SLEEP_SECONDS + 0.5)
		assert_int(_game.clock.day).is_equal(2)


# --- svítání bez spánku


func test_dawn_brings_back_worms_and_petting_but_no_energy() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.position = MEADOW
		_wait_before_dawn(0.5)
		for _i in 4:
			_game.chick.energy.value = 0.5
			_game.pet()
			_run(0.1)
			while _game.chick.brain.is_holding():
				_run(0.1)
			_game.clock.time = 0.99
		FoodFixture.eat_everything(_game)
		assert_float(_pet()).is_equal_approx(0.0, 0.0001)
		_wait_before_dawn(0.5)
		_run(1.2)
		assert_int(_game.clock.day).is_equal(2)
		assert_float(_game.chick.energy.value).is_equal_approx(0.5, 0.0001)
		for spot in _game.level.food.spots:
			assert_bool(spot.is_eaten).is_false()
		for added: float in [PET_ENERGY, PET_ENERGY, PET_ENERGY, 0.0]:
			_game.chick.energy.value = 0.5
			assert_float(_pet()).is_equal_approx(added, 0.0001)


## Žížalky se obnoví i na mapě, na které kuřátko zrovna není.
func test_dawn_refills_every_map() -> void:
	_open()
	_game.visit(&"web_meadow")
	FoodFixture.eat_everything(_game)
	_game.visit(&"meadow")
	_wait_before_dawn()
	_run(1.2)
	_game.visit(&"web_meadow")
	for count in _game.worms:
		assert_int(count).is_greater_equal(1)
	for spot in _game.level.food.spots:
		assert_bool(spot.is_eaten).is_false()


func test_rainbow_worm_ends_at_dawn() -> void:
	_open()
	_game.chick.position = MEADOW
	_wait_before_dawn(1.0)
	_game.chick.energy.is_rainbow = true
	_run(1.2)
	assert_bool(_game.chick.energy.is_rainbow).is_false()
	assert_float(_game.chick.energy.value).is_equal(1.0)


func test_squirrel_drinks_again_after_a_night_awake() -> void:
	_open()
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.errands.is_thirsty = false
	_game.chick.position = _game.map.bowl + Vector2(0, 1.5)
	_wait_before_dawn()
	_run(0.5)
	assert_bool(_game.meadow.errands.trip.is_away()).is_false()
	_run(1.0)
	assert_str(String(_game.meadow.errands.trip.kind)).is_equal("drink")
	_run(10.0)
	assert_array(_seen).contains([&"squirrel_drinks"])


## Komu svítá před očima, tomu zvířata neposkočí: veverka na cestě ani medvěd na honu.
func test_animals_stay_where_they_are_at_dawn() -> void:
	_open()
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.errands.is_thirsty = true
	_game.chick.position = _game.map.bowl + Vector2(0, 1.5)
	_game.clock.time = 1.0 - 2.5 / DayClock.DAY_SECONDS
	_game.chick.energy.value = 0.5
	_run(2.4)
	assert_bool(_game.meadow.errands.trip.is_away()).is_true()
	_check_nobody_jumps(func() -> Vector2: return _game.meadow.squirrel.position)
	_open(&"red", &"bear_forest")
	var bear := (_game.level as BearLevel).bear
	bear.character.position += Vector2(-3, 1)
	bear._enter(&"returning")
	_wait_before_dawn()
	_run(0.9)
	_check_nobody_jumps(func() -> Vector2: return bear.character.position)


func _check_nobody_jumps(where: Callable) -> void:
	var day := _game.clock.day
	var was: Vector2 = where.call()
	for _i in roundi(0.5 / TICK):
		_game.tick(TICK)
		var now: Vector2 = where.call()
		assert_float(now.distance_to(was)).is_less(0.35)
		was = now
	assert_int(_game.clock.day).is_equal(day + 1)


## Ukládá se po spánku doma, ne proto, že vyšlo slunce (H23).
func test_dawn_does_not_save() -> void:
	_open()
	_game.chick.position = MEADOW
	_wait_before_dawn()
	var before := _saved()
	_run(1.2)
	assert_int(_game.clock.day).is_equal(2)
	assert_str(_saved()).is_equal(before)


func _saved() -> String:
	var path := GameFixture.save_path()
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


# --- hra z verze 0.2.0


## Denní dobu hra neukládá. I kdo ji zavřel v noci a unavený, začíná ráno a hned neusne.
func test_game_saved_at_night_in_the_last_version_starts_in_the_morning() -> void:
	for id in CHICKS:
		for file: String in ["1_start", "2_level_2", "3_after_trap", "4_before_finale"]:
			GameFixture.forget_save()
			var text := FileAccess.get_file_as_string("res://tests/saves/0.1.2/%s.json" % file)
			var old: Dictionary = JSON.parse_string(text)
			var day: float = old["day"]
			old["version"] = 12
			old["energy"] = 0.05
			var saved := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
			saved.store_string(JSON.stringify(old))
			saved.close()
			_load(id)
			assert_bool(_game.is_new).is_false()
			assert_float(_game.clock.time).is_equal(0.0)
			assert_float(_game.clock.day_seconds).is_equal(DayClock.DAY_SECONDS)
			assert_int(_game.clock.day).is_equal(roundi(day))
			assert_float(_game.darkness()).is_equal(0.0)
			_run(10.0)
			assert_bool(_game.is_sleeping()).is_false()
			assert_float(_game.chick.energy.value).is_less(0.06)
