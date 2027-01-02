extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/016-trap-and-whistle.md, každý za obě kuřátka.
## Přivolání vlka je ve spec_016_whistle_test.gd, obraz ve free_wolf_view_test.gd,
## tlačítko a klávesa P ve whistle_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TRAP := Vector2(3.2, -1.5)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _start(id: StringName) -> void:
	GameFixture.forget_save()
	_load(id)


func _load(id: StringName) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


## Kuřátko stojí s klíčem u vlka, který už dojedl.
func _come_to_fed_wolf(id: StringName) -> void:
	_start(id)
	_game.chick.deeds = [&"mouse_free", &"branch_cut", &"wolf_fed"]
	_game.chick.things.append(&"key")
	_game.visit(&"wolf_forest")
	_game.chick.position = TRAP + Vector2(-1.6, 0.6)


func _open_trap(id: StringName) -> void:
	_come_to_fed_wolf(id)
	_game.act()
	assert_bool(_wait_for(&"trap_opened", 2.0)).is_true()


## Jak se druhé kuřátko vysvobodí, zkouší 080.
func _free_friend() -> void:
	_game.chick.remember(Friend.FREE)


func _forest() -> ForestLevel:
	return _game.level as ForestLevel


func _wolf() -> FreeWolf:
	return _game.wolf


func _wait_for(event: StringName, seconds: float) -> bool:
	return _wait_until(func() -> bool: return _seen.has(event), seconds) >= 0.0


## Za kolik vteřin se to stane, -1.0, když se to nestane.
func _wait_until(happens: Callable, seconds: float, way: Vector2 = Vector2.ZERO) -> float:
	for i in roundi(seconds / GameFixture.TICK) + 1:
		if happens.call():
			return i * GameFixture.TICK
		_game.tick(GameFixture.TICK, way)
	return -1.0


func _is_away() -> bool:
	return not _wolf().is_shown()


func _sees(place: Vector2) -> bool:
	return Sight.shows(_game.map, _game.chick.position, place)


func test_key_is_offered_by_the_fed_wolf_and_opens_the_trap() -> void:
	for id in CHICKS:
		_come_to_fed_wolf(id)
		assert_str(String(_game.context())).is_equal("key")
		assert_bool(_forest().is_trap_open()).is_false()
		_game.act()
		assert_str(String(_game.chick.action())).is_equal("open")
		_game.tick(GameFixture.TICK)
		assert_array(_seen).contains([&"key_turned"])
		assert_bool(_wait_for(&"trap_opened", 2.0)).is_true()
		assert_array(_seen).not_contains([&"bitten", &"wolf_growled"])
		assert_bool(_forest().is_trap_open()).is_true()


## Vlk je překážka. Klíč se musí nabídnout všude, kam k němu kuřátko dojde.
func test_key_is_offered_from_every_side_but_not_from_afar() -> void:
	_come_to_fed_wolf(&"red")
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0)
		_game.chick.position = TRAP + way * 3.0
		for _step in 60:
			_game.tick(GameFixture.TICK, _game.chick.position.direction_to(TRAP))
		assert_str(String(_game.context())).override_failure_message("směr %d" % i).is_equal("key")
		_game.chick.position = TRAP + way * 2.3
		assert_str(String(_game.context())).is_not_equal("key")


func test_no_key_no_opening() -> void:
	for id in CHICKS:
		_come_to_fed_wolf(id)
		_game.chick.things.erase(&"key")
		assert_str(String(_game.context())).is_empty()
		_game.act()
		GameFixture.run(_game, 2.0)
		assert_bool(_forest().is_trap_open()).is_false()


func test_hungry_wolf_does_not_let_the_key_near() -> void:
	for id in CHICKS:
		_come_to_fed_wolf(id)
		_game.chick.deeds.erase(&"wolf_fed")
		_forest().wolf.settle()
		assert_str(String(_game.context())).is_not_equal("key")
		_game.act()
		assert_bool(_wait_for(&"bitten", 2.0)).is_true()
		assert_array(_seen).not_contains([&"trap_opened", &"key_turned"])
		assert_array(_game.chick.things).contains([&"key"])
		assert_bool(_forest().is_trap_open()).is_false()


## Dokud vlk jí rybu, ještě si pomoct nenechá.
func test_wolf_who_is_still_eating_is_not_offered_the_key() -> void:
	_come_to_fed_wolf(&"red")
	_forest().wolf.feed()
	GameFixture.run(_game, 1.0)
	assert_str(String(_game.context())).is_not_equal("key")
	assert_bool(_wait_for(&"wolf_calmed", 4.0)).is_true()
	assert_str(String(_game.context())).is_equal("key")


func test_after_opening_the_key_is_gone_the_wolf_is_happy_and_the_friend_stays() -> void:
	for id in CHICKS:
		_open_trap(id)
		assert_array(_game.chick.things).not_contains([&"key"])
		assert_vector(_wolf().character.position).is_equal(TRAP)
		assert_str(String(_wolf().character.action())).is_equal("cheer")
		assert_bool(_wait_for(&"wolf_cheered", 1.5)).is_true()
		assert_bool(_game.friend.is_out()).is_false()
		_free_friend()
		assert_bool(_wait_for(&"friend_came_out", 0.5)).is_true()
		assert_str(String(_game.friend.chick.data.id)).is_not_equal(String(id))
		assert_bool(_wait_for(&"friend_met", 6.0)).is_true()
		assert_str(String(_wolf().character.action())).is_equal("cheer")
		assert_str(String(_game.friend.chick.action())).is_equal("enjoy")


## Místo po vlkovi už není překážka.
func test_open_trap_blocks_nothing() -> void:
	_open_trap(&"red")
	for circle in _forest().obstacles():
		assert_str(String(circle.kind)).is_not_equal("wolf")


func test_after_greeting_the_wolf_gives_the_whistle_the_game_is_saved_and_he_runs_home() -> void:
	for id in CHICKS:
		_open_trap(id)
		_free_friend()
		assert_bool(_wait_for(&"friend_met", 8.0)).is_true()
		assert_array(_game.chick.things).not_contains([&"whistle"])
		assert_bool(_wait_for(&"whistle_given", 8.0)).is_true()
		assert_array(_game.chick.things).contains_exactly([&"whistle"])
		assert_str(String(_game.chick.icon())).is_equal("whistle")
		var saved := SaveFile.new(GameFixture.save_path()).read()
		assert_array(saved.things).contains_exactly([&"whistle"])
		assert_array(saved.deeds).contains([&"trap_open", &"wolf_free"])
		var gone := _wait_until(_is_away, 10.0)
		assert_float(gone).is_greater(1.0)
		assert_bool(_sees(_wolf().character.position)).is_false()


## Hra se uloží i hned po otevření pasti, je to milník (H81).
func test_opening_the_trap_is_saved_at_once() -> void:
	_open_trap(&"red")
	assert_array(SaveFile.new(GameFixture.save_path()).read().deeds).contains([&"trap_open"])


## Hráč po otevření pasti hned odešel jinam. Vlk mu píšťalku donese tam.
func test_whistle_is_brought_to_another_map_too() -> void:
	for id in CHICKS:
		_open_trap(id)
		_game.visit(&"web_meadow")
		assert_bool(_wait_for(&"whistle_given", 8.0)).is_true()
		assert_float(_wolf().distance()).is_less(3.0)
		assert_array(SaveFile.new(GameFixture.save_path()).read().things).contains([&"whistle"])


## Kdo pořád běhá a s nikým se nepřivítá, píšťalku stejně dostane.
func test_whistle_reaches_a_chick_that_never_stops() -> void:
	_open_trap(&"red")
	var i := 0
	while not _seen.has(&"whistle_given") and i < 1800:
		_game.tick(GameFixture.TICK, Vector2.from_angle(TAU * i / 240.0))
		i += 1
	assert_array(_seen).contains([&"whistle_given"])


func test_loaded_game_has_the_free_wolf_the_whistle_and_the_friend() -> void:
	for id in CHICKS:
		# Uložená hned po otevření pasti i až s píšťalkou.
		for event: StringName in [&"trap_opened", &"whistle_given"]:
			_open_trap(id)
			_free_friend()
			assert_bool(_wait_for(event, 15.0)).is_true()
			_game._save()
			_load(id)
			assert_array(_game.chick.deeds).contains([&"trap_open", &"wolf_free"])
			assert_array(_game.chick.things).contains_exactly([&"whistle"])
			assert_bool(_game.friend.is_out()).is_true()
			assert_bool(_is_away()).is_true()
			assert_bool(_forest().is_trap_open()).is_true()
			_game.whistle()
			assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()


## Druhé kuřátko nikdy nestojí ve vlkovi, který stojí.
func test_friend_does_not_stand_in_the_wolf() -> void:
	_open_trap(&"red")
	_free_friend()
	_wait_for(&"friend_met", 8.0)
	for _i in 100:
		_game.tick(GameFixture.TICK)
		for circle in _wolf().body():
			var gap := _game.friend.chick.position.distance_to(circle.position)
			assert_float(gap).is_greater(circle.radius + 0.2)
