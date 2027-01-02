extends GdUnitTestSuite
## Voda pro veverku, kámen s dřívkem a pavučina v uložené hře (docs/specs/075-squirrel-water.md)
## a co se s nimi stane, když se v ladění změní jejich počty.

var _game: Game


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	GameFixture.forget_save()


## Hra přečtená ze souboru. Co v changes není, má začátek hry.
func _load(changes: Dictionary) -> void:
	var source := SaveData.new().to_dictionary()
	source["day"] = 4
	source.merge(changes, true)
	var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(source))
	file.close()
	_game = GameFixture.load_game()


func _reload() -> void:
	_game._save()
	_game = GameFixture.load_game()


func _push_stone() -> void:
	_game.chick.position = _game.meadow.stone.position + Vector2(0, _game.meadow.stone.radius + 0.4)
	assert_str(String(_game.context())).is_equal("push")
	_game.act()
	GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 0.1)


func _cut_web() -> void:
	_game.chick.position = _game.map.places[WebLevel.WEB] + Vector2(0, 1.5)
	assert_str(String(_game.context())).is_equal("cut")
	_game.act()
	GameFixture.run(_game, Level.CUT_SECONDS + 0.1)


## Počty v ladění někdo zvýšil: hotové věci mají v uložené hře méně, než je teď potřeba.
func test_finished_things_stay_finished_when_the_numbers_grow() -> void:
	_load(
		{
			"map": "web_meadow",
			"water_done": true,
			"poured_on": 3,
			"thirsty_on": 5,
			"stone_rolled": true,
			"deeds": ["mouse_free"]
		}
	)
	for _i in 2:
		assert_bool(_game.meadow.water.solved and _game.meadow.water.is_full()).is_true()
		assert_int(_game.meadow.water.thirsty_on).is_equal(5)
		assert_bool(_game.meadow.stone_quest.solved).is_true()
		assert_bool((_game.level as WebLevel).is_mouse_free()).is_true()
		_reload()


## Počty někdo snížil: rozdělané věci se samy nedodělají, ale stačí k nim jednou přijít.
func test_unfinished_things_need_one_more_go_when_the_numbers_shrink() -> void:
	_load(
		{
			"map": "web_meadow",
			"things": ["sickle"],
			"water_cups": 9,
			"stone_tries": 9,
			"web_cuts": 9
		}
	)
	assert_bool(_game.meadow.water.solved or _game.meadow.water.is_full()).is_false()
	assert_bool(_game.meadow.stone_quest.solved).is_false()
	assert_bool((_game.level as WebLevel).is_mouse_free()).is_false()
	_cut_web()
	assert_bool((_game.level as WebLevel).is_mouse_free()).is_true()
	# Z volné myšky se nejdřív doraduje.
	GameFixture.run(_game, 3.0)
	_game.visit(&"meadow")
	_push_stone()
	assert_bool(_game.meadow.stone_quest.solved).is_true()
	_game.meadow.water.pour()
	assert_bool(_game.meadow.water.solved and _game.meadow.water.is_full()).is_true()


## Den, kdy si veverka řekne znovu, se uloží hned s nalitím a prázdné korýtko zůstane prázdné.
func test_the_day_of_the_next_water_survives_saving() -> void:
	_load({"water_cups": WaterQuest.NEEDED - 1, "sickle_taken": true})
	_game.chick.position = _game.map.bowl + Vector2(-0.2, 0.9)
	_game.chick.carrying = &"water"
	_game.act()
	GameFixture.run(_game, MeadowLevel.POUR_SECONDS + 0.1)
	var thirsty_on := _game.meadow.water.thirsty_on
	while _game.clock.day < thirsty_on:
		# Uložené to má už po nalití, další uložení je až po probuzení.
		_game = GameFixture.load_game()
		assert_int(_game.meadow.water.thirsty_on).is_equal(thirsty_on)
		assert_bool(_game.meadow.water.is_full()).is_true()
		_game._night.skip_to_morning()
		_game._prepare_morning()
		_game._save()
	_game = GameFixture.load_game()
	assert_bool(_game.meadow.water.is_full()).is_false()
	assert_bool(_game.meadow.water.solved).is_true()
	assert_float(_game.meadow.water.level()).is_equal(0.0)
	assert_str(String(_game.meadow.squirrel.wish)).is_equal("thirsty")
