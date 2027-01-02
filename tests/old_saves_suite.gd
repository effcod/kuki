class_name OldSavesSuite
extends GdUnitTestSuite
## Společný základ testů, které načtou a dohrají uložené hry ze starších verzí
## (docs/specs/040-safety-net.md). Každá verze má vlastní sadu, aby mohly běžet zároveň.

const FOLDER := "res://tests/saves/%s/%s.json"
const LONGEST := 4000.0
## Co se v uložené hře mění spánkem a jídlem, porovnává se proto se hrou, která běží.
const LIVING: Array[String] = ["day", "energy", "has_eaten", "nights_outside", "is_rainbow"]
## Kolik vody, strčení do kamene s dřívkem a říznutí do pavučiny hra má.
const COUNTED: Array[String] = ["water_cups", "stone_tries", "web_cuts"]

var _version: String
var _bot: StoryBot
var _saved: Dictionary


## Jde jen za příběhem: nejí, nehladí se, bílé pírko mine a spát nechodí, usne, leda když ho uspí
## hra sama.
## Dohrát se musí i tak a na číslech energie, na jídle ani na délce dne pak test nezávisí.
class HurriedBot:
	extends StoryBot

	func _food() -> NextStep:
		return null

	func _may_pet() -> bool:
		return false

	func _is_bedtime() -> bool:
		return false


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _load(name: String, chick: StringName, difficulty: StringName) -> void:
	var path := GameFixture.save_path()
	DirAccess.copy_absolute(FOLDER % [_version, name], path)
	_saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	# Pírko z louky se při načtení mění v to za lekníny (docs/specs/071-one-white-feather.md).
	var deeds: Array = _saved["deeds"]
	if deeds.has("white_feather_meadow"):
		deeds.erase("white_feather_meadow")
		if not deeds.has("white_feather_web_meadow"):
			deeds.append("white_feather_web_meadow")
	_bot = HurriedBot.new()
	_bot.limit = LONGEST
	_bot.takes_white_feather = false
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
	assert_array(chick.deeds).contains(_saved["deeds"])
	assert_str(chick.nickname).is_equal(_saved["chick_name"])
	assert_int(chick.hearts.value).is_equal(int(_saved_number("hearts")))
	assert_int(chick.hearts.most).is_equal(int(_saved_number("most_hearts")))
	assert_float(chick.leap.jump_skill).is_equal_approx(_saved_number("jump_skill"), 0.0001)
	assert_float(chick.leap.flight_skill).is_equal_approx(_saved_number("flight_skill"), 0.0001)
	for key in LIVING:
		_check_living(_saved, key, 0.0001)


func _check_trained() -> void:
	assert_float(_bot.game.chick.leap.jump_skill).is_equal(1.0)
	assert_float(_bot.game.chick.leap.flight_skill).is_equal(1.0)


## Odvalí nejbližší kámen, po něm se hra uloží. Všechno, co v ní bylo, v ní má být dál.
func _save_again() -> void:
	var has_rolled := false
	for _i in 10:
		# Unavené kuřátko hra třeba nejdřív uspí.
		_bot.wait_for(_bot.is_free, 20.0)
		_bot.roll_a_rock()
		has_rolled = _bot.has_seen(&"rock_empty") or _bot.has_seen(&"rock_rolled")
		if has_rolled:
			break
	assert_bool(has_rolled).override_failure_message("Neodvalilo. " + _bot.trouble).is_true()
	var again: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(GameFixture.save_path())
	)
	# Počty ze starších verzí se při načtení přepočítávají, viz spec_075_save_test.gd.
	var converted := SaveData.from_dictionary(_saved).to_dictionary()
	for key: String in _saved:
		if key == "version" or key == "things":
			continue
		if key in COUNTED:
			assert_int(int(str(again[key]))).override_failure_message(key).is_equal(converted[key])
			continue
		if key == "deeds":
			var deeds: Array = again[key]
			# První krok se z uložené hry maže, viz Progress.save_first_step().
			var kept: Array = _saved[key]
			kept.erase(String(Progress.NOT_WALKED))
			assert_array(deeds).contains(kept)
		elif key in LIVING:
			# Od uložení už kousek energie ubylo.
			_check_living(again, key, 0.1)
		elif _saved[key] is float:
			var was: float = _saved[key]
			var now: float = again[key]
			assert_float(now).override_failure_message(key).is_equal_approx(was, 0.0001)
		else:
			assert_that(again[key]).override_failure_message(key).is_equal(_saved[key])


## Je ve hře to, co v uloženém souboru?
func _check_living(saved: Dictionary, key: String, gap: float) -> void:
	var game := _bot.game
	var now: Dictionary = {
		"day": float(game.clock.day),
		"energy": game.chick.energy.value,
		"has_eaten": game.has_eaten,
		"nights_outside": float(game.nights_outside),
		"is_rainbow": game.chick.energy.is_rainbow,
	}
	if saved[key] is bool:
		assert_that(now[key]).override_failure_message(key).is_equal(saved[key])
	else:
		var value: float = now[key]
		var was: float = saved[key]
		assert_float(value).override_failure_message(key).is_equal_approx(was, gap)


func _saved_number(key: String) -> float:
	return _saved[key]


## Dohraje příběh a projde všechny mapy tam a zpátky.
func _finish() -> void:
	_bot.play(func() -> bool: return _bot.game.chick.deeds.has(Letter.ENDED))
	_bot.travel_to(&"bear_forest")
	_bot.travel_to(&"meadow")
	assert_str(_bot.trouble).is_empty()


## Dojde za lekníny, kde leží jediné bílé pírko (docs/specs/071-one-white-feather.md). Kdo nějaké
## měl, má dál jedno a tady už nic není, ostatní ho tu dostanou. Mávnout pak jde za let jednou.
func _visit_the_feather(had_feather: bool) -> void:
	_bot.travel_to(&"wolf_forest")
	_bot.travel_to(&"web_meadow")
	assert_bool(_bot.walk_to(_bot.game.map.white_feather, 0.5, 30.0)).is_true()
	assert_bool(_bot.has_seen(WhiteFeather.FOUND)).is_equal(not had_feather)
	assert_bool(_bot.game.level.offers_white_feather).is_false()
	assert_int(_bot.game.chick.leap.feathers).is_equal(1)
	assert_array(_bot.game.chick.deeds).not_contains([WhiteFeather.OLD_DEED])
	var flaps: int = _bot.seen.get(&"flapped", 0)
	_bot.wait_for(func() -> bool: return not _bot.is_busy(), 5.0)
	# Podél břehu je na rozběh místo.
	for _i in 90:
		if _bot.game.will_fly:
			break
		_bot.step(Vector2.DOWN)
	assert_bool(_bot.game.will_fly).is_true()
	# Odraz, mávnutí, a potřetí už nic.
	for _i in 3:
		_bot.press(&"jump")
		for _step in 8:
			_bot.step(Vector2.DOWN)
	assert_int(_bot.seen.get(&"flapped", 0)).is_equal(flaps + 1)
	assert_str(_bot.trouble).is_empty()
