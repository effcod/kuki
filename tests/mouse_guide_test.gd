extends GdUnitTestSuite
## Myška v levelu 2: nečeká na toho, kdo je na cestě před ní, a nikým neprojde (H280 a H281).

const TICK := GameFixture.TICK
## Poloměr kuřátka a myšky dohromady. Blíž k sobě jejich středy nesmí.
const TOUCH := 0.7
const FAST := 4.0

var _game: Game
var _level: WebLevel
var _trail: PackedVector2Array


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 100000.0
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_trail = _level.map.trails[&"to_nest"]
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.mouse.wish = &""


func after() -> void:
	GameFixture.forget_save()


func _length() -> float:
	var length := 0.0
	for i in range(1, _trail.size()):
		length += _trail[i - 1].distance_to(_trail[i])
	return length


## Místo na cestě, měřeno od začátku.
func _on_way(distance: float) -> Vector2:
	for i in range(1, _trail.size()):
		var part := _trail[i - 1].distance_to(_trail[i])
		if distance <= part:
			return _trail[i - 1].move_toward(_trail[i], distance)
		distance -= part
	return _trail[-1]


func _gap() -> float:
	return _level.mouse.position.distance_to(_game.chick.position)


func test_the_mouse_runs_on_while_the_chick_is_ahead() -> void:
	for ahead: float in [2.0, 5.0, 8.0, 15.0, 100.0]:
		before_test()
		_game.chick.position = _on_way(ahead)
		var before := _level.mouse.position
		var stood := 0.0
		for _i in roundi(2.0 / TICK):
			_game.tick(TICK)
			(
				assert_bool(_level.guide.is_waiting())
				. override_failure_message("%.0f m" % ahead)
				. is_false()
			)
			stood += TICK if _level.mouse.position == before else 0.0
			before = _level.mouse.position
		assert_float(stood).override_failure_message("%.0f m" % ahead).is_less(0.1)


## Kuřátko doběhlo k cíli samo. Myška za ním doběhne, ukáže domeček a dá mu klíč.
func test_who_waits_at_the_end_gets_the_key() -> void:
	for at: Vector2 in [
		_trail[-1], _trail[-1] + Vector2(-1.0, 0.6), _trail[-1] + Vector2(0.5, -0.4)
	]:
		before_test()
		_game.chick.position = at
		for _i in roundi((_length() / 3.4 + 8.0) / TICK):
			_game.tick(TICK)
			if not _game.chick.leap.is_airborne():
				assert_float(_gap()).is_greater(TOUCH - 0.02)
		assert_bool(_level.nest_shown).is_true()
		assert_array(_game.chick.things).contains([&"key"])


## Kdo zůstal vzadu nebo odbočil, na toho myška počká.
func test_the_mouse_waits_for_who_stayed_behind_or_turned_off() -> void:
	for at: Vector2 in [_trail[0], _on_way(10.0) + Vector2(1.0, -5.0), Vector2(-21.0, 0.3)]:
		before_test()
		_level.guide._next = 3
		_level.mouse.position = _on_way(12.0)
		_game.chick.position = at
		GameFixture.run(_game, 3.0)
		assert_bool(_level.guide.is_waiting()).override_failure_message(str(at)).is_true()
		assert_str(String(_level.mouse.icon())).is_equal("alert")


## Ať kuřátko stojí na cestě kdekoli, i v nejužším místě, myška ho obejde a běží dál.
func test_the_mouse_goes_around_a_chick_standing_anywhere_on_the_way() -> void:
	var walkable := Walkable.new(_level.map)
	# Kontrol jsou desetitisíce, každá zvlášť přes assert by trvala minuty.
	var wrong := PackedStringArray()
	var tight := 0
	for step in range(3, int(_length() / 0.5) - 3):
		var distance := step * 0.5
		for aside: float in [0.0, 0.35, -0.35]:
			var ahead := _on_way(distance).direction_to(_on_way(distance + 0.2))
			var at := _on_way(distance) + ahead.orthogonal() * aside
			if not walkable.is_free(at, 0.4, _level.obstacles()):
				continue
			_game.chick.position = at
			_level.guide._next = _next_after(distance - 1.5)
			_level.mouse.position = _on_way(distance - 1.5)
			var seconds := 0.0
			var close := 0
			while _passed() < distance + 1.2 and not _level.guide.is_there() and seconds < FAST:
				_game.tick(TICK)
				seconds += TICK
				var is_free := walkable.is_free(_level.mouse.position, 0.24, _level.obstacles())
				close += int(_gap() < TOUCH - 0.02)
				if not is_free or _gap() < TOUCH * 0.5:
					wrong.append("kuřátko na %s, myška na %s" % [at, _level.mouse.position])
			tight += int(close > 0)
			if seconds >= FAST:
				wrong.append("za kuřátkem na %s uvízla na %s" % [at, _level.mouse.position])
	assert_array(wrong).is_empty()
	# Těsně kolem se protáhne jen tam, kde to jinak nejde.
	assert_int(tight).is_less_equal(5)


func _next_after(distance: float) -> int:
	var passed := 0.0
	for i in range(1, _trail.size()):
		passed += _trail[i - 1].distance_to(_trail[i])
		if passed > distance:
			return i
	return _trail.size()


## Kolik cesty má myška za sebou.
func _passed() -> float:
	var passed := 0.0
	for i in range(1, mini(_level.guide._next, _trail.size() - 1) + 1):
		passed += _trail[i - 1].distance_to(_trail[i])
	return (
		passed
		- _level.mouse.position.distance_to(_trail[mini(_level.guide._next, _trail.size() - 1)])
	)


## Kuřátko vejde do stojící myšky ze všech stran. Uhne mu a kuřátko projde, kam chtělo.
func test_a_standing_mouse_steps_out_of_the_way() -> void:
	for i in 12:
		before_test()
		_level.guide._next = _trail.size()
		_level.nest_shown = true
		_level.key_given = true
		_level.mouse.position = _on_way(6.0)
		var way := Vector2.from_angle(TAU * i / 12.0)
		if not Walkable.new(_level.map).is_free(_on_way(6.0) - way * 2.0, 0.4):
			continue
		_game.chick.position = _on_way(6.0) - way * 2.0
		for _i in roundi(1.2 / TICK):
			_game.tick(TICK, way)
			assert_float(_gap()).is_greater(TOUCH - 0.12)
		assert_float(_game.chick.position.distance_to(_on_way(6.0) - way * 2.0)).is_greater(2.8)


func test_the_mouse_goes_around_the_other_chick_too() -> void:
	_game.chick.position = _on_way(9.0)
	_level.friend_at = _on_way(5.0)
	for _i in roundi(4.0 / TICK):
		_level.tick(TICK, 0.2)
		assert_float(_level.mouse.position.distance_to(_level.friend_at)).is_greater(TOUCH - 0.02)
	assert_float(_passed()).is_greater(8.0)
