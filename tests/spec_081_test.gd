extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/081-bear-and-hive.md. Obraz úlu zkouší hive_view_test.gd.

const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)
const HIVE := Vector2(12.2, 6.0)
const BY_LOG := Vector2(12.6, -3.1)

var _game: Game
var _level: BearLevel
var _bear: Bear
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


## Medvěd v testu sám od sebe oko neotevře.
func _enter(at: Vector2) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/red/chick.tres") as CharacterData)
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_bear = _level.bear
	_bear._until_change = INF
	_game._appear_at(at)
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _wait_until(happens: Callable, limit: float = 30.0) -> bool:
	for _i in roundi(limit / TICK):
		if happens.call():
			return true
		_game.tick(TICK)
	return false


func _shake_the_hive_down() -> void:
	_game.tick(TICK)
	for _i in Tuning.HIVE_JUMPS:
		assert_array(_level.hints).is_equal([&"jump"])
		_game.jump()
		GameFixture.run(_game, 1.1)
	assert_array(_seen).contains([&"hive_fell"])


func test_hive_falls_whatever_the_bear_does() -> void:
	for phase: StringName in [
		&"sleeping",
		&"stirring",
		&"watching",
		&"roaring",
		&"chasing",
		&"standing",
		&"searching",
		&"returning",
		&"held",
	]:
		_enter(HIVE)
		_bear._enter(phase)
		GameFixture.run(_game, TICK)
		_shake_the_hive_down()
		var message := String(phase)
		assert_bool(_wait_until(_bear.is_gone)).override_failure_message(message).is_true()
		assert_int(_game.chick.hearts.value).override_failure_message(message).is_equal(3)


## Spícího pád úlu vyleká: vyskočí, po kuřátku nejde a uteče z lesa. Vlk k tomu není potřeba.
func test_sleeping_bear_is_startled_and_runs_away() -> void:
	_enter(HIVE)
	_shake_the_hive_down()
	assert_array(_seen).contains([&"bear_startled"])
	assert_bool(_bear.is_lying()).is_false()
	assert_bool(_wait_until(_bear.is_gone)).is_true()
	assert_array(_seen).contains([&"bear_left"]).not_contains([&"bear_held", &"chick_hurt"])
	assert_bool(_game.wolf.is_shown()).is_false()


func test_far_whistle_brings_the_wolf_with_the_hive_and_the_bear_sleeps_on() -> void:
	for at: Vector2 in [BY_LOG, HIVE]:
		_enter(at)
		assert_float(at.distance_to(DEN)).is_greater(Tuning.BEAR_HEARS_WHISTLE_FROM)
		_game.whistle()
		assert_bool(_wait_until(func() -> bool: return _game.wolf.phase == &"staying")).is_true()
		assert_str(String(_bear.phase)).is_equal("sleeping")
		assert_str(String(_game.wolf.character.wish)).is_equal("hive")
		_game._appear_at(HIVE)
		_shake_the_hive_down()
		GameFixture.run(_game, TICK)
		assert_str(String(_game.wolf.character.wish)).is_empty()


func test_near_whistle_wakes_the_bear() -> void:
	_enter(DEN + Vector2(Tuning.BEAR_HEARS_WHISTLE_FROM - 1.5, 1.8))
	_game.whistle()
	GameFixture.run(_game, 0.5)
	assert_bool(_bear.is_lying()).is_false()
	assert_bool(_wait_until(func() -> bool: return _bear.phase == &"held")).is_true()


## Kdo medvěda už má za zády, toho vlk zachrání z každé dálky.
func test_hunting_bear_hears_the_whistle_from_anywhere() -> void:
	_enter(BY_LOG)
	_bear._wake(_bear._news)
	assert_float(_bear.distance()).is_greater(Tuning.BEAR_HEARS_WHISTLE_FROM)
	_game.whistle()
	assert_bool(_wait_until(func() -> bool: return _bear.phase == &"held")).is_true()
	assert_int(_game.chick.hearts.value).is_equal(3)


func test_near_peep_opens_the_eye_and_who_stands_still_is_safe() -> void:
	for is_near: bool in [true, false]:
		var far := Tuning.BEAR_HEARS_PEEP_FROM + (-0.5 if is_near else 0.5)
		_enter(DEN + Vector2(-far, 0))
		_game.peep()
		GameFixture.run(_game, 0.2)
		assert_str(String(_bear.phase)).is_equal("watching" if is_near else "sleeping")
		GameFixture.run(_game, 8.0)
		assert_bool(_bear.is_lying()).is_true()
		assert_array(_seen).not_contains([&"bear_roared", &"chick_hurt"])
	# Kdo se potom pohne, toho medvěd honí jako dřív.
	_enter(DEN + Vector2(-5.0, 0))
	_game.peep()
	GameFixture.run(_game, 2.0, Vector2.LEFT)
	assert_bool(_bear.is_lying()).is_false()


func test_defeat_keeps_the_feather() -> void:
	_enter(DEN + Vector2(-4, 0))
	_game.chick.remember(FallenLog.TRIED)
	_level.hive.hits = 1
	_game.chick.hearts.value = 1
	_bear._wake(_bear._news)
	assert_bool(_wait_until(_game.is_defeated)).is_true()
	assert_bool(_wait_until(func() -> bool: return not _game.is_defeated())).is_true()
	_level = _game.level as BearLevel
	assert_bool(_level.bear.is_lying()).is_true()
	assert_bool(_level.trunk.is_there()).is_true()
	assert_bool(_level.hive.is_there()).is_true()
	assert_array(_game.chick.things).contains([Reunion.FEATHER])
	assert_bool(_game.chick.deeds.has(FamilyFeather.FOUND)).is_true()
