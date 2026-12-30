extends "res://tests/reunion_suite.gd"
## Řádky tabulky ze zadání docs/specs/023-mother.md, každý za obě kuřátka.
## Neobvyklé chvíle zkouší reunion_test.gd, obraz a zvuk reunion_view_test.gd.


func test_wolf_drags_the_log_away_by_himself_when_the_bear_is_gone() -> void:
	for id in CHICKS:
		_open(id, HIVE)
		var wolf := _game.wolf.character
		assert_bool(_level.trunk.is_there()).is_true()
		var by_log := func() -> bool: return wolf.position.distance_to(LOG) < 3.6
		assert_float(_wait_until(by_log, 5.0)).is_less(5.0)
		_wait_for(&"drag")
		assert_bool(_level.trunk.is_there()).is_true()
		# Kláda jede po zemi, nezmizí najednou, a vlk ji celou cestu táhne.
		var before := _level.trunk.obstacles[1].position
		assert_vector(before).is_equal(LOG)
		var way := 0.0
		while _reunion.step() == &"drag":
			_game.tick(TICK)
			var now := _level.trunk.obstacles[1].position
			assert_float(now.distance_to(before)).is_less(0.12)
			assert_float(wolf.position.distance_to(now)).is_between(3.0, 3.7)
			assert_str(String(wolf.action())).is_equal("pull")
			way += now.distance_to(before)
			before = now
		assert_float(way).is_greater(2.5)
		assert_bool(_level.trunk.is_there()).is_false()
		# Vchod do stromu je volný.
		assert_bool(_is_free_to_the_tree()).is_true()


func _is_free_to_the_tree() -> bool:
	for log_part in _level.trunk.obstacles:
		var nearest := Geometry2D.get_closest_point_to_segment(
			log_part.position, TREE, TREE + Vector2(0, 4)
		)
		if nearest.distance_to(log_part.position) < log_part.radius + 0.4:
			return false
	return true


func test_whistle_brings_the_wolf_straight_to_the_log() -> void:
	for id in CHICKS:
		_open(id, BY_LOG, false)
		GameFixture.run(_game, 1.0)
		assert_bool(_game.wolf.is_shown()).is_false()
		assert_array(_level.hints).contains([&"whistle"])
		assert_bool(_reunion.is_on()).is_false()
		_game.whistle()
		assert_bool(_game.wolf.is_shown()).is_true()
		var phases: Array[StringName] = []
		var begins := func() -> bool:
			if not phases.has(_game.wolf.phase):
				phases.append(_game.wolf.phase)
			return _reunion.is_on()
		assert_float(_wait_until(begins, 5.0)).is_less(5.0)
		assert_array(phases).not_contains([&"staying"])
		_finish()


func test_mother_peeks_out_runs_to_the_chicks_and_covers_both() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		var mother := _reunion.mother
		_wait_for(&"drag")
		assert_vector(mother.position).is_equal(Vector2(13.2, -5.85))
		assert_str(String(mother.action())).is_equal("hide")
		# Vykoukne, až když je kláda pryč a chvilku je ticho.
		_wait_for(&"hush")
		assert_bool(_level.trunk.is_there()).is_false()
		var silence := _wait_until(func() -> bool: return _reunion.has_reached(&"peek"), 5.0)
		assert_float(silence).is_between(1.5, 4.0)
		GameFixture.run(_game, 0.2)
		assert_str(String(mother.action())).is_equal("peek")
		assert_vector(mother.position).is_equal(Vector2(13.2, -5.85))
		_wait_for(&"run")
		GameFixture.run(_game, 0.2)
		assert_str(String(mother.action())).is_equal("run")
		_wait_for(&"hug")
		GameFixture.run(_game, 0.2)
		assert_str(String(mother.action())).is_equal("hug")
		assert_bool(_reunion.is_tucked()).is_true()
		assert_float(mother.position.distance_to(TREE)).is_greater(2.5)
		var flanks: Array[float] = []
		for chick: Character in [_game.chick, _game.friend.chick]:
			assert_str(String(chick.action())).is_equal("curl")
			assert_float(chick.position.y).is_equal_approx(mother.position.y - 0.46, 0.01)
			flanks.append(chick.position.x - mother.position.x)
		flanks.sort()
		assert_float(flanks[0]).is_equal_approx(-1.1, 0.01)
		assert_float(flanks[1]).is_equal_approx(1.1, 0.01)
		var kinds: Array[StringName] = [
			&"log_dragged", &"log_moved", &"mother_peeked", &"mother_seen", &"mother_ran"
		]
		var heard := _seen.filter(func(kind: StringName) -> bool: return kinds.has(kind))
		assert_array(heard).is_equal([&"log_dragged"] + kinds)


func test_fourth_heart_fills_all_and_the_game_is_saved() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_game.chick.hearts.value = 1
		_game._save()
		_wait_for(&"heart")
		assert_int(_game.chick.hearts.value).is_equal(1)
		_wait_until(func() -> bool: return _seen.has(&"heart_gained"))
		assert_int(_game.chick.hearts.most).is_equal(4)
		assert_int(_game.chick.hearts.value).is_equal(4)
		# Skutek přijde až s koncem a ve stejné chvíli se hra uloží.
		while _reunion.is_on():
			assert_bool(_game.chick.deeds.has(&"mother_free")).is_false()
			assert_int(_on_disk().most_hearts).is_equal(3)
			_game.tick(TICK)
		assert_bool(_game.chick.deeds.has(&"mother_free")).is_true()
		var saved := _on_disk()
		assert_array(saved.deeds).contains([&"mother_free"])
		assert_int(saved.most_hearts).is_equal(4)
		assert_int(saved.hearts).is_equal(4)


func _on_disk() -> SaveData:
	return SaveFile.new(GameFixture.save_path()).read()


func test_four_hearts_stay_forever() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_finish()
		_load_again(id)
		assert_int(_game.chick.hearts.most).is_equal(4)
		assert_int(_game.chick.hearts.value).is_equal(4)
		_skip_finale()
		for left: int in [3, 2, 1, 0]:
			_game._hurt(_game.chick.position + Vector2.LEFT, 1.0)
			assert_int(_game.chick.hearts.value).is_equal(left)
			GameFixture.run(_game, 1.2)
		_wait_until(func() -> bool: return not _game.is_defeated())
		assert_int(_game.chick.hearts.most).is_equal(4)
		assert_int(_game.chick.hearts.value).is_equal(4)
		_game._save()
		_load_again(id)
		assert_int(_game.chick.hearts.most).is_equal(4)


## Závěr 024 začne sám, jakmile má kuřátko skutek mother_free. Rodina do té doby zůstane u sebe.
func test_family_stays_together_until_the_finale_takes_over() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_finish()
		assert_str(String(_seen[-1])).is_equal("family_met")
		for chick: Character in [_game.chick, _game.friend.chick]:
			assert_str(String(chick.action())).is_equal("curl")
			assert_float(chick.position.distance_to(_reunion.mother.position)).is_less(1.3)
			assert_float(chick.brain.current.hold_left).is_greater(1.2)
		assert_bool(_game.is_sleeping()).is_false()


func test_reunion_plays_the_same_whatever_the_player_does() -> void:
	for id in CHICKS:
		var lengths: Array[float] = []
		for way: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			_open(id, BY_LOG)
			_wait_for(&"strain")
			var seconds := 0.0
			while _reunion.is_on() and seconds < LONGEST:
				_game.tick(TICK, way)
				seconds += TICK
			lengths.append(seconds)
			assert_int(_game.chick.hearts.value).is_equal(4)
			assert_vector(_reunion.mother.position).is_equal(LOG + Vector2(0.5, 2.0))
		assert_float(lengths.max() - lengths.min()).is_less(0.05)
		assert_float(lengths[0]).is_between(18.0, 30.0)
