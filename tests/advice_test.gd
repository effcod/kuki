extends GdUnitTestSuite
## Kdy rada přijde, kdy ne a že nikomu nepřekáží (docs/specs/045-advice.md). Že přijde u každého
## kroku příběhu a na správné místo, zkouší advice_story_test.gd.

const TICK := GameFixture.TICK
const LONGEST_WAIT := 35.0
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const ADVICE: Array[StringName] = [Advice.SHOWN, Advice.THROWN]

var _game: Game
var _heard: Array[WorldEvent] = []


func before_test() -> void:
	_open()


func after() -> void:
	GameFixture.forget_save()


func _open(chick: StringName = &"red") -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	# Ať stání nepřeruší večer.
	_game.clock.day_seconds = 1000000.0
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event))
	GameFixture.go_out(_game)


func _advice() -> Array[WorldEvent]:
	return _heard.filter(func(event: WorldEvent) -> bool: return event.kind in ADVICE)


## Čeká na radu a vrátí, za kolik vteřin přišla. Kdo má chodit, dostane směr z way.
func _wait(patience: float = LONGEST_WAIT, way: Callable = Callable()) -> float:
	var before := _advice().size()
	for i in roundi(patience / TICK):
		var wanted: Vector2 = way.call(i) if way.is_valid() else Vector2.ZERO
		_game.chick.energy.value = Energy.FULL
		_game.tick(TICK, wanted)
		if _advice().size() > before:
			return (i + 1) * TICK
	return INF


func _visit(map: StringName) -> void:
	BearLevel.prepare(_game.chick)
	_game.chick.deeds.append(FreeWolf.CALLED)
	_game.visit(map)


func _bear() -> Bear:
	return (_game.level as BearLevel).bear


# --- kdy přijde


func test_standing_player_gets_advice_after_thirty_seconds_in_both_games() -> void:
	for chick in CHICKS:
		_open(chick)
		assert_float(_wait()).is_between(29.0, LONGEST_WAIT)
	for name in DifficultyData.ALL:
		assert_float(DifficultyData.open(name).advice_after).is_less_equal(33.0)


func test_wandering_or_jumping_player_gets_advice_too() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var ways: Array[Vector2] = [Vector2.ZERO]
	for _i in 40:
		ways.append(Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.5, 1.0))
	var wander := func(tick: int) -> Vector2: return ways[ceili(tick / 45.0)]
	for chick in CHICKS:
		_open(chick)
		assert_float(_wait(LONGEST_WAIT, wander)).is_less_equal(LONGEST_WAIT)
		_open(chick)
		var hop := func(tick: int) -> Vector2:
			if tick % 40 == 0:
				_game.jump()
			return Vector2.ZERO
		assert_float(_wait(LONGEST_WAIT, hop)).is_less_equal(LONGEST_WAIT)


func test_advice_repeats_only_after_another_thirty_seconds() -> void:
	_wait()
	for _i in 3:
		assert_float(_wait()).is_between(30.0, LONGEST_WAIT)


func test_every_step_of_the_story_starts_the_waiting_again() -> void:
	GameFixture.run(_game, 25.0)
	_game.meadow.water.cups = WaterQuest.NEEDED
	assert_float(_wait()).is_between(29.0, LONGEST_WAIT)
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	GameFixture.run(_game, 1.0)
	assert_object(_game.advice.step).is_null()


# --- kdo a jak radí


func test_squirrel_throws_even_when_the_chick_is_far_away() -> void:
	assert_float(_game.chick.position.distance_to(_game.map.tree)).is_greater(8.0)
	_wait()
	assert_str(String(_advice()[0].kind)).is_equal("acorn_led")
	assert_str(String(_game.meadow.squirrel.action())).is_equal("point")
	assert_bool(_game.chick.is_showing()).is_true()
	assert_str(String(_game.chick.icon())).is_equal("drink")


func test_chick_shows_the_way_itself_when_the_squirrel_is_busy() -> void:
	GameFixture.run(_game, 28.0)
	_game.meadow.squirrel.brain.start(Intent.new(&"store", 99, 60.0))
	_wait(7.0)
	assert_str(String(_advice()[0].kind)).is_equal("way_shown")
	assert_bool(_game.chick.is_showing()).is_true()


func test_chick_looks_along_the_way_in_other_levels() -> void:
	_visit(&"bear_forest")
	assert_float(_wait()).is_less_equal(LONGEST_WAIT)
	assert_str(String(_advice()[0].kind)).is_equal("way_shown")
	var to_log := _game.chick.position.direction_to(_game.map.places[&"log"])
	assert_float(_game.chick.facing.dot(to_log)).is_greater(0.7)


## Jen hodně hladové kuřátko vede rada k jídlu. Bublina a stopy ukazují vždycky totéž.
func test_only_a_hungry_chick_is_led_to_food() -> void:
	var shown: Dictionary[float, String] = {0.2: "push", 0.05: "worm"}
	for energy in shown:
		_open()
		_visit(&"bear_forest")
		GameFixture.run(_game, 28.0)
		for _i in roundi(7.0 / TICK):
			_game.chick.energy.value = energy
			_game.tick(TICK)
			if _game.chick.is_showing():
				break
		assert_bool(_game.chick.is_showing()).is_true()
		assert_str(String(_game.chick.icon())).is_equal(shown[energy])
		assert_str(String(_game.advice.step.icon)).is_equal(shown[energy])
		var place := _game.map.places[&"log"] + FallenLog.SHOWN_AT
		if energy < 0.1:
			place = NextStep.food(_game.level, _game.chick).place
			assert_str(String(_game.advice.step.action)).is_equal("dig_grass")
		assert_vector(_game.advice.step.place).is_equal(place)


# --- nebere ovládání a nic nerozbije


## Kdo při radě vykročí, ujde za vteřinu stejně jako ten, komu nikdo neradil.
func test_walking_stops_the_advice_at_once() -> void:
	var way := Vector2(0, 1)
	GameFixture.run(_game, 2.0)
	var start := _game.chick.position
	GameFixture.run(_game, 1.0, way)
	var usual := start.distance_to(_game.chick.position)
	_open()
	_wait()
	start = _game.chick.position
	_game.tick(TICK, way)
	_game.tick(TICK, way)
	assert_bool(_game.chick.is_showing()).is_false()
	GameFixture.run(_game, 1.0 - 2.0 * TICK, way)
	assert_float(start.distance_to(_game.chick.position)).is_equal_approx(usual, 0.02)


func test_buttons_work_during_the_advice() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.chick.position = _game.map.stone + Vector2(0, _game.map.stone_radius + 0.4)
	_wait()
	assert_bool(_game.chick.is_showing()).is_true()
	assert_str(String(_game.advice.button(_game.context()))).is_equal("action")
	_game.act()
	GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 0.2)
	assert_int(_game.meadow.stone_quest.tries).is_equal(1)
	_wait()
	_game.jump()
	_game.tick(TICK)
	assert_bool(_game.chick.leap.is_airborne()).is_true()


## Kdo stojí před kmenem, tomu hrabání zůstane na tlačítku i při radě a po ní.
func test_advice_does_not_take_away_what_the_place_offers() -> void:
	_game.chick.facing = Vector2.RIGHT
	_game.chick.position = _game.map.food_logs[0] + Vector2(0, 0.95)
	while _game.context() == &"dig":
		_game.chick.position.y += 0.1
	_game.chick.position.y -= 0.1
	_game.tick(TICK)
	assert_str(String(_game.context())).is_equal("dig")
	_wait()
	for _i in roundi(8.0 / TICK):
		_game.tick(TICK)
		assert_str(String(_game.context())).is_equal("dig")


func test_acorn_stands_in_nobodys_way_and_changes_no_quest() -> void:
	GameFixture.run(_game, 28.0)
	var before := _saved_story()
	var walls := _game.level.obstacles().size()
	_wait(7.0)
	assert_int(_advice().size()).is_equal(1)
	assert_int(_game.level.obstacles().size()).is_equal(walls)
	assert_dict(_saved_story()).is_equal(before)
	assert_str(String(_game.chick.carrying)).is_empty()


func _saved_story() -> Dictionary:
	var data := SaveData.new()
	_game.meadow.write(data)
	return data.to_dictionary()


# --- kdy mlčí


func test_nobody_advises_a_sleeping_chick_and_morning_starts_again() -> void:
	GameFixture.run(_game, 25.0)
	GameFixture.stand_by_nest(_game)
	_game.act()
	assert_bool(_game.is_sleeping()).is_true()
	while _game.is_sleeping():
		_game.tick(TICK)
	assert_array(_advice()).is_empty()
	assert_float(_wait()).is_between(29.0, LONGEST_WAIT)


func test_nobody_advises_while_the_game_leads_the_chick() -> void:
	_game.hatch()
	for _i in roundi(60.0 / TICK):
		if _game.hatching == null:
			break
		_game.tick(TICK)
	assert_array(_advice()).is_empty()
	_open()
	Finale.prepare(_game.chick)
	_game._save()
	_game = GameFixture.load_game()
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event))
	for _i in roundi(60.0 / TICK):
		if _game.finale == null:
			break
		_game.tick(TICK)
	assert_array(_advice()).is_empty()


## Při honičce ani když medvěd teprve jde zpátky do pelíšku. Jak si lehne, radí se hned.
func test_nobody_advises_around_an_angry_bear() -> void:
	_visit(&"bear_forest")
	GameFixture.run(_game, 28.0)
	for phase: StringName in [&"chasing", &"searching", &"returning"]:
		_bear().phase = phase
		assert_bool(_game.level.allows_advice).is_false()
	# Spící medvěd občas otevře oko. Vadí to jen tomu, kdo je u něj.
	for phase: StringName in [&"stirring", &"watching"]:
		_bear().phase = phase
		assert_bool(_game.level.allows_advice).is_true()
		var door := _game.chick.position
		_game.chick.position = _bear().character.position + Vector2(-5, 0)
		assert_bool(_game.level.allows_advice).is_false()
		_game.chick.position = door
	_bear().settle()
	assert_bool(_game.level.allows_advice).is_true()
	assert_float(_wait(7.0)).is_less_equal(7.0)


## Medvěd otevírá oko pokaždé jindy. Rada to musí stihnout, ať se to potká jakkoli.
func test_advice_comes_in_time_around_the_sleeping_bear() -> void:
	for chick in CHICKS:
		for dice in 12:
			_open(chick)
			_visit(&"bear_forest")
			_bear()._random.seed = dice
			if dice % 2 == 1:
				_game.chick.position = _bear().character.position + Vector2(-5, 1)
				_game.chick.remember(FamilyFeather.FOUND)
			GameFixture.run(_game, dice * 0.3)
			_game.advice.forget()
			var waited := _wait()
			assert_float(waited).override_failure_message("%s %d" % [chick, dice]).is_less(35.0)


func test_nobody_advises_a_fishing_chick() -> void:
	_game.chick.deeds.append_array([&"mouse_free", &"branch_cut"] as Array[StringName])
	_game.chick.things = [&"key", &"rod"]
	_game.visit(&"wolf_forest")
	_game.chick.position = Vector2(-4.6, 5.4)
	_game.tick(TICK)
	_game.act()
	assert_bool((_game.level as ForestLevel).is_fishing()).is_true()
	GameFixture.run(_game, 40.0)
	assert_bool(_game.chick.is_tapped()).is_true()
	# Kdo od ryb odejde, tomu se začne čekat až teď.
	GameFixture.run(_game, 1.0, Vector2.UP)
	assert_bool(_game.chick.is_tapped()).is_false()
	GameFixture.run(_game, 20.0)
	assert_array(_advice()).is_empty()


func test_nobody_advises_after_the_end_of_the_story() -> void:
	Finale.prepare(_game.chick)
	_game.chick.deeds.append_array([Finale.SEEN, Letter.TAKEN, Letter.ENDED] as Array[StringName])
	_game.visit(&"meadow")
	assert_float(_wait(70.0)).is_equal(INF)
