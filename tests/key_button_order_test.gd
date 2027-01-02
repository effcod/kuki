extends KeyButtonSuite
## Od myšky po otevřenou past, v obou pořadích a za obě kuřátka (zadání 007, 015 a 016).
## Vlastní soubor je kvůli délce, viz verify.sh.

const BY_POND := Vector2(-4.6, 5.4)


func _has(thing: StringName) -> bool:
	return _game.chick.things.has(thing)


## Vysvobodí myšku a dojde s ní pro klíč.
func _get_key() -> void:
	_travel(&"web_meadow")
	await _walk(_game.map.places[&"web"] + Vector2(0, 1.6), &"cut")
	for _i in WebLevel.WEB_CUTS:
		assert_bool(_wait(func() -> bool: return _button() == "cut", 5.0)).is_true()
		_press_action()
		_step(1.0)
	var mouse := (_game.level as WebLevel).mouse
	for _i in 60:
		if _has(&"key"):
			break
		if _game.chick.position.distance_to(mouse.position) > 1.6:
			await _walk(mouse.position + mouse.position.direction_to(_game.chick.position) * 1.3)
		_step(0.5)
	assert_array(_game.chick.things).contains([&"key"])


## Uřízne prut, chytí rybu a hodí ji vlkovi.
func _feed_wolf() -> void:
	_travel(&"wolf_forest")
	await _walk(_game.map.places[&"bush"], &"cut")
	_press_action()
	assert_bool(_wait(func() -> bool: return _has(&"rod"), 4.0)).is_true()
	_step(3.0)
	await _walk(BY_POND)
	assert_str(_button()).is_equal("rod")
	_press_action()
	var fishing := (_game.level as ForestLevel).fishing
	for _i in 60:
		if _has(&"fish"):
			break
		if _wait(func() -> bool: return fishing.is_biting(), 8.0):
			_press_action()
	assert_array(_game.chick.things).contains([&"fish"])
	_step(4.0)
	await _walk(TRAP, &"fish")
	assert_str(_button()).is_equal("fish")
	_press_action()
	(
		assert_bool(_wait(func() -> bool: return (_game.level as ForestLevel).wolf.is_calm(), 6.0))
		. is_true()
	)


func test_fish_first_and_the_key_later() -> void:
	for id in CHICKS:
		_open(id)
		await _feed_wolf()
		assert_str(_button()).is_empty()
		await _get_key()
		_travel(&"wolf_forest")
		await _walk(TRAP + Vector2(-2.6, 1.6))
		_open_trap(String(id))
		GameFixture.forget_save()


func test_key_first_and_the_fish_later() -> void:
	for id in CHICKS:
		_open(id)
		await _get_key()
		await _feed_wolf()
		_open_trap(String(id))
		GameFixture.forget_save()
