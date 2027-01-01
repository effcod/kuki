extends MainButtonSuite
## Klíč od myšky dostane kuřátko přímo u hnízda. Dokud tam kvůli němu stojí, nesmí omylem prospat
## den (docs/specs/042-main-button.md). Každé kuřátko hraje jinou náročnost.

const AWAY := Vector2(5.2, 0)


## Dojde s myškou k hnízdu a stojí tam, dokud nedostane klíč. Vrátí, co přitom bylo na tlačítku.
func _get_the_key(id: StringName, from_bed: Vector2) -> Array[StringName]:
	_open(&"web_meadow", id)
	var level := _web()
	level.web_cuts = WebLevel.WEB_CUTS
	level.mouse.wish = &""
	var shown: Array[StringName] = []
	for _i in ceili(90.0 / TICK):
		if level.key_given:
			return shown
		if level.nest_shown:
			_put(_bed() + from_bed)
		else:
			_put(level.mouse.position + Vector2(0, 1.2))
		_step()
		if level.nest_shown and not shown.has(_controls()._shown_main):
			shown.append(_controls()._shown_main)
	fail("Myška klíč nedala.")
	return shown


func _web() -> WebLevel:
	return _game.level as WebLevel


func _bed() -> Vector2:
	return _game.map.places[WebLevel.BED]


func _check(icon: String, seconds: float) -> void:
	for _i in ceili(seconds / TICK):
		_step()
		assert_str(String(_controls()._shown_main)).is_equal(icon)


## Klíč dostane i ten, kdo stojí o kus dál a k hnízdu dojde až s ním.
func test_who_just_got_the_key_only_jumps() -> void:
	for id in CHICKS:
		for from_bed: Vector2 in [Vector2(0, 1.0), Vector2(3.4, 0.6)]:
			assert_array(_get_the_key(id, from_bed)).is_equal([&"jump"])
			_step()
			_put(_bed() + Vector2(0, 1.0))
			_check("jump", 4.0)
			for way: String in ["mezerník", "velké tlačítko", "E"]:
				_press_main_by(way)
				_step(1.8)
				assert_bool(_game.is_sleeping()).is_false()
			assert_array(_seen).contains([&"jumped"])
			# Kdo odejde a vrátí se, spát může.
			_put(_bed() + Vector2(4.7, 0))
			_step()
			_put(_bed() + Vector2(0, 1.0))
			_check("jump", 1.0)
			_put(_bed() + AWAY)
			_step()
			_put(_bed() + Vector2(0, 1.0))
			_step(0.6)
			assert_str(String(_controls()._shown_main)).is_equal("sleep")
			_press(KEY_SPACE)
			assert_bool(_game.is_sleeping()).is_true()


func test_at_dusk_the_nest_is_a_bed_right_after_the_key() -> void:
	for id in CHICKS:
		_get_the_key(id, Vector2(0, 1.0))
		_step(3.0)
		assert_str(String(_controls()._shown_main)).is_equal("jump")
		_game.clock.time = 0.70
		_step(0.6)
		assert_str(String(_controls()._shown_main)).is_equal("sleep")
		_press(KEY_SPACE)
		assert_bool(_game.is_sleeping()).is_true()


## Rada posílá zpívat, na tlačítku proto nesmí být nic, co by den prospalo.
func test_advice_by_the_nest_does_not_fight_with_the_button() -> void:
	for id in CHICKS:
		_get_the_key(id, Vector2(0, 1.0))
		for _i in ceili(36.0 / TICK):
			_step()
			assert_str(String(_controls()._shown_main)).is_equal("jump")
			if _game.advice.step:
				break
		assert_str(String(_game.advice.step.kind)).is_equal("song")


## Uložená hra, ve které myška hnízdo už ukázala, ale klíč ještě nedala.
func test_loaded_game_still_waits_for_the_key_by_the_nest() -> void:
	for id in CHICKS:
		var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
		GameFixture.forget_everything()
		var file := SaveFile.new(GameFixture.save_path())
		var saved := Game.new(data, file, GameFixture.difficulty_of(id))
		saved.visit(&"web_meadow")
		(saved.level as WebLevel).web_cuts = WebLevel.WEB_CUTS
		(saved.level as WebLevel).nest_shown = true
		saved._save()
		_open(LOADED, id)
		assert_bool(_web().nest_shown and not _web().key_given).is_true()
		_put(_bed() + Vector2(0, 3.0))
		_step()
		_put(_bed() + Vector2(0, 1.0))
		_check("jump", 2.0)
		_game.clock.time = 0.70
		_step(0.6)
		assert_str(String(_controls()._shown_main)).is_equal("sleep")


## Kdo odešel dřív, než klíč dostal, a vrací se pro něj, ten ho u hnízda nesmí prospat.
func test_who_leaves_without_the_key_does_not_sleep_after_the_return() -> void:
	for id in CHICKS:
		_open(&"web_meadow", id)
		_web().web_cuts = WebLevel.WEB_CUTS
		_web().mouse.wish = &""
		while not _web().nest_shown:
			_put(_web().mouse.position + Vector2(0, 1.2))
			_step()
		assert_bool(_web().key_given).is_false()
		_put(_bed() + Vector2(9, -4))
		_step(1.0)
		assert_bool(_web().key_given).is_false()
		_put(_bed() + Vector2(0, 1.0))
		_check("jump", 6.0)
		assert_bool(_web().key_given).is_true()


## Kdo tu přespal hned po klíči, tomu ráno stačí z hnízda vyjít a vrátit se (H262).
func test_after_a_night_in_the_nest_it_is_enough_to_go_out() -> void:
	for id in CHICKS:
		_get_the_key(id, Vector2(0, 1.0))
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
