extends MainButtonSuite
## Myška kuřátku ukáže hnízdo. Kdo u ní jen poskakuje, nesmí v něm omylem prospat den
## (docs/specs/042-main-button.md). Každé kuřátko hraje jinou náročnost.


## Dojde s myškou ke hnízdu a zůstane na místě from_bed od něj.
func _find_the_nest(id: StringName, from_bed: Vector2) -> void:
	_open(&"web_meadow", id)
	var level := _web()
	level.web_cuts = WebLevel.WEB_CUTS
	level.mouse.wish = &""
	for _i in ceili(90.0 / TICK):
		if level.nest_shown:
			_put(_bed() + from_bed)
			_step()
			return
		_put(level.mouse.position + Vector2(0, 1.2))
		_step()
	fail("Myška hnízdo neukázala.")


func _web() -> WebLevel:
	return _game.level as WebLevel


func _bed() -> Vector2:
	return _game.map.places[WebLevel.BED]


func _check(icon: String, seconds: float) -> void:
	for _i in ceili(seconds / TICK):
		_step()
		assert_str(String(_controls()._shown_main)).is_equal(icon)


## Kdo u myšky poskakuje a tluče do tlačítka i ve chvíli, kdy hnízdo ukáže, ten den neprospí.
func test_who_keeps_pressing_by_the_new_nest_only_jumps() -> void:
	for id in CHICKS:
		for way: String in ["mezerník", "velké tlačítko", "E"]:
			_find_the_nest(id, Vector2(0, 1.0))
			for _i in 12:
				_press_main_by(way)
				_step(0.6)
				assert_bool(_game.is_sleeping()).override_failure_message(way).is_false()
			# E u postele bez nabídky nedělá nic, ostatní skáčou.
			assert_bool(_seen.has(&"jumped")).is_equal(way != "E")


## Spát jde hned po odhrnutí, stačí chvíli klidně stát. Odcházet nikdo nemusí (H715, H786).
func test_who_stands_still_by_the_new_nest_may_sleep_by_day() -> void:
	for id in CHICKS:
		for from_bed: Vector2 in [Vector2(0, 1.0), Vector2(3.4, 0.6)]:
			_find_the_nest(id, from_bed)
			_step()
			_put(_bed() + Vector2(0, 1.0))
			_check("jump", Night.STANDS - 0.1)
			_step(2.0)
			assert_str(String(_controls()._shown_main)).is_equal("sleep")
			_press(KEY_SPACE)
			assert_bool(_game.is_sleeping()).is_true()


## Kdo tu hned přespal, tomu ráno stačí z hnízda vyjít a vrátit se (H262).
func test_after_a_night_in_the_nest_it_is_enough_to_go_out() -> void:
	for id in CHICKS:
		_find_the_nest(id, Vector2(0, 1.0))
		_step(3.0)
		_game.clock.time = 0.70
		_step(0.6)
		_press(KEY_SPACE)
		_step(4.0)
		assert_bool(_game.is_sleeping()).is_false()
		assert_float(_game.clock.time).is_less(0.1)
		_check("jump", 1.0)
		_put(_bed() + Vector2(0, 3.0))
		_step()
		_put(_bed() + Vector2(0, 1.0))
		_step(0.6)
		assert_str(String(_controls()._shown_main)).is_equal("sleep")
