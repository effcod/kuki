extends GdUnitTestSuite
## Spaní v úkrytech v medvědím lese (docs/specs/052-sleep-in-the-burrow.md). Jak to vypadá,
## hlídá spec_052_view_test.gd.

const TICK := GameFixture.TICK
const SHELTERS := 6
## Úkryt, který je k ležícímu medvědovi moc blízko.
const BY_BEAR := 4
const AWAKE: Array[StringName] = [
	&"roaring", &"chasing", &"swiping", &"standing", &"searching", &"returning", &"held", &"stung"
]

var _game: Game
var _level: BearLevel


func after_test() -> void:
	GameFixture.forget_save()


func _open(has_friend: bool = true) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/rainbow/chick.tres") as CharacterData)
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	if not has_friend:
		_game.chick.deeds.erase(Friend.JOINS_AFTER)
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel


func _shelter(number: int) -> Vector2:
	return _game.map.places[StringName("burrow_%d" % number)]


func _run(seconds: float, way: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_game.tick(TICK, way)


## Postaví se před úkryt a chvíli tam klidně stojí.
func _stand_by(number: int) -> void:
	_game._appear_at(_shelter(number) + Vector2(0.3, 0.2))
	_run(0.7)


func _sleep() -> void:
	assert_str(String(_game.main_action)).is_equal("sleep")
	_game.act()
	assert_bool(_game.is_sleeping()).is_true()
	while _game.is_sleeping():
		_game.tick(TICK)


## Medvěd leží, a u úkrytu 4 je z lesa pryč. S jedním i se dvěma kuřátky.
func test_every_shelter_is_as_good_as_home() -> void:
	for has_friend: bool in [false, true]:
		for number in range(1, SHELTERS + 1):
			var message := "úkryt %d, druhé kuřátko %s" % [number, has_friend]
			_open(has_friend)
			assert_bool(_game.friend.is_out()).is_equal(has_friend)
			if number == BY_BEAR:
				_level.hive.drop()
				_level.bear.leave()
			_game.chick.energy.value = 0.3
			_game.has_eaten = true
			_game.nights_outside = 2
			_stand_by(number)
			var hearts := _game.chick.hearts.value
			_sleep()
			assert_int(_game.clock.day).override_failure_message(message).is_equal(2)
			assert_float(_game.chick.energy.value).override_failure_message(message).is_equal(1.0)
			assert_int(_game.nights_outside).is_equal(0)
			assert_int(_game.chick.hearts.value).is_equal(hearts)
			if number != BY_BEAR:
				assert_str(String(_level.bear.phase)).is_equal("sleeping")
				assert_vector(_level.bear.character.position).is_equal(_level.bear._den)
			# Uložená hra pokračuje dalším ránem na kraji lesa.
			var loaded := GameFixture.open(_game.chick.data)
			assert_int(loaded.clock.day).override_failure_message(message).is_equal(2)
			assert_str(String(loaded.map.id())).is_equal("bear_forest")
			assert_float(loaded.chick.energy.value).is_equal(1.0)
			assert_vector(loaded.chick.position).is_equal(loaded.map.door)
			assert_bool(loaded.friend.is_out()).is_equal(has_friend)
			assert_bool((loaded.level as BearLevel).is_bear_gone()).is_equal(number == BY_BEAR)


func test_sleep_is_never_offered_while_the_bear_is_up() -> void:
	_open()
	for number in range(1, SHELTERS + 1):
		for phase in AWAKE:
			_level.bear.settle()
			_stand_by(number)
			_level.bear._enter(phase)
			var message := "úkryt %d, medvěd %s" % [number, phase]
			assert_str(String(_game.context())).override_failure_message(message).is_empty()


## Zdálky je jedno, jestli se medvěd ve spánku zavrtí. Blíž než 8 m se nespí vůbec.
func test_lying_bear_has_to_be_eight_metres_away() -> void:
	_open()
	for number in range(1, SHELTERS + 1):
		for phase: StringName in [&"sleeping", &"stirring", &"watching"]:
			_level.bear.settle()
			_stand_by(number)
			_level.bear._enter(phase)
			var gap := _shelter(number).distance_to(_level.bear.character.position)
			assert_bool(gap >= 8.0).is_equal(number != BY_BEAR)
			var wanted := "" if number == BY_BEAR else "sleep"
			assert_str(String(_game.context())).is_equal(wanted)


func test_in_the_morning_the_chick_has_to_leave_first() -> void:
	_open()
	_stand_by(5)
	_sleep()
	_run(3.0)
	assert_str(String(_game.main_action)).is_empty()
	_game.jump()
	_run(2.5)
	assert_str(String(_game.main_action)).is_empty()
	_run(1.5, Vector2.DOWN)
	assert_float(_game.chick.position.distance_to(_shelter(5))).is_greater(2.3)
	_stand_by(5)
	assert_str(String(_game.main_action)).is_equal("sleep")


## Koho zastihne noc nebo únava, ten u křoví spí venku jako dřív a nic se neuloží.
func test_who_falls_asleep_alone_sleeps_outside() -> void:
	for is_tired: bool in [false, true]:
		_open()
		_stand_by(5)
		if is_tired:
			_game.chick.energy.value = 0.0
		else:
			_game.clock.time = DayClock.NIGHT
		_run(0.1)
		assert_bool(_game.is_sleeping()).is_true()
		assert_bool(_level.sleeps_in_shelter).is_false()
		while _game.is_sleeping():
			_game.tick(TICK)
		assert_int(_game.nights_outside).is_equal(1)
		assert_bool(GameFixture.open(_game.chick.data).is_new).is_true()


## Kdo u úkrytu strká do kamene, nesmí dalším stiskem prospat den.
func test_a_rock_next_to_the_shelter_comes_first() -> void:
	_open()
	var rock := _level.rocks.rocks[0]
	rock.position = _shelter(3) + Vector2(1.4, 0.4)
	_game._appear_at(_shelter(3) + Vector2(0.2, 0.2))
	_run(0.7)
	assert_str(String(_game.context())).is_equal("push")


## Přivolaný vlk spánku nevadí a kládu po vyhnání medvěda odtáhne až ráno.
func test_wolf_waits_with_the_log_until_the_morning() -> void:
	_open()
	_stand_by(1)
	_game.whistle()
	_level.bear.settle()
	while _game.wolf.phase != &"staying":
		_level.bear.settle()
		_game.tick(TICK)
	_level.bear.settle()
	_run(0.7)
	_sleep()
	assert_str(String(_level.bear.phase)).is_equal("sleeping")
	_run(1.0, Vector2.DOWN)
	_level.hive.drop()
	_level.bear.leave()
	_game.whistle()
	_stand_by(1)
	# Nejdřív se zaraduje, že vlk slyšel.
	_run(1.5)
	assert_str(String(_game.wolf.phase)).is_equal("hauling")
	_game.act()
	assert_bool(_game.is_sleeping()).is_true()
	while _game.is_sleeping():
		_game.tick(TICK)
		assert_bool(_level.is_leading).is_false()
	for _i in roundi(30.0 / TICK):
		_game.tick(TICK)
		if _level.is_leading:
			break
	assert_bool(_level.is_leading).is_true()
	assert_str(String(_game.context())).is_empty()
	for _i in roundi(60.0 / TICK):
		_game.tick(TICK)
		if _level.is_mother_free():
			break
	assert_bool(_level.is_mother_free()).is_true()
