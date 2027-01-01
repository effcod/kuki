extends GdUnitTestSuite
## Zadání 009: líhnutí v domečku.

const MAIN: PackedScene = preload("res://world/main.tscn")
const TICK := 1.0 / 30.0
## Tak dlouho může úvod nejvýš trvat, i když hráč nic nedělá. Bylo 90 s, od H138 vajíčko
## na každé ze tří ťuknutí čeká až 12 s. Kdo ťuká, má úvod kratší než dřív.
const LONGEST := 100.0
const LONGEST_WITH_TAPS := 66.0

var _game: Game
var _heard: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_heard.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _heard.append(event.kind))
	_game.hatch()


func after_test() -> void:
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


## Pustí děj až k danému kroku, bez jména až do konce. Vrátí, kolik vteřin to trvalo.
func _run_to(step: StringName) -> float:
	var seconds := 0.0
	while _game.hatching and _game.hatching.step() != step and seconds < 2.0 * LONGEST:
		_game.tick(TICK)
		seconds += TICK
	return seconds


func _open_main(chick: StringName = &"red") -> Main:
	Main.chosen = chick
	Main.difficulty = GameFixture.difficulty_of(chick)
	var main: Main = auto_free(MAIN.instantiate())
	main.save_path = GameFixture.save_path()
	main.opens_menu = false
	add_child(main)
	GameFixture.keep_assets()
	return main


func test_story_plays_by_itself_in_the_right_order() -> void:
	assert_float(_run_to(&"")).is_less(LONGEST)
	var expected: Array[StringName] = [
		&"egg_peeped",
		&"shell_cracked_1",
		&"shell_cracked_2",
		&"shell_cracked_3",
		&"head_popped",
		&"shell_broke",
		&"called",
		&"photo_seen",
		&"owl_hooted",
		&"sobbed_1",
		&"photo_changed",
	]
	var last := -1
	for kind in expected:
		var at := _heard.find(kind)
		assert_int(at).override_failure_message(kind).is_greater(last)
		last = at


func test_egg_waits_for_three_taps() -> void:
	_run_to(&"crack")
	for i in Hatching.CRACKS_NEEDED:
		# Bez ťuknutí se dlouho nic nestane.
		GameFixture.run(_game, 10.0)
		assert_int(_game.hatching.cracks).is_equal(i)
		_game.act()
		assert_int(_game.hatching.cracks).is_equal(i + 1)
		# Druhé ťuknutí hned po prvním nic nepřidá.
		_game.act()
	assert_str(String(_game.hatching.step())).is_equal("peek")


func test_egg_nobody_taps_cracks_by_itself() -> void:
	_run_to(&"crack")
	for i in Hatching.CRACKS_NEEDED:
		assert_int(_game.hatching.cracks).is_equal(i)
		GameFixture.run(_game, Hatching.CRACK_SECONDS + 0.05)
	assert_str(String(_game.hatching.step())).is_equal("peek")


func test_tapping_makes_the_story_shorter() -> void:
	var seconds := 0.0
	while _game.hatching:
		_game.help()
		_game.tick(TICK)
		seconds += TICK
	assert_float(seconds).is_less(LONGEST_WITH_TAPS)


func test_egg_answers_a_tap_from_the_very_beginning() -> void:
	GameFixture.run(_game, 1.0)
	_game.act()
	assert_array(_heard).contains_exactly([&"egg_tapped"])
	assert_int(_game.hatching.cracks).is_equal(0)
	_run_to(&"wobble")
	GameFixture.run(_game, 0.6)
	_game.act()
	assert_int(_game.hatching.cracks).is_equal(1)


func test_chick_stays_inside_the_house() -> void:
	while _game.hatching:
		_game.tick(TICK, Vector2.DOWN)
		assert_bool(_game.map.is_on_home(_game.chick.position)).is_true()


func test_petting_comforts_the_crying_chick() -> void:
	_run_to(&"cry")
	GameFixture.run(_game, 1.0)
	assert_str(String(_game.chick.icon())).is_equal("sad")
	_game.pet()
	assert_str(String(_game.chick.icon())).is_equal("pet")
	assert_float(_run_to(&"sleep")).is_less(Hatching.COMFORT_SECONDS + 0.2)


func test_petting_does_nothing_at_other_times() -> void:
	_run_to(&"see_photo")
	_game.pet()
	assert_bool(_game.hatching.is_comforted).is_false()


func test_evening_is_dark_and_morning_is_bright() -> void:
	assert_float(_game.darkness()).is_greater(0.5)
	_run_to(&"dawn")
	assert_float(_game.darkness()).is_greater(0.9)
	_run_to(&"wonder")
	assert_float(_game.darkness()).is_equal(0.0)


## Kolik má energie, když vajíčko praskne samo, hlídá lonely_egg_test.gd.
func test_first_day_starts_with_full_energy_and_is_saved() -> void:
	_run_to(&"crack")
	for _i in Hatching.CRACKS_NEEDED:
		_game.act()
		GameFixture.run(_game, 1.0)
	_run_to(&"")
	assert_int(_game.clock.day).is_equal(1)
	assert_float(_game.clock.time).is_less(0.01)
	assert_float(_game.chick.energy.value).is_equal(Energy.FULL)
	assert_bool(_game.map.is_in_home(_game.chick.position)).is_true()
	assert_bool(_game._night.is_offered(_game.level)).is_false()
	assert_bool(GameFixture.load_game().is_new).is_false()


func test_unfinished_story_is_not_saved() -> void:
	_run_to(&"sleep")
	assert_bool(GameFixture.load_game().is_new).is_true()


func test_skipping_leads_straight_to_the_morning() -> void:
	_game.hatching.skip()
	_game.tick(TICK)
	assert_object(_game.hatching).is_null()
	assert_float(_game.darkness()).is_equal(0.0)
	assert_bool(GameFixture.load_game().is_new).is_false()


func test_player_can_walk_out_after_the_story() -> void:
	_game.hatching.skip()
	_game.tick(TICK)
	var gap := _game.map.door - _game.chick.position
	GameFixture.run(_game, 4.0, gap.normalized())
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()


func test_new_game_opens_with_hatching_for_both_chicks() -> void:
	for chick: StringName in Main.SAVES:
		GameFixture.forget_save()
		var main := _open_main(chick)
		assert_object(main.game.hatching).is_not_null()
		assert_bool((main.get_node("Chick") as ChickBody).visible).is_true()
		await await_idle_frame()
		# Dokud je vajíčko celé, kuřátko v něm není vidět.
		assert_bool((main.get_node("Chick") as ChickBody).visible).is_false()


func test_saved_game_opens_without_hatching() -> void:
	_run_to(&"")
	assert_object(_open_main().game.hatching).is_null()


func test_photo_has_an_egg_only_in_the_evening() -> void:
	GameFixture.forget_save()
	var main := _open_main()
	await await_idle_frame()
	var photo := main._hatching._photo
	assert_bool(photo.visible).is_true()
	while not main.game.hatching.has_reached(&"wonder"):
		main.game.tick(TICK)
	await await_idle_frame()
	assert_bool(photo.visible).is_false()


func test_after_the_story_everything_is_back_to_normal() -> void:
	GameFixture.forget_save()
	var main := _open_main()
	await await_idle_frame()
	var skip := InputEventScreenTouch.new()
	var controls := main.get_node("Ui/Controls") as Controls
	skip.position = controls.skip_center()
	skip.pressed = true
	main.get_viewport().push_input(skip, true)
	await await_idle_frame()
	await await_idle_frame()
	var body := main.get_node("Chick") as ChickBody
	assert_object(main.game.hatching).is_null()
	assert_bool(body.visible).is_true()
	assert_vector(body.scale).is_equal(Vector3.ONE)
	assert_bool(controls.is_story).is_false()
	assert_int(main.find_children("*", "HatchingView", true, false).size()).is_equal(0)


func test_leaving_to_menu_keeps_the_place_in_the_story() -> void:
	GameFixture.forget_save()
	var main := _open_main()
	while main.game.hatching.step() != &"see_photo":
		main.game.tick(TICK)
	main.leave_to_menu()
	var again := _open_main()
	assert_str(String(again.game.hatching.step())).is_equal("see_photo")
