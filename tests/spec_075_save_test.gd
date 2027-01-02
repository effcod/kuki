extends GdUnitTestSuite
## Uložené hry, ve kterých veverka chtěla tři vody, kámen s dřívkem osm strčení a pavučina tři
## říznutí (docs/specs/075-squirrel-water.md), a co se stane, když se ty počty znovu změní.

const BEFORE := 12

var _game: Game


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	GameFixture.forget_save()


## Hra přečtená ze souboru, jak ji uložila daná verze. Co v changes není, má začátek hry.
func _load(version: int, changes: Dictionary) -> void:
	var source := SaveData.new().to_dictionary()
	source["version"] = version
	source["day"] = 4
	if version <= BEFORE:
		for key: String in ["water_done", "poured_on", "thirsty_on", "stone_rolled"]:
			source.erase(key)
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


func test_any_water_from_an_older_game_is_the_first_water() -> void:
	var days := Tuning.THIRSTY_AFTER_DAYS
	for cups: int in [1, 2, 3]:
		_load(BEFORE, {"water_cups": cups})
		for is_again: bool in [false, true]:
			var water := _game.meadow.water
			assert_bool(water.solved).is_true()
			assert_bool(water.is_full()).is_true()
			assert_str(String(_game.meadow.squirrel.wish)).is_not_equal("thirsty")
			# O další si neřekne hned a při každém načtení vyjde stejný den.
			assert_int(water.thirsty_on).is_between(4 + days.x, 4 + days.y)
			var thirsty_on := water.thirsty_on
			_game = GameFixture.load_game()
			assert_int(_game.meadow.water.thirsty_on).is_equal(thirsty_on)
			_reload()
	_load(BEFORE, {"water_cups": 0})
	assert_bool(_game.meadow.water.solved).is_false()
	assert_str(String(_game.meadow.squirrel.wish)).is_equal("thirsty")


func test_stone_pushed_in_an_older_game_can_be_finished() -> void:
	for tries in range(1, 8):
		_load(BEFORE, {"water_cups": 3, "stone_tries": tries})
		assert_bool(_game.meadow.stone_quest.solved).is_false()
		var left := StoneQuest.NEEDED - _game.meadow.stone_quest.tries
		assert_int(left).is_between(1, StoneQuest.NEEDED)
		assert_vector(_game.meadow.stone.position).is_equal(_game.map.stone)
		assert_bool(_game.meadow.stick.is_free).is_false()
		for _i in left:
			_push_stone()
		assert_bool(_game.meadow.stone_quest.solved).is_true()
		assert_bool(_game.meadow.stick.is_free).is_true()


func test_stone_rolled_in_an_older_game_stays_rolled() -> void:
	_load(BEFORE, {"water_cups": 3, "stone_tries": 8})
	for _i in 2:
		assert_bool(_game.meadow.stone_quest.solved).is_true()
		assert_bool(_game.meadow.stick.is_free).is_true()
		assert_vector(_game.meadow.stone.position).is_not_equal(_game.map.stone)
		_reload()


## Dvě říznutí dnes stačí. Kdyby se tak staré číslo jen přečetlo, myška by byla volná bez skutku,
## srp by se nezlomil a hráč by se zasekl.
func test_mouse_caught_in_an_older_game_can_be_freed() -> void:
	for cuts: int in [1, 2]:
		_load(
			BEFORE,
			{
				"map": "web_meadow",
				"sickle_taken": true,
				"things": ["sickle"],
				"deeds": ["branch_cut"],
				"web_cuts": cuts
			}
		)
		var level := _game.level as WebLevel
		assert_bool(level.is_mouse_free()).is_false()
		var left := WebLevel.WEB_CUTS - level.web_cuts
		assert_int(left).is_between(1, WebLevel.WEB_CUTS)
		for _i in left:
			_cut_web()
		assert_bool(level.is_mouse_free()).is_true()
		assert_array(_game.chick.deeds).contains([&"mouse_free"])
		assert_array(_game.chick.things).not_contains([&"sickle"])
		_reload()
		assert_bool((_game.level as WebLevel).is_mouse_free()).is_true()


func test_mouse_freed_in_an_older_game_stays_free() -> void:
	# Verze 8 skutky neznala, myšku prozradí jen pavučina.
	for version: int in [8, BEFORE]:
		_load(version, {"map": "web_meadow", "sickle_taken": true, "web_cuts": 3})
		for _i in 2:
			assert_bool((_game.level as WebLevel).is_mouse_free()).is_true()
			assert_array(_game.chick.deeds).contains([&"mouse_free"])
			_reload()


## Počty v ladění někdo zvýšil: hotové věci mají v uložené hře méně, než je teď potřeba.
func test_finished_things_stay_finished_when_the_numbers_grow() -> void:
	_load(
		SaveData.VERSION,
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
		SaveData.VERSION,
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
	_load(SaveData.VERSION, {"water_cups": WaterQuest.NEEDED - 1, "sickle_taken": true})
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
