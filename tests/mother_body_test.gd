extends GdUnitTestSuite
## Tělo mámy: pózy podle záměru, nohy na zemi, kuřátka pod křídly a otáčení.

const TICK := 1.0 / 60.0
const INTENTS: Array[StringName] = [
	&"hide", &"peek", &"walk", &"run", &"cluck", &"hug", &"cheer", &"sleep"
]
## Metry za vteřinu.
const SPEEDS: Dictionary[StringName, float] = {&"walk": 2.0, &"run": 4.5}
const FEET: Array[StringName] = [&"foot_l", &"foot_r"]
const LEFT_WING: Array[StringName] = [&"wing_r_1", &"wing_r_2"]
const RIGHT_WING: Array[StringName] = [&"wing_l_1", &"wing_l_2"]
## Peří kuřátka se mámy smí dotknout, víc ne.
const TOUCH := 0.05

var _me: Character
var _chicks: Array[ChickBody] = []
var _friends: Array[Character] = []


func _mother(first: StringName = &"idle") -> MotherBody:
	var body: MotherBody = auto_free(MotherBody.new())
	add_child(body)
	GameFixture.keep_assets("res://assets/animals")
	_me = Character.new(GameFixture.chick(), Vector2.ZERO)
	_me.facing = Vector2(0.8, 0.6)
	_start(first)
	return body


## Kuřátko, které bude mít máma pod křídlem. side je -1.0 vlevo, 1.0 vpravo.
func _add_chick(id: StringName, side: float, intent: StringName) -> void:
	var body: ChickBody = auto_free(ChickBody.new())
	add_child(body)
	body.build(id)
	GameFixture.keep_assets("res://assets/chicks")
	var friend := Character.new(GameFixture.chick(), MotherBody.chick_place(_me.position, side))
	friend.facing = Vector2(-0.5 * side, 1)
	friend.brain.current = Intent.new(intent, 1, 99.0)
	_chicks.append(body)
	_friends.append(friend)


func after_test() -> void:
	_chicks.clear()
	_friends.clear()


func _start(intent: StringName) -> void:
	_me.brain.current = null if intent == &"idle" else Intent.new(intent, 1, 99.0)


func _step(body: MotherBody) -> void:
	if SPEEDS.has(_me.action()):
		_me.position += _me.facing.normalized() * SPEEDS[_me.action()] * TICK
	body.refresh(_me, TICK, Vector3(_me.position.x, 0, _me.position.y))
	for i in _chicks.size():
		var at := _friends[i].position
		_chicks[i].refresh(_friends[i], TICK, Vector3(at.x, 0, at.y))


func _run(body: MotherBody, intent: StringName, seconds: float) -> void:
	_start(intent)
	for _i in roundi(seconds / TICK):
		_step(body)


func _bones(body: MotherBody) -> Array[Quaternion]:
	var turns: Array[Quaternion] = []
	for bone in body._skeleton.get_bone_count():
		turns.append(body._skeleton.get_bone_pose_rotation(bone))
	return turns


## Největší natočení jedné kosti mezi dvěma pózami ve stupních. Krátké nohy se smí ohýbat rychle.
func _biggest_turn(
	before: Array[Quaternion], after: Array[Quaternion], of: Array[int] = []
) -> float:
	var most := 0.0
	for bone: int in of if of else range(before.size()):
		most = maxf(most, before[bone].angle_to(after[bone]))
	return rad_to_deg(most)


func _turn_of(body: MotherBody, bone: StringName) -> Vector3:
	return body._bone(bone).basis.get_euler() * 180.0 / PI


func _assert_apart(body: MotherBody, when: String) -> void:
	var mother := BodyShape.new(body)
	for i in _chicks.size():
		var depths := BodyShape.new(_chicks[i]).depth_of(mother)
		for bone in depths:
			(
				assert_float(depths[bone])
				. override_failure_message(
					"%s: %s je %.2f m v kuřátku %d" % [when, bone, depths[bone], i]
				)
				. is_less(TOUCH)
			)


## Křídlo zakrývá kuřátku tělo, ale do obličeje mu je vidět.
func _assert_under_wing(body: MotherBody, chick: ChickBody, wing: Array[StringName]) -> void:
	var mother := BodyShape.new(body)
	var shape := BodyShape.new(chick)
	assert_float(shape.share_hidden_by(mother, [&"body"], wing)).is_greater(0.4)
	assert_float(shape.share_hidden_by(mother, [&"head"], mother.bones)).is_less(0.4)


func test_mother_is_much_bigger_than_a_chick() -> void:
	var body := _mother()
	_step(body)
	_add_chick(&"red", 1.0, &"idle")
	_step(body)
	var height := body.above_head().y
	assert_float(height).is_between(2.3, 2.7)
	assert_float(height).is_greater(_chicks[0].above_head().y * 1.5)


func test_every_intent_changes_the_pose() -> void:
	var body := _mother()
	for intent in INTENTS:
		_run(body, &"idle", 1.5)
		var standing := _bones(body)
		_run(body, intent, 0.6)
		(
			assert_float(_biggest_turn(standing, _bones(body)))
			. override_failure_message("%s vypadá jako obyčejný postoj" % intent)
			. is_greater(8.0)
		)


func test_feet_stay_on_the_ground() -> void:
	var body := _mother()
	for intent: StringName in [&"idle", &"walk", &"run", &"cluck", &"hug", &"sleep"]:
		_run(body, intent, 1.0)
		for _i in 10:
			for _tick in 5:
				_step(body)
			var shape := BodyShape.new(body)
			var low := shape.lowest(FEET)
			(
				assert_float(low)
				. override_failure_message("%s: níž noha je ve výšce %.3f m" % [intent, low])
				. is_between(0.0, 0.1 if intent == &"run" else 0.06)
			)
			assert_float(shape.lowest()).is_greater(0.0)


func test_standing_foot_does_not_slide() -> void:
	var body := _mother()
	for intent: StringName in [&"walk", &"run"]:
		_run(body, intent, 1.0)
		var landed: Array[Vector3] = [Vector3.INF, Vector3.INF]
		var stood := 0
		for _i in 120:
			_step(body)
			for i in 2:
				var place := body.position + body.on_model(body._bone(FEET[i]).origin)
				# Kotník stojící nohy je 0,105 m nad zemí.
				if place.y > 0.115:
					landed[i] = Vector3.INF
					continue
				if landed[i] == Vector3.INF:
					landed[i] = place
				stood += 1
				assert_float(landed[i].distance_to(place)).is_less(0.04)
		assert_int(stood).is_greater(60)


func test_cheering_mother_jumps() -> void:
	var body := _mother(&"cheer")
	var highest := 0.0
	for _i in 60:
		_step(body)
		highest = maxf(highest, body._tilted.position.y)
	assert_float(highest).is_greater(0.3)


func test_clucking_opens_the_beak() -> void:
	var body := _mother()
	_run(body, &"idle", 1.0)
	assert_float(_turn_of(body, &"jaw").x - _turn_of(body, &"head").x).is_less(1.0)
	_start(&"cluck")
	var widest := 0.0
	for _i in 60:
		_step(body)
		widest = maxf(widest, _turn_of(body, &"jaw").x - _turn_of(body, &"head").x)
	assert_float(widest).is_greater(25.0)


func test_standing_mother_blinks() -> void:
	var body := _mother()
	var closed := 0
	for _i in 420:
		_step(body)
		closed += 1 if body._material.get_shader_parameter("blink") == 1.0 else 0
	assert_int(closed).is_between(6, 40)


func test_mother_opens_her_arms_and_hugs_two_chicks() -> void:
	var body := _mother()
	_run(body, &"idle", 0.5)
	_run(body, &"hug", 0.5)
	assert_bool(body.is_settled()).is_true()
	_add_chick(&"red", -1.0, &"curl")
	_add_chick(&"rainbow", 1.0, &"curl")
	_step(body)
	_assert_apart(body, "otevřená náruč")
	body.tucks_left = true
	body.tucks_right = true
	for part in 10:
		_run(body, &"hug", 0.1)
		_assert_apart(body, "zavírá křídla")
	assert_bool(body.is_settled()).is_true()
	_assert_under_wing(body, _chicks[0], LEFT_WING)
	_assert_under_wing(body, _chicks[1], RIGHT_WING)
	for part in 10:
		_run(body, &"hug", 0.6)
		_assert_apart(body, "objetí")
	for side: float in [-1.0, 1.0]:
		body.looks_to = side
		_chicks[0 if side < 0.0 else 1].who.brain.start(Intent.new(&"glad", 100, INF))
		_run(body, &"hug", 1.0)
		assert_float(_turn_of(body, &"head").y * side).is_greater(15.0)
		for part in 8:
			_run(body, &"hug", 0.1)
			_assert_apart(body, "radost ze srdíčka")
	body.looks_to = 0.0
	body.tucks_left = false
	body.tucks_right = false
	for part in 10:
		_run(body, &"hug", 0.1)
		_assert_apart(body, "pouští kuřátka")


func test_mother_hugs_one_chick_and_looks_at_it() -> void:
	for side: float in [-1.0, 1.0]:
		var body := _mother()
		_run(body, &"hug", 0.5)
		_add_chick(&"rainbow" if side < 0.0 else &"red", side, &"curl")
		body.tucks_left = side < 0.0
		body.tucks_right = side > 0.0
		_run(body, &"hug", 1.5)
		_assert_apart(body, "objetí jednoho")
		_assert_under_wing(body, _chicks[0], LEFT_WING if side < 0.0 else RIGHT_WING)
		assert_float(_turn_of(body, &"head").y * side).is_greater(15.0)
		# Druhé křídlo je složené u těla.
		var other := BodyShape.new(body)
		var widest := 0.0
		for i in other.places.size():
			widest = maxf(widest, -side * (other.places[i].x - body.position.x))
		assert_float(widest).is_less(0.95)
		after_test()


func test_chicks_sleep_under_her_wings() -> void:
	var body := _mother(&"sleep")
	_add_chick(&"rainbow", -1.0, &"sleep")
	_add_chick(&"red", 1.0, &"sleep")
	body.tucks_left = true
	body.tucks_right = true
	# Nová máma spí hned, křídla nezavírá. Příběh ji tak ukáže po zatmění.
	_step(body)
	assert_bool(body.is_settled()).is_true()
	assert_float(body._material.get_shader_parameter("blink")).is_equal(1.0)
	assert_float(BodyShape.new(body).lowest([&"body"])).is_between(0.0, 0.12)
	_run(body, &"sleep", 1.0)
	_assert_under_wing(body, _chicks[0], LEFT_WING)
	_assert_under_wing(body, _chicks[1], RIGHT_WING)
	for part in 8:
		_run(body, &"sleep", 0.7)
		_assert_apart(body, "spánek")


func test_moved_mother_is_settled_at_once() -> void:
	var body := _mother()
	_run(body, &"run", 0.5)
	body.tucks_left = true
	_me.position += Vector2(20, 0)
	_start(&"hug")
	_step(body)
	assert_bool(body.is_settled()).is_true()
	var before := _bones(body)
	_run(body, &"hug", 0.1)
	assert_float(_biggest_turn(before, _bones(body))).is_less(12.0)


func test_mother_turns_where_she_walks() -> void:
	var body := _mother()
	for i in 8:
		_me.facing = Vector2.from_angle(TAU * i * 3.0 / 8.0)
		_run(body, &"walk", 0.8)
		var ahead := body._model.transform.basis.z.normalized()
		assert_float(absf(Vector2(ahead.x, ahead.z).angle_to(_me.facing))).is_less(0.05)
	for intent: StringName in [&"hug", &"sleep"]:
		_me.facing = Vector2.UP
		_run(body, &"idle", 1.0)
		_run(body, intent, 1.0)
		assert_float(absf(angle_difference(body._yaw, 0.0))).is_less(0.05)


func test_no_bone_jumps_between_any_two_intents() -> void:
	var body := _mother()
	body.tucks_left = true
	_step(body)
	var legs: Array[int] = []
	var others: Array[int] = []
	for bone in body._skeleton.get_bone_count():
		var bone_name := body._skeleton.get_bone_name(bone)
		(legs if bone_name.contains("leg") or bone_name.contains("foot") else others).append(bone)
	var intents := INTENTS.duplicate()
	intents.append(&"idle")
	for first: StringName in intents:
		for second: StringName in intents:
			if first == second:
				continue
			_run(body, first, 0.45)
			_start(second)
			var before := _bones(body)
			var most := 0.0
			var most_leg := 0.0
			for _i in 20:
				_step(body)
				var after := _bones(body)
				most = maxf(most, _biggest_turn(before, after, others))
				most_leg = maxf(most_leg, _biggest_turn(before, after, legs))
				before = after
			var what := "%s a pak %s: kost %.0f°, noha %.0f°" % [first, second, most, most_leg]
			assert_float(most).override_failure_message(what).is_less(26.0)
			assert_float(most_leg).override_failure_message(what).is_less(48.0)


func test_peeking_mother_leans_out_of_the_hollow() -> void:
	var body := _mother(&"hide")
	_run(body, &"hide", 0.5)
	var hidden := body.on_model(body._bone(&"head").origin)
	_run(body, &"peek", 1.2)
	var out := body.on_model(body._bone(&"head").origin)
	assert_float(out.x - hidden.x).is_greater(0.4)
	# Bez posunu by nohy visely v tmavé dutině ve vzduchu, proto je kus pod zemí.
	assert_float(BodyShape.new(body).lowest(FEET)).is_less(0.0)


func test_bubble_is_above_the_head_in_every_pose() -> void:
	var camera: FollowCamera = auto_free(FollowCamera.new())
	add_child(camera)
	camera.look_over(Vector2(90, 90))
	var body := _mother()
	for intent in INTENTS:
		_run(body, intent, 1.2)
		camera.jump_to(_me.position)
		var icon := camera.unproject_position(body.position + body.above_head())
		var head := body.on_model(body._bone(&"head") * Vector3(0, 0.45, 0))
		var top := camera.unproject_position(body.position + head)
		assert_float(top.y - icon.y).is_between(10.0, 110.0)
		assert_float(absf(top.x - icon.x)).is_less(50.0)
