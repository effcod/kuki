extends GdUnitTestSuite
## Schování do křoví před medvědem ve skutečné scéně bez okna: kde je tělo kuřátka vidět.
## Kdy medvěd kuřátko ztratí, hlídá spec_020_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TICK := GameFixture.TICK
## Odkud kuřátko ke křoví přiběhne, měřeno od místa před ním: zdola, zleva, zprava a shora.
const SIDES: Array[Vector2] = [
	Vector2(0.4, 0.2), Vector2(-3.0, -0.6), Vector2(3.0, -0.6), Vector2(0.3, -2.8)
]
const BEHIND := 3
## Polovina šířky díry a jak hluboko je tělo pod zemí, aby byla vidět jen hlavička.
const HOLE := 0.65
const HEAD_ONLY := -0.5
const TOP_OF_BUSH := 2.0
## Nejvíc metrů za vteřinu, i s klesáním do díry a s chůzí hráče opačným směrem.
const FASTEST := 15.0

var _main: Main
var _bear: Bear


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	Main.chosen = &"red"


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.clock.day_seconds = 100000.0
	BearLevel.prepare(_main.game.chick)
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_bear = (_main.game.level as BearLevel).bear


func _friend() -> ChickBody:
	return _main._company._friend


func _burrow(number: int) -> Vector2:
	return _main.game.map.places[StringName("burrow_%d" % number)]


## Posune hru. Tělo přitom nikdy neposkočí, vždycky plynule běží.
func _step(seconds: float, way: Vector2 = Vector2.ZERO) -> void:
	var longest := 0.0
	for _i in roundi(seconds / TICK):
		var before := _main._chick.position
		_main.game.tick(TICK, way)
		_main._show_world(TICK)
		longest = maxf(longest, _main._chick.position.distance_to(before))
	assert_float(longest).is_less(FASTEST * TICK)


## Přenese kuřátko jinam, i kdyby zrovna skákalo.
func _put(at: Vector2) -> void:
	_main.game.chick.brain.stop()
	_main.game.chick.leap.land()
	_main.game._walk.hop = Vector2.INF
	_main.game._appear_at(at)
	for _i in 2:
		_main.game.tick(TICK)
		_main._show_world(TICK)


## Medvěd honí kuřátko, které stojí na místě at, a je 6 m od něj na straně svého doupěte.
func _hunt(at: Vector2) -> void:
	_bear.settle()
	_put(at)
	_bear.character.position = at + at.direction_to(_bear._den) * 6.0
	_bear._chased_for = 0.0
	_bear._enter(&"chasing")


func _stands_outside(body: ChickBody, who: Character) -> bool:
	return body.position.distance_to(Vector3(who.position.x, 0, who.position.y)) < 0.05


func _check_inside(body: ChickBody, bush: Vector2, message: String) -> void:
	var away := body.position - Vector3(bush.x, 0, bush.y)
	var is_inside := absf(away.x) < HOLE and away.z < -0.4 and away.z > -1.5
	assert_bool(is_inside).override_failure_message(message + " není v díře").is_true()
	assert_float(body.position.y).override_failure_message(message).is_less(HEAD_ONLY)
	assert_vector(body._facing).is_equal(Vector2.DOWN)
	# Oči má otevřené, aby byly ve tmě vidět.
	assert_str(String(body._action)).is_equal("peek")


func test_both_chicks_slip_into_every_burrow_from_every_side_and_come_back() -> void:
	for id in CHICKS:
		_open(id)
		var chick := _main.game.chick
		for number in range(1, 7):
			for side in SIDES.size():
				# Každé kuřátko zkusí u křoví dvě strany, druhé dvě zkusí to druhé.
				if (side + number + CHICKS.find(id)) % 2 == 0:
					continue
				var message := "%s, křoví %d, strana %d" % [id, number, side]
				var bush := _burrow(number)
				_hunt(bush + SIDES[side])
				var stood := chick.position
				_step(0.9)
				assert_str(String(_bear.phase)).is_equal("searching")
				_check_inside(_main._chick, bush, message)
				_check_inside(_friend(), bush, message + ", druhé")
				assert_vector(chick.position).is_equal(stood)
				# Radost je vidět nad křovím.
				var bubble := _main._chick.position + _main._chick.above_head()
				assert_str(String(chick.icon())).is_equal("joy")
				assert_float(bubble.y).override_failure_message(message).is_greater(TOP_OF_BUSH)
				_step(2.2)
				assert_array([&"returning", &"sleeping"]).contains([_bear.phase])
				if side == BEHIND:
					# Za křovím by nebylo vidět, čeká proto v díře na hráče.
					_check_inside(_main._chick, bush, message)
					_step(0.7, Vector2.UP)
				var is_out := _stands_outside(_main._chick, chick)
				assert_bool(is_out).override_failure_message(message + " nevylezlo").is_true()
				assert_bool(_stands_outside(_friend(), _main.game.friend.chick)).is_true()
		_main.free()


func test_chick_comes_out_when_the_player_moves_and_hides_again_when_it_returns() -> void:
	_open(&"red")
	var chick := _main.game.chick
	_hunt(_burrow(1) + SIDES[0])
	_step(0.7)
	_check_inside(_main._chick, _burrow(1), "poprvé")
	# Kdo ještě drží směr ke křoví, zůstane schovaný.
	_step(0.3, Vector2.UP)
	_check_inside(_main._chick, _burrow(1), "tlačí se dovnitř")
	_step(0.7, Vector2.DOWN)
	assert_bool(_stands_outside(_main._chick, chick)).is_true()
	assert_float(chick.position.y).is_greater(_burrow(1).y + 1.0)
	_hunt(_burrow(1) + SIDES[0])
	_step(0.7)
	_check_inside(_main._chick, _burrow(1), "podruhé")
	# Vyskočit se dá i z křoví.
	_main.game.jump()
	_step(0.5)
	assert_float(_main._chick.position.y).is_equal(0.0)


func test_nobody_hides_from_a_sleeping_bear_or_far_from_the_burrow() -> void:
	_open(&"red")
	var chick := _main.game.chick
	_hunt(_burrow(1) + SIDES[0])
	_bear.settle()
	_step(1.0)
	assert_bool(_stands_outside(_main._chick, chick)).is_true()
	_hunt(_burrow(1) + Vector2(0.4, 2.0))
	_step(0.5)
	assert_bool(_bear.is_hunting()).is_true()
	assert_bool(_stands_outside(_main._chick, chick)).is_true()
	# Na kraji lesa medvěd kuřátko ztratí taky, ale schovat se tam není kam.
	_hunt(_main.game.map.door)
	_step(0.7)
	assert_str(String(_bear.phase)).is_equal("searching")
	assert_bool(_stands_outside(_main._chick, chick)).is_true()


func test_hidden_chick_is_never_left_behind() -> void:
	_open(&"red")
	var chick := _main.game.chick
	# Objeví se jinde, třeba po ztrátě srdíček.
	_hunt(_burrow(4) + SIDES[0])
	_step(0.7)
	_main.game._appear_at(_main.game.map.door)
	for _i in 2:
		_main.game.tick(TICK)
		_main._show_world(TICK)
	assert_bool(_stands_outside(_main._chick, chick)).is_true()
	# Přejde na jinou mapu.
	_hunt(_burrow(4) + SIDES[0])
	_step(0.7)
	_check_inside(_main._chick, _burrow(4), "před odchodem")
	_main.game.visit(&"wolf_forest")
	_main._show_map()
	await get_tree().process_frame
	_main.game.tick(TICK)
	_main._show_world(TICK)
	assert_bool(_stands_outside(_main._chick, chick)).is_true()
	assert_bool(_stands_outside(_friend(), _main.game.friend.chick)).is_true()


## Zapíská z díry, zůstane v ní, dokud medvěda nechytí vlk, a potom má volnou cestu k úlu.
## Ze západní strany lesa se k němu za jedno držení vždycky nedojde, tam stačí odejít.
func test_whistle_works_from_the_hole_and_the_way_to_the_hive_is_free() -> void:
	_open(&"red")
	var chick := _main.game.chick
	var level := _main.game.level as BearLevel
	for number in range(1, 7):
		var message := "křoví %d" % number
		_main.game.wolf._vanish()
		level.hive.hits = 0
		_hunt(_burrow(number) + SIDES[0])
		_bear._is_called = true
		_step(0.7)
		_check_inside(_main._chick, _burrow(number), message)
		_main.game.whistle()
		for _i in roundi(10.0 / TICK):
			if _bear.phase == &"held":
				break
			_check_inside(_main._chick, _burrow(number), message + " při pískání")
			_step(TICK)
		assert_str(String(_bear.phase)).override_failure_message(message).is_equal("held")
		_step(0.7)
		for body: ChickBody in [_main._chick, _friend()]:
			assert_object(body.hiding).override_failure_message(message + " nevylezlo").is_null()
		_walk_to_the_hive(message, number > 3)
		assert_int(chick.hearts.value).is_equal(3)
	# Medvěd před včelami utíká a potom je pryč, schovávat se už není před kým.
	_put(_burrow(6) + SIDES[0])
	while not _bear.is_gone():
		_step(0.5)
		assert_object(_main._chick.hiding).is_null()
	_step(0.5)
	assert_object(_main._chick.hiding).is_null()


## Zblízka shodí i úl, zdálky jen kousek odejde.
func _walk_to_the_hive(message: String, is_near: bool) -> void:
	var level := _main.game.level as BearLevel
	var chick := _main.game.chick
	var hive := level.hive.place
	var from := chick.position
	var way := Pathfinder.new(level.map, 0.4).path(from, hive, level.obstacles(), true)
	for _i in roundi(19.0 / TICK):
		if level.hive.is_under(chick):
			_main.game.jump()
		elif way.size() > 1 and chick.position.distance_to(way[0]) < 0.12:
			way.remove_at(0)
		if not level.hive.is_there() or (not is_near and chick.position.distance_to(from) > 4.0):
			break
		_step(TICK, chick.position.direction_to(way[0]))
	assert_bool(level.hive.is_there()).override_failure_message(message).is_equal(not is_near)
	assert_float(chick.position.distance_to(from)).override_failure_message(message).is_greater(4.0)
