extends "res://tests/reunion_suite.gd"
## Zapamatovaný stisk (H271) nesmí nic spustit, když se mezitím stalo něco důležitějšího.

const DEN := Vector2(8, -5)


func _start(id: StringName, map: StringName) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(_data(id))
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.visit(map)
	_seen.clear()
	_game.happened.connect(_on_happened)


## Kuřátko ještě chvilku něco dělá a hráč zatím zmáčkne skok.
func _press_jump() -> void:
	_game.chick.brain.start(Intent.new(&"enjoy", 60, 0.4, 0.4))
	_game.jump()
	assert_str(String(_game._actions._pressed)).is_equal("jump")


func _check_no_jump() -> void:
	GameFixture.run(_game, Game.REMEMBERS_PRESS + 0.5)
	assert_array(_seen).not_contains([&"jumped", &"took_off"])
	assert_str(String(_game._actions._pressed)).is_empty()


func test_nothing_happens_after_the_last_heart_is_lost() -> void:
	for id in CHICKS:
		_start(id, &"wolf_forest")
		_press_jump()
		_game.chick.hearts.value = 1
		_game._hurt(_game.chick.position + Vector2.LEFT, 2.0)
		_game.jump()
		_game.act()
		while _game.is_defeated():
			_game.jump()
			_game.tick(TICK)
		_check_no_jump()


## Srdíčka ještě zbývají. Kuřátko po dopadu nevyskočí jen proto, že hráč skok zmáčkl před zásahem.
func test_nothing_happens_after_a_heart_is_lost() -> void:
	for id in CHICKS:
		_start(id, &"wolf_forest")
		_press_jump()
		_game._announce(WorldEvent.new(&"bitten", _game.chick.position + Vector2.LEFT))
		assert_bool(_game.is_defeated()).is_false()
		GameFixture.run(_game, Game.REMEMBERS_PRESS + 0.5)
		assert_array(_seen).contains([&"heart_lost", &"landed"])
		assert_array(_seen).not_contains([&"jumped", &"took_off"])


func test_nothing_happens_on_the_next_map() -> void:
	for id in CHICKS:
		_start(id, &"web_meadow")
		var gate := _game.map.gates[0]
		_press_jump()
		_game.chick.position = gate.place
		_game.tick(TICK)
		assert_str(_game.map.resource_path).contains("/%s/" % gate.leads_to)
		_check_no_jump()


func test_nothing_happens_when_the_family_meets_and_in_the_finale() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_press_jump()
		_level.perceive(WorldEvent.new(FallenLog.RELEASED, LOG))
		assert_bool(_level.is_leading).is_true()
		_game.tick(TICK)
		assert_str(String(_game._actions._pressed)).is_empty()
		# Mačkat při přivítání jde, ale nic se tím neschová na potom.
		_finish(func(_i: int) -> void: _game.jump())
		_game.tick(TICK)
		assert_object(_game.finale).is_not_null()
		_game.jump()
		_game.finale.skip()
		_game.tick(TICK)
		assert_object(_game.finale).is_null()
		_check_no_jump()


## Přivítání začne ve stejném kroku, ve kterém kuřátko dodělá, co dělalo.
func test_chick_does_not_jump_in_the_moment_the_family_meets() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_press_jump()
		_level.reunion.start(true)
		_game.chick.brain.stop()
		_game._repeat_press(TICK)
		assert_bool(_game.chick.leap.is_airborne()).is_false()
		assert_array(_seen).not_contains([&"jumped", &"took_off"])


## Mezitím se probudil pavouk. Hráč chce utéct, ne dodělat, co zmáčkl předtím.
func test_nothing_holds_the_chick_back_from_the_spider() -> void:
	for id in CHICKS:
		_start(id, &"web_meadow")
		var level := _game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.key_given = true
		level.nest_shown = true
		level.repair.settle()
		_game.chick.position = DEN + Vector2(0, 2.3)
		_press_jump()
		for i in roundi(1.0 / TICK):
			_game.tick(TICK, Vector2.DOWN)
			assert_bool(level.is_alarmed or i == 0 or level.den._has_escaped()).is_true()
		assert_array(_seen).not_contains([&"jumped", &"took_off"])


## Skok při otevřeném oku medvěda vzbudí. Dokud hlídá nebo honí, starý stisk neplatí.
func test_old_press_does_not_wake_the_bear() -> void:
	for id in CHICKS:
		for phase: StringName in [&"stirring", &"watching", &"chasing"]:
			_start(id, &"bear_forest")
			var level := _game.level as BearLevel
			_game.chick.position = level.bear.character.position + Vector2(-3.4, 1.6)
			_game.tick(TICK)
			_press_jump()
			_seen.clear()
			level.bear._enter(phase)
			level.bear._until_change = 1.0
			GameFixture.run(_game, 0.7)
			assert_array(_seen).not_contains([&"jumped", &"took_off"])
		# Když ho drží vlk, u úlu se skákat má.
		_start(id, &"bear_forest")
		var bear := (_game.level as BearLevel).bear
		bear.hold()
		_press_jump()
		GameFixture.run(_game, 0.6)
		assert_array(_seen).contains([&"jumped"])
