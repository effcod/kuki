extends GdUnitTestSuite
## Co radu zdrží a co ne (docs/specs/045-advice.md). Odložit ji smí jen opravdový krok příběhu,
## hotová rada a nebezpečí.

const TICK := GameFixture.TICK
const LONGEST_WAIT := 35.0
const ADVICE: Array[StringName] = [Advice.SHOWN, Advice.THROWN]

var _game: Game
var _heard: Array[WorldEvent] = []


func before_test() -> void:
	_open(&"red")


func after() -> void:
	GameFixture.forget_save()


func _open(chick: StringName) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	_game.clock.day_seconds = 1000000.0
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event))
	GameFixture.go_out(_game)


func _advice() -> int:
	return _heard.filter(func(event: WorldEvent) -> bool: return event.kind in ADVICE).size()


func _wait(patience: float = LONGEST_WAIT) -> float:
	var before := _advice()
	for i in roundi(patience / TICK):
		_game.chick.energy.value = Energy.FULL
		_game.tick(TICK)
		if _advice() > before:
			return (i + 1) * TICK
	return INF


# --- co ji neodloží


func test_whistling_does_not_put_the_advice_off() -> void:
	_game.chick.things.append(&"whistle")
	for _i in 4:
		GameFixture.run(_game, 25.0)
		_game.whistle()
	assert_int(_advice()).is_greater_equal(2)


## Tam a zpátky mezi mapami není postup, poprvé na nové mapě ano.
func test_walking_between_two_maps_does_not_put_the_advice_off() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.quest.solve()
	_game.meadow.stump.is_open = true
	GameFixture.run(_game, 1.0)
	GameFixture.go_to_second_map(_game)
	assert_str(String(_game.map.id())).is_equal("web_meadow")
	assert_float(_wait()).is_between(29.0, LONGEST_WAIT)
	_heard.clear()
	for _i in 6:
		GameFixture.run(_game, 20.0)
		var to: StringName = &"web_meadow" if _game.level is MeadowLevel else &"meadow"
		for gate in _game.map.gates:
			if gate.leads_to == to:
				_game.chick.position = gate.place
		_game.tick(TICK)
		assert_str(String(_game.map.id())).is_equal(String(to))
	assert_int(_advice()).is_greater_equal(3)


## Špatný leknín vrátí sloku na začátek. Projít kus znovu není postup.
func test_the_same_step_again_does_not_put_the_advice_off() -> void:
	GameFixture.run(_game, 10.0)
	_game.meadow.water.cups = 1
	GameFixture.run(_game, 1.0)
	for i in 12:
		_game.meadow.water.cups = i % 2
		GameFixture.run(_game, 3.0)
	assert_int(_advice()).is_equal(1)


## Po závěru veverka dál jednou denně ukáže na konec louky. Kdo má jít ke schránce, tomu neporadila.
func test_squirrel_showing_elsewhere_does_not_put_the_letter_off() -> void:
	Finale.prepare(_game.chick)
	_game.chick.remember(Finale.SEEN)
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.quest.solve()
	_game.meadow.stump.is_open = true
	_game.meadow.stump.sickle_taken = true
	_game.chick.position = _game.map.tree + Vector2(-2, 3)
	var waited := _wait()
	assert_float(waited).is_less(_game.chick.rules.advice_after + 1.0)
	assert_str(String(_game.advice.step.kind)).is_equal("mailbox")
	(
		assert_bool(
			_heard.any(func(event: WorldEvent) -> bool: return event.kind == Advice.SQUIRREL_SHOWS)
		)
		. is_true()
	)


## V lehčí hře pavouk jen čeká, až kuřátko odejde. V těžší kouše, tam není na radu čas.
func test_standing_by_the_spider_gets_advice_only_in_the_easy_game() -> void:
	for chick: StringName in [&"rainbow", &"red"]:
		_open(chick)
		_game.chick.things.append(&"sickle")
		_game.visit(&"web_meadow")
		var level := _game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.nest_shown = true
		level.key_given = true
		level.repair.settle()
		_game.chick.position = _game.map.places[&"den"] + Vector2(0, 2.0)
		_game.tick(TICK)
		assert_bool(level.is_alarmed).is_true()
		assert_bool(level.allows_advice).is_equal(chick == &"rainbow")
		if chick == &"rainbow":
			assert_float(_wait()).is_less_equal(LONGEST_WAIT)


# --- co ji zdrží


func test_nobody_advises_during_a_chase() -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	var bear := (_game.level as BearLevel).bear
	GameFixture.run(_game, 28.0)
	for _i in roundi(12.0 / TICK):
		# Medvěd ho hledá pořád dál a nic mu neudělá.
		bear.phase = &"searching"
		bear._since = 0.0
		_game.tick(TICK)
	assert_int(_advice()).is_equal(0)
	bear.settle()
	assert_float(_wait()).is_less(1.0)


## Vlk, který drží medvěda, na úl ukazuje sám. Kdo ho nechá odejít, dostane radu znovu zavolat.
func test_wolf_shows_the_hive_and_the_advice_waits_for_him() -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	var bear := (_game.level as BearLevel).bear
	_game.chick.deeds.append_array([BearLevel.FEATHER, FallenLog.TRIED] as Array[StringName])
	_game.chick.position = _game.map.places[&"hive"] + Vector2(3, 0)
	_game.tick(TICK)
	bear._enter(&"chasing")
	_game.whistle()
	for _i in roundi(15.0 / TICK):
		_game.tick(TICK)
		if bear.phase == &"held":
			break
	assert_str(String(bear.phase)).is_equal("held")
	var step := NextStep.find(_game.level, _game.chick, _game.wolf)
	assert_str(String(step.kind)).is_equal("hive")
	assert_vector(step.place).is_equal(_game.map.places[&"hive"])
	var held := _heard.filter(func(event: WorldEvent) -> bool: return event.kind == &"bear_held")
	assert_vector(held[0].target).is_equal(_game.map.places[&"hive"])
	assert_int(_advice()).is_equal(0)
