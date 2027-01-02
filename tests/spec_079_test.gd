extends GdUnitTestSuite
## Pírko po mamince, viz docs/specs/079-family-feather.md: nález na louce a kde pírko ožije.

const TICK := GameFixture.TICK

var _game: Game
var _heard: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func test_second_cut_gives_the_feather_and_saves_it() -> void:
	_game = GameFixture.new_game()
	_listen()
	_game.chick.things.append(&"sickle")
	_game.chick.position = _game.map.gates[0].place + Vector2(-1.4, 0)
	for cut in Tuning.FAMILY_FEATHER_AT_CUT:
		assert_array(_game.chick.things).not_contains([Reunion.FEATHER])
		_cut()
	assert_array(_game.chick.things).contains([Reunion.FEATHER])
	assert_array(_heard).contains([FamilyFeather.FOUND]).not_contains([FamilyFeather.SUNG])
	assert_str(_game.chick.icon()).is_equal(&"photo")
	var again := GameFixture.load_game()
	assert_array(again.chick.things).contains([Reunion.FEATHER])
	assert_int(again.meadow.cuts).is_equal(Tuning.FAMILY_FEATHER_AT_CUT)
	# Obrázek maminky, písnička a hned potom poslední seknutí. Druhé pírko už v trávě není.
	GameFixture.run(_game, 3.0)
	assert_array(_heard).contains([FamilyFeather.SUNG])
	while _game.chick.brain.is_holding():
		_game.tick(TICK)
	while not _game.level.is_open():
		_cut()
	GameFixture.run(_game, 6.0)
	assert_int(_heard.count(FamilyFeather.FOUND)).is_equal(1)
	assert_int(_heard.count(FamilyFeather.SUNG)).is_equal(1)
	assert_int(_game.chick.things.count(Reunion.FEATHER)).is_equal(1)


## Kdo při radosti mačká pořád, nebo jen jednou před koncem, sekne potřetí hned po ní.
func test_joy_from_the_feather_never_swallows_the_last_cut() -> void:
	for id: StringName in [&"red", &"rainbow"]:
		for difficulty in DifficultyData.ALL:
			for presses_from: float in [0.0, 3.2]:
				_check_last_cut(id, difficulty, presses_from)


func _check_last_cut(id: StringName, difficulty: StringName, presses_from: float) -> void:
	var message := "%s %s od %s" % [id, difficulty, presses_from]
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()), difficulty)
	_listen()
	_game.chick.things.append(&"sickle")
	_game.chick.position = _game.map.gates[0].place + Vector2(-1.4, 0)
	for _i in Tuning.FAMILY_FEATHER_AT_CUT:
		_cut()
	var passed := 0.0
	var pressed := 0
	while _game.chick.brain.is_holding() and _game.chick.action() != &"cut":
		if passed >= presses_from and (presses_from == 0.0 or pressed == 0):
			_game.act()
			pressed += 1
		_game.tick(TICK)
		passed += TICK
	GameFixture.run(_game, Level.CUT_SECONDS + 0.1)
	assert_int(pressed).override_failure_message(message).is_greater(0)
	assert_bool(_game.level.is_open()).override_failure_message(message).is_true()
	assert_int(_heard.count(FamilyFeather.SUNG)).override_failure_message(message).is_equal(1)
	assert_array(_game.chick.things).contains([Reunion.FEATHER])


func test_feather_feels_only_the_family_that_is_still_missing() -> void:
	_check_map(&"wolf_forest", Friend.HIDEOUT, Friend.FREE)
	_check_map(&"bear_forest", &"tree", BearLevel.MOTHER)
	_game = GameFixture.new_game()
	FamilyFeather.give(_game.chick)
	_game.chick.position = _game.map.tree
	assert_float(_pull()).is_equal(0.0)


func _check_map(map: StringName, who: StringName, found: StringName) -> void:
	_game = GameFixture.new_game()
	_game.visit(map)
	var place := _game.map.places[who]
	_game.chick.deeds.erase(found)
	_game.chick.things.erase(Reunion.FEATHER)
	_game.chick.position = place + Vector2(0, 2)
	assert_float(_pull()).is_equal(0.0)
	FamilyFeather.give(_game.chick)
	var near := _pull()
	_game.chick.position = place + Vector2(0, Tuning.FAMILY_FEATHER_FROM - 1.0)
	assert_float(_pull()).is_greater(0.0).is_less(near)
	_game.chick.position = place + Vector2(0, Tuning.FAMILY_FEATHER_FROM + 1.0)
	assert_float(_pull()).is_equal(0.0)
	_game.chick.position = place + Vector2(0, 2)
	_game.chick.remember(found)
	assert_float(_pull()).is_equal(0.0)


func _pull() -> float:
	return FamilyFeather.pull(_game.level, _game.chick)


func _listen() -> void:
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))


func _cut() -> void:
	var before := _game.level.cuts
	_game.act(&"cut")
	GameFixture.run(_game, Level.CUT_SECONDS + 0.1)
	assert_int(_game.level.cuts).is_equal(before + 1)
