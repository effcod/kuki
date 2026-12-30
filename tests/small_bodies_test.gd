extends GdUnitTestSuite
## Těla myšky a pavouka: nohy při chůzi nekloužou a ke každé činnosti mají pohyb.

const TICK := GameFixture.TICK

var _animal: Character


func _bring(body: Body, id: String) -> void:
	add_child(body)
	_animal = Character.new(
		load("res://content/animals/%s/animal.tres" % id) as CharacterData, Vector2.ZERO
	)


func _mouse() -> MouseBody:
	var body: MouseBody = auto_free(MouseBody.new())
	_bring(body, "mouse")
	body.is_caught = false
	body._up = 0.0
	return body


func _spider() -> SpiderBody:
	var body: SpiderBody = auto_free(SpiderBody.new())
	_bring(body, "spider")
	return body


func _show(body: Body, seconds: float, speed: float = 0.0) -> void:
	for _i in roundi(seconds / TICK):
		_tick(body, speed)


func _tick(body: Body, speed: float) -> void:
	_animal.position += _animal.facing * speed * TICK
	_animal.walking = speed > 0.0
	body.refresh(_animal, TICK, Vector3(_animal.position.x, 0, _animal.position.y))


func _do(what: StringName) -> void:
	_animal.brain.stop()
	_animal.brain.start(Intent.new(what, 1, INF))


func test_paws_of_the_running_mouse_stay_where_they_stand() -> void:
	var body := _mouse()
	for speed: float in [MouseLife.SPEED, MouseLife.RUNS, MouseGuide.SPEED]:
		_show(body, 1.0, speed)
		var steps := 0
		for _i in 90:
			var before: Array[Vector3] = []
			var stood: Array[bool] = []
			for leg in body._legs:
				before.append(leg.at)
				stood.append(not leg.is_lifted)
			_tick(body, speed)
			for i in body._legs.size():
				if stood[i] and not body._legs[i].is_lifted:
					assert_float(body._legs[i].at.distance_to(before[i])).is_less(0.001)
				elif stood[i]:
					steps += 1
		assert_int(steps).is_greater(20)


func test_feet_of_the_walking_spider_stay_on_the_ground() -> void:
	var body := _spider()
	for speed: float in [SpiderDen.SPEED, SpiderDen.RUSHES]:
		var least := 3 if speed == SpiderDen.SPEED else 1
		_show(body, 1.0, speed)
		for _i in 90:
			var before: Array[Vector3] = []
			for leg in body._legs:
				before.append(leg.at)
			_tick(body, speed)
			var standing := 0
			for i in body._legs.size():
				if not body._legs[i].is_lifted and body._legs[i].at.is_equal_approx(before[i]):
					standing += 1
			assert_int(standing).is_greater_equal(least)


## Žalud drží, jen když ho nese, a při jídle ho ubývá.
func test_the_mouse_holds_and_eats_an_acorn() -> void:
	var body := _mouse()
	_show(body, 0.3)
	assert_bool(body._acorn.visible).is_false()
	_animal.carrying = &"acorn"
	_do(&"eat")
	_show(body, 0.5)
	assert_bool(body._acorn.visible).is_true()
	assert_float(body._acorn.scale.x).is_equal_approx(1.0, 0.01)
	_show(body, MouseLife.EATS_FOR)
	assert_float(body._acorn.scale.x).is_less(0.5)


## Balí vlákno všema čtyřma předníma, na zadních stojí. Do příběhu to zatím nepatří (N59).
func test_the_spider_can_wrap_and_lounge() -> void:
	var body := _spider()
	for what: StringName in [&"wrap", &"laze"]:
		_do(what)
		_show(body, 2.0)
		var highest: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
		for _i in 40:
			_tick(body, 0.0)
			for leg in body._legs:
				highest[leg.row] = maxf(highest[leg.row], leg.tip().y)
		assert_float(highest[0]).is_greater(0.3)
		assert_float(highest[1]).is_greater(0.3)
		assert_float(highest[2]).is_less(0.15)
		assert_float(highest[3]).is_less(0.15)


func test_eyes_close_only_when_sleeping() -> void:
	for what: StringName in [&"sleep", &"nap", &"eat", &"play"]:
		var body := _mouse()
		_do(what)
		_show(body, 1.0)
		assert_bool(body._lids.x > 0.9).is_equal(what in [&"sleep", &"nap"])
	for what: StringName in [&"sleep", &"laze", &"rush"]:
		var body := _spider()
		_do(what)
		_show(body, 1.0)
		assert_bool(body._lids > 0.9).is_equal(what == &"sleep")
