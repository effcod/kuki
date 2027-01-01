extends ReunionFinaleSuite
## Hra vypnutá mezi přivítáním a koncem závěru začne po zapnutí doma. Zbytek je v
## reunion_finale_test.gd, vlastní soubor je kvůli délce, viz verify.sh.


## Kdo hru vypne hned po přivítání, uvidí závěr od domečku celý.
func test_turned_off_right_after_the_reunion() -> void:
	for id in CHICKS:
		_open(id)
		_run_until(func() -> bool: return _main.game.chick.deeds.has(&"mother_free"), 40.0)
		assert_object(_main.game.finale).is_null()
		_check_evening_after_turning_on(id)
		while _main.game.finale:
			_step(LONG_TICK)
			assert_int(_mothers()).is_equal(1)
		_check_home_for_good(id)


func test_turned_off_in_the_middle_of_the_finale() -> void:
	for id in CHICKS:
		for step: StringName in [&"leave", &"cuddle", &"titles"]:
			_open(id)
			_run_to_finale()
			_run_to_step(step)
			_check_evening_after_turning_on(id)
			_run_to_step(&"cuddle")
			_main._controls.skip_pressed.emit()
			_step()
			_check_home_for_good(id)


func _check_evening_after_turning_on(id: StringName) -> void:
	_turn_on(id)
	assert_object(_main.game.finale).is_not_null()
	assert_str(String(_main.game.finale.step())).is_equal("evening")
	# První obraz po zapnutí je ještě ve tmě.
	assert_float(_main._hud.travel_shade).is_equal(1.0)


func _check_home_for_good(id: StringName) -> void:
	_check_home()
	_turn_on(id)
	assert_object(_main.game.finale).is_null()
	_step()
	_check_home()


## Máma bydlí doma, kuřátko má čtyři srdíčka a závěr už se neopakuje.
func _check_home() -> void:
	assert_bool(_main.game.chick.deeds.has(Finale.SEEN)).is_true()
	assert_int(_mothers()).is_equal(1)
	assert_bool((_main._story as MeadowStory)._family.visible).is_true()
	assert_int(_main.game.chick.hearts.most).is_equal(4)
	assert_int(_main.game.chick.hearts.value).is_equal(4)
