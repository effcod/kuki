extends GdUnitTestSuite
## docs/specs/032: kuřátko, které hráč nechá stát, se baví samo.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const SCREEN := Vector2i(1280, 720)
const MEADOW := Vector2(-4, 1.2)

var _main: Main
var _game: Game


func after_test() -> void:
	Main.chosen = &"red"
	GameFixture.forget_save()


func _open(chick: StringName, map: StringName = &"meadow") -> void:
	GameFixture.forget_save()
	Main.chosen = chick
	Main.difficulty = GameFixture.difficulty_of(chick)
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	_main.opens_menu = false
	screen.add_child(_main)
	_main.set_process(false)
	GameFixture.keep_assets()
	_game = _main.game
	if map != &"meadow":
		_game.visit(map)
		_main._show_map()
	else:
		_game.chick.position = MEADOW


## Co kuřátko během té doby předvádělo.
func _watch(seconds: float, body: ChickBody = null) -> Array[StringName]:
	var seen: Array[StringName] = []
	for _i in ceili(seconds / TICK):
		_main._process(TICK)
		var action := (body if body else _main._chick)._action
		if not seen.has(action):
			seen.append(action)
	return seen


func _plays(seen: Array[StringName]) -> bool:
	return seen.any(func(action: StringName) -> bool: return Pastime.MOVES.has(action))


func _wait_for_play() -> void:
	for _i in ceili(8.0 / TICK):
		_main._process(TICK)
		if not _main._chick.pastime.doing.is_empty():
			return


func test_standing_chick_plays_by_itself_after_a_few_seconds() -> void:
	for chick in CHICKS:
		_open(chick)
		assert_bool(_plays(_watch(3.9))).is_false()
		# Pohyby se losují, na poslední z nich se proto někdy čeká déle.
		var seen: Array[StringName] = []
		for _i in 30:
			seen.append_array(_watch(10.0))
			if Pastime.MOVES.keys().all(func(move: StringName) -> bool: return seen.has(move)):
				break
		for move: StringName in [&"look_around", &"stretch", &"shake_off"]:
			assert_array(seen).contains([move])
		# V logice kuřátko pořád jen stojí, nejvýš občas ukáže, kam dál (045).
		assert_bool(_game.chick.brain.current == null or _game.chick.is_showing()).is_true()


func test_any_step_or_press_ends_it_at_once() -> void:
	for chick in CHICKS:
		_open(chick)
		_wait_for_play()
		assert_bool(_main._chick.pastime.doing.is_empty()).is_false()
		var from := _game.chick.position
		_press_key(KEY_RIGHT, true)
		_main._process(TICK)
		_press_key(KEY_RIGHT, false)
		assert_str(String(_main._chick._action)).is_equal("walk")
		assert_float(_game.chick.position.x).is_greater(from.x)
		_wait_for_play()
		_game.jump()
		_main._process(TICK)
		assert_bool(_game.chick.leap.is_airborne()).is_true()
		assert_str(String(_main._chick.pastime.doing)).is_empty()
		_watch(1.5)
		_wait_for_play()
		_game.chick.position = FoodFixture.grass(_game)
		_game.act()
		_main._process(TICK)
		assert_str(String(_main._chick._action)).is_equal("dig")


func _press_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_chick_with_other_worries_does_not_play() -> void:
	var worries: Dictionary[String, Callable] = {
		"hladové": func() -> void: _game.chick.energy.value = Tuning.HUNGRY_BELOW - 0.05,
		"něco nese": func() -> void: _game.chick.carrying = &"stick",
		"nese rybu": func() -> void: _game.chick.things.append(&"fish"),
		"něco si přeje": func() -> void: _game.chick.wish = &"water",
		"za šera": func() -> void: _game.clock.time = DayClock.DUSK,
	}
	for chick in CHICKS:
		for worry in worries:
			_open(chick)
			worries[worry].call()
			(
				assert_bool(_plays(_watch(10.0)))
				. override_failure_message("%s %s se baví" % [chick, worry])
				. is_false()
			)


func test_chick_does_not_play_near_the_hungry_wolf_and_the_bear() -> void:
	for chick in CHICKS:
		_open(chick, &"wolf_forest")
		_game.chick.position = _game.map.places[&"wolf"] + Vector2(-5.5, 0)
		assert_bool(_game.is_carefree()).is_false()
		_open(chick, &"bear_forest")
		_game.chick.position = (_game.level as BearLevel).bear.character.position + Vector2(0, 6)
		assert_bool(_game.is_carefree()).is_false()


func test_wet_chick_shakes_itself_once_out_of_the_water() -> void:
	for chick in CHICKS:
		_open(chick)
		_main._chick.depth = 0.3
		_main._chick.pastime.tick(TICK, false, false, true)
		var play := _main._chick.pastime
		play.tick(TICK, true, true, false)
		assert_str(String(play.doing)).is_empty()
		for _i in ceili(0.5 / TICK):
			play.tick(TICK, true, true, false)
		assert_str(String(play.doing)).is_equal("shake_off")
		for _i in ceili(2.0 / TICK):
			play.tick(TICK, true, true, false)
		assert_str(String(play.doing)).is_empty()


func test_the_other_chick_plays_too_but_never_at_the_same_time() -> void:
	for chick in CHICKS:
		_open(chick)
		_game.chick.remember(Friend.JOINS_AFTER)
		_game.friend.arrive()
		var friend := _main._company.friend_body()
		var both := 0
		var alone := 0
		for _i in ceili(60.0 / TICK):
			_main._process(TICK)
			var plays := not friend.pastime.doing.is_empty()
			alone += int(plays)
			both += int(plays and not _main._chick.pastime.doing.is_empty())
		assert_int(alone).is_greater(0)
		assert_int(both).is_equal(0)
