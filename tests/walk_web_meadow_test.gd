extends GdUnitTestSuite
## Náhodná chůze po mapě web_meadow: nikde neprojde překážkou, nevypadne ven a nezasekne se.


func after() -> void:
	GameFixture.forget_save()


func test_random_walk_never_enters_obstacle_or_leaves_or_gets_stuck() -> void:
	var game := GameFixture.new_game()
	GameFixture.go_to_second_map(game)
	assert_str(String(game.map.resource_path.get_base_dir().get_file())).is_equal("web_meadow")
	assert_str(GameFixture.random_walk(game)).is_empty()
