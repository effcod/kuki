extends MainButtonSuite
## Spaní na hlavním tlačítku jen u hnízda (docs/specs/042-main-button.md). Zbytek je
## ve spec_042_test.gd, vlastní soubor je kvůli délce, viz verify.sh.


## Načtená hra začíná v levelu 2 na místě na spaní. První stisk nesmí prospat den (H136, H262).
func test_first_press_after_loading_in_the_nest_does_not_sleep() -> void:
	for id in CHICKS:
		for way: String in ["mezerník", "velké tlačítko"]:
			GameFixture.forget_everything()
			var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
			var difficulty := GameFixture.difficulty_of(id)
			var saved := Game.new(data, SaveFile.new(GameFixture.save_path()), difficulty)
			saved.visit(&"web_meadow")
			(saved.level as WebLevel).web_cuts = WebLevel.WEB_CUTS
			(saved.level as WebLevel).nest_shown = true
			(saved.level as WebLevel).key_given = true
			saved._save()
			_open(LOADED, id)
			assert_vector(_chick().position).is_equal(_game.level.nest)
			_step(2.0)
			assert_str(String(_controls()._shown_main)).is_equal("jump")
			_press_main_by(way)
			_step(1.5)
			assert_bool(_game.is_sleeping()).is_false()
			assert_array(_seen).contains([&"jumped"])
			# Kdo vyjde ven a vrátí se, spát může.
			_put(_game.level.nest + Vector2(0, 3.0))
			_step()
			_put(_game.level.nest + Vector2(0, 1.0))
			_step(0.6)
			assert_str(String(_controls()._shown_main)).is_equal("sleep")


## V domečku se spí jen u hnízda, u fotografie i u dveří se skáče.
func test_sleep_is_offered_only_by_the_nest() -> void:
	_open(&"meadow")
	for place: StringName in [&"room_door", &"room_photo", &"room_right"]:
		_put(_game.map.places[place])
		_step(3.0)
		assert_bool(_game.map.is_in_home(_chick().position) or place == &"room_door").is_true()
		assert_str(String(_controls()._shown_main)).override_failure_message(place).is_equal("jump")
		# V noci tu kuřátko pořád usne jako doma.
		assert_bool(_game.level.can_sleep() or place == &"room_door").is_true()
	_put(_game.map.home_route[-1])
	_step(0.6)
	assert_str(String(_controls()._shown_main)).is_equal("sleep")


## Mačká v rytmu a přestane, až si měsíce všimne. Omylem usnout nesmí, v domečku ani u hnízda
## v levelu 2, a kdo se potom zastaví a chce spát, usne.
func test_hopping_by_the_nest_never_puts_the_chick_to_sleep() -> void:
	for id in CHICKS:
		for map: StringName in [&"meadow", &"web_meadow"]:
			for rhythm: float in [0.35, 0.5, 0.75, 1.0, 1.3, 1.6]:
				for skill: float in [0.0, 1.0]:
					var message := "%s %s, rytmus %s, trénink %s" % [id, map, rhythm, skill]
					_open(map, id)
					_set_up(&"nest" if map == &"meadow" else &"bed")
					_hop_in_rhythm(rhythm, skill, message)
					# Nejdelší skok trvá vteřinu a po něm ještě chvíli stojí.
					_step(3.0)
					var icon := String(_controls()._shown_main)
					assert_str(icon).override_failure_message(message).is_equal("sleep")
					_press(KEY_SPACE)
					assert_bool(_game.is_sleeping()).override_failure_message(message).is_true()


func _hop_in_rhythm(rhythm: float, skill: float, message: String) -> void:
	# Už stojí u hnízda a měsíc svítí, začíná proto skokem na Shiftu.
	_press(KEY_SHIFT)
	var moon := 0.0
	var until_press := rhythm
	for _i in ceili(12.0 / TICK):
		_chick().leap.jump_skill = skill
		_step()
		until_press -= TICK
		moon = moon + TICK if _controls()._shown_main == &"sleep" else 0.0
		if moon >= 0.5:
			return
		if until_press <= 0.0:
			until_press = rhythm
			_press(KEY_SPACE)
			assert_bool(_game.is_sleeping()).override_failure_message(message).is_false()


## Kdo do domečku vběhne, neskáče a drží směr k hnízdu, má měsíc do dvou vteřin.
func test_who_walks_to_the_nest_falls_asleep_easily() -> void:
	for id in CHICKS:
		_open(&"meadow", id)
		_put(_game.map.home_route[1], Vector2.UP)
		_key(KEY_UP, true)
		_key(KEY_LEFT, true)
		_wait_for(&"sleep", 4.0)
		_press(KEY_SPACE)
		_key(KEY_UP, false)
		_key(KEY_LEFT, false)
		assert_bool(_game.is_sleeping()).is_true()
