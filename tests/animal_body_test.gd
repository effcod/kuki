extends GdUnitTestSuite
## Těla vlka a medvěda: pózy podle záměru, tlapky na zemi a plynulé přechody.

const TICK := 1.0 / 60.0
const WOLF: Array[StringName] = [
	&"trapped",
	&"growl",
	&"bite",
	&"eat",
	&"calm",
	&"cheer",
	&"give",
	&"walk",
	&"run",
	&"hold",
	&"pull",
	&"sleep",
	&"peek_awake",
	&"sniff"
]
const BEAR: Array[StringName] = [
	&"sleep", &"stir", &"one_eye", &"wake", &"roar", &"walk", &"run", &"swipe", &"held", &"stung"
]
## Metry za vteřinu, záporné couvá.
const SPEEDS: Dictionary[StringName, float] = {&"walk": 1.4, &"run": 4.0, &"pull": -0.7}

var _me: Character


func _wolf() -> WolfBody:
	return _put(WolfBody.new()) as WolfBody


func _bear() -> BearBody:
	return _put(BearBody.new()) as BearBody


func _put(body: FourLegsBody) -> FourLegsBody:
	auto_free(body)
	add_child(body)
	GameFixture.keep_assets("res://assets/animals")
	_me = Character.new(GameFixture.chick(), Vector2.ZERO)
	_me.facing = Vector2(0.8, 0.6)
	_step(body)
	return body


func _start(intent: StringName) -> void:
	_me.brain.current = null if intent == &"idle" else Intent.new(intent, 1, 99.0)


func _step(body: FourLegsBody) -> void:
	if SPEEDS.has(_me.action()):
		_me.position += _me.facing.normalized() * SPEEDS[_me.action()] * TICK
	body.refresh(_me, TICK, Vector3(_me.position.x, 0, _me.position.y))


func _run(body: FourLegsBody, intent: StringName, seconds: float) -> void:
	_start(intent)
	for _i in roundi(seconds / TICK):
		_step(body)


func _bones(body: FourLegsBody) -> Array[Quaternion]:
	var turns: Array[Quaternion] = []
	for bone in body._skeleton.get_bone_count():
		turns.append(body._skeleton.get_bone_pose_rotation(bone))
	return turns


## Největší natočení jedné kosti mezi dvěma pózami ve stupních.
func _biggest_turn(before: Array[Quaternion], after: Array[Quaternion]) -> float:
	var most := 0.0
	for bone in before.size():
		most = maxf(most, before[bone].angle_to(after[bone]))
	return rad_to_deg(most)


func _lowest_paw(body: FourLegsBody) -> float:
	var lowest := INF
	for leg in body._legs:
		lowest = minf(lowest, minf(leg.sole().y, leg.toe().y))
	return lowest + body._tilted.position.y - Picture.LIFT


func test_every_intent_changes_the_pose() -> void:
	for body: FourLegsBody in [_wolf(), _bear()]:
		var intents := WOLF if body is WolfBody else BEAR
		_run(body, &"idle", 1.5)
		var standing := _bones(body)
		for intent in intents:
			_run(body, intent, 0.4)
			(
				assert_float(_biggest_turn(standing, _bones(body)))
				. override_failure_message("%s vypadá jako obyčejný postoj" % intent)
				. is_greater(8.0)
			)
			_run(body, &"idle", 1.5)


func test_paws_never_sink_into_the_ground() -> void:
	for is_trapped: bool in [false, true]:
		var wolf := _wolf()
		wolf.is_trapped = is_trapped
		for intent in WOLF:
			if not (is_trapped and SPEEDS.has(intent)):
				_check_paws(wolf, intent)
	var bear := _bear()
	for intent in BEAR:
		_check_paws(bear, intent)


func _check_paws(body: FourLegsBody, intent: StringName) -> void:
	_start(intent)
	var lowest := INF
	for _i in 150:
		_step(body)
		lowest = minf(lowest, _lowest_paw(body))
	(
		assert_float(lowest)
		. override_failure_message("%s: tlapka je %.2f m pod zemí" % [intent, -lowest])
		. is_greater(-0.05)
	)


func test_standing_paw_does_not_slide_when_walking() -> void:
	for body: FourLegsBody in [_wolf(), _bear()]:
		for intent: StringName in [&"walk", &"run"]:
			_run(body, intent, 1.0)
			assert_float(_longest_slide(body, 0.0)).is_less(0.03)
			assert_float(_longest_slide(body, 0.6)).is_less(0.04)


## O kolik nejvíc se posune špička za dobu, co stojí. turning je zatáčení v radiánech za vteřinu.
func _longest_slide(body: FourLegsBody, turning: float) -> float:
	var landed: Array[Vector3] = [Vector3.INF, Vector3.INF, Vector3.INF, Vector3.INF]
	var longest := 0.0
	for _i in 150:
		_me.facing = _me.facing.rotated(turning * TICK)
		_step(body)
		for i in 4:
			var leg := body._legs[i]
			if leg.is_lifted:
				landed[i] = Vector3.INF
				continue
			var place := body.position + body._shown(leg.toe())
			if landed[i] == Vector3.INF:
				landed[i] = place
			longest = maxf(longest, landed[i].distance_to(place))
	return longest


func test_no_bone_jumps_between_any_two_intents() -> void:
	for body: FourLegsBody in [_wolf(), _bear()]:
		var intents: Array[StringName] = (WOLF if body is WolfBody else BEAR).duplicate()
		intents.append(&"idle")
		for first in intents:
			for second in intents:
				if first == second:
					continue
				for seconds: float in [0.45, 0.7]:
					_run(body, first, seconds)
					_check_smooth(body, first, second)


func _check_smooth(body: FourLegsBody, first: StringName, second: StringName) -> void:
	_start(second)
	var most := 0.0
	var before := _bones(body)
	for _i in 18:
		_step(body)
		var after := _bones(body)
		most = maxf(most, _biggest_turn(before, after))
		before = after
	(
		assert_float(most)
		. override_failure_message(
			"%s a pak %s: kost se za snímek otočí o %.0f°" % [first, second, most]
		)
		. is_less(26.0)
	)


func test_trapped_paw_stays_where_the_trap_is() -> void:
	var wolf := _wolf()
	wolf.is_trapped = true
	_run(wolf, &"trapped", 1.0)
	var trap := wolf.trap_place()
	assert_float(trap.y).is_between(0.0, 0.06)
	var moved := 0.0
	for intent: StringName in [&"growl", &"bite", &"eat", &"calm", &"trapped"]:
		_me.facing = _me.facing.rotated(0.5)
		_start(intent)
		for _i in 80:
			_step(wolf)
			moved = maxf(moved, wolf.trap_place().distance_to(trap))
	assert_float(moved).is_less(0.03)


func test_bubble_is_above_the_head_in_every_pose() -> void:
	var camera: FollowCamera = auto_free(FollowCamera.new())
	add_child(camera)
	camera.look_over(Vector2(50, 50))
	for body: FourLegsBody in [_wolf(), _bear()]:
		for intent in WOLF if body is WolfBody else BEAR:
			_run(body, intent, 1.2)
			camera.jump_to(_me.position)
			var icon := camera.unproject_position(body.position + body.above_head())
			var head := camera.unproject_position(body.position + body.on_head(body.top_of_head()))
			assert_float(head.y - icon.y).is_between(10.0, 110.0)
			assert_float(absf(head.x - icon.x)).is_less(40.0)


func test_bear_opens_only_one_eye() -> void:
	var bear := _bear()
	_run(bear, &"sleep", 1.5)
	assert_vector(bear._lids).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.05)
	_run(bear, &"one_eye", 0.8)
	assert_vector(bear._lids).is_equal_approx(Vector2(0, 1), Vector2.ONE * 0.05)
	_run(bear, &"wake", 0.8)
	assert_vector(bear._lids).is_equal_approx(Vector2.ZERO, Vector2.ONE * 0.05)


func test_wolf_shows_what_he_carries() -> void:
	var wolf := _wolf()
	assert_bool(wolf._whistle.visible or wolf._fish.visible).is_false()
	_me.carrying = &"whistle"
	_step(wolf)
	assert_bool(wolf._whistle.visible).is_true()
	_me.carrying = &"fish"
	_step(wolf)
	assert_bool(wolf._fish.visible).is_true()
	assert_bool(wolf._whistle.visible).is_false()


func test_growl_has_its_own_face_only_when_the_picture_exists() -> void:
	var wolf := _wolf()
	var usual := wolf._face
	_run(wolf, &"growl", 0.2)
	var has_picture := ResourceLoader.exists("res://assets/animals/wolf_model_growl.png")
	assert_bool(wolf._face != usual).is_equal(has_picture)
	_run(wolf, &"calm", 0.2)
	assert_object(wolf._face).is_same(usual)


func test_roar_has_its_own_face_only_when_the_picture_exists() -> void:
	var bear := _bear()
	var usual := bear._face
	var has_picture := ResourceLoader.exists("res://assets/animals/bear_model_roar.png")
	for intent: StringName in [&"roar", &"swipe", &"held"]:
		_run(bear, intent, 0.2)
		assert_bool(bear._face != usual).is_equal(has_picture)
		_run(bear, &"idle", 0.2)
		assert_object(bear._face).is_same(usual)


func test_bear_swings_his_paw_above_the_head_and_hits_in_front_of_himself() -> void:
	var bear := _bear()
	for side: float in [1.0, -1.0]:
		_me.facing = Vector2(0.8 * side, 0.6)
		_run(bear, &"idle", 1.5)
		var paw := &"front_r" if side > 0.0 else &"front_l"
		_run(bear, &"swipe", 0.35)
		assert_float(bear._leg(paw).toe().y).is_greater(bear._bone(&"head").origin.y + 0.5)
		_start(&"swipe")
		for _i in 9:
			_step(bear)
		# 0,5 s od začátku: tlapa je natažená dopředu a nízko.
		var hit := bear._leg(paw).toe()
		assert_float(hit.y).is_less(1.0)
		assert_float(hit.z).is_greater(bear._bone(&"head").origin.z + 0.5)


func test_sleeping_animals_lie_on_the_ground() -> void:
	for body: FourLegsBody in [_wolf(), _bear()]:
		for side: float in [1.0, -1.0]:
			_me.facing = Vector2(0.8 * side, 0.6)
			_run(body, &"idle", 1.5)
			var standing := body._bone(&"body").origin.y
			_run(body, &"sleep", 1.5)
			assert_float(body._bone(&"body").origin.y).is_less(standing * 0.52)
			for leg in body._legs:
				assert_float(leg.sole().y).is_less(0.1)


func test_sleeping_wolf_hides_his_front_paws_under_himself() -> void:
	var wolf := _wolf()
	_run(wolf, &"sleep", 1.5)
	for paw: StringName in [&"front_l", &"front_r"]:
		var place := wolf._leg(paw).toe() - wolf._bone(&"head").origin
		assert_float(Vector2(place.x, place.z).length()).is_less(0.9)
		assert_float(wolf._leg(paw).toe().z).is_less(wolf._bone(&"head").origin.z)


func test_running_paws_stay_near_the_body() -> void:
	for body: FourLegsBody in [_wolf(), _bear()]:
		_run(body, &"run", 1.0)
		var most_behind := 0.0
		for _i in 90:
			_step(body)
			for leg in body._legs:
				# Přední nohy vlka by zmačkaly hrudník, zadní nohy medvěda by ztratily tlapky.
				if leg.is_front == (body is WolfBody):
					most_behind = maxf(most_behind, leg.home.z - leg.sole().z)
		assert_float(most_behind).is_less(0.45)


func test_whining_wolf_half_closes_his_eyes() -> void:
	var wolf := _wolf()
	wolf.is_trapped = true
	_run(wolf, &"trapped", 1.0)
	wolf.whine()
	_run(wolf, &"trapped", 0.6)
	assert_float(wolf._lids.x).is_between(0.5, 0.8)
