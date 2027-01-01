extends GdUnitTestSuite
## Tma a upozornění na noc ve skutečné scéně bez okna, zadání docs/specs/066-darkness.md.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const MEADOW := Vector2(0, 4)

var _main: Main


func after_test() -> void:
	GameFixture.forget_everything()


func _open(id: StringName) -> void:
	if is_instance_valid(_main):
		_main.free()
	GameFixture.forget_everything()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	_main.game.chick.position = MEADOW


## Nechá běžet hru a vrátí, kolik vteřin před tmou kuřátko začalo zívat.
func _yawns(seconds: float) -> Array[int]:
	var times: Array[int] = []
	var was := _main._yawns.is_on()
	for _i in ceili(seconds / GameFixture.TICK):
		_main.game.chick.energy.value = 1.0
		# Rada by kuřátko zaměstnala a zívnutí posunula.
		_main.game.advice.forget()
		_main._process(GameFixture.TICK)
		if _main._yawns.is_on() and not was:
			assert_bool(_has_moon()).is_true()
			times.append(roundi(_main.game.clock.seconds_to_night()))
		was = _main._yawns.is_on()
	return times


func _has_moon() -> bool:
	return _main._chick_icon.visible and _main._chick_icon._kind == &"sleep"


func _before_night(seconds: float) -> void:
	_main.game.clock.time = DayClock.NIGHT - seconds / DayClock.DAY_SECONDS


func test_the_chick_yawns_twice_every_evening() -> void:
	for id in CHICKS:
		_open(id)
		for _day in 2:
			_before_night(65.0)
			assert_array(_yawns(10.0)).contains_exactly([60])
			assert_bool(_has_moon()).is_false()
			assert_array(_yawns(65.0)).contains_exactly([20])
			_main.game.clock.start_next_morning()
			assert_array(_yawns(1.0)).is_empty()


## Co kuřátko zrovna dělá, zívnutí jen odloží. Co do tmy nestihne, odpadne. Kdy běží scéna nebo
## honička, pozná hra stejně jako u pípání, viz spec_032_peep_test.gd.
func test_the_yawn_waits_and_never_comes_late() -> void:
	_open(&"red")
	_before_night(65.0)
	_keep_busy(15.0)
	assert_array(_yawns(14.5)).is_empty()
	assert_array(_yawns(2.0)).contains_exactly([50])
	_keep_busy(55.0)
	assert_array(_yawns(54.0)).is_empty()
	assert_array(_yawns(3.0)).is_empty()
	# Kdo zmešká první skoro až do druhého, zívne jen jednou.
	_open(&"red")
	_before_night(25.0)
	assert_array(_yawns(27.0)).contains_exactly([20])


## Dítě chodí sem a tam a pořád skáče. Obě zívnutí přesto doběhnou až do konce.
func test_a_playing_child_sees_the_whole_yawn() -> void:
	for id in CHICKS:
		_open(id)
		_before_night(61.0)
		var lasted: Array[float] = []
		var was := false
		var jumps := 0
		var farthest := 0.0
		for i in roundi(60.5 / GameFixture.TICK):
			if i % 30 == 0:
				_hold(KEY_RIGHT, i % 60 == 0)
				_hold(KEY_LEFT, i % 60 != 0)
			if i % 15 == 0:
				_main.game.jump()
			_main.game.chick.energy.value = 1.0
			_main.game.advice.forget()
			_main._process(GameFixture.TICK)
			var is_seen := _main._yawns.is_on() and _has_moon()
			jumps += int(is_seen and _main.game.chick.leap.is_airborne())
			farthest = maxf(farthest, _main.game.chick.position.distance_to(MEADOW))
			if is_seen and not was:
				lasted.append(0.0)
			if is_seen:
				lasted[-1] += GameFixture.TICK
			was = is_seen
		_hold(KEY_RIGHT, false)
		_hold(KEY_LEFT, false)
		assert_float(farthest).is_greater(0.5)
		assert_int(jumps).is_greater(30)
		assert_int(lasted.size()).is_equal(2)
		for seconds in lasted:
			assert_float(seconds).is_equal_approx(NightYawns.SECONDS, 0.1)


func _hold(key: Key, is_down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = is_down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Zívnutí, kterého si nikdo nevšiml, se zopakuje. Co už bylo dost vidět, to ne.
func test_a_yawn_cut_at_its_start_comes_again() -> void:
	_open(&"red")
	_before_night(61.0)
	assert_array(_yawns(2.0)).contains_exactly([60])
	_keep_busy(3.0)
	assert_array(_yawns(2.0)).is_empty()
	assert_array(_yawns(3.8)).contains_exactly([56])
	_keep_busy(3.0)
	assert_array(_yawns(10.0)).is_empty()


func _keep_busy(seconds: float) -> void:
	var tapped := Intent.new(&"crack", 60, seconds)
	tapped.is_tapped = true
	_main.game.chick.brain.start(tapped)


func test_nobody_at_home_asleep_or_by_the_bear_is_warned() -> void:
	_open(&"rainbow")
	_main.game.chick.position = GameFixture.nest(_main.game)
	_before_night(65.0)
	assert_array(_yawns(60.0)).is_empty()
	# Ve spánku běží čas rychleji, celý večer uteče za chvilku.
	_open(&"rainbow")
	_before_night(65.0)
	_main.game._night.fall_asleep(_main.game.level, false)
	assert_array(_yawns(5.0)).is_empty()
	assert_int(_main.game.clock.day).is_equal(2)
	# U medvěda má hráč koukat na něj.
	_open(&"rainbow")
	BearLevel.prepare(_main.game.chick)
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_main.game.chick.position = Vector2(-6.0, 0.0)
	_before_night(19.0)
	assert_array(_yawns(5.0)).is_empty()


## Kolem kuřátka je světleji než v dálce. Medvědí les je v noci světlejší než louka, aby se medvěd
## nevynořil ze tmy, a ve dne není tma nikde.
func test_night_is_darker_far_away_and_softer_by_the_bear() -> void:
	_open(&"red")
	var light := _main._daylight
	_main.game.clock.time = DayClock.NIGHT
	_main._show_world(5.0)
	_main._show_lights()
	var meadow := light._shade.color.get_luminance()
	assert_float(meadow).is_equal_approx(1.0 - Tuning.NIGHT_DARKNESS, 0.02)
	assert_float(light._near.get_luminance()).is_greater(meadow + 0.2)
	assert_object(light._shade.material).is_same(light._with_lamp)
	BearLevel.prepare(_main.game.chick)
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_main._show_world(5.0)
	assert_float(light._shade.color.get_luminance()).is_greater(meadow + 0.1)
	_main.game.clock.start_next_morning()
	_main._show_world(5.0)
	_main._show_lights()
	assert_object(light._shade.material).is_same(light._plain)
