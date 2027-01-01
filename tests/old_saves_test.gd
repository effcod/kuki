extends GdUnitTestSuite
## Uložené hry z verze 0.1.2 se načtou, nic se v nich neztratí a dají se dohrát
## (docs/specs/040-safety-net.md). Vyrobila je sama hra 0.1.2, viz tools/make_old_saves.sh.

const FOLDER := "res://tests/saves/0.1.2/%s.json"
const LONGEST := 1500.0

var _bot: StoryBot
var _saved: Dictionary


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func test_start() -> void:
	_load("1_start", &"red", DifficultyData.HARD)
	_check(&"meadow", 1, [], 0)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"sickle_found")).is_true()


func test_middle_of_level_2() -> void:
	_load("2_level_2", &"rainbow", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle", &"key"], 2)
	assert_str(_bot.game.chick.nickname).is_equal("Bublinka")
	assert_int(_bot.game.level.song.verses).is_equal(1)
	# Spí se v hnízdě, tak se tam i začíná.
	assert_vector(_bot.at()).is_equal(Vector2(-11.8, 9.1))
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"mouse_freed")).is_false()


func test_after_the_trap() -> void:
	_load("3_after_trap", &"red", DifficultyData.EASY)
	# Píšťalku mu vlk dát nestihl, po načtení ji má.
	_check(&"wolf_forest", 2, [&"whistle"], 7)
	assert_bool(_bot.game.friend.is_out()).is_true()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"rod_made")).is_false()


func test_before_the_finale() -> void:
	_load("4_before_finale", &"rainbow", DifficultyData.HARD)
	_check(&"bear_forest", 2, [&"whistle", &"feather"], 10)
	assert_bool((_bot.game.level as BearLevel).bear.is_gone()).is_true()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"family_met")).is_true()


func test_right_before_the_finale() -> void:
	_load("5_finale", &"rainbow", DifficultyData.EASY)
	assert_object(_bot.game.finale).is_not_null()
	assert_array(_bot.game.chick.things).is_equal([&"whistle"])
	assert_int(_bot.game.chick.hearts.value).is_equal(4)
	_finish()
	assert_bool(_bot.has_seen(&"photo_flashed")).is_true()


func test_after_the_finale() -> void:
	_load("6_after_finale", &"red", DifficultyData.HARD)
	_check(&"meadow", 3, [&"whistle"], 12)
	assert_str(_bot.game.chick.nickname).is_equal("Žofka")
	assert_bool(_bot.game.meadow.mother.is_home()).is_true()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"photo_flashed")).is_false()


func _load(name: String, chick: StringName, difficulty: StringName) -> void:
	var path := GameFixture.save_path()
	DirAccess.copy_absolute(FOLDER % name, path)
	_saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	_bot = StoryBot.new()
	_bot.limit = LONGEST
	# Hra pokračuje se svou náročností, i kdyby si hráč teď vybral druhou.
	var other := DifficultyData.HARD if difficulty == DifficultyData.EASY else DifficultyData.EASY
	_bot.open(chick, other, path)
	assert_object(_bot.game.hatching).is_null()
	assert_str(_bot.game.chick.rules.id).is_equal(difficulty)


func _check(map: StringName, day: int, things: Array[StringName], least_deeds: int) -> void:
	var chick := _bot.game.chick
	assert_str(_bot.where()).is_equal(map)
	assert_int(_bot.game.clock.day).is_equal(day)
	assert_array(chick.things).is_equal(things)
	assert_int(chick.deeds.size()).is_greater_equal(least_deeds)
	assert_float(chick.energy.value).is_equal_approx(_saved_energy(_saved), 0.0001)


## Odvalí nejbližší kámen, po něm se hra uloží. Všechno, co v ní bylo, v ní má být dál.
func _save_again() -> void:
	# Žížalka pod ním není, jinak by ji kuřátko snědlo a v uložené hře by přibyla.
	_bot.game.level.rocks.luck = func() -> float: return 1.0
	_bot.roll_a_rock()
	assert_bool(_bot.has_seen(&"rock_empty")).override_failure_message(_bot.trouble).is_true()
	var again: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(GameFixture.save_path())
	)
	for key: String in _saved:
		if key == "version" or key == "things":
			continue
		if key == "deeds":
			var deeds: Array = again[key]
			assert_array(deeds).contains(_saved[key])
		elif key == "energy":
			# Cestou ke kameni jí kousek ubylo.
			var left := _bot.game.chick.energy.value
			assert_float(_saved_energy(again)).is_equal_approx(left, 0.1)
		elif _saved[key] is float:
			var was: float = _saved[key]
			var now: float = again[key]
			assert_float(now).override_failure_message(key).is_equal_approx(was, 0.0001)
		else:
			assert_that(again[key]).override_failure_message(key).is_equal(_saved[key])


func _saved_energy(saved: Dictionary) -> float:
	return saved["energy"]


## Dohraje příběh a projde všechny mapy tam a zpátky.
func _finish() -> void:
	_bot.play(func() -> bool: return _bot.game.chick.deeds.has(Letter.ENDED))
	_bot.travel_to(&"bear_forest")
	_bot.travel_to(&"meadow")
	assert_str(_bot.trouble).is_empty()
