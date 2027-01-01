extends GdUnitTestSuite
## Spaní v úkrytech ve skutečné scéně bez okna: kde jsou těla kuřátek vidět
## (docs/specs/052-sleep-in-the-burrow.md).

const TICK := GameFixture.TICK
## Polovina šířky díry a jak hluboko je tělo pod zemí, aby byla vidět jen hlavička.
const HOLE := 0.65
const HEAD_ONLY := -0.5

var _main: Main
var _level: BearLevel


func before_test() -> void:
	GameFixture.forget_everything()
	Main.chosen = &"rainbow"
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.clock.day_seconds = 100000.0
	BearLevel.prepare(_main.game.chick)
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_level = _main.game.level as BearLevel
	# Medvěd je pryč, spát jde ve všech úkrytech. Kláda už je odtažená, vlk proto nepřijde.
	_level.hive.drop()
	_level.bear.leave()
	_level.trunk.remove()


func after_test() -> void:
	GameFixture.forget_everything()


func _step(seconds: float, way: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_main.game.tick(TICK, way)
		_main._show_world(TICK)


func _stand_by(number: int) -> Vector2:
	var shelter := _main.game.map.places[StringName("burrow_%d" % number)]
	_main.game._appear_at(shelter + Vector2(-0.4, 0.5))
	_step(0.7)
	return shelter


func _bodies() -> Array[ChickBody]:
	return [_main._chick, _main._company._friend]


func _check_inside(shelter: Vector2, action: String, message: String) -> void:
	for body in _bodies():
		var away := body.position - Vector3(shelter.x, 0, shelter.y)
		var is_inside := absf(away.x) < HOLE and away.z < -0.4 and away.z > -1.5
		assert_bool(is_inside).override_failure_message(message + " není v díře").is_true()
		assert_float(body.position.y).override_failure_message(message).is_less(HEAD_ONLY)
		assert_str(String(body._action)).override_failure_message(message).is_equal(action)


func _check_outside(message: String) -> void:
	for body in _bodies():
		var gap := body.position.distance_to(Vector3(body.who.position.x, 0, body.who.position.y))
		assert_float(gap).override_failure_message(message + " není venku").is_less(0.05)


func test_both_chicks_sleep_in_every_shelter_and_peek_out_in_the_morning() -> void:
	for number in range(1, 7):
		var message := "úkryt %d" % number
		var shelter := _stand_by(number)
		_check_outside(message)
		_main.game.act()
		_step(2.0)
		assert_bool(_main.game.is_sleeping()).override_failure_message(message).is_true()
		_check_inside(shelter, "doze", message)
		_step(2.5)
		assert_bool(_main.game.is_sleeping()).is_false()
		_check_inside(shelter, "peek", message + " ráno")
		_step(1.0, Vector2.DOWN)
		_check_outside(message + " po odchodu")


## Kdo usne sám, zůstane ležet před křovím.
func test_who_falls_asleep_alone_stays_outside() -> void:
	_stand_by(5)
	GameFixture.fall_asleep(_main.game)
	_step(2.0)
	assert_bool(_main.game.is_sleeping()).is_true()
	assert_object(_main._chick.hiding).is_null()
	assert_object(_main._company._friend.hiding).is_null()


## Ráno zapíská z díry a medvěd ho honí: platí zase obyčejné schovávání.
func test_whistle_in_the_morning_starts_the_usual_hiding() -> void:
	_level.bear.phase = &"sleeping"
	_level.bear.settle()
	_stand_by(5)
	_main.game.act()
	_step(4.0)
	assert_bool(_main.game.is_sleeping()).is_false()
	_main.game.whistle()
	_step(0.5)
	assert_bool(_level.bear.is_hunting()).is_true()
	_step(1.0, Vector2.DOWN)
	_check_outside("na útěku")
