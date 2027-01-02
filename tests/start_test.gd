extends GdUnitTestSuite
## Spuštění rovnou na zvolené mapě: --map a --at.

const MAIN: PackedScene = preload("res://world/main.tscn")
## Po kolika snímcích.
const SOON := 300


func after_test() -> void:
	Main._paused.clear()
	GameFixture.forget_save()


func _open_main(arguments: PackedStringArray) -> Main:
	var main: Main = auto_free(MAIN.instantiate())
	main.arguments = arguments
	main.save_path = SaveFile.NOWHERE
	main.opens_menu = false
	add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	return main


## Hra se při neznámé mapě ukončí, proto běží v jiném procesu. Kdyby neskončila sama, zavře ji SOON.
func test_unknown_map_is_reported_and_ends_with_an_error_code() -> void:
	var project := ProjectSettings.globalize_path("res://")
	var output: Array = []
	var arguments := ["--headless", "--path", project, "--quit-after", str(SOON)]
	arguments.append_array(["res://world/main.tscn", "--", "--map=nesmysl"])
	assert_int(OS.execute(OS.get_executable_path(), arguments, output, true)).is_equal(1)
	assert_str(output[0]).contains("Mapu „nesmysl“ hra nemá.")
	assert_str(output[0]).not_contains("SCRIPT ERROR")


func test_chosen_place_is_where_the_chick_starts() -> void:
	var game := _open_main(["--map=web_meadow", "--at=frog"]).game
	var frog := game.map.places[&"frog"]
	assert_str(String(game.level.map.resource_path)).contains("web_meadow")
	assert_vector(game.chick.position).is_equal(game.level.nearest_shore(frog))
	assert_float(game.chick.position.distance_to(frog)).is_less(4.0)
	assert_bool(game.is_in_water()).is_false()
	assert_object(game.hatching).is_null()


func test_without_a_known_place_the_chick_starts_at_the_door() -> void:
	for arguments: PackedStringArray in [["--map=wolf_forest"], ["--map=wolf_forest", "--at=nic"]]:
		var game := _open_main(arguments).game
		assert_vector(game.chick.position).is_equal(game.map.door)


## Klíč od myšky dostane kuřátko u pasti jen při prohlížení, v medvědím lese už je vlk volný.
func test_later_maps_start_with_what_the_story_gives_before() -> void:
	var forest := _open_main(["--map=wolf_forest", "--at=wolf"]).game
	assert_array(forest.chick.things).contains_exactly_in_any_order([&"sickle", &"feather", &"key"])
	assert_bool(forest.wolf.is_shown()).is_false()
	Main._paused.clear()
	var bear := _open_main(["--map=bear_forest", "--at=log"]).game
	assert_array(bear.chick.things).contains_exactly([&"feather", &"whistle"])
	assert_array(bear.chick.deeds).contains(
		[&"trap_open", Friend.FREE, &"wolf_free", &"saw_forest"]
	)
	assert_float(bear.chick.position.distance_to(bear.map.places[&"log"])).is_less(4.0)
	assert_bool(bear.friend.is_shown()).is_true()


func test_sickle_from_the_visit_is_the_only_one() -> void:
	var game := GameFixture.new_game()
	game.visit(&"web_meadow")
	game.visit(&"meadow")
	game.meadow.stump.is_open = true
	game.chick.position = game.map.stump + Vector2(0, game.map.stump_radius + 0.5)
	assert_str(String(game.context())).is_not_equal("sickle")
	game.act()
	GameFixture.run(game, 2.0)
	assert_int(game.chick.things.count(&"sickle")).is_equal(1)


func test_return_from_the_menu_changes_nothing() -> void:
	var arguments: PackedStringArray = ["--map=web_meadow", "--at=frog"]
	var main := _open_main(arguments)
	var game := main.game
	var place := game.map.door + Vector2(1, 0)
	game.chick.position = place
	game.chick.things.clear()
	main.leave_to_menu()
	var again := _open_main(arguments).game
	assert_object(again).is_same(game)
	assert_vector(again.chick.position).is_equal(place)
	assert_array(again.chick.things).is_empty()
