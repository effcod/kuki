extends GdUnitTestSuite
## Cesta k úlu a výskoky pod ním: jestli to dítě stihne a jestli se nic nezasekne.
## Hraje se za Juli, medvěda má rychlejšího. Co stihne ona, stihne i Maja.

const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)
const HIVE := Vector2(12.2, 6.0)
const TIRED := 0.03
const DUSK := 0.75

var _game: Game
var _level: BearLevel
var _bear: Bear
var _wolf: FreeWolf
var _seen: Array[StringName] = []


func before_test() -> void:
	var juli: ChickData = load("res://content/chicks/red/chick.tres")
	GameFixture.forget_save()
	_game = GameFixture.open(juli)
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.chick.remember(BearLevel.FEATHER)
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_bear = _level.bear
	_wolf = _game.wolf
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _wait_until(happens: Callable, limit: float = 30.0) -> float:
	for i in roundi(limit / TICK):
		if happens.call():
			return i * TICK
		_game.tick(TICK)
	return INF


func _start_again(at: Vector2, energy: float = 1.0, time: float = 0.0) -> void:
	_bear._enter(&"sleeping")
	_bear.settle()
	_wolf._vanish()
	_level.hive.hits = 0
	_game.chick.leap.land()
	_game.chick.brain.stop()
	_game._walk.hop = Vector2.INF
	_game.chick.hearts.refill()
	_game.chick.energy.value = energy
	_game.clock.time = time
	_game._appear_at(at)
	_seen.clear()


func _hold(energy: float = 1.0) -> void:
	_game.whistle()
	for _i in roundi(12.0 / TICK):
		if _bear.phase == &"held":
			return
		_game.chick.energy.value = energy
		_game.tick(TICK)


## Dojde pod úl a skáče, dokud vlk drží. Vrátí, kolik vteřin mu ještě zbylo.
func _knock_the_hive_down(energy: float) -> float:
	var finder := Pathfinder.new(_game.map, 0.4)
	var way := finder.path(_game.chick.position, HIVE, _level.obstacles(), true)
	var left := 0.0
	while _bear.phase == &"held" and _level.hive.is_there():
		# Jakmile úl spadne, vlkovi se čas nastaví znovu.
		left = _wolf._hold.seconds_left
		_game.chick.energy.value = energy
		if _level.hive.is_under(_game.chick):
			_game.jump()
			_game.tick(TICK)
			continue
		if way.size() > 1 and _game.chick.position.distance_to(way[0]) < 0.12:
			way.remove_at(0)
		_game.tick(TICK, _game.chick.position.direction_to(way[0]))
	return 0.0 if _level.hive.is_there() else left


## Od příchodu ke stromu, od klády, od medvěda, z křoví u cesty i z východní strany lesa.
func test_twenty_seconds_are_enough_even_for_a_tired_chick_at_dusk() -> void:
	for at: Vector2 in [
		Vector2(12.6, -3.1),
		Vector2(14.3, -3.1),
		Vector2(5.5, -2.9),
		Vector2(8.0, 0.5),
		Vector2(1.0, 3.0),
		Vector2(-2.5, 2.6),
		Vector2(4.8, -5.3),
		Vector2(5.4, 5.6),
		Vector2(17.4, 2.8),
		Vector2(18.5, -1.6),
	]:
		_start_again(at, TIRED, DUSK)
		_hold(TIRED)
		var left := _knock_the_hive_down(TIRED)
		assert_float(left).override_failure_message("Z %s zbylo %.1f" % [at, left]).is_greater(1.5)
		assert_int(_game.chick.hearts.value).override_failure_message(str(at)).is_equal(3)


## Z úplného kraje to unavené kuřátko nestihne. Zavolá vlka znovu a pokračuje, kde skončilo.
func test_from_the_edge_it_takes_one_more_whistle() -> void:
	_start_again(Vector2(-18.0, 0.3), TIRED, DUSK)
	var whistles := 0
	while _level.hive.is_there() and whistles < 5:
		whistles += 1
		_hold(TIRED)
		_knock_the_hive_down(TIRED)
		_wait_until(func() -> bool: return _bear.phase != &"held", 25.0)
	assert_int(whistles).is_between(2, 3)
	assert_bool(_level.hive.is_there()).is_false()


func test_jump_under_the_hive_is_never_a_flight_and_lands_under_it() -> void:
	for skill: float in [0.0, 1.0]:
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2(0.5, 0.8), Vector2(-0.6, 0.7)]:
			for is_awake: bool in [false, true]:
				_start_again(HIVE + side * 4.0)
				_game.chick.leap.flight_skill = skill
				_game.chick.leap.jump_skill = skill
				if is_awake:
					_bear.hold()
				# Rozběhne se, u úlu by jinak vzlétlo.
				while not _level.hive.is_under(_game.chick):
					_game.tick(TICK, _game.chick.position.direction_to(HIVE))
				_game.tick(TICK, -side)
				assert_bool(_game.will_fly).is_false()
				_game.jump()
				assert_str(String(_game.chick.action())).is_equal("jump")
				for _i in 60:
					if not _game.chick.leap.is_airborne():
						break
					_game.tick(TICK, -side)
				assert_float(_game.chick.position.distance_to(HIVE)).is_less(0.15)
				assert_array(_seen).contains([&"hive_shaken" if is_awake else &"hive_swayed"])
				assert_array(_seen).not_contains([&"took_off"])


func test_jump_elsewhere_is_an_ordinary_one() -> void:
	_start_again(HIVE + Vector2(-2.2, 0.0))
	_game.tick(TICK)
	_game.jump()
	GameFixture.run(_game, 0.5, Vector2.LEFT)
	assert_float(_game.chick.position.x).is_less(HIVE.x - 2.6)
	GameFixture.run(_game, 0.5)
	assert_array(_seen).not_contains([&"hive_swayed", &"hive_shaken"])
	# Když úl spadl, dá se pod dubem skákat a létat jako jinde.
	_level.hive.drop()
	_start_again(HIVE)
	_level.hive.drop()
	_game.tick(TICK)
	assert_bool(_level.hop_to.is_finite()).is_false()
	assert_array(_level.hints).is_empty()


func test_jump_button_pulses_only_under_the_hive_when_the_bear_is_up() -> void:
	_start_again(HIVE)
	_game.tick(TICK)
	assert_array(_level.hints).is_empty()
	_hold()
	_game.tick(TICK)
	assert_array(_level.hints).is_equal([&"jump"])
	_game._appear_at(HIVE + Vector2(-3.0, 0.0))
	_game.tick(TICK)
	assert_array(_level.hints).is_empty()


## Medvěd uteče odkudkoli, třeba i z kouta lesa, a cestou se nikde nezasekne.
func test_bear_finds_the_way_out_from_anywhere() -> void:
	for at: Vector2 in [
		DEN,
		Vector2(-17.0, 1.0),
		Vector2(-9.0, -1.5),
		Vector2(-4.0, 9.0),
		Vector2(9.7, 6.0),
		Vector2(12.5, -2.0),
		Vector2(16.5, 0.0),
		Vector2(20.2, -1.6),
	]:
		_start_again(HIVE)
		_level.hive.hits = 2
		_bear.character.position = Walkable.new(_game.map).nearest_free(
			at, 1.1, _level.trunk.obstacles
		)
		_bear._enter(&"chasing")
		_game.jump()
		var seconds := _wait_until(func() -> bool: return _level.is_bear_gone(), 25.0)
		assert_float(seconds).override_failure_message(str(at)).is_less(16.0)
		assert_int(_seen.count(&"bear_left")).is_equal(1)


func test_night_and_leaving_during_the_escape_finish_it() -> void:
	for is_night: bool in [true, false]:
		before_test()
		_start_again(HIVE)
		_level.hive.hits = 2
		_hold()
		_game.jump()
		_wait_until(func() -> bool: return _seen.has(&"bear_stung"))
		if is_night:
			_game._night.fall_asleep(_game.level, false)
			_wait_until(func() -> bool: return not _game.is_sleeping())
		else:
			_game.visit(&"wolf_forest")
			_game.visit(&"bear_forest")
		GameFixture.run(_game, 1.0)
		assert_bool(_level.is_bear_gone()).is_true()
		assert_array(_level.dangers).is_empty()


## Noc výskoky nechá, po ztrátě všech srdíček začíná level od začátku.
func test_hits_stay_after_the_night_but_not_after_defeat() -> void:
	_start_again(HIVE)
	_level.hive.hits = 2
	_game._night.fall_asleep(_game.level, false)
	_wait_until(func() -> bool: return not _game.is_sleeping())
	assert_int(_level.hive.hits).is_equal(2)
	_game.chick.hearts.value = 1
	_game._hurt(_game.chick.position + Vector2.LEFT, 2.0)
	_wait_until(func() -> bool: return not _game.is_defeated())
	assert_int((_game.level as BearLevel).hive.hits).is_equal(0)
	assert_bool((_game.level as BearLevel).bear.is_lying()).is_true()


## Kdo usne uprostřed výskoku, tomu se ráno úl sám nezahoupe.
func test_jump_interrupted_by_the_night_is_forgotten() -> void:
	_start_again(HIVE)
	_game.tick(TICK)
	_game.jump()
	_game._night.fall_asleep(_game.level, false)
	_wait_until(func() -> bool: return not _game.is_sleeping())
	GameFixture.run(_game, 2.0)
	assert_array(_seen).not_contains([&"hive_swayed", &"hive_shaken"])


func test_wolf_stays_and_cheers_when_the_bees_fly_out() -> void:
	_start_again(HIVE)
	_level.hive.hits = 2
	_hold()
	GameFixture.run(_game, 15.0)
	_game.jump()
	_wait_until(func() -> bool: return _seen.has(&"hive_fell"))
	GameFixture.run(_game, 0.2)
	assert_str(String(_wolf.phase)).is_equal("staying")
	assert_str(String(_wolf.character.action())).is_equal("cheer")
	assert_str(String(_wolf.character.wish)).is_empty()
	# Počká, až bude medvěd pryč. Potom jde ke kládě, viz 023.
	_wait_until(func() -> bool: return _wolf.phase != &"staying")
	assert_bool(_level.is_bear_gone()).is_true()
	assert_str(String(_wolf.phase)).is_equal("hauling")


## 021: medvěd je zahnaný a vlk tu není. Píšťalka ho přivede, nic ho už nezdrží.
func test_wolf_can_be_called_when_the_bear_is_gone() -> void:
	_start_again(HIVE)
	_bear.leave()
	_level.hive.drop()
	_game.tick(TICK)
	assert_array(_level.hints).is_equal([&"whistle"])
	assert_str(String(_game.chick.wish)).is_empty()
	_game.whistle()
	assert_float(_wait_until(func() -> bool: return _seen.has(&"log_gripped"))).is_less(5.0)
	_game.tick(TICK)
	assert_array(_level.hints).is_empty()
	assert_array(_seen).not_contains([&"bear_woke", &"bear_held"])


func test_whistle_is_not_offered_when_the_log_is_away() -> void:
	_start_again(HIVE)
	_bear.leave()
	_level.hive.drop()
	# Kde už kláda není, tam píšťalka není potřeba.
	_wolf._vanish()
	_level.trunk.remove()
	_game.tick(TICK)
	_game.tick(TICK)
	assert_array(_level.hints).is_empty()
