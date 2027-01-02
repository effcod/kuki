extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/082-log.md a všechna místa, kde by se dalo uváznout.
## Přivítání potom zkouší reunion_test.gd a spec_023_test.gd, celou cestu playthrough_test.gd.

const TICK := GameFixture.TICK
const LOG := Vector2(13.2, -4.2)
const BY_LOG := Vector2(12.6, -3.1)
const HIVE := Vector2(12.2, 6.0)
const CHICK := "res://content/chicks/red/chick.tres"

var _game: Game
var _level: BearLevel
var _bear: Bear
var _trunk: FallenLog
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


## Medvěd v testu sám od sebe oko neotevře.
func _enter(is_gone: bool = false, at: Vector2 = BY_LOG) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load(CHICK) as CharacterData)
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_come(at)
	if is_gone:
		_level.hive.drop()
		_bear.leave()


func _come(at: Vector2 = BY_LOG) -> void:
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_bear = _level.bear
	_trunk = _level.trunk
	_bear._until_change = INF
	_game._appear_at(at)
	_game.tick(TICK)
	_seen.clear()
	if not _game.happened.is_connected(_on_happened):
		_game.happened.connect(_on_happened)


func _on_happened(event: WorldEvent) -> void:
	_seen.append(event.kind)


func _wait_until(happens: Callable, limit: float = 30.0) -> bool:
	for _i in roundi(limit / TICK):
		if happens.call():
			return true
		_game.tick(TICK)
	return false


## Jedno strčení od zmáčknutí do konce. Vrátí, jak dopadlo.
func _push() -> StringName:
	_wait_until(func() -> bool: return not _game.chick.brain.is_holding(), 2.0)
	assert_str(String(_game.context())).is_equal("push")
	_seen.clear()
	_game.act()
	var ends: Array[StringName] = [
		FallenLog.BUDGED, FallenLog.CREAKED, FallenLog.CRACKED, FallenLog.RELEASED
	]
	var has_ended := func() -> bool: return ends.any(_seen.has)
	assert_bool(_wait_until(has_ended, 4.0)).is_true()
	_game.tick(TICK)
	return ends[ends.find_custom(_seen.has)] if has_ended.call() else &""


func _calm_the_bear() -> void:
	_bear.settle()
	_bear._until_change = INF
	_game.tick(TICK)


func _call_the_wolf() -> void:
	_game.whistle()
	assert_bool(_wait_until(func() -> bool: return _level.has_wolf_to_help, 10.0)).is_true()


func _shake_the_hive_down() -> void:
	_game._appear_at(HIVE)
	_game.tick(TICK)
	while _level.hive.is_there():
		_game.jump()
		GameFixture.run(_game, 1.5)
	assert_bool(_wait_until(_bear.is_gone)).is_true()
	_game._appear_at(BY_LOG)
	_game.tick(TICK)


func _check_reunion(has_wolf: bool) -> void:
	assert_bool(_level.reunion.is_on()).is_true()
	assert_bool(_wait_until(_level.reunion.is_over, 45.0)).is_true()
	assert_bool(_level.is_mother_free()).is_true()
	assert_int(_game.chick.hearts.value).is_equal(4)
	assert_bool(_game.wolf.is_shown()).is_equal(has_wolf)


func test_each_push_moves_the_log_and_it_stays_there() -> void:
	_enter(true)
	var before := 0.0
	for i in Tuning.LOG_PUSHES - 1:
		_push()
		var way := _trunk.offset().length()
		assert_float(way - before).is_greater(0.15)
		GameFixture.run(_game, 1.0)
		assert_float(_trunk.offset().length()).is_equal(way)
		assert_bool(_trunk.is_there()).is_true()
		before = way
	assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))
	_check_reunion(false)


## Kuřátka jsou u pravého konce a jedou s kládou, vlk je u levého. Kládou nikdo neprojde.
func test_everybody_leans_on_the_end_of_the_log() -> void:
	_enter(true)
	_call_the_wolf()
	_game.act()
	var friend := _game.friend.chick
	var is_late := func() -> bool: return _trunk.offset().length() > 0.5
	assert_bool(_wait_until(is_late, 4.0)).is_true()
	var by_hero := _game.chick.position - _trunk.center()
	var by_friend := friend.position - _trunk.center()
	var by_wolf := _game.wolf.character.position - _trunk.center()
	assert_float(by_hero.distance_to(FallenLog.PUSHES_FROM)).is_less(0.35)
	assert_float(by_friend.distance_to(FallenLog.HELPS_FROM)).is_less(0.6)
	assert_float(by_wolf.distance_to(Reunion.GRIPS)).is_less(0.35)
	assert_str(String(_game.chick.action())).is_equal("push")
	assert_str(String(friend.action())).is_equal("push")
	assert_str(String(_game.wolf.character.action())).is_equal("pull")


func test_second_push_stirs_the_bear_and_the_third_wakes_him() -> void:
	_enter()
	assert_str(String(_push())).is_equal(String(FallenLog.BUDGED))
	assert_str(String(_bear.phase)).is_equal("sleeping")
	assert_str(String(_push())).is_equal(String(FallenLog.CREAKED))
	assert_str(String(_bear.phase)).is_equal("stirring")
	_calm_the_bear()
	assert_array(_level.hints).is_empty()
	assert_str(String(_push())).is_equal(String(FallenLog.CRACKED))
	assert_str(String(_bear.phase)).is_equal("roaring")
	# Honičku kvůli dálce nevzdá, doběhne až ke kuřátku.
	var is_near := func() -> bool: return _bear.distance() < 3.0
	assert_bool(_wait_until(is_near)).is_true()
	assert_bool(_bear.is_hunting()).is_true()


func test_nobody_pushes_while_the_bear_is_up() -> void:
	for phase: StringName in [&"roaring", &"chasing", &"standing", &"searching"]:
		_enter()
		_bear._enter(phase)
		_game.tick(TICK)
		assert_str(String(_game.context())).is_not_equal("push")
		assert_str(String(_game.chick.wish)).is_equal("alert")
	_calm_the_bear()
	assert_str(String(_game.context())).is_equal("push")
	assert_str(String(_game.chick.wish)).is_empty()


## Hlučná cesta: kláda medvěda budí pořád znovu, ale nepovolí. Potom stačí úl a jedno strčení.
func test_log_holds_until_the_bear_is_gone() -> void:
	_enter()
	for i in Tuning.LOG_PUSHES + 2:
		var how := _push()
		if i >= Tuning.LOG_CRACKS_FROM - 1:
			assert_str(String(how)).is_equal(String(FallenLog.CRACKED))
		_calm_the_bear()
	assert_bool(_trunk.is_there()).is_true()
	assert_array(_level.hints).is_equal([&"whistle"])
	_shake_the_hive_down()
	assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))
	_check_reunion(false)


## Vlk u klády, když medvěd ještě spí: praskne hned, vlk medvěda chytí a ukáže na úl.
func test_wolf_makes_it_crack_at_once_and_catches_the_bear() -> void:
	_enter()
	_call_the_wolf()
	assert_str(String(_push())).is_equal(String(FallenLog.CRACKED))
	assert_bool(_wait_until(func() -> bool: return _bear.phase == &"held")).is_true()
	assert_str(String(_game.wolf.character.wish)).is_equal("hive")
	assert_int(_game.chick.hearts.value).is_equal(3)
	_shake_the_hive_down()
	if not _game.wolf.is_shown():
		_game.whistle()
	assert_bool(_wait_until(func() -> bool: return _level.has_wolf_to_help)).is_true()
	assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))
	_check_reunion(true)


func test_wolf_waits_by_the_log_and_never_starts_alone() -> void:
	_enter(true, HIVE)
	_game.whistle()
	assert_bool(_wait_until(func() -> bool: return _level.is_wolf_waiting)).is_true()
	GameFixture.run(_game, 90.0)
	assert_str(String(_game.wolf.phase)).is_equal("hauling")
	assert_vector(_trunk.offset()).is_equal(Vector2.ZERO)
	assert_bool(_level.reunion.is_on()).is_false()
	_game._appear_at(BY_LOG)
	_game.tick(TICK)
	assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))
	_check_reunion(true)


## Jiná čísla v core/tuning.gd musí stačit, i nejmenší a největší.
## K přední straně vede rada a na pravém konci kuřátko po strčení zůstane.
func test_whistle_from_the_log_lets_the_bear_sleep() -> void:
	for dragged: float in [0.0, FallenLog.HOLDS_TO]:
		for beside: Vector2 in [Vector2(0, FallenLog.FRONT), FallenLog.PUSHES_FROM]:
			_enter()
			_trunk.drag(dragged)
			_game._appear_at(_trunk.center() + beside)
			_game.whistle()
			GameFixture.run(_game, 1.0)
			assert_array(_seen).contains([&"whistled"])
			assert_str(String(_bear.phase)).is_equal("sleeping")


func test_any_number_of_pushes_works() -> void:
	for needs: int in [1, 10]:
		for is_gone: bool in [true, false]:
			_enter(is_gone)
			_trunk.needs = needs
			for _i in needs - 1:
				_push()
				_calm_the_bear()
			if not is_gone:
				assert_str(String(_push())).is_equal(String(FallenLog.CRACKED))
				_shake_the_hive_down()
			assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))
			_check_reunion(false)
	# Vlk nikdy nechce víc než kuřátka sama.
	_enter(true)
	_trunk.needs = 1
	_trunk.needs_with_wolf = 10
	_call_the_wolf()
	assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))


## Strčení přerušené v půlce se nepočítá, kláda ale zůstane, kam dojela, a jde strkat dál.
func _interrupt(how: Callable) -> void:
	_wait_until(func() -> bool: return not _game.chick.brain.is_holding(), 2.0)
	var before := _trunk.offset().length()
	_game.act()
	var is_moving := func() -> bool: return _trunk.offset().length() > before + 0.05
	assert_bool(_wait_until(is_moving, 4.0)).is_true()
	how.call()
	_game.tick(TICK)


func test_night_keeps_the_pushes_even_in_the_middle_of_one() -> void:
	_enter(true)
	_push()
	_push()
	var way := _trunk.offset().length()
	_interrupt(func() -> void: _game._night.fall_asleep(_level, false))
	assert_bool(_wait_until(func() -> bool: return not _game.is_sleeping(), 60.0)).is_true()
	assert_int(_trunk.pushes).is_equal(2)
	assert_float(_trunk.offset().length()).is_greater_equal(way)
	_game._appear_at(BY_LOG)
	_game.tick(TICK)
	for _i in Tuning.LOG_PUSHES - 3:
		assert_str(String(_push())).is_not_equal(String(FallenLog.RELEASED))
	assert_str(String(_push())).is_equal(String(FallenLog.RELEASED))
	_check_reunion(false)


func test_defeat_in_the_middle_of_a_push_starts_from_the_beginning() -> void:
	_enter()
	_push()
	_game.chick.hearts.value = 1
	_interrupt(_claw)
	assert_bool(_wait_until(_game.is_defeated)).is_true()
	assert_bool(_wait_until(func() -> bool: return not _game.is_defeated())).is_true()
	_come()
	_check_beginning()
	_shake_the_hive_down()
	for _i in Tuning.LOG_PUSHES:
		_push()
	_check_reunion(false)


func test_loading_in_the_middle_of_a_push_starts_from_the_beginning() -> void:
	_enter(true)
	_push()
	_game._save()
	_interrupt(_game._save)
	_game = GameFixture.open(load(CHICK) as CharacterData)
	_game.clock.day_seconds = 100000.0
	_come()
	assert_bool(_bear.is_gone()).is_true()
	_check_beginning()
	for _i in Tuning.LOG_PUSHES:
		_push()
	_check_reunion(false)


func _claw() -> void:
	_game.chick.brain.stop()
	_game._hurt(_game.chick.position + Vector2.LEFT, 2.0)


func _check_beginning() -> void:
	assert_int(_trunk.pushes).is_equal(0)
	assert_vector(_trunk.offset()).is_equal(Vector2.ZERO)
	assert_bool(_trunk.has_cracked).is_false()
	assert_str(String(_game.context())).is_equal("push")
