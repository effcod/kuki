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


func test_damaged_or_newer_save_is_refused() -> void:
	assert_object(SaveData.from_dictionary({})).is_null()
	assert_object(SaveData.from_dictionary({"version": SaveData.VERSION, "day": "x"})).is_null()
	var newer := SaveData.new().to_dictionary()
	newer["version"] = SaveData.VERSION + 1
	assert_object(SaveData.from_dictionary(newer)).is_null()


func test_deeds_and_hearts_survive_saving() -> void:
	var saved := SaveData.new()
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
