extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/075-squirrel-water.md. Ukládání zkouší spec_075_save_test.gd.

var _game: Game
var _seen: Array[WorldEvent] = []


func before_test() -> void:
	_open(GameFixture.new_game())


func after_test() -> void:
	GameFixture.forget_save()


func _open(game: Game) -> void:
	_game = game
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event))


func _of_kind(kind: StringName) -> Array[WorldEvent]:
	return _seen.filter(func(event: WorldEvent) -> bool: return event.kind == kind)


## Kuřátko má srp a veverka prkénko, na louce po něm příběh nic nechce.
func _finish_squirrel_story() -> void:
	_game.meadow.stone_quest.solved = true
	_game.meadow.stick.is_given = true
	_game.meadow.quest.solve()
	_game.meadow.stump.is_open = true
	_game.meadow.stump.sickle_taken = true
	_game.chick.things.append(&"sickle")


## Nabere vodu v rybníce a nalije ji do korýtka, jako to dělá hráč.
func _bring_water() -> void:
	for _i in WaterQuest.NEEDED:
		_game.chick.position = NextStep._shore(
			_game.meadow, _game.map.bowl, _game.chick.data.radius
		)
		_do(&"drink")
		_game.chick.position = _game.map.bowl + Vector2(-0.2, 0.9)
		_do(&"pour")


func _do(what: StringName) -> void:
	# Ještě se možná raduje z minulé vody nebo z mámy.
	for _i in 300:
		if _game.chick.brain.current == null:
			break
		_game.tick(GameFixture.TICK)
	assert_str(String(_game.context())).is_equal(String(what))
	_game.act()
	GameFixture.run(_game, MeadowLevel.SECONDS[what] + 0.1)


func _next_morning() -> void:
	_game._night.skip_to_morning()
	_game._prepare_morning()


func _is_asking() -> bool:
	return _game.meadow.squirrel.wish == &"thirsty"


func test_bowl_empties_on_the_chosen_morning_and_squirrel_asks_again_and_again() -> void:
	_finish_squirrel_story()
	_game.chick.deeds.append(Finale.SEEN)
	var water := _game.meadow.water
	for _i in 3:
		assert_bool(_is_asking()).is_true()
		_bring_water()
		var days := water.thirsty_on - _game.clock.day
		assert_int(days).is_between(Tuning.THIRSTY_AFTER_DAYS.x, Tuning.THIRSTY_AFTER_DAYS.y)
		assert_float(water.level()).is_equal(1.0)
		for day in range(1, days + 1):
			var before := water.level()
			_next_morning()
			assert_float(water.level()).is_less(before)
			assert_bool(_is_asking()).is_equal(day == days)
			assert_bool(water.solved).is_true()
		assert_float(water.level()).is_equal(0.0)


func test_story_goes_first_and_water_waits_for_the_sickle() -> void:
	_bring_water()
	for _i in Tuning.THIRSTY_AFTER_DAYS.y + 2:
		_next_morning()
		assert_bool(_is_asking()).is_false()
	assert_int(_game.clock.day).is_greater(_game.meadow.water.thirsty_on)
	assert_float(_game.meadow.water.level()).is_equal(WaterQuest.LAST_SIP)
	_game.meadow.quest.has_dropped = true
	_game.tick(GameFixture.TICK)
	assert_str(String(_game.meadow.squirrel.wish)).is_equal("stick")
	_finish_squirrel_story()
	_next_morning()
	assert_bool(_is_asking()).is_true()


func test_squirrel_waits_while_the_chick_is_on_another_map() -> void:
	_finish_squirrel_story()
	_bring_water()
	GameFixture.go_to_second_map(_game)
	for _i in Tuning.THIRSTY_AFTER_DAYS.y + 6:
		_next_morning()
	assert_str(String(_game.level.map.resource_path)).is_not_equal(_game.meadow.map.resource_path)
	_game._save()
	_open(GameFixture.load_game())
	_game.visit(&"meadow")
	assert_bool(_is_asking()).is_true()
	_bring_water()
	assert_bool(_is_asking()).is_false()


func test_water_does_not_leave_the_meadow() -> void:
	_finish_squirrel_story()
	_game.chick.carrying = &"water"
	GameFixture.go_to_second_map(_game)
	assert_str(String(_game.chick.carrying)).is_empty()


func test_asking_again_changes_nothing_in_the_advice() -> void:
	_finish_squirrel_story()
	_bring_water()
	var meadow := _game.meadow
	var before := NextStep.find(meadow, _game.chick, _game.wolf)
	while not _is_asking():
		_next_morning()
	var after := NextStep.find(meadow, _game.chick, _game.wolf)
	assert_str(String(after.kind)).is_equal(String(before.kind)).is_equal("grass")
	assert_vector(after.place).is_equal(before.place)


## Žalud letí za každou vodu, i když kuřátko stojí veverce u korýtka v cestě.
func test_every_pour_earns_an_acorn_beside_the_chick() -> void:
	for side: Vector2 in [Vector2(0, 0.9), Vector2(-0.95, 0), Vector2(0.95, 0), Vector2(0, -0.9)]:
		_open(GameFixture.new_game())
		_game.meadow.water.cups = WaterQuest.NEEDED - 1
		_game.chick.position = _game.map.bowl + side
		_game.chick.carrying = &"water"
		_do(&"pour")
		GameFixture.run(_game, SquirrelErrands.TOSS_AFTER + 0.1)
		var tossed := _of_kind(&"acorn_tossed")
		assert_int(tossed.size()).is_equal(1)
		var at := tossed[0].target
		assert_float(at.distance_to(_game.chick.position)).is_equal_approx(1.0, 0.01)
		for thing in _game.map.obstacles + _game.meadow.obstacles():
			assert_float(at.distance_to(thing.position)).is_greater(thing.radius)
		# Úkol s oříšky o něm neví.
		assert_bool(_game.meadow.quest.has_dropped).is_false()
