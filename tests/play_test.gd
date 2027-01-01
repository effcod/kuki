extends GdUnitTestSuite
## Průchod skutečnou scénou bez okna: dotyk, klávesy a tlačítka.

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()
	_main = _open_main()
	await await_idle_frame()


func after() -> void:
	GameFixture.forget_save()


func _open_main() -> Main:
	var scene: PackedScene = load("res://world/main.tscn")
	var main: Main = auto_free(scene.instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	add_child(main)
	GameFixture.keep_assets()
	return main


func _touch(at: Vector2, pressed: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	event.index = finger
	_main.get_viewport().push_input(event, true)


func _drag(at: Vector2, finger: int = 0) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	event.index = finger
	_main.get_viewport().push_input(event, true)


func _controls() -> Controls:
	return _main.get_node("Ui/Controls") as Controls


func _chick() -> ChickBody:
	return _main.get_node("Chick") as ChickBody


func _story() -> Story:
	return _main.find_children("*", "Story", true, false)[0] as Story


func test_dragging_a_finger_moves_the_chick_and_its_body() -> void:
	var before := _main.game.chick.position
	_touch(Vector2(300, 400), true)
	_drag(Vector2(400, 400))
	await await_millis(600)
	assert_float(_main.game.chick.position.x).is_greater(before.x + 0.5)
	assert_float(_chick().position.x).is_equal_approx(_main.game.chick.position.x, 0.001)
	assert_float(_chick().side).is_equal(1.0)
	_touch(Vector2(400, 400), false)
	await await_millis(100)
	assert_bool(_main.game.chick.walking).is_false()


func test_buttons_work_while_another_finger_steers() -> void:
	_main.game.chick.position = _main.game.map.food_logs[0] + Vector2(0, 0.95)
	await await_idle_frame()
	_touch(Vector2(300, 400), true)
	_drag(Vector2(300, 480))
	_touch(_controls().main_center(), true, 1)
	await await_millis(100)
	assert_str(String(_main.game.chick.action())).is_equal("dig")
	_main.game.chick.brain.stop()
	_touch(_controls().pet_center(), true, 2)
	assert_str(String(_main.game.chick.action())).is_equal("enjoy")


func test_main_button_jumps_where_there_is_nothing_to_do() -> void:
	_main.game.chick.position = Vector2(-4, 1.2)
	await await_idle_frame()
	assert_str(String(_controls().action_icon)).is_empty()
	_touch(_controls().main_center(), true)
	assert_str(String(_main.game.chick.action())).is_equal("jump")
	_main.game.chick.leap.land()
	GameFixture.stand_by_nest(_main.game)
	await await_idle_frame()
	assert_str(String(_controls().action_icon)).is_equal("sleep")


func test_jump_button_lifts_the_body() -> void:
	_touch(_controls().main_center(), true)
	assert_str(String(_main.game.chick.action())).is_equal("jump")
	await await_millis(120)
	assert_float(_chick().above_head().y).is_greater(1.55)


func test_chick_inside_the_house_stands_on_its_floor() -> void:
	var ground := _chick().position.y
	_main.game.chick.position = GameFixture.nest(_main.game)
	await await_idle_frame()
	assert_float(ground).is_equal(0.0)
	assert_float(_chick().position.y).is_greater(1.0)


func test_escape_leaves_to_menu_and_day_goes_on_after_return() -> void:
	_main.opens_menu = false
	_main.game.chick.position = Vector2(-4, 1.2)
	_main.game.chick.energy.value = 0.7
	var key := InputEventKey.new()
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	_main.get_viewport().push_input(key, true)
	var again := _open_main()
	assert_object(again.game).is_same(_main.game)
	assert_vector(again.game.chick.position).is_equal(Vector2(-4, 1.2))


## Juli jde o srdíčka už v levelu 2 kvůli pavoukovi, Maje až v lese (H247).
func test_hearts_are_shown_from_the_first_map_where_they_can_be_lost() -> void:
	for id: StringName in [&"rainbow", &"red"]:
		Main.chosen = id
		Main.difficulty = GameFixture.difficulty_of(id)
		GameFixture.forget_save()
		_main = _open_main()
		Main.chosen = &"red"
		var hud := _main.get_node("Ui/Hud") as Hud
		await await_idle_frame()
		assert_bool(hud.shows_hearts).is_false()
		GameFixture.go_to_second_map(_main.game)
		await await_idle_frame()
		assert_bool(hud.shows_hearts).is_equal(id == &"red")
		_main.game.visit(&"wolf_forest")
		await await_idle_frame()
		assert_bool(hud.shows_hearts).is_true()
		assert_array([hud.hearts, hud.most_hearts]).is_equal([3, 3])
		_main.game.visit(&"meadow")
		_main.game.chick.hearts.lose()
		await await_idle_frame()
		assert_bool(hud.shows_hearts).is_true()
		assert_array([hud.hearts, hud.most_hearts]).is_equal([2, 3])


## I čtyři srdíčka se vejdou mezi energii a denní pruh.
func test_hearts_do_not_touch_the_energy_or_the_day() -> void:
	var hud := _main.get_node("Ui/Hud") as Hud
	assert_vector(hud.heart_place(0)).is_equal(Vector2(376, 43))
	assert_vector(hud.heart_place(3)).is_equal(Vector2(514, 43))
	# Rámeček energie končí 7 bodů za ukazatelem, denní pruh je od pravého kraje 290 bodů.
	assert_float(hud.heart_place(0).x - Hud.HEART_SIZE).is_greater(84.0 + 250.0 + 7.0)
	assert_float(hud.heart_place(3).x + Hud.HEART_SIZE).is_less(1280.0 - 290.0 - 7.0)


## Každé zvíře má svou bublinu nad sebou, i když jich je najednou víc.
func test_as_many_bubbles_as_the_story_wants() -> void:
	_main.set_process(false)
	var icons := _main.get_node("Ui/AnimalIcons") as Control
	var wanted: Array[Bubble] = [
		Bubble.new(&"fish", Vector3(1, 0, 0)),
		Bubble.new(&"", Vector3.ZERO),
		Bubble.new(&"alert", Vector3(-2, 0, 0)),
	]
	for _i in 20:
		_main._show_bubbles(wanted)
		await await_idle_frame()
	assert_int(icons.get_child_count()).is_equal(3)
	assert_array(_visible_bubbles(icons)).is_equal([&"fish", &"alert"])
	var none: Array[Bubble] = []
	for _i in 60:
		_main._show_bubbles(none)
		await await_idle_frame()
	assert_array(_visible_bubbles(icons)).is_empty()


func _visible_bubbles(icons: Control) -> Array[StringName]:
	var shown: Array[StringName] = []
	for icon: HeadIcon in icons.get_children():
		if icon.visible:
			shown.append(icon._kind)
	return shown


func test_every_icon_exists() -> void:
	var icons: Array[StringName] = [&"button", &"bubble", &"energy", &"sun", &"sleep"]
	icons.append_array([&"dig", &"drink", &"pour", &"jump", &"fly", &"heart", &"water", &"thirsty"])
	icons.append_array([&"push", &"cut", &"key", &"note", &"sickle", &"stick", &"give", &"knock"])
	icons.append_array([&"pet", &"heart_empty", &"joy", &"whistle", &"skip", &"alert", &"worm"])
	icons.append_array([&"rod", &"bite", &"fish"])
	for character: Character in [_main.game.chick, _main.game.meadow.squirrel]:
		for reaction in character.data.reactions:
			if not reaction.icon.is_empty():
				icons.append(reaction.icon)
	for icon in icons:
		(
			assert_bool(ResourceLoader.exists(Icons.FOLDER % icon))
			. override_failure_message(icon)
			. is_true()
		)


func test_tapping_the_chick_pets_it() -> void:
	var camera := _main.get_node("Camera") as Camera3D
	var at := camera.unproject_position(_chick().position + Vector3(0, 0.6, 0))
	_touch(at, true)
	_touch(at, false)
	assert_str(String(_main.game.chick.icon())).is_equal("pet")


func test_every_action_can_be_shown() -> void:
	var characters: Array[Character] = [_main.game.chick, _main.game.meadow.squirrel]
	for character in characters:
		for reaction in character.data.reactions:
			character.brain.stop()
			character.brain.notice(WorldEvent.new(reaction.event, character.position))
			await await_millis(60)
			assert_str(String(character.action())).is_equal(String(reaction.intent))


func test_fallen_acorn_appears_on_the_meadow() -> void:
	var acorns := (_story() as MeadowStory)._acorns
	assert_int(acorns.get_child_count()).is_equal(0)
	_main.game.meadow.water.cups = WaterQuest.NEEDED
	_main.game.tick(AcornQuest.FIRST_DROP + 0.1)
	assert_int(acorns.get_child_count()).is_equal(1)


func test_chick_looks_where_it_walks() -> void:
	_touch(Vector2(300, 400), true)
	_drag(Vector2(200, 400))
	await await_millis(100)
	assert_float(_chick().side).is_equal(-1.0)


func test_only_what_the_chick_hears_makes_a_sound() -> void:
	var sounds := _main.get_node("Sounds") as Sounds
	var before := sounds.played
	var event := WorldEvent.new(&"acorn_fell", Vector2.ZERO, AcornQuest.HEARD_TO)
	sounds.react(event, Vector2(AcornQuest.HEARD_TO + 1.0, 0))
	assert_int(sounds.played).is_equal(before)
	sounds.react(event, Vector2(AcornQuest.HEARD_TO - 1.0, 0))
	assert_int(sounds.played).is_equal(before + 1)


func test_evening_gets_darker_and_day_is_unchanged() -> void:
	assert_bool(Daylight.tint(0.0).is_equal_approx(Color.WHITE)).is_true()
	assert_float(Daylight.tint(1.0).v).is_less(Daylight.tint(0.3).v)


func test_every_story_thing_is_shown_at_the_right_time() -> void:
	var game := _main.game
	var props := (_story() as MeadowStory).props
	assert_int(_visible_in(props)).is_equal(2)
	game.chick.carrying = &"stick"
	await await_idle_frame()
	assert_int(_visible_in(props)).is_equal(1)
	game.chick.carrying = &""
	game.meadow.quest.solve()
	await await_idle_frame()
	assert_int(_visible_in(props)).is_equal(2)
	# Prkénko, otevřený pařez, víko a srp.
	game.meadow.stump.is_open = true
	await await_idle_frame()
	assert_int(_visible_in(props)).is_equal(4)
	game.meadow.stump.sickle_taken = true
	await await_idle_frame()
	assert_int(_visible_in(props)).is_equal(3)


func test_travelling_keeps_only_one_map_in_memory() -> void:
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	GameFixture.go_to_second_map(_main.game)
	await await_idle_frame()
	await await_idle_frame()
	assert_int(_main.find_children("*", "Meadow", true, false).size()).is_equal(1)
	assert_int(_main.find_children("*", "Story", true, false).size()).is_equal(1)
	assert_float(_chick().position.x).is_equal_approx(_main.game.chick.position.x, 0.01)
	_main.game.chick.position = _main.game.map.gates[0].place
	await await_idle_frame()
	await await_idle_frame()
	assert_object(_main.game.level).is_same(_main.game.meadow)
	assert_float(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)).is_less_equal(nodes + 2.0)


func _visible_in(props: StoryProps) -> int:
	var count := 0
	for picture: Sprite3D in props.find_children("*", "Sprite3D", false, false):
		count += int(picture.visible)
	return count
