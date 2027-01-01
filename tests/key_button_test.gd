extends KeyButtonSuite
## Tlačítko s klíčem u pasti, jak ho najde hráč: ze všech stran, po návratu a po načtení
## (zadání 007, 015 a 016). Celá cesta k otevřené pasti je v key_button_order_test.gd.


## Klíč už má a vlk dojedl. Kde kuřátko právě je, je jedno, k pasti dojde.
func _have_both(id: StringName) -> void:
	_open(id)
	_game.chick.things.assign([&"key", &"rod", &"fish"])
	_game.chick.deeds.assign([&"mouse_free", &"branch_cut"])
	_travel(&"wolf_forest")
	await _walk(TRAP, &"fish")
	_press_action()
	assert_bool(_wait(func() -> bool: return _game.chick.deeds.has(&"wolf_fed"), 2.0)).is_true()


## Dítě drží prst směrem k vlkovi. Odkudkoli přijde, tlačítko se ukáže dřív, než ho vlk zastaví.
func test_button_is_there_from_every_side() -> void:
	for id in CHICKS:
		await _have_both(id)
		_step(4.0)
		for i in 16:
			var way := Vector2.from_angle(TAU * i / 16.0)
			await _walk(TRAP + way * 3.2)
			assert_float(_game.chick.position.distance_to(TRAP)).is_greater(2.6)
			assert_str(_button()).is_empty()
			_steer(TRAP, 0.1, 6.0, &"key")
			var message := "%s ze směru %s" % [id, way]
			assert_str(_button()).override_failure_message(message).is_equal("key")
			# Kdo prst nepustí a tlačí se dál, tomu tlačítko nezmizí.
			_steer(TRAP, 0.1, 1.0)
			assert_str(_button()).override_failure_message(message).is_equal("key")
		_open_trap(String(id))
		GameFixture.forget_save()


## Kdo od jedícího vlka odejde do levelu 2, ten po návratu past taky otevře.
func test_button_waits_until_the_chick_comes_back() -> void:
	for id in CHICKS:
		await _have_both(id)
		await _walk(_game.map.gates[0].place)
		assert_object(_game.level).is_instanceof(WebLevel)
		_step(1.0)
		_steer(_game.map.gates[1].place, 0.3, 4.0)
		assert_object(_game.level).is_instanceof(ForestLevel)
		await _walk(TRAP + Vector2(-2.6, 1.6))
		_step(4.0)
		_open_trap(String(id))
		GameFixture.forget_save()


## Hra se uloží spánkem v hnízdě a otevře znovu.
func test_button_is_there_after_loading() -> void:
	for id in CHICKS:
		await _have_both(id)
		_travel(&"web_meadow")
		(_game.level as WebLevel).nest_shown = true
		await _walk(_game.map.places[&"bed"] + Vector2(0, 0.8))
		assert_bool(_wait(func() -> bool: return _button() == "sleep", 2.0)).is_true()
		_press_action()
		_step(5.0)
		remove_child(_main)
		_open(id)
		assert_object(_game.level).is_instanceof(WebLevel)
		assert_array(_game.chick.things).contains([&"key"])
		_travel(&"wolf_forest")
		await _walk(TRAP + Vector2(-2.6, 1.6))
		_open_trap(String(id))
		GameFixture.forget_save()
