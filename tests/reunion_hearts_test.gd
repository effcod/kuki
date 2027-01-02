extends "res://tests/reunion_suite.gd"
## Kdo přijde o všechna srdíčka až po vyhnání medvěda, začne u vchodu, ale o nic nepřijde
## a přivítání ho nemine (H246).

const WEST := Vector2(-15.0, 1.0)


func _lose_all_hearts() -> void:
	var level := _game.level
	_game.chick.hearts.value = 1
	_game._hurt(_game.chick.position + Vector2.LEFT, 2.0)
	assert_bool(_game.is_defeated()).is_true()
	while _game.is_defeated():
		_game.tick(TICK)
	assert_int(_game.chick.hearts.value).is_equal(_game.chick.hearts.most)
	assert_object(_game.level).is_same(level)
	_check_kept()


## Pírko má, dokud ho nedá mámě, medvěd je pryč a úl leží na zemi.
func _check_kept() -> void:
	var is_met := _game.chick.deeds.has(BearLevel.MOTHER)
	assert_int(_game.chick.things.count(&"feather")).is_equal(0 if is_met else 1)
	assert_bool(_game.chick.deeds.has(FamilyFeather.FOUND)).is_true()
	assert_bool(_game.chick.deeds.has(FallenLog.TRIED)).is_true()
	assert_bool(_level.is_bear_gone()).is_true()
	assert_bool(_level.hive.is_there()).is_false()


func _open_with_things(id: StringName, at: Vector2, has_wolf: bool = true) -> void:
	_open(id, at, has_wolf)
	_game.chick.remember(FallenLog.TRIED)


func test_nothing_is_lost_when_the_bear_is_gone() -> void:
	for id in CHICKS:
		for has_wolf: bool in [true, false]:
			_open_with_things(id, HIVE, has_wolf)
			_lose_all_hearts()
			assert_vector(_game.chick.position).is_equal(_game.map.door)
			assert_bool(_level.trunk.is_there()).is_true()
			if not has_wolf:
				_game.whistle()
			_finish()
			_check_kept()


## Vlk čeká u klády daleko od kuřátka. Potom čeká dál, u vchodu to kuřátko pozná podle bubliny.
func test_wolf_keeps_waiting_by_the_log() -> void:
	for id in CHICKS:
		_open_with_things(id, WEST)
		_wait_until(func() -> bool: return _level.is_wolf_waiting, 8.0)
		assert_bool(_level.is_wolf_waiting).is_true()
		_lose_all_hearts()
		assert_bool(_reunion.is_on()).is_false()
		_wait_until(func() -> bool: return _level.is_wolf_waiting, 8.0)
		assert_bool(_level.is_wolf_waiting).is_true()
		_finish()
		_check_kept()


## Kuřátko přijde o srdíčka zrovna ve chvíli, kdy strká s vlkem. Začne znovu a děj proběhne celý.
func test_reunion_after_a_defeat_while_pushing_is_not_lost() -> void:
	for id in CHICKS:
		_open_with_things(id, BY_LOG)
		_game.tick(TICK)
		_game.act()
		GameFixture.run(_game, 1.0)
		assert_str(String(_game.wolf.character.action())).is_equal("pull")
		_lose_all_hearts()
		_finish()
		assert_int(_seen.count(&"heart_gained")).is_equal(1)
		assert_int(_seen.count(&"log_moved")).is_equal(1)
		_check_kept()


## Po přivítání má srdíčka čtyři. Závěr hry přijde, i když o ně kuřátko hned přijde, a máma
## zůstane venku i po načtení.
func test_mother_stays_free() -> void:
	for id in CHICKS:
		_open_with_things(id, BY_LOG)
		_finish()
		_lose_all_hearts()
		_check_free()
		_skip_finale()
		_check_free()
		_lose_all_hearts()
		_check_free()
		assert_vector(_game.chick.position).is_equal(_game.map.door)
		_game._save()
		_load_again(id)
		assert_object(_game.finale).is_null()
		_check_kept()
		_check_free()


func _check_free() -> void:
	assert_bool(_game.chick.deeds.has(BearLevel.MOTHER)).is_true()
	assert_int(_game.chick.hearts.value).is_equal(4)
	assert_bool(_level.trunk.is_there()).is_false()
