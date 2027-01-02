extends GdUnitTestSuite
## Spaní v roští ve vlčím lese, kde vězelo druhé kuřátko (H787). Platí tam totéž co v úkrytech
## v medvědím lese (docs/specs/052-sleep-in-the-burrow.md). Kde jsou vidět těla, hlídá
## poslední test ve skutečné scéně.

const TICK := GameFixture.TICK
## Polovina šířky díry a jak hluboko je tělo pod zemí, aby byla vidět jen hlavička.
const HOLE := 0.8
const HEAD_ONLY := -0.5
const FRONT := Vector2(0, 0.7)
const OUT: Array[StringName] = [&"mouse_free", &"branch_cut", &"wolf_fed", &"trap_open"]

var _main: Main
var _game: Game
var _level: ForestLevel


func after_test() -> void:
	GameFixture.forget_everything()


func _open(id: StringName, is_out: bool = true) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)
	_start(is_out)


func _start(is_out: bool) -> void:
	_game.clock.day_seconds = 100000.0
	_game.chick.deeds = OUT.duplicate()
	if is_out:
		_game.chick.deeds.append_array([Friend.FREE, FreeWolf.FREE] as Array[StringName])
	_game.visit(&"wolf_forest")
	_level = _game.level as ForestLevel


func _thicket() -> Vector2:
	return _game.map.places[ForestLevel.BED]


func _run(seconds: float, way: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_game.tick(TICK, way)
		if _main:
			_main._show_world(TICK)


func _stand_by() -> void:
	_game._appear_at(_thicket() + FRONT)
	_run(Night.STANDS + 0.2)


func test_sleeping_in_the_thicket_is_as_good_as_home() -> void:
	for id: StringName in [&"red", &"rainbow"]:
		_open(id)
		_game.chick.energy.value = 0.3
		_game.has_eaten = true
		_game.nights_outside = 2
		_game._appear_at(_thicket() + FRONT)
		_run(Night.STANDS - 0.2)
		assert_str(String(_game.main_action)).is_empty()
		_run(0.4)
		assert_str(String(_game.main_action)).is_equal("sleep")
		_game.act()
		assert_bool(_game.is_sleeping()).is_true()
		assert_bool(_level.sleeps_in_shelter).is_true()
		_run(Night.SLEEP_SECONDS + 0.5)
		assert_int(_game.clock.day).is_equal(2)
		assert_float(_game.chick.energy.value).is_greater(0.99)
		assert_int(_game.nights_outside).is_equal(0)
		# Ráno se spánek nabídne, až když kuřátko odejde a vrátí se.
		_run(3.0)
		assert_str(String(_game.main_action)).is_empty()
		_run(1.5, Vector2.DOWN)
		assert_float(_game.chick.position.distance_to(_thicket())).is_greater(WebLevel.NEST_REACH)
		_stand_by()
		assert_str(String(_game.main_action)).is_equal("sleep")
		var loaded := GameFixture.open(_game.chick.data)
		assert_int(loaded.clock.day).is_equal(2)
		assert_str(String(loaded.map.id())).is_equal("wolf_forest")
		assert_vector(loaded.chick.position).is_equal(loaded.map.door)
		assert_bool(loaded.friend.is_out()).is_true()


## Druhé kuřátko je ještě uvnitř, kamera zrovna ukazuje cestu, nebo je hned vedle co dělat.
func test_sleep_waits_until_the_thicket_is_free_and_quiet() -> void:
	_open(&"rainbow", false)
	_stand_by()
	assert_str(String(_game.main_action)).is_equal(String(FriendRescue.OFFER))
	_open(&"rainbow")
	_stand_by()
	_level.rescue._show_way(_game.friend.chick)
	_run(1.0)
	assert_bool(_level.rescue.is_showing_way()).is_true()
	assert_str(String(_game.main_action)).is_empty()
	_open(&"rainbow")
	_level.rocks.rocks[0].position = _thicket() + Vector2(1.2, 1.2)
	_stand_by()
	assert_str(String(_game.main_action)).is_equal("push")


## Koho zastihne noc, ten u roští spí venku jako dřív a nic se neuloží.
func test_who_falls_asleep_alone_sleeps_outside() -> void:
	_open(&"rainbow")
	_stand_by()
	GameFixture.fall_asleep(_game)
	assert_bool(_level.sleeps_in_shelter).is_false()
	_run(Night.SLEEP_SECONDS + 0.5)
	assert_int(_game.nights_outside).is_equal(1)


func test_both_heads_peek_out_of_the_thicket() -> void:
	GameFixture.forget_everything()
	Main.chosen = &"rainbow"
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_game = _main.game
	_start(true)
	# Kámen hned vedle by měl přednost, viz výš.
	for rock in _level.rocks.rocks:
		rock.position = Vector2(-10.0, 0.0)
	_main._show_map()
	_stand_by()
	_check_outside("před spaním")
	_game.act()
	_run(2.0)
	assert_bool(_game.is_sleeping()).is_true()
	_check_inside("doze")
	_run(2.5)
	assert_bool(_game.is_sleeping()).is_false()
	_check_inside("peek")
	_run(1.0, Vector2.DOWN)
	_check_outside("po odchodu")
	# Kdo usne sám, zůstane ležet před roštím.
	_stand_by()
	GameFixture.fall_asleep(_game)
	_run(2.0)
	_check_outside("když usne samo")


func _bodies() -> Array[ChickBody]:
	return [_main._chick, _main._company._friend]


func _check_inside(action: String) -> void:
	for body in _bodies():
		var away := body.position - Vector3(_thicket().x, 0, _thicket().y)
		assert_bool(absf(away.x) < HOLE and away.z < 0.0 and away.z > -1.5).is_true()
		assert_float(body.position.y).is_less(HEAD_ONLY)
		assert_str(String(body._action)).is_equal(action)


func _check_outside(message: String) -> void:
	for body in _bodies():
		var gap := body.position.distance_to(Vector3(body.who.position.x, 0, body.who.position.y))
		assert_float(gap).override_failure_message(message).is_less(0.05)
