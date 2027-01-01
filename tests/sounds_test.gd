extends GdUnitTestSuite
## Smyčky a nálady hudby.

var _chick := Character.new(GameFixture.chick(), Vector2.ZERO)


func _open_sounds() -> Sounds:
	var sounds: Sounds = auto_free(Sounds.new())
	add_child(sounds)
	return sounds


func test_moods_of_music_blend_and_only_one_stays() -> void:
	var sounds := _open_sounds()
	sounds.refresh(_chick, 0.0, 5.0)
	for mood: StringName in [&"danger", &"finale", &"calm"]:
		var before := sounds._mood
		sounds.play_music(mood)
		sounds.refresh(_chick, 0.0, 0.25)
		assert_bool(sounds._music[mood].playing and sounds._music[before].playing).is_true()
		sounds.refresh(_chick, 0.0, 5.0)
		for other in sounds._music:
			assert_bool(sounds._music[other].playing).is_equal(other == mood)
			assert_bool(sounds._music[other].stream.get("loop")).is_true()
	assert_float(sounds._music[&"calm"].loudness).is_equal_approx(-20.0, 0.01)


func test_a_loop_rises_goes_round_and_fades_away() -> void:
	var sounds := _open_sounds()
	assert_bool(sounds._loops[&"snore"].playing).is_false()
	sounds.loops = {&"snore": 0.5}
	sounds.refresh(_chick, 0.0, 1.0)
	assert_bool(sounds._loops[&"snore"].playing).is_true()
	var half := linear_to_db(db_to_linear(-10.0) * 0.5)
	assert_float(sounds._loops[&"snore"].loudness).is_equal_approx(half, 0.01)
	for loop in sounds._loops:
		var wav := sounds._loops[loop].stream as AudioStreamWAV
		assert_int(wav.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
		assert_int(wav.loop_end).is_greater(wav.mix_rate)
	sounds.loops = {}
	sounds.refresh(_chick, 0.0, 0.1)
	assert_bool(sounds._loops[&"snore"].playing).is_true()
	sounds.refresh(_chick, 0.0, 0.3)
	assert_bool(sounds._loops[&"snore"].playing).is_false()


## Při líhnutí fouká jen vítr, potom ztichne a hudba zesílí.
func test_only_the_wind_is_heard_while_hatching() -> void:
	var sounds := _open_sounds()
	sounds.is_lonely = true
	sounds.refresh(_chick, 0.0, 2.0)
	assert_float(sounds._loops[&"wind"].loudness).is_equal_approx(-14.0, 0.01)
	assert_float(sounds._music[&"calm"].loudness).is_less(-60.0)
	sounds.is_lonely = false
	sounds.refresh(_chick, 0.0, 4.0)
	assert_bool(sounds._loops[&"wind"].playing).is_false()
	assert_float(sounds._music[&"calm"].loudness).is_equal_approx(-20.0, 0.01)


## Hlasitost, která se za hraní mění přímo přehrávači, Godot 4.8 shodí: zvukové vlákno čte smazanou
## paměť. Musí jít přes vlastní cestu každého přehrávače.
func test_volume_changes_only_on_the_way_of_each_player() -> void:
	_open_sounds()
	var count := AudioServer.bus_count
	var sounds := _open_sounds()
	assert_int(AudioServer.bus_count).is_equal(count)
	var ways: Array[StringName] = []
	for darkness: float in [0.0, 0.5, 1.0]:
		sounds.loops = {&"wind": darkness, &"snore": darkness, &"bees": darkness}
		sounds.refresh(_chick, darkness, 5.0)
		for player: LoopPlayer in [sounds._birds] + sounds._music.values() + sounds._loops.values():
			assert_float(player.volume_db).is_equal(0.0)
			var index := AudioServer.get_bus_index(player.bus)
			assert_int(AudioServer.get_bus_effect_count(index)).is_equal(1)
			var volume := AudioServer.get_bus_effect(index, 0) as AudioEffectAmplify
			assert_bool(is_equal_approx(volume.volume_db, player.loudness)).is_true()
			if darkness == 0.0:
				ways.append(player.bus)
	assert_float(sounds._birds.loudness).is_equal(-40.0)
	assert_array(ways).has_size(7).not_contains([&"Master"])
	for way in ways:
		assert_int(ways.count(way)).is_equal(1)
	# Jinam by hudbu posunul do strany hlas některého zvířete.
	for index in range(1, AudioServer.bus_count):
		assert_str(String(AudioServer.get_bus_send(index))).is_equal("Master")


## Za koncem hudby nesmí být dlouhé ticho, opakovalo by se s ní pořád dokola.
func test_music_is_as_long_as_the_catalog_says() -> void:
	var catalog: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://assets/catalog.json")
	)
	for mood: StringName in [&"calm", &"danger", &"finale"]:
		var file: String = Sounds.MUSIC[mood]
		var song: AudioStream = load(Sounds.FOLDER + file)
		var expected: float = catalog["sounds/" + file]["size"][0]
		assert_float(song.get_length()).is_equal_approx(expected, 0.5)
		assert_float(song.get_length()).is_less(170.0)
