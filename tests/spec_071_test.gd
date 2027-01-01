extends MainButtonSuite
## Jediné bílé pírko leží za lekníny (docs/specs/071-one-white-feather.md): vezme se chůzí, neztratí
## se a nikdy nejsou dvě, ani ve hře z 0.3.0, kde druhé leželo na louce.

const OLD := "res://tests/saves/%s.json"
const MEADOW_DEED := "white_feather_meadow"
const LAKE_DEED := "white_feather_web_meadow"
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


## Uloží hru z 0.3.0, ve které má kuřátko tyhle skutky.
func _save_0_3_0(deeds: Array) -> void:
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD % "0.2.0/trained"))
	var all: Array = saved["deeds"]
	all.append_array(deeds)
	saved["version"] = 12
	var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()


func _feather_deeds(deeds: Array) -> Array:
	return deeds.filter(
		func(deed: Variant) -> bool: return str(deed).begins_with(WhiteFeather.DEED % "")
	)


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


## Všechny možnosti, které uložená hra z 0.3.0 má.
func test_game_from_0_3_0_has_at_most_one_feather(
	deeds: Array,
	feathers: int,
	_test_parameters := [
		[[], 0],
		[[MEADOW_DEED], 1],
		[[LAKE_DEED], 1],
		[[MEADOW_DEED, "flapped", LAKE_DEED], 1],
		[[LAKE_DEED, MEADOW_DEED], 1],
	]
) -> void:
	_save_0_3_0(deeds)
	# Podruhé se načte hra, kterou už uložila tahle verze.
	for _i in 2:
		_open(LOADED, &"rainbow")
		assert_int(_feathers()).is_equal(feathers)
		assert_float(_chick().leap.flight_skill).is_equal_approx(0.85, 0.001)
		assert_bool(_chick().deeds.has(&"flapped")).is_equal(deeds.has("flapped"))
		# Další pírko bude mít vlastní skutek, nikdo ho nesmí mít předem.
		var left: Array = [LAKE_DEED] if feathers > 0 else []
		assert_array(_feather_deeds(_chick().deeds).map(str)).is_equal(left)
		_game._save()
		var again: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(GameFixture.save_path())
		)
		var saved_deeds: Array = again["deeds"]
		assert_array(_feather_deeds(saved_deeds)).is_equal(left)
	_go_to_the_lake()
	assert_bool(_lies_there()).is_equal(feathers == 0)
	_put(_game.map.white_feather)
	_step(1.0)
	assert_int(_feathers()).is_equal(1)
	assert_int(_seen.count(WhiteFeather.FOUND)).is_equal(1 - feathers)


## Kdo je v příběhu dál, nebo ho dohrál, se pro pírko vrátí a dostane ho.
func test_player_further_in_the_story_can_come_back_for_it(
	save: String,
	chick: StringName,
	_test_parameters := [["0.1.2/3_after_trap", &"red"], ["0.1.2/6_after_finale", &"rainbow"]]
) -> void:
	DirAccess.copy_absolute(OLD % save, GameFixture.save_path())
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
