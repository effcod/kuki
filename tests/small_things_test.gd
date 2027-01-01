extends GdUnitTestSuite
## Drobnosti z průchodu hrou do konce levelu 3 (H270 až H273) a podrost v medvědím lese (H274).

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const SCREEN := Vector2i(1280, 720)

var _game: Game
var _heard: Array[StringName] = []


func before_test() -> void:
	_start(&"red")


func after_test() -> void:
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


func _start(chick: StringName) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load(Main.CHICK % chick)
	_game = GameFixture.open(data)
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))


func _open_main(chick: StringName, map: StringName) -> Main:
	Main.chosen = chick
	Main.difficulty = GameFixture.difficulty_of(chick)
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = SCREEN
	add_child(screen)
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	main.opens_menu = false
	screen.add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	main.game.visit(map)
	main._show_map()
	return main


func _hides(chick: Character, mouse: Character) -> bool:
	var away := chick.position - mouse.position
	return absf(away.x) < 1.0 and away.y > 0.0 and away.y < Friend.HIDES.y


## Kdo přijde k pavučině nebo ke hnízdu zdola, vidí myšku vedle kuřátka, ne za ním.
func test_mouse_steps_out_from_behind_the_chick() -> void:
	for chick in CHICKS:
		_start(chick)
		_game.visit(&"web_meadow")
		var level := _game.level as WebLevel
		_game.chick.things.append(&"sickle")
		_game.chick.position = level.map.places[&"web"] + Vector2(0, 1.9)
		while not level.is_mouse_free():
			_game.act()
			GameFixture.run(_game, 0.3)
		GameFixture.run(_game, 0.7)
		assert_bool(level.mouse.brain.is_holding()).is_true()
		assert_bool(_hides(_game.chick, level.mouse)).is_false()
		# A totéž u hnízda, kde kuřátku dává klíč.
		var trail := level.map.trails[&"to_nest"]
		level.mouse.brain.stop()
		level.mouse.position = trail[-1]
		level.guide._next = trail.size()
		_game.chick.position = trail[-1] + Vector2(0.1, 1.2)
		GameFixture.run(_game, 0.6)
		assert_bool(level.key_given).is_false()
		assert_bool(_hides(_game.chick, level.mouse)).is_false()
		GameFixture.run(_game, 2.0)
		assert_bool(level.key_given).is_true()


func test_bubble_of_an_animal_never_covers_the_one_above_the_chick() -> void:
	for chick in CHICKS:
		var main := _open_main(chick, &"web_meadow")
		var level := main.game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.guide._next = level.map.trails[&"to_nest"].size()
		level.mouse.position = Vector2(-14, 8.7)
		main.game.chick.position = Vector2(-13.9, 9.9)
		main.game.chick.energy.value = 0.24
		main._camera.jump_to(main.game.chick.position)
		var both := 0
		for _i in 30:
			main._process(TICK)
			for icon: HeadIcon in main._animal_icons.get_children():
				if icon.visible and main._chick_icon.visible:
					both += 1
					# Bublina dojíždí na místo plynule, o pár bodů se proto dotknout může.
					var overlap := icon.area().intersection(main._chick_icon.area())
					assert_float(minf(overlap.size.x, overlap.size.y)).is_less(8.0)
		assert_int(both).is_greater(10)


func _hold(seconds: float) -> void:
	_game.chick.brain.start(Intent.new(&"enjoy", 60, seconds, seconds))


func test_press_during_a_short_action_is_done_right_after_it() -> void:
	_game.chick.position = FoodFixture.grass(_game)
	_hold(0.6)
	_game.act()
	GameFixture.run(_game, 0.3)
	assert_str(String(_game.chick.action())).is_equal("enjoy")
	GameFixture.run(_game, 0.5)
	assert_str(String(_game.chick.action())).is_equal("dig")
	GameFixture.run(_game, 3.0)
	_hold(0.6)
	_game.jump()
	assert_bool(_game.chick.leap.is_airborne()).is_false()
	GameFixture.run(_game, 0.7)
	assert_bool(_game.chick.leap.is_airborne()).is_true()


## Dvojí ťuknutí nehrabe dvakrát a starý stisk už neplatí. Kdo zmáčkl měsíc, usne hned potom,
## i když kuřátko zrovna něco dodělávalo (H438).
func test_press_is_not_remembered_when_it_would_surprise() -> void:
	_game.chick.position = FoodFixture.grass(_game)
	_game.act()
	GameFixture.run(_game, 0.3)
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS)
	assert_str(String(_game.chick.action())).is_not_equal("dig")
	GameFixture.run(_game, 3.0)
	_hold(Game.REMEMBERS_PRESS + 0.5)
	_game.act()
	_game.jump()
	GameFixture.run(_game, Game.REMEMBERS_PRESS + 0.8)
	assert_bool(_game.chick.leap.is_airborne()).is_false()
	GameFixture.stand_by_nest(_game)
	assert_str(String(_game.context())).is_equal("sleep")
	_hold(0.3)
	_game.act()
	assert_bool(_game.is_sleeping()).is_false()
	GameFixture.run(_game, 0.6)
	assert_bool(_game.is_sleeping()).is_true()


func test_chick_is_seen_through_the_big_oak() -> void:
	for chick in CHICKS:
		var main := _open_main(chick, &"meadow")
		var tree := main._meadow._tree
		var at := main.game.map.tree
		for gap: Vector2 in [
			Vector2(0, -1.5), Vector2(-1.5, -3.6), Vector2(0, 2.0), Vector2(5, -1)
		]:
			main.game.chick.position = at + gap
			for _i in 20:
				main._show_world(TICK)
			var is_behind := gap.y < 0.0 and absf(gap.x) < 2.0
			assert_float(tree.modulate.a).is_equal_approx(0.6 if is_behind else 1.0, 0.01)
			assert_bool(tree.alpha_cut == SpriteBase3D.ALPHA_CUT_DISABLED).is_equal(is_behind)


## Korýtko se zrním stojí v domečku vpravo vzadu. Na podlaze před ním se stát dá.
func test_nobody_stands_in_the_feeder() -> void:
	var map := _game.map
	for feeder: Vector2 in [Vector2(-8.8, -5.5), Vector2(-8.6, -5.2), Vector2(-8.4, -5.0)]:
		assert_bool(map.is_in_home(feeder)).is_false()
	for place: StringName in [&"room_right", &"room_left", &"room_photo", &"room_door"]:
		assert_bool(map.is_on_home(map.places[place])).override_failure_message(place).is_true()
	_game.chick.remember(Friend.JOINS_AFTER)
	for at: Vector2 in [Vector2(-10.05, -5.0), Vector2(-9.6, -4.7), Vector2(-9.3, -4.5)]:
		_game.chick.position = at
		_game.friend.arrive()
		GameFixture.run(_game, 3.0)
		var friend := _game.friend.chick.position
		assert_bool(friend.x > -9.0 and friend.y < -5.0).is_false()


func test_bush_with_the_rod_rustles_until_it_is_cut() -> void:
	_game.visit(&"wolf_forest")
	_game.chick.things.erase(&"sickle")
	var bush := _game.map.places[&"bush"]
	_game.chick.position = bush + Vector2(3.5, 2.5)
	GameFixture.run(_game, 1.0)
	# Bez srpu by upozorňoval na něco, co ještě nejde.
	assert_array(_heard).not_contains([&"bush_rustled"])
	_game.chick.things.append(&"sickle")
	GameFixture.run(_game, ForestLevel.BUSH_RUSTLES_EVERY + 1.0)
	assert_int(_heard.count(&"bush_rustled")).is_equal(2)
	_game.chick.position = Vector2(-6.9, -4.7)
	assert_str(String(_game.context())).is_equal("cut")
	_game.act()
	GameFixture.run(_game, 4.0)
	_heard.clear()
	_game.chick.position = bush + Vector2(3.5, 2.5)
	GameFixture.run(_game, ForestLevel.BUSH_RUSTLES_EVERY + 1.0)
	assert_array(_heard).not_contains([&"bush_rustled"])


## Kolem medvěda něco roste, ale nic, za čím by se kuřátko ztratilo nebo co by vypadalo jako úkryt.
func test_undergrowth_livens_up_the_bear_forest() -> void:
	var main := _open_main(&"red", &"bear_forest")
	var map := main.game.map
	var bear := map.places[&"bear"]
	assert_int(map.undergrowth.size()).is_greater(20)
	var near := 0
	for picture: String in main._meadow._plants.crowds:
		if picture.contains("spruce"):
			continue
		for plant in main._meadow._plants.crowds[picture]:
			if Vector2(plant.x, plant.y).distance_to(bear) < 7.0:
				near += 1
				var height := main._meadow._plants._grass.height(picture, absf(plant.z))
				assert_float(height).is_less(0.85)
	assert_int(near).is_greater(70)
	for place in map.undergrowth:
		assert_float(place.distance_to(bear)).is_greater(2.0)
		for thing in map.scenery:
			if thing.picture == "scenery/bear_prints":
				var gap := (place - thing.position).abs()
				(
					assert_bool(gap.x > 1.6 or gap.y > 0.9)
					. override_failure_message(str(place))
					. is_true()
				)
		for id in map.places:
			if id.begins_with("burrow"):
				assert_float(place.distance_to(map.places[id])).is_greater(2.0)
	# Do překážek podrost nepřibyl, honička je stejná. Tři z nich jsou kameny k odvalení.
	assert_int(map.obstacles.size()).is_equal(103)
