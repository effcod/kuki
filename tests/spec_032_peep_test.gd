extends GdUnitTestSuite
## docs/specs/032: Píp! Kuřátko pípne na povel a kdo je blízko, odpoví. Pravidla hry se nezmění.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const MEADOW := Vector2(-4, 1.2)

var _game: Game
var _heard: Array[StringName] = []


func after_test() -> void:
	Main.chosen = &"red"
	GameFixture.forget_save()


func _start(chick: StringName, map: StringName = &"meadow") -> void:
	GameFixture.forget_save()
	var data: CharacterData = load(Main.CHICK % chick)
	_game = GameFixture.open(data)
	if map != &"meadow":
		_game.visit(map)
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))


func _open_main(chick: StringName) -> Main:
	GameFixture.forget_save()
	Main.chosen = chick
	Main.difficulty = GameFixture.difficulty_of(chick)
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	main.opens_menu = false
	add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	_game = main.game
	_game.chick.position = MEADOW
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))
	main._process(TICK)
	return main


func _answers() -> Array[StringName]:
	return _heard.filter(func(kind: StringName) -> bool: return String(kind).ends_with("_answered"))


func test_peep_costs_nothing_and_stops_nothing() -> void:
	for chick in CHICKS:
		_start(chick)
		_game.chick.position = MEADOW
		var energy := _game.chick.energy.value
		_game.peep()
		assert_array(_heard).contains([&"peeped"])
		assert_float(_game.chick.energy.value).is_equal(energy)
		assert_object(_game.chick.brain.current).is_null()
		# Pípnout jde i za chůze a při hrabání.
		GameFixture.run(_game, 1.0, Vector2.RIGHT)
		var from := _game.chick.position
		_game.peep()
		GameFixture.run(_game, 0.5, Vector2.RIGHT)
		assert_float(_game.chick.position.x).is_greater(from.x + 0.5)
		_game.chick.position = _game.map.soil_center(0)
		_game.act()
		GameFixture.run(_game, 0.2)
		_game.peep()
		assert_str(String(_game.chick.action())).is_equal("dig")
		assert_int(_heard.count(&"peeped")).is_equal(3)


func test_whoever_is_near_answers_a_moment_later() -> void:
	for chick in CHICKS:
		_start(chick)
		_game.chick.remember(Friend.JOINS_AFTER)
		var level := _game.level as MeadowLevel
		_game.chick.position = level.squirrel.position + Vector2(0, 3)
		_game.friend.arrive()
		GameFixture.run(_game, 1.0)
		_heard.clear()
		_game.peep()
		GameFixture.run(_game, 0.4)
		assert_array(_answers()).is_empty()
		GameFixture.run(_game, 3.0)
		assert_array(_answers()).contains([&"squirrel_answered", &"friend_answered"])


func test_nobody_answers_from_far_away() -> void:
	for chick in CHICKS:
		_start(chick)
		var level := _game.level as MeadowLevel
		var far := _game.map.half_size * -signf(level.squirrel.position.x)
		_game.chick.position = Vector2(far.x * 0.6, level.squirrel.position.y)
		assert_float(_game.chick.position.distance_to(level.squirrel.position)).is_greater(8.0)
		_game.peep()
		GameFixture.run(_game, 3.0)
		assert_array(_heard).contains([&"peeped"])
		assert_array(_answers()).not_contains([&"squirrel_answered"])


func test_peeping_all_the_time_does_not_make_a_racket() -> void:
	for chick in CHICKS:
		_start(chick)
		var level := _game.level as MeadowLevel
		_game.chick.position = level.squirrel.position + Vector2(0, 3)
		for _i in ceili(10.0 / TICK):
			_game.peep()
			_game.tick(TICK, Vector2.ZERO)
		assert_int(_heard.count(&"peeped")).is_between(15, 20)
		assert_int(_heard.count(&"squirrel_answered")).is_between(2, 3)


func test_mouse_and_frog_answer_only_when_their_story_is_over() -> void:
	for chick in CHICKS:
		_start(chick, &"web_meadow")
		var level := _game.level as WebLevel
		_game.chick.position = level.mouse.position + Vector2(1.5, 1.5)
		_game.peep()
		GameFixture.run(_game, 3.0)
		assert_array(_answers()).is_empty()
		_game.chick.remember(&"mouse_free")
		level.web_cuts = WebLevel.WEB_CUTS
		level.guide._next = level.map.trails[&"to_nest"].size()
		level.song.finish()
		level.key_given = true
		# Myška už si žije po svém. Po kuřátku, které k ní přišlo, se zastaví a ohlédne.
		level.mouse.position = level.map.trails[&"mouse"][0]
		_game.chick.position = level.mouse.position + Vector2(1.5, 1.5)
		GameFixture.run(_game, 0.2)
		_game.peep()
		GameFixture.run(_game, 3.0)
		assert_array(_answers()).contains([&"mouse_answered"])
		_game.chick.position = level.song.frog.position + Vector2(1.5, 1.5)
		GameFixture.run(_game, 6.0)
		_game.peep()
		GameFixture.run(_game, 3.0)
		assert_array(_answers()).contains([&"frog_answered"])


func test_tame_wolf_and_mother_at_home_answer_too() -> void:
	for chick in CHICKS:
		_start(chick)
		Finale.prepare(_game.chick)
		_game.chick.remember(Finale.SEEN)
		_game.visit(&"meadow")
		var level := _game.level as MeadowLevel
		assert_bool(level.mother.is_home()).is_true()
		_game.wolf.phase = &"staying"
		_game.wolf.character.position = level.mother.character.position + Vector2(3, 1)
		_game.chick.position = level.mother.character.position + Vector2(1, 1)
		_game.peep()
		var asked := _game._peeping._waiting.duplicate()
		assert_array(asked).contains([&"mother_answered", &"wolf_answered"])


## Písničku, chytání ryby, honičku, noc ani vedené scény píp neruší.
func test_there_is_no_peeping_where_it_would_disturb() -> void:
	for chick in CHICKS:
		_start(chick, &"web_meadow")
		var level := _game.level as WebLevel
		level.song.frog.wish = &"note"
		_expect_silence("u zpívající žáby")
		_start(chick)
		var tapped := Intent.new(&"crack", 60, 5.0)
		tapped.is_tapped = true
		_game.chick.brain.start(tapped)
		_expect_silence("při ťukání a chytání")
		_start(chick)
		_game.chick.position = GameFixture.nest(_game)
		_game.clock.time = 1.0
		_game.act()
		GameFixture.run(_game, 1.0)
		assert_bool(_game.is_sleeping()).is_true()
		_expect_silence("ve spánku")
		_start(chick)
		_game.hatch()
		_expect_silence("při líhnutí")
		_start(chick)
		Finale.prepare(_game.chick)
		_game.tick(TICK)
		assert_object(_game.finale).is_not_null()
		_expect_silence("v závěru")


func _expect_silence(when: String) -> void:
	assert_bool(_game.can_peep()).override_failure_message("Píp jde " + when).is_false()
	_game.peep()
	assert_int(_heard.count(&"peeped")).override_failure_message(when).is_equal(0)


## Dvě stejné hry vedle sebe, v jedné kuřátko pořád pípá. Medvěd ani pavouk si toho nevšimnou.
func test_peeping_wakes_neither_the_bear_nor_the_spider() -> void:
	for chick in CHICKS:
		for map: StringName in [&"bear_forest", &"web_meadow"]:
			var ends: Array[String] = []
			for peeps: bool in [false, true]:
				seed(7)
				_start(chick, map)
				if map == &"bear_forest":
					var bear := (_game.level as BearLevel).bear
					bear._random.seed = 7
					bear._until_change = 2.0
				for _i in ceili(20.0 / TICK):
					if peeps:
						_game.peep()
					_game.tick(TICK, Vector2.ZERO)
				if peeps:
					assert_int(_heard.count(&"peeped")).is_greater(10)
				ends.append(_state())
			assert_str(ends[1]).is_equal(ends[0])


func _state() -> String:
	var who: Array[Character] = []
	var phases: Array[StringName] = []
	if _game.level is BearLevel:
		var bear := (_game.level as BearLevel).bear
		who.append(bear.character)
		phases.append(bear.phase)
	else:
		var level := _game.level as WebLevel
		who.append_array([level.mouse, level.song.frog])
		phases.append(level.repair.phase)
	var places := who.map(func(one: Character) -> Vector2: return one.position)
	return str([places, phases, _game.chick.energy.value, _game.chick.hearts.value])


func test_key_and_small_button_peep() -> void:
	for chick in CHICKS:
		var main := _open_main(chick)
		var controls := main.get_node("Ui/Controls") as Controls
		_press_key(KEY_C)
		assert_int(_heard.count(&"peeped")).is_equal(1)
		assert_float(main._chick._reply_left).is_greater(0.0)
		GameFixture.run(_game, 1.0)
		_touch(main, controls.peep_center())
		assert_int(_heard.count(&"peeped")).is_equal(2)
		# Za písničky tam tlačítko není.
		controls.offers_peep = false
		GameFixture.run(_game, 1.0)
		_press_key(KEY_C)
		_touch(main, controls.peep_center())
		assert_int(_heard.count(&"peeped")).is_equal(2)


func test_button_covers_no_other_one() -> void:
	var controls := _open_main(&"red").get_node("Ui/Controls") as Controls
	var peep := controls.peep_center()
	assert_float(peep.distance_to(controls.whistle_center())).is_greater(40.0 + 46.0)
	assert_float(peep.distance_to(controls.pet_center())).is_greater(40.0 + 46.0)
	assert_float(peep.distance_to(controls.jump_center())).is_greater(40.0 + 60.0)
	assert_float(peep.distance_to(controls.action_center())).is_greater(40.0 + 66.0)


## Zobáček jde nahoru a ze zvířete, které odpovídá, vyletí nota nebo aspoň poskočí.
func test_peep_and_answers_can_be_seen() -> void:
	for chick in CHICKS:
		var main := _open_main(chick)
		var body := main._chick
		var before := body.get_child_count()
		_game.peep()
		assert_int(body.get_child_count()).is_equal(before + 1)
		var squirrel := (main._story as MeadowStory).squirrel
		var yaw := squirrel._yaw
		main._on_happened(WorldEvent.new(&"squirrel_answered", squirrel.who.position))
		assert_float(squirrel._reply_left).is_equal(0.7)
		var highest := 0.0
		for _i in 20:
			squirrel.refresh(squirrel.who, TICK, Vector3.ZERO)
			highest = maxf(highest, squirrel.position.y)
		assert_float(highest).is_greater(0.1)
		assert_float(squirrel._yaw).is_not_equal(yaw)


func test_every_animal_shows_that_it_answers() -> void:
	for chick in CHICKS:
		var main := _open_main(chick)
		_game.chick.deeds.append_array([&"wolf_free", Finale.AFTER, Finale.SEEN])
		main._show_map()
		_expect_note(main, &"mother_answered", (main._story as MeadowStory)._family._mother)
		_game.visit(&"web_meadow")
		main._show_map()
		var web := main._story as WebStory
		_expect_note(main, &"mouse_answered", web._mouse)
		_expect_note(main, &"frog_answered", web._frog)
		_expect_note(main, &"friend_answered", main._company.friend_body())


func _expect_note(main: Main, kind: StringName, body: Body) -> void:
	var before := body.get_child_count()
	main._on_happened(WorldEvent.new(kind, _game.chick.position))
	assert_int(body.get_child_count()).override_failure_message(kind).is_equal(before + 1)


func _press_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _touch(main: Main, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = main.get_viewport().get_final_transform() * at
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
