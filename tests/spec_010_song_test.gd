extends GdUnitTestSuite
## Krok na první leknín a zpěv, který se vždycky dohraje, ze zadání docs/specs/010-frog-song.md.
## Na první leknín dojde jen Maja, jak je to u Juli, zkouší spec_030_test.gd.

const SHORE := Vector2(9.6, 0.0)

var _game: Game
var _song: FrogSong
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
	_open()


func after() -> void:
	GameFixture.forget_save()


func _open() -> void:
	_game = Game.new(GameFixture.chick(), SaveFile.new(GameFixture.save_path()))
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


func _tones() -> Array[StringName]:
	return _seen.filter(func(kind: StringName) -> bool: return kind.begins_with("tone_"))


## Hráč drží směr k leknínu, dokud na něm kuřátko nestojí.
func _walk_to(pad: int, seconds: float = 2.0) -> bool:
	for _i in roundi(seconds / GameFixture.TICK):
		var gap := _place(pad) - _game.chick.position
		if gap.length() < 0.1:
			return true
		_game.tick(GameFixture.TICK, gap.normalized())
	return false


## Každý tón, který žába zazpívala: leknín, který se u něj rozsvítil.
func _watch_lights(seconds: float, lights: Array[int]) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		var before := _song.lit
		_game.tick(GameFixture.TICK)
		if _song.lit >= 0 and _song.lit != before:
			lights.append(_song.lit)


func test_the_first_leaf_can_be_walked_on_from_any_side_of_the_shore() -> void:
	for row: float in [-0.7, -0.4, 0.0, 0.3, 0.6]:
		GameFixture.forget_save()
		_open()
		_game.chick.position = Vector2(9.2, row)
		assert_bool(_walk_to(6)).override_failure_message("%s" % row).is_true()
		assert_bool(_song.is_solid(6)).is_true()
		assert_int(_song.next_pad()).is_equal(1)
		assert_int(_tones().count(&"tone_2")).is_equal(1)
		assert_array(_seen).not_contains([&"splashed", &"pad_sank", &"jumped"])


## Stačí držet rovně doprava, na střed leknínu se mířit nemusí.
func test_walking_straight_ahead_gets_on_the_first_leaf() -> void:
	for row: float in [-0.65, -0.3, 0.0, 0.3, 0.7]:
		_open()
		_game.chick.position = Vector2(9.2, row)
		GameFixture.run(_game, 1.5, Vector2.RIGHT)
		assert_float(_game.chick.position.x).override_failure_message("%s" % row).is_greater(11.0)
		assert_int(_song.next_pad()).is_equal(1)


func test_standing_on_the_first_leaf_sounds_its_tone_only_once() -> void:
	_game.chick.position = SHORE
	assert_bool(_walk_to(6)).is_true()
	# Žába za tu dobu zazpívá celou sloku, její první tón je ten druhý.
	GameFixture.run(_game, 4.0)
	assert_array(_tones()).contains_exactly([&"tone_2", &"tone_2", &"tone_5", &"tone_4"])
	assert_bool(_game.is_in_water()).is_false()


func test_first_leaves_of_the_next_verses_can_be_walked_on_from_the_solid_ones() -> void:
	_game.chick.position = SHORE
	for verse: Array in [[6, 1, 8], [14, 9, 3, 4], [10, 15, 16, 17, 11]]:
		var first: int = verse[0]
		assert_bool(_walk_to(first)).override_failure_message("leknín %d" % first).is_true()
		for pad: int in verse.slice(1):
			_hop(pad)
	assert_bool(_song.is_over()).is_true()
	assert_int(_seen.count(&"jumped")).is_equal(9)
	assert_array(_seen).not_contains([&"splashed", &"pad_sank"])


## Pěšky se na jiný leknín než první nedostane, ani když se do něj tlačí.
func test_walking_never_starts_a_wrong_leaf_or_ends_in_the_water() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for verses: int in [0, 1, 2]:
		_open()
		_song.verses = verses
		var start: Vector2 = [SHORE, _place(8), _place(4)][verses]
		_game.chick.position = start
		for _i in 70:
			_game.chick.energy.value = 1.0
			GameFixture.run(_game, 0.3, Vector2.from_angle(random.randf() * TAU))
			assert_bool(_game.is_in_water()).is_false()
			if _game.chick.position.distance_to(start) > 4.0:
				_game.chick.position = start
		assert_int(_song.verses).is_equal(verses)
		assert_int(_song.next_pad()).is_equal([1, 9, 15][verses])
		assert_array(_seen).not_contains([&"splashed", &"pad_sank"])


## Proud kuřátko přes první leknín jen pronese, na břeh ho donese vždycky.
func test_after_a_mistake_the_current_brings_the_chick_ashore_and_it_can_walk_again() -> void:
	_game.chick.position = SHORE
	assert_bool(_walk_to(6)).is_true()
	# Hned po došlápnutí by skok ještě patřil prvnímu leknínu.
	GameFixture.run(_game, FrogSong.ARRIVES_FOR)
	_hop(7)
	assert_array(_seen).contains([&"pad_sank", &"splashed"])
	for _i in 150:
		if not _game.is_in_water():
			break
		_game.tick(GameFixture.TICK)
		assert_int(_song.next_pad()).is_equal(6)
	assert_bool(_game.map.is_dry(_game.chick.position, 0.4)).is_true()
	assert_bool(_walk_to(6)).is_true()
	assert_int(_song.next_pad()).is_equal(1)
	assert_bool(_game.is_in_water()).is_false()


func test_the_other_chick_does_not_start_the_verse() -> void:
	_game.chick.remember(&"trap_open")
	_game.chick.position = Vector2(9.6, 0.0)
	GameFixture.run(_game, 0.5)
	for _i in 60:
		_game.friend.chick.position = _place(6)
		_game.tick(GameFixture.TICK)
	assert_int(_song.next_pad()).is_equal(6)
	assert_bool(_song.is_solid(6)).is_false()


func test_frog_sings_the_whole_verse_even_when_the_chick_does_not_wait() -> void:
	_game.chick.position = SHORE
	var lights: Array[int] = []
	# Jde a skáče hned, žába ještě nezačala.
	assert_bool(_walk_to(6)).is_true()
	assert_int(_song.lit).is_equal(-1)
	_game.chick.look_at(_place(1))
	_game.jump()
	_watch_lights(3.0, lights)
	assert_array(lights).contains_exactly([6, 1, 8])
	assert_int(_song.next_pad()).is_equal(8)


func test_frog_starts_even_when_the_chick_never_stops_jumping() -> void:
	_game.chick.position = SHORE
	_game.chick.facing = Vector2.LEFT
	var lights: Array[int] = []
	for _i in 100:
		_game.jump()
		_watch_lights(GameFixture.TICK, lights)
	assert_int(_seen.count(&"jumped")).is_greater(4)
	assert_array(lights).contains_exactly([6, 1, 8])


func test_jumping_does_not_cut_the_song_off() -> void:
	_game.chick.position = SHORE
	var lights: Array[int] = []
	_watch_lights(1.1, lights)
	assert_array(lights).contains_exactly([6])
	for pad: int in [6, 1]:
		_game.chick.look_at(_place(pad))
		_game.jump()
		_watch_lights(0.6, lights)
	_watch_lights(0.8, lights)
	assert_array(lights).contains_exactly([6, 1, 8])


## Po chybě uprostřed zpěvu žába dozpívá, odmlčí se a začne znovu od prvního leknínu.
func test_mistake_does_not_cut_the_song_off_and_it_starts_again() -> void:
	_game.chick.position = SHORE
	var lights: Array[int] = []
	assert_bool(_walk_to(6)).is_true()
	_watch_lights(1.0, lights)
	assert_array(lights).contains_exactly([6])
	_game.chick.look_at(_place(7))
	_game.jump()
	_watch_lights(6.0, lights)
	assert_array(_seen).contains([&"pad_sank"])
	assert_array(lights).contains_exactly([6, 1, 8, 6, 1, 8])


func test_after_a_mistake_the_whole_verse_is_sung_even_when_the_chick_hurries() -> void:
	_game.chick.position = SHORE
	assert_bool(_walk_to(6)).is_true()
	_watch_lights(4.0, [])
	_hop(7)
	for _i in 150:
		if not _game.is_in_water():
			break
		_game.tick(GameFixture.TICK)
	assert_bool(_walk_to(6)).is_true()
	assert_int(_song.lit).is_equal(-1)
	var lights: Array[int] = []
	_watch_lights(3.0, lights)
	assert_array(lights).contains_exactly([6, 1, 8])


## Kdo je rychlejší než žába, uslyší starou sloku do konce a po pauze celou novou.
func test_verse_finished_during_the_song_is_sung_to_the_end_before_the_next_one() -> void:
	_game.chick.position = SHORE
	_watch_lights(1.1, [])
	_song.land(_place(6))
	_song.land(_place(1))
	_song.land(_place(8))
	assert_int(_song.verses).is_equal(1)
	var lights: Array[int] = []
	_watch_lights(1.9, lights)
	assert_array(lights).contains_exactly([1, 8])
	assert_int(_song.lit).is_equal(-1)
	_watch_lights(0.9, lights)
	assert_array(lights).contains_exactly([1, 8])
	_watch_lights(3.0, lights)
	assert_array(lights).contains_exactly([1, 8, 14, 9, 3, 4])


func test_last_verse_is_sung_to_the_end_and_then_the_frog_is_quiet() -> void:
	_song.verses = 2
	_game.chick.position = _place(4)
	var lights: Array[int] = []
	_watch_lights(1.1, lights)
	for pad: int in [10, 15, 16, 17, 11]:
		_song.land(_place(pad))
	assert_bool(_song.is_over()).is_true()
	_watch_lights(12.0, lights)
	assert_array(lights).contains_exactly([10, 15, 16, 17, 11])
	assert_int(_song.lit).is_equal(-1)
	assert_str(String(_song.frog.wish)).is_empty()


## Přeletěl jezero nebo odešel: co žába začala, dozpívá, a nic dalšího nezačne.
func test_leaving_the_lake_does_not_cut_the_song_off() -> void:
	for place: Vector2 in [Vector2(20.0, 0.2), Vector2(-2.0, 0.0)]:
		_open()
		_game.chick.position = SHORE
		var lights: Array[int] = []
		_watch_lights(1.1, lights)
		_game.chick.position = place
		_watch_lights(12.0, lights)
		assert_array(lights).contains_exactly([6, 1, 8])


func test_idle_chick_hears_the_rest_of_the_verse() -> void:
	_game.chick.position = SHORE
	var lights: Array[int] = []
	_watch_lights(3.2, lights)
	_hop(6)
	_watch_lights(4.5, lights)
	assert_array(lights).contains_exactly([6, 1, 8])
	_watch_lights(2.0, lights)
	assert_array(lights).contains_exactly([6, 1, 8, 1, 8])


## Spánek a odchod na jinou mapu zpěv utnou, potom zazní celý od začátku.
func test_sleep_and_travel_silence_the_frog_until_the_chick_is_back() -> void:
	for sleeps: bool in [true, false]:
		_open()
		_game.chick.position = SHORE
		_watch_lights(1.8, [])
		assert_int(_song.lit).is_equal(1)
		if sleeps:
			_game.chick.brain.stop()
			_game.chick.energy.value = 0.0
			_game.tick(GameFixture.TICK)
			assert_bool(_game.is_sleeping()).is_true()
			assert_int(_song.lit).is_equal(-1)
			GameFixture.run(_game, 3.6)
		else:
			_game.visit(&"meadow")
			_game.visit(&"web_meadow")
			assert_int(_song.lit).is_equal(-1)
			_game.chick.position = SHORE
		var lights: Array[int] = []
		_watch_lights(3.2, lights)
		assert_array(lights).contains_exactly([6, 1, 8])


## Potopený leknín nesvítí, záře ale musí být u něj, ne u toho předchozího.
func test_glow_is_always_at_the_leaf_that_sounds() -> void:
	var pads: LilyPads = auto_free(LilyPads.new(_song, _game.map.pads))
	add_child(pads)
	_game.chick.position = SHORE
	_watch_lights(1.8, [])
	assert_int(_song.lit).is_equal(1)
	pads.sink(_place(1))
	pads.refresh(GameFixture.TICK)
	assert_bool(pads._glow.visible).is_true()
	assert_vector(Vector2(pads._glow.position.x, pads._glow.position.z)).is_equal(_place(1))
