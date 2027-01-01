extends GdUnitTestSuite
## Náročnost si hráč vybírá pro kterékoli kuřátko (H340). Že na kuřátku nezávisí, se zkouší tady,
## co která náročnost dělá, hlídá spec_030_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]


func after_test() -> void:
	GameFixture.forget_everything()


func _chick(id: StringName) -> ChickData:
	return load("res://content/chicks/%s/chick.tres" % id)


func _open(id: StringName, difficulty: StringName) -> Game:
	return Game.new(_chick(id), SaveFile.new(GameFixture.save_path()), difficulty)


func test_both_difficulties_have_their_file_and_differ_in_everything() -> void:
	for id in DifficultyData.ALL:
		assert_str(String(DifficultyData.open(id).id)).is_equal(String(id))
		assert_bool(ResourceLoader.exists(Icons.FOLDER % id)).is_true()
	var easy := DifficultyData.open(DifficultyData.EASY)
	var hard := DifficultyData.open(DifficultyData.HARD)
	for property in easy.get_property_list():
		if int(str(property["usage"])) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var name := str(property["name"])
			assert_bool(easy.get(name) == hard.get(name)).override_failure_message(name).is_false()
	assert_str(String(DifficultyData.open(&"nesmysl").id)).is_equal("easy")


func test_chicks_differ_only_in_looks() -> void:
	var same: Array[String] = ["radius", "walk_speed", "hearing", "energy_per_walking_second"]
	for property in same:
		assert_bool(_chick(&"red").get(property) == _chick(&"rainbow").get(property)).is_true()


## Stejná náročnost dá oběma kuřátkům stejnou hru, srdíčka mají dál barvu kuřátka.
func test_rules_follow_the_difficulty_and_hearts_the_chick() -> void:
	for id in CHICKS:
		for difficulty in DifficultyData.ALL:
			GameFixture.forget_save()
			var is_hard := difficulty == DifficultyData.HARD
			var game := _open(id, difficulty)
			var energy := game.chick.energy.value
			game.chick.position = game.map.door
			GameFixture.run(game, 1.0, Vector2.DOWN)
			var spent := energy - game.chick.energy.value
			assert_float(spent).is_equal_approx(0.0056 if is_hard else 0.00467, 0.0003)
			assert_float(game.chick.hunger.reminds_below).is_equal(0.3 if is_hard else 0.5)
			assert_int(game.meadow.rocks.pushes(0).x).is_equal(6 if is_hard else 5)
			game.chick.position = game.map.stone + Vector2(0, 1.1)
			game.meadow.stone_quest.tries = 1
			assert_bool(game.meadow.pushes == Vector2i.ZERO).is_equal(is_hard)
			game.visit(&"web_meadow")
			assert_bool(game.level.hits.has(&"spider_bit")).is_equal(is_hard)
			assert_int(game.level.song.hint()).is_equal(-1 if is_hard else 6)
			game.visit(&"wolf_forest")
			var throws := ForestLevel.BITE_THROWS * (1.4 if is_hard else 1.0)
			assert_float(game.level.hits[&"bitten"]).is_equal_approx(throws, 0.001)
			var heart := "heart" if id == &"red" else "heart_rainbow"
			assert_str(String((game.chick.data as ChickData).heart)).is_equal(heart)


func test_difficulty_stays_with_the_saved_game() -> void:
	for id in CHICKS:
		for difficulty in DifficultyData.ALL:
			GameFixture.forget_save()
			_open(id, difficulty)._save()
			for other in DifficultyData.ALL:
				var again := _open(id, other)
				assert_str(String(again.chick.rules.id)).is_equal(String(difficulty))
				again._save()


## Do verze 10 náročnost určovalo kuřátko. Rozehraná hra zůstane těžká jako dřív.
func test_older_save_keeps_the_difficulty_it_was_played_with() -> void:
	var old := SaveData.new().to_dictionary()
	old["version"] = 10
	old["day"] = 7
	old.erase("difficulty")
	for id in CHICKS:
		var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
		file.store_string(JSON.stringify(old))
		file.close()
		var game := _open(id, DifficultyData.EASY)
		assert_int(game.clock.day).is_equal(7)
		assert_str(String(game.chick.rules.id)).is_equal("hard" if id == &"red" else "easy")


func test_nonsense_difficulty_does_not_break_the_save() -> void:
	for nonsense: Variant in ["nesmysl", "", 7, null, [], {}]:
		var source := SaveData.new().to_dictionary()
		source["difficulty"] = nonsense
		var content: Dictionary = JSON.parse_string(JSON.stringify(source))
		assert_str(String(SaveData.from_dictionary(content).difficulty)).is_empty()
