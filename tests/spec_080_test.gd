extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/080-rescue.md. Juli má v testech těžší hru, Maja lehčí.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const BEFORE: Array[StringName] = [&"mouse_free", &"branch_cut", &"wolf_fed"]
const DARK_SPRUCE := Vector2(14.2, 0.3)

var _game: Game
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


## Hráč právě klíčem otevřel past a druhé kuřátko je v roští.
func _start(id: StringName) -> void:
	GameFixture.forget_save()
	_load(id)
	_game.chick.deeds = BEFORE.duplicate()
	_game.chick.things = [&"key"]
	_game.visit(&"wolf_forest")
	_game._appear_at(_game.map.places[&"wolf"] + Vector2(-1.6, 0.6))
	_game.act()
	assert_bool(_wait_for_event(&"trap_opened", 2.0)).is_true()


func _load(id: StringName) -> void:
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _forest() -> ForestLevel:
	return _game.level as ForestLevel


func _wait_for(happens: Callable, seconds: float) -> bool:
	for _i in roundi(seconds / TICK):
		if happens.call():
			return true
		_game.tick(TICK)
	return false


func _wait_for_event(event: StringName, seconds: float) -> bool:
	return _wait_for(func() -> bool: return _seen.has(event), seconds)


func _stand_by_thicket() -> void:
	_game._appear_at(_game.map.places[&"thicket"] + Vector2(0, 1.5))


## Odtáhne jednu větev hlavním tlačítkem.
func _pull() -> void:
	var is_offered := func() -> bool: return _game.context() == &"stick" and not _is_holding()
	assert_bool(_wait_for(is_offered, 6.0)).is_true()
	var before := _seen.count(&"branch_pulled")
	_game.act()
	var is_pulled := func() -> bool: return _seen.count(&"branch_pulled") > before
	assert_bool(_wait_for(is_pulled, 2.0)).is_true()


func _is_holding() -> bool:
	return _game.chick.brain.is_holding()


func _free_friend() -> void:
	_stand_by_thicket()
	for _i in Tuning.FRIEND_BRANCHES - _forest().rescue.pulled:
		_pull()


func _is_way_open() -> bool:
	return _game.level.is_gate_open(_game.map.gates[1])


func _walks_to_the_bear() -> bool:
	_game._appear_at(DARK_SPRUCE)
	GameFixture.run(_game, 1.5, Vector2.RIGHT)
	return _game.level is BearLevel


func test_friend_calls_gets_free_and_shows_the_way() -> void:
	for id in CHICKS:
		_start(id)
		# Dokud je daleko, pípne potichu a hlavní kuřátko neví, kdo to je.
		var rescue := _forest().rescue
		_game._appear_at(_game.map.places[&"thicket"] + Vector2(0, 7.0))
		assert_bool(_wait_for_event(&"friend_peeped", 4.0)).is_true()
		assert_str(String(_game.chick.icon())).is_equal("question")
		assert_bool(_game.friend.is_shown()).is_false()
		assert_str(String(_game.friend.chick.icon())).is_empty()
		# Druhý otazník už nepřijde, pípání ano a zblízka je hlasitější.
		GameFixture.run(_game, Tuning.FRIEND_PUZZLES_FOR + 0.2)
		_stand_by_thicket()
		_seen.clear()
		(
			assert_bool(_wait_for_event(&"friend_peeped_near", Tuning.FRIEND_PEEPS_EVERY + 0.2))
			. is_true()
		)
		assert_str(String(_game.chick.icon())).is_not_equal("question")
		for i in Tuning.FRIEND_BRANCHES:
			assert_bool(_game.friend.is_out()).is_false()
			assert_float(rescue.closed()).is_equal_approx(
				1.0 - float(i) / Tuning.FRIEND_BRANCHES, 0.01
			)
			_seen.clear()
			_pull()
			assert_array(_seen).contains([&"friend_peeped_near"])
		assert_float(rescue.closed()).is_equal(0.0)
		assert_bool(_wait_for_event(&"friend_met", 6.0)).is_true()
		assert_str(String(_game.chick.icon())).is_equal("joy")
		# Cestu ukáže, až když je volný i vlk a oba se dost naradovali.
		assert_bool(_is_way_open()).is_false()
		assert_bool(_wait_for(rescue.is_showing_way, 20.0)).is_true()
		assert_array(_game.chick.deeds).contains([FreeWolf.FREE])
		assert_str(String(_game.friend.chick.action())).is_equal("point")
		assert_float(_game.friend.chick.facing.x).is_greater(0.5)
		assert_bool(_is_way_open()).is_false()
		assert_bool(_wait_for_event(&"bear_way_opened", 2.0)).is_true()
		assert_bool(_is_way_open()).is_true()
		GameFixture.run(_game, Tuning.BEAR_WAY_SHOWN_FOR)
		assert_bool(rescue.is_showing_way()).is_false()
		assert_bool(_walks_to_the_bear()).is_true()


## Odtažené větve se neukládají, vysvobození hned.
func test_game_saved_before_and_after_the_rescue() -> void:
	for id in CHICKS:
		_start(id)
		_stand_by_thicket()
		_pull()
		_game._save()
		_load(id)
		_game.visit(&"wolf_forest")
		assert_bool(_game.friend.is_out()).is_false()
		assert_float(_forest().rescue.closed()).is_equal(1.0)
		assert_bool(_is_way_open()).is_false()
		_free_friend()
		assert_bool(_wait_for_event(&"friend_came_out", 1.0)).is_true()
		# Neuloží ji nikdo jiný než hra sama.
		_load(id)
		assert_bool(_game.friend.is_out()).is_true()
		assert_float(_game.friend.chick.position.distance_to(_game.chick.position)).is_less(3.0)
		_game.visit(&"wolf_forest")
		assert_bool(_forest().rescue.is_needed()).is_false()
		# Vlk je po načtení volný vždycky, cesta proto taky.
		assert_bool(_is_way_open()).is_true()
		assert_bool(_walks_to_the_bear()).is_true()


## Píšťalka první, nebo kuřátko první. Po noci, po porážce a po odchodu na jinou mapu, kdykoli
## mezi pastí a cestou: k medvědovi se vždycky dojde a nikdy dřív, než jsou volní oba.
func test_nobody_gets_stuck_before_the_bear() -> void:
	for id in CHICKS:
		for wolf_first: bool in [true, false]:
			for what: StringName in [&"night", &"defeat", &"away", &"load"]:
				for when in 3:
					var message := "%s, vlk první: %s, %s v %d" % [id, wolf_first, what, when]
					_start(id)
					if when == 0:
						_interrupt(what, id)
					if wolf_first:
						_get_whistle()
						assert_bool(_is_way_open()).override_failure_message(message).is_false()
					else:
						_stand_by_thicket()
						_pull()
					if when == 1:
						_interrupt(what, id)
					assert_bool(_game.level is ForestLevel).is_true()
					assert_bool(_forest().rescue.is_needed()).is_true()
					_free_friend()
					if when == 2:
						_interrupt(what, id)
					_get_whistle()
					var is_open := _wait_for(_is_way_open, 20.0)
					assert_bool(is_open).override_failure_message(message).is_true()
					GameFixture.run(_game, Tuning.BEAR_WAY_SHOWN_FOR)
					var is_there := _walks_to_the_bear()
					assert_bool(is_there).override_failure_message(message).is_true()


func _get_whistle() -> void:
	var has_it := func() -> bool: return _game.chick.deeds.has(FreeWolf.FREE)
	assert_bool(_wait_for(has_it, 20.0)).is_true()


func _interrupt(what: StringName, id: StringName) -> void:
	match what:
		&"night":
			_game._night.fall_asleep(_game.level, false)
			GameFixture.run(_game, 4.5)
			assert_bool(_game.is_sleeping()).is_false()
		&"defeat":
			_game.chick.hearts.value = 1
			_game._hurt(_game.chick.position + Vector2(1, 0), 1.0)
			GameFixture.run(_game, Game.DEFEAT_SECONDS + 0.5)
			assert_bool(_game.is_defeated()).is_false()
		&"away":
			_game.visit(&"web_meadow")
			GameFixture.run(_game, 1.0)
			_game.visit(&"wolf_forest")
		&"load":
			_game._save()
			_load(id)
			_game.visit(&"wolf_forest")
