extends "res://tests/reunion_suite.gd"
## Mámino pírko dá kuřátko při přivítání mámě a dál už ho nemá (H285).


func _open_with_feather(id: StringName) -> void:
	_open(id, BY_LOG)
	_game.chick.things.append(&"feather")


func test_chick_gives_the_feather_to_mother_when_she_hugs_it() -> void:
	for id in CHICKS:
		_open_with_feather(id)
		_wait_for(&"hug")
		assert_array(_game.chick.things).contains([&"feather"])
		_wait_for(&"heart")
		assert_array(_game.chick.things).not_contains([&"feather"])
		assert_array(_game.chick.things).contains([&"whistle"])
		_finish()
		# Na trní se nevrátí, ani když kuřátko přijde znovu.
		_skip_finale()
		_game._appear_at(_game.map.places[&"feather"] + Vector2(0, 1.5))
		_wait_until(func() -> bool: return false, 1.0)
		assert_bool(_level.has_feather()).is_true()
		assert_array(_game.chick.things).not_contains([&"feather"])


## Hra uložená po závěru předtím, než kuřátko pírko mámě dávalo.
func test_older_game_after_the_finale_loads_without_the_feather() -> void:
	for id in CHICKS:
		_open_with_feather(id)
		_finish()
		_game.chick.remember(Finale.SEEN)
		_game.chick.things.append(&"feather")
		_game._save()
		_load_again(id)
		assert_array(_game.chick.things).not_contains([&"feather"])
		assert_bool(_level.has_feather()).is_true()


func test_feather_flashes_in_the_row_only_when_it_is_given() -> void:
	var hud: Hud = auto_free(Hud.new())
	add_child(hud)
	hud.set_process(false)
	hud.things = [&"key", &"feather"]
	hud._process(TICK)
	assert_float(hud._flash_left).is_equal(0.0)
	var place := hud.thing_place(1)
	hud.things = [&"feather"]
	hud._process(TICK)
	assert_float(hud._flash_left).is_equal(0.0)
	hud.things = [&"key", &"feather"]
	hud._process(TICK)
	hud.things = [&"key"]
	hud._process(TICK)
	assert_vector(hud._flash_place).is_equal(place)
	assert_float(hud._flash_left).is_equal(Hud.FLASH_SECONDS)
	hud._process(1.0)
	assert_float(hud._flash_left).is_equal(0.0)
	# Po ztrátě srdíček se pírko vrací na trní ve tmě.
	hud.things = [&"feather"]
	hud._process(TICK)
	hud.travel_shade = 1.0
	hud.things = []
	hud._process(TICK)
	assert_float(hud._flash_left).is_equal(0.0)
