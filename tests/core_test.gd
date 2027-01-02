extends GdUnitTestSuite
## Malé testy jednotlivých částí logiky.


func _reaction(event: StringName, intent: StringName, priority: int) -> ReactionData:
	var reaction := ReactionData.new()
	reaction.event = event
	reaction.intent = intent
	reaction.priority = priority
	return reaction


func test_day_turns_into_dusk_night_and_next_morning() -> void:
	var clock := DayClock.new(100.0)
	assert_bool(clock.is_dusk()).is_false()
	clock.advance(75.0)
	assert_bool(clock.is_dusk()).is_true()
	assert_bool(clock.is_night()).is_false()
	clock.advance(15.0)
	assert_bool(clock.is_night()).is_true()
	clock.advance(15.0)
	assert_int(clock.day).is_equal(2)
	assert_float(clock.time).is_equal_approx(0.05, 0.001)


func test_darkness_comes_with_dusk_and_leaves_before_the_morning() -> void:
	var clock := DayClock.new()
	clock.advance(Tuning.DAYLIGHT_SECONDS)
	assert_float(clock.darkness()).is_equal_approx(0.0, 0.001)
	assert_float(clock.seconds_to_night()).is_equal_approx(Tuning.DUSK_SECONDS, 0.01)
	clock.advance(Tuning.DUSK_SECONDS - Tuning.LAST_YAWN_BEFORE_NIGHT)
	assert_float(clock.darkness()).is_between(0.5, 0.9)
	assert_float(clock.seconds_to_night()).is_equal_approx(Tuning.LAST_YAWN_BEFORE_NIGHT, 0.01)
	clock.advance(Tuning.LAST_YAWN_BEFORE_NIGHT + 0.1)
	assert_bool(clock.is_night()).is_true()
	assert_float(clock.darkness()).is_equal_approx(1.0, 0.001)
	assert_float(clock.seconds_to_night()).is_equal(0.0)
	clock.advance(Tuning.NIGHT_SECONDS - 0.2)
	assert_bool(clock.is_night()).is_true()
	assert_float(clock.darkness()).is_equal_approx(0.0, 0.01)


func test_energy_stays_in_range_and_only_the_empty_is_slower() -> void:
	var energy := Energy.new()
	energy.gain(5.0)
	assert_float(energy.value).is_equal(1.0)
	assert_float(energy.speed_factor()).is_equal(1.0)
	energy.value = 0.001
	assert_float(energy.speed_factor()).is_equal(1.0)
	energy.spend(9.0)
	assert_float(energy.value).is_equal(0.0)
	assert_float(energy.speed_factor()).is_equal(0.5)


func test_senses_depend_on_distance_and_hearing() -> void:
	var event := WorldEvent.new(&"noise", Vector2.ZERO, 5.0)
	assert_bool(Senses.new(1.0).perceives(event, Vector2(4.9, 0))).is_true()
	assert_bool(Senses.new(1.0).perceives(event, Vector2(5.1, 0))).is_false()
	assert_bool(Senses.new(2.0).perceives(event, Vector2(9.9, 0))).is_true()


func test_fear_beats_hunger_and_hunger_beats_curiosity() -> void:
	var brain := (
		Brain
		. new(
			[
				_reaction(&"noise", &"curious", 10),
				_reaction(&"food", &"hungry", 40),
				_reaction(&"bear", &"afraid", 80),
			]
		)
	)
	var expected: Dictionary[StringName, String] = {
		&"noise": "curious", &"food": "hungry", &"bear": "afraid"
	}
	for event in expected:
		assert_bool(brain.notice(WorldEvent.new(event, Vector2.ZERO))).is_true()
		assert_str(String(brain.current.kind)).is_equal(expected[event])
	assert_bool(brain.notice(WorldEvent.new(&"noise", Vector2.ZERO))).is_false()
	assert_str(String(brain.current.kind)).is_equal("afraid")


func test_brain_ignores_unknown_event_and_finishes_intent() -> void:
	var brain := Brain.new([_reaction(&"noise", &"curious", 10)])
	assert_bool(brain.notice(WorldEvent.new(&"rain", Vector2.ZERO))).is_false()
	brain.notice(WorldEvent.new(&"noise", Vector2.ZERO))
	assert_object(brain.tick(1.0)).is_null()
	assert_object(brain.tick(1.0)).is_not_null()
	assert_object(brain.current).is_null()


## Reakce jsou jen data, bez tohohle by nikdo nepoznal, že některá zmizela.
func test_squirrel_and_both_chicks_notice_what_they_should() -> void:
	var chick: Array[StringName] = [&"acorn_fell", &"place_shown", &"worm_found", &"nothing_found"]
	chick.append_array([&"petted", &"thirst_gone", &"splashed", &"stone_shaken", &"stone_rolled"])
	chick.append_array([&"stump_knocked", &"stump_opened", &"sickle_found", &"board_placed"])
	chick.append_array([&"mouse_squeaks", &"mouse_freed", &"nest_shown", &"key_given"])
	chick.append_array([&"spider_came", &"verse_done", &"song_done", &"wolf_whimpered"])
	chick.append_array([&"wolf_growled", &"wolf_calmed", &"heart_lost"])
	var squirrel: Array[StringName] = [&"water_poured", &"thirst_gone", &"acorn_fell"]
	squirrel.append_array([&"stick_given", &"acorn_stored", &"place_shown"])
	var notices: Dictionary[String, Array] = {
		"animals/squirrel/animal": squirrel,
		"chicks/red/chick": chick,
		"chicks/rainbow/chick": chick
	}
	for who in notices:
		var data: CharacterData = load("res://content/%s.tres" % who)
		for event: StringName in notices[who]:
			var character := Character.new(data, Vector2.ZERO)
			character.perceive(WorldEvent.new(event, Vector2.ZERO))
			(
				assert_object(character.brain.current)
				. override_failure_message("%s nereaguje na %s" % [who, event])
				. is_not_null()
			)


func test_save_version_1_can_be_read() -> void:
	var text := '{"version":1,"day":4,"quest_solved":true,"place_found":false}'
	var content: Dictionary = JSON.parse_string(text)
	var data := SaveData.from_dictionary(content)
	assert_int(data.day).is_equal(4)
	assert_bool(data.quest_solved).is_true()
	assert_bool(data.stick_given).is_true()
	assert_bool(data.sickle_taken).is_false()
	assert_bool(data.water_done).is_true()
	assert_float(data.flight_skill).is_equal(0.0)


func test_save_version_2_keeps_water_and_training() -> void:
	var source := _old_saves()[1]
	assert_int(int(str(source["version"]))).is_equal(2)
	var data := SaveData.from_dictionary(source)
	assert_bool(data.water_done).is_true()
	assert_float(data.jump_skill).is_equal(0.5)
	assert_float(data.flight_skill).is_equal(0.25)


func test_older_save_without_stone_and_energy_can_be_read() -> void:
	var text := '{"version":2,"day":2,"quest_solved":false,"place_found":false,"water_cups":3}'
	var content: Dictionary = JSON.parse_string(text)
	var data := SaveData.from_dictionary(content)
	assert_float(data.energy).is_equal(1.0)
	assert_int(data.stone_tries).is_equal(0)


func test_sickle_from_under_the_stone_stays_in_older_save() -> void:
	var text := '{"version":3,"day":2,"quest_solved":false,"place_found":false,"stone_tries":8}'
	var content: Dictionary = JSON.parse_string(text)
	var data := SaveData.from_dictionary(content)
	assert_bool(data.sickle_taken).is_true()
	assert_bool(data.stump_open).is_true()
	assert_bool(data.stick_given).is_false()
	assert_bool(data.stick.is_finite()).is_false()


func test_damaged_or_newer_save_is_refused() -> void:
	assert_object(SaveData.from_dictionary({})).is_null()
	assert_object(SaveData.from_dictionary({"version": 1, "day": "x"})).is_null()
	var newer := SaveData.new().to_dictionary()
	newer["version"] = 99
	assert_object(SaveData.from_dictionary(newer)).is_null()


## Co ukládala která verze. Verze 1 až 3 jsou ze starších testů, 6, 8 a 9 z historie hry.
## Verze 4, 5 a 7 se v historii nedochovaly, jsou složené podle toho, co jim SaveData doplňuje.
func _old_saves() -> Array[Dictionary]:
	var texts: Array[String] = [
		'{"version":1,"day":4,"quest_solved":true,"place_found":false}',
		(
			'{"version":2,"day":2,"quest_solved":false,"place_found":false,"water_cups":3,'
			+ '"jump_skill":0.5,"flight_skill":0.25}'
		),
		(
			'{"version":3,"day":2,"quest_solved":false,"place_found":false,"water_cups":3,'
			+ '"jump_skill":0.5,"flight_skill":0.25,"energy":0.5,"stone_tries":8}'
		),
	]
	var fourth := (
		'"day":3,"quest_solved":true,"water_cups":3,"jump_skill":0.5,"flight_skill":0.25,'
		+ '"energy":0.5,"stone_tries":8,"has_stick":false,"stick_given":true,"stick_x":null,'
		+ '"stick_y":null,"stump_open":true,"sickle_taken":true'
	)
	var sixth := fourth + ',"meadow_cuts":3,"map":"web_meadow","things":["iron"],"web_cuts":3'
	var seventh := (
		fourth
		+ ',"meadow_cuts":3,"map":"web_meadow","things":["sickle","key"],"web_cuts":3'
		+ ',"nest_shown":true,"key_given":true,"spider_home":true'
	)
	texts.append('{"version":4,%s}' % fourth)
	texts.append('{"version":5,%s,"meadow_cuts":3}' % fourth)
	texts.append('{"version":6,%s,"nest_shown":true,"iron_given":true,"spider_home":false}' % sixth)
	texts.append('{"version":7,%s}' % seventh)
	texts.append('{"version":8,%s,"frog_verses":2}' % seventh)
	texts.append(
		(
			'{"version":9,%s,"frog_verses":2,"deeds":["mouse_free"],"hearts":3,"most_hearts":3}'
			% seventh
		)
	)
	(
		texts
		. append(
			(
				(
					'{"version":10,%s,"frog_verses":2,"deeds":["mouse_free"],"hearts":3,"most_hearts":3,'
					+ '"chick_name":"Eva"}'
				)
				% seventh
			)
		)
	)
	(
		texts
		. append(
			(
				(
					'{"version":11,%s,"frog_verses":2,"deeds":["mouse_free"],"hearts":3,"most_hearts":3,'
					+ '"chick_name":"Eva","difficulty":"easy"}'
				)
				% seventh
			)
		)
	)
	(
		texts
		. append(
			(
				(
					'{"version":12,%s,"frog_verses":2,"deeds":["mouse_free"],"hearts":3,"most_hearts":3,'
					+ '"chick_name":"Eva","difficulty":"easy","rocks_seed":7}'
				)
				% seventh
			)
		)
	)
	var saves: Array[Dictionary] = []
	for text in texts:
		var content: Dictionary = JSON.parse_string(text)
		saves.append(content)
	return saves


func test_every_older_save_opens_with_three_hearts_and_knows_about_the_mouse() -> void:
	var saves := _old_saves()
	assert_int(saves.size()).is_equal(SaveData.VERSION - 1)
	for i in saves.size():
		var version := i + 1
		assert_int(int(str(saves[i]["version"]))).is_equal(version)
		var data := SaveData.from_dictionary(saves[i])
		var deeds: Array[StringName] = []
		if version >= 6:
			deeds.append(&"mouse_free")
		assert_array(data.deeds).override_failure_message("verze %d" % version).is_equal(deeds)
		assert_int(data.hearts).is_equal(3)
		assert_str(data.chick_name).is_equal("" if version < 10 else "Eva")
		assert_str(String(data.difficulty)).is_equal("" if version < 11 else "easy")
		assert_int(data.most_hearts).is_equal(3)
		SaveFile.new(GameFixture.save_path()).write(data)
		var game := GameFixture.load_game()
		assert_int(game.chick.hearts.value).is_equal(3)
		assert_array(game.chick.deeds).is_equal(deeds)
		assert_bool(game.chick.things.has(&"sickle")).is_equal(version >= 3)
	GameFixture.forget_save()


func test_a_mouse_that_is_still_caught_is_not_free_in_an_older_save() -> void:
	var source := _old_saves()[7]
	source["web_cuts"] = 2
	assert_array(SaveData.from_dictionary(source).deeds).is_empty()


func test_deeds_and_hearts_survive_saving() -> void:
	var saved := SaveData.new()
	assert_int(int(str(saved.to_dictionary()["version"]))).is_equal(13)
	saved.deeds = [&"mouse_free", &"wolf_fed"]
	saved.hearts = 2
	saved.most_hearts = 4
	var content: Dictionary = JSON.parse_string(JSON.stringify(saved.to_dictionary()))
	var data := SaveData.from_dictionary(content)
	assert_array(data.deeds).is_equal([&"mouse_free", &"wolf_fed"])
	assert_int(data.hearts).is_equal(2)
	assert_int(data.most_hearts).is_equal(4)


func test_nonsense_hearts_in_a_save_are_put_right() -> void:
	# Uložená srdíčka a nejvyšší počet, potom totéž po načtení.
	for row: Array in [[0, 3, 1, 3], [-5, 0, 1, 3], [99, 99, 4, 4], [4, 3, 3, 3], ["x", "y", 3, 3]]:
		var source := SaveData.new().to_dictionary()
		source["hearts"] = row[0]
		source["most_hearts"] = row[1]
		var data := SaveData.from_dictionary(source)
		assert_array([data.hearts, data.most_hearts]).is_equal([row[2], row[3]])
