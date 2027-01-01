extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/010-frog-song.md.

const SHORE := Vector2(9.6, 0.0)
const CHICKS: Array[String] = ["red", "rainbow"]

var _game: Game
var _song: FrogSong
var _seen: Array[StringName] = []


func before_test() -> void:
	_open("red")


func after() -> void:
	GameFixture.forget_save()


## Nová hra v levelu 2.
func _open(chick: String) -> void:
	GameFixture.forget_save()
	_load(chick)


func _load(chick: String) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
	_game = GameFixture.open(data)
	if _game.level is MeadowLevel:
		GameFixture.go_to_second_map(_game)
	_game.clock.day_seconds = 100000.0
	_song = (_game.level as WebLevel).song
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _place(pad: int) -> Vector2:
	return Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)


## Hráč zamíří na leknín, stiskne skok a počká, až kuřátko dopadne.
func _hop(pad: int) -> void:
	while _game.chick.brain.is_holding():
		_game.tick(GameFixture.TICK)
	_game.chick.look_at(_place(pad))
	_game.jump()
	for _i in 60:
		_game.tick(GameFixture.TICK)
		if not _game.chick.leap.is_airborne():
			return


func _sing_through(verses: int) -> void:
	for i in range(_song.verses, verses):
		for pad in _game.map.songs[i]:
			_hop(pad)
			assert_bool(_game.is_in_water()).override_failure_message("leknín %d" % pad).is_false()


func test_frog_sings_the_first_verse_when_the_chick_comes() -> void:
	_game.chick.position = Vector2(0, 0)
	GameFixture.run(_game, 4.0)
	assert_array(_seen).not_contains([&"tone_2"])
	_game.chick.position = SHORE
	GameFixture.run(_game, 3.5)
	var tones := _seen.filter(func(kind: StringName) -> bool: return kind.begins_with("tone_"))
	assert_array(tones).contains_exactly([&"tone_2", &"tone_5", &"tone_4"])
	assert_str(String(_song.frog.icon())).is_equal("note")
	assert_int(_song.lit).is_equal(-1)


func test_frog_repeats_the_song_after_a_while() -> void:
	_game.chick.position = SHORE
	GameFixture.run(_game, 12.0)
	assert_int(_seen.count(&"tone_2")).is_equal(2)


func test_both_chicks_cross_by_the_song_even_untrained_and_tired() -> void:
	for chick in CHICKS:
		_open(chick)
		_game.chick.energy.value = 0.3
		_game.chick.position = SHORE
		_sing_through(3)
		assert_bool(_song.is_over()).is_true()
		assert_int(_seen.count(&"verse_done")).is_equal(2)
		assert_int(_seen.count(&"song_done")).is_equal(1)


func test_wrong_leaf_sinks_and_finished_verses_stay() -> void:
	_game.chick.position = SHORE
	_sing_through(1)
	_hop(_game.map.songs[1][0])
	_seen.clear()
	_hop(15)
	assert_array(_seen).contains([&"pad_sank", &"splashed"])
	assert_bool(_game.is_in_water()).is_true()
	GameFixture.run(_game, 6.0)
	assert_bool(_game.is_in_water()).is_false()
	assert_int(_song.verses).is_equal(1)
	assert_int(_song.next_pad()).is_equal(_game.map.songs[1][0])
	assert_bool(_song.is_solid(_game.map.songs[0][2])).is_true()
	assert_bool(_song.is_solid(_game.map.songs[1][0])).is_false()


## Maje. Juli prozradí míň, viz spec_030_test.gd.
func test_frog_helps_after_two_mistakes() -> void:
	_open("rainbow")
	assert_int(_song.hint()).is_equal(_game.map.songs[0][0])
	_game.chick.position = SHORE
	_hop(_game.map.songs[0][0])
	assert_int(_song.hint()).is_equal(-1)
	for _i in 2:
		_song.land(_place(17))
	assert_int(_song.hint()).is_equal(_song.next_pad())
	_hop(_song.next_pad())
	assert_int(_song.hint()).is_equal(_song.next_pad())


func test_the_chick_cannot_walk_off_a_leaf() -> void:
	_song.finish()
	var random := RandomNumberGenerator.new()
	random.seed = 3
	_game.chick.position = _place(8)
	for _i in 300:
		_game.chick.energy.value = 1.0
		GameFixture.run(_game, 0.3, Vector2.from_angle(random.randf() * TAU))
		assert_bool(_game.is_in_water()).is_false()


func test_run_up_by_the_leaves_ends_on_a_leaf_not_in_the_water() -> void:
	_game.chick.position = SHORE
	_game.chick.facing = Vector2.RIGHT
	_game.chick.leap.running = 2.0
	assert_bool(_game.chick.leap.can_fly()).is_true()
	assert_bool(_game.will_fly).is_false()
	_game.jump()
	GameFixture.run(_game, 1.0, Vector2.RIGHT)
	assert_bool(_game.is_in_water()).is_false()
	assert_bool(_song.is_solid(_game.map.songs[0][0])).is_true()


## Samotný přelet zkouší spec_007_test.gd, tady už kuřátko na druhém břehu stojí.
func test_frog_raises_the_leaves_for_a_chick_on_the_far_shore() -> void:
	_game.chick.position = Vector2(20.0, 0.2)
	GameFixture.run(_game, 0.2)
	assert_bool(_song.is_over()).is_true()
	assert_array(_seen).contains([&"song_done"])


func test_finished_verses_are_saved_and_older_saves_start_from_the_beginning() -> void:
	_game.chick.position = SHORE
	_sing_through(2)
	var level := _game.level as WebLevel
	level.nest_shown = true
	GameFixture.run(_game, 1.0)
	_game.chick.position = _game.map.places[&"bed"]
	GameFixture.run(_game, Night.AFTER_JUMP)
	_game.act()
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
	_load("red")
	assert_int(_song.verses).is_equal(2)
	var older := SaveData.new().to_dictionary()
	older.erase("frog_verses")
	older["version"] = 7
	assert_int(SaveData.from_dictionary(older).frog_verses).is_equal(0)


## Další tón musí být vždycky na dosah skoku z toho předchozího, i když se zatáčí jen klávesami.
func test_every_step_of_the_song_is_within_reach() -> void:
	var before := SHORE
	for verse in _game.map.songs:
		for pad in verse:
			_game.chick.position = before
			var aim := before.direction_to(_place(pad))
			assert_vector(_song.hop_target(before, aim)).is_equal(_place(pad))
			var by_keys := Vector2.from_angle(roundf(aim.angle() / (PI / 4.0)) * PI / 4.0)
			assert_vector(_song.hop_target(before, by_keys)).is_equal(_place(pad))
			before = _place(pad)


## Kdo na leknín došel, stojí u kraje. Na další skočí, i když míří od sebe a ne od středu leknínu.
func test_hop_from_the_edge_of_a_leaf_goes_where_the_chick_looks() -> void:
	for step: Vector3i in [Vector3i(0, 6, 1), Vector3i(1, 14, 9), Vector3i(2, 10, 15)]:
		_open("red")
		_song.verses = step.x
		var first := _place(step.y)
		_song.land(first)
		for i in 16:
			var from := first + Vector2.from_angle(TAU * i / 16.0) * 0.7
			var next := _place(step.z)
			(
				assert_vector(_song.hop_target(from, from.direction_to(next)))
				. override_failure_message("z %s na %d" % [from, step.z])
				. is_equal(next)
			)


## Po chybě ve druhé sloce proud kuřátko donese na kraj prvního leknínu a zpátky vede jen pevný.
func test_hop_from_the_edge_prefers_a_solid_leaf_over_a_wrong_one() -> void:
	_song.verses = 1
	var from := Vector2(11.38, 0.53)
	assert_vector(_song.hop_target(from, from.direction_to(_place(1)))).is_equal(_place(1))
	assert_vector(_song.hop_target(from, Vector2(1, -1))).is_equal(_place(1))


func test_jump_from_the_very_edge_of_the_shore_lands_on_the_first_leaf() -> void:
	_game.chick.position = Vector2(10.03, 0.35)
	assert_bool(_game.map.is_dry(_game.chick.position, 0.4)).is_true()
	_game.chick.facing = Vector2.RIGHT
	_game.jump()
	GameFixture.run(_game, 1.0)
	assert_vector(_game.chick.position).is_equal_approx(_place(6), Vector2(0.01, 0.01))
	assert_bool(_game.is_in_water()).is_false()


## Z nálezu: Maja běžela po cestě, skočila až na kraji prvního leknínu a potopila se za ním.
## Ať skočí kdekoli od břehu až za jeho střed, stojí potom na něm a písnička jde dál.
func test_jump_while_running_to_the_first_leaf_never_misses_it() -> void:
	for chick in CHICKS:
		for row: float in [-0.5, 0.0, 0.5]:
			for ticks in range(3, 27, 3):
				_open(chick)
				_game.chick.position = Vector2(9.0, row)
				GameFixture.run(_game, ticks * GameFixture.TICK, Vector2.RIGHT)
				var from := _game.chick.position
				_game.jump()
				GameFixture.run(_game, 0.1, Vector2.RIGHT)
				GameFixture.run(_game, 1.0)
				var message := "%s skočí z %s" % [chick, from]
				assert_array(_seen).override_failure_message(message).not_contains([&"pad_sank"])
				if _game.map.is_dry(_game.chick.position, 0.4):
					continue
				assert_vector(_game.chick.position).override_failure_message(message).is_equal(
					_place(6)
				)
				assert_int(_song.next_pad()).override_failure_message(message).is_equal(1)
				_hop(1)
				assert_int(_song.next_pad()).override_failure_message(message).is_equal(8)


## Kdo se na kraji prvního leknínu zastaví a skočí k jeho středu, neskočí přes něj.
func test_hop_from_the_edge_of_the_first_leaf_toward_its_middle_stays_on_it() -> void:
	for chick in CHICKS:
		_open(chick)
		_song.land(_place(6))
		_song.tick(1.0, _game.chick, true)
		assert_vector(_song.hop_target(_place(6) + Vector2(-0.6, 0), Vector2.RIGHT)).is_equal(
			_place(6)
		)
		# Ze středu už rozhoduje jen to, kam se dívá.
		assert_vector(_song.hop_target(_place(6), Vector2.RIGHT)).is_equal(_place(7))
