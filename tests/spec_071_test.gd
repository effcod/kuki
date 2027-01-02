extends MainButtonSuite
## Jediné bílé pírko leží za lekníny (docs/specs/071-one-white-feather.md): vezme se chůzí, neztratí
## se a nikdy nejsou dvě.

const ON_THE_SHORE := Vector2(19.6, 0.2)


func _feathers() -> int:
	return _chick().leap.feathers


func _lies_there() -> bool:
	_step()
	return _main._story._white_feather.visible and _game.level.offers_white_feather


func _go_to_the_lake() -> void:
	_game.visit(&"web_meadow")
	_main._show_map()
	_step(1.0)


## Ťuknutím z břehu. Hned potom hra spadne a po načtení je všechno, jak bylo.
func test_feather_behind_the_pads_is_taken_on_foot_and_saved_at_once(
	id: StringName, _test_parameters := [[&"red"], [&"rainbow"]]
) -> void:
	GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)._save()
	_open(LOADED, id)
	assert_bool(_lies_there()).is_false()
	_go_to_the_lake()
	_put(ON_THE_SHORE)
	_step(1.0)
	assert_float(_main._hud.feathers.width()).is_equal(0.0)
	assert_bool(_lies_there()).is_true()
	_tap(_main._camera.unproject_position(_main._story.white_feather_at()))
	for _i in 300:
		_step()
		if _feathers() > 0:
			break
	assert_int(_feathers()).is_equal(1)
	assert_int(_seen.count(WhiteFeather.FOUND)).is_equal(1)
	assert_str(_doing()).is_equal(&"enjoy")
	_open(LOADED, id)
	assert_int(_feathers()).is_equal(1)
	_go_to_the_lake()
	assert_bool(_lies_there()).is_false()
	# Porážka vrátí kuřátko na začátek levelu, pírko mu nevezme.
	_game._come_back()
	assert_int(_feathers()).is_equal(1)
	# Patří jen tomuhle kuřátku a s novým začátkem zmizí.
	GameFixture.forget_save()
	_open(LOADED, id)
	assert_int(_feathers()).is_equal(0)
	_go_to_the_lake()
	assert_bool(_lies_there()).is_true()


## Z posledního leknínu je vidět a leží před cestou do vlčího lesa.
func test_feather_is_seen_from_the_last_pad() -> void:
	_open(&"web_meadow")
	var map := _game.map
	var pad := map.pads[map.straight_crossing[-1]]
	_game.level.song.verses = map.songs.size()
	_put(Vector2(pad.x, pad.y))
	_step(2.0)
	var screen := _main.get_viewport().get_visible_rect()
	var at := _main._camera.unproject_position(_main._story.white_feather_at())
	assert_bool(screen.grow(-60.0).has_point(at)).is_true()
	assert_float(map.white_feather.x).is_greater(pad.x)
	assert_float(map.white_feather.x).is_less(map.gates[1].place.x)


## Kdo je v příběhu dál, nebo ho dohrál, se pro pírko vrátí a dostane ho.
func test_player_further_in_the_story_can_come_back_for_it(
	is_finished: bool, chick: StringName, _test_parameters := [[false, &"red"], [true, &"rainbow"]]
) -> void:
	StorySaves.put(StorySaves.after_the_finale() if is_finished else StorySaves.after_the_trap())
	var bot := StoryBot.new()
	bot.open(chick, DifficultyData.EASY, GameFixture.save_path())
	bot.travel_to(&"wolf_forest")
	bot.travel_to(&"web_meadow")
	assert_str(bot.trouble).is_empty()
	assert_int(bot.game.chick.leap.feathers).is_equal(0)
	assert_bool(bot.walk_to(bot.game.map.white_feather, 0.5)).is_true()
	assert_int(bot.game.chick.leap.feathers).is_equal(1)
	bot.restart()
	assert_int(bot.game.chick.leap.feathers).is_equal(1)
