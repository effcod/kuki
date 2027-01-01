extends GdUnitTestSuite
## Které lekníny se potopí nadobro a kam kuřátko doplave (H300 až H302, H325), pro obě kuřátka.
## Juli tu má těžší hru, Maja lehčí. Co je jen v lehčí, zkouší spec_048_test.gd.

const TICK := GameFixture.TICK
const JULI := &"red"
const CHICKS: Array[StringName] = [JULI, &"rainbow"]
const WEST := Vector2(9.5, 0.0)
const EAST := Vector2(19.7, 0.1)
## Do žádné sloky nepatří.
const UNSUNG: Array[int] = [0, 2, 5, 7, 12, 13]

var _game: Game
var _song: FrogSong
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName, with_friend: bool = false) -> void:
	GameFixture.forget_save()
	_load(id)
	if with_friend:
		_game.chick.remember(Friend.JOINS_AFTER)
	_game.visit(&"web_meadow")
	_song = _game.level.song
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _load(id: StringName) -> void:
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_song = _game.level.song


func _place(pad: int) -> Vector2:
	return Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)


func _hop_to(at: Vector2) -> void:
	while _game.chick.brain.is_holding():
		_game.tick(TICK)
	_game.chick.look_at(at)
	_game.jump()
	_game.tick(TICK)
	while _game.chick.leap.is_airborne():
		_game.tick(TICK)


func _walk_to(at: Vector2) -> void:
	for _i in 60:
		if _game.chick.position.distance_to(at) < 0.1:
			return
		_game.tick(TICK, _game.chick.position.direction_to(at))


## Vrátí, kde kuřátko vylezlo z vody.
func _swim() -> Vector2:
	for _i in 200:
		_game.tick(TICK)
		if not _game.is_in_water():
			break
	assert_bool(_game.map.is_dry(_game.chick.position, _game.chick.data.radius)).is_true()
	return _game.chick.position


func _gone() -> Array:
	return range(_game.map.pads.size()).filter(_song.is_gone)


func test_wrong_leaf_outside_the_song_is_lost_only_for_juli() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.position = WEST
		_hop_to(_place(6))
		_hop_to(_place(7))
		assert_array(_seen).contains([&"pad_sank", &"splashed"])
		assert_array(_gone()).is_equal([7] if id == JULI else [])
		# Skok už zmizelý leknín nenabízí.
		var aim := _song.hop_target(_place(6), Vector2.RIGHT)
		assert_bool(aim == _place(7)).is_equal(id != JULI)
		if id == JULI:
			_swim()
		for pad in UNSUNG:
			_song.land(_place(pad))
		assert_array(_gone()).is_equal(UNSUNG if id == JULI else [])
		# Písnička jde dozpívat i bez nich.
		_game.chick.position = WEST
		for verse in _game.map.songs:
			for pad in verse:
				_hop_to(_place(pad))
		assert_bool(_song.is_over()).is_true()


func test_leaf_from_the_song_always_comes_back() -> void:
	for id in CHICKS:
		_open(id)
		for pad in _game.map.pads.size():
			if pad != _song.next_pad() and not UNSUNG.has(pad):
				_song.land(_place(pad))
		assert_int(_song._mistakes).is_equal(11)
		assert_array(_gone()).is_empty()


## Po dozpívání, po přeletu i po načtení zbude jedna řada, v každém sloupci jeden leknín.
func test_only_one_path_stays_after_the_song() -> void:
	for id in CHICKS:
		_open(id)
		var path := Array(_song.crossing)
		var others := range(18).filter(func(pad: int) -> bool: return not path.has(pad))
		assert_array(path.map(func(pad: int) -> int: return pad % 6)).is_equal(range(6))
		_game.chick.position = WEST
		for verse in _game.map.songs:
			for pad in verse:
				_hop_to(_place(pad))
		assert_array(_gone()).is_equal(others)
		assert_bool(_game.is_in_water()).is_false()
		_game._save()
		_load(id)
		assert_array(_gone()).is_equal(others)
		_open(id)
		_game.chick.position = EAST
		_game.tick(TICK)
		assert_array(_seen).contains([&"song_done"])
		assert_array(_gone()).is_equal(others)


func test_both_cross_by_the_path_there_and_back_with_the_friend() -> void:
	for id in CHICKS:
		_open(id, true)
		_song.finish()
		_game.chick.energy.value = 0.3
		_game._appear_at(WEST)
		var there := Array(_song.crossing)
		var back := there.duplicate()
		back.reverse()
		for way: Array in [[there, EAST], [back, WEST]]:
			for pad: int in way[0]:
				_hop_to(_place(pad))
				var message := "%s leknín %d" % [id, pad]
				var gap := _game.chick.position.distance_to(_place(pad))
				assert_float(gap).override_failure_message(message).is_less(0.1)
			var shore: Vector2 = way[1]
			_walk_to(shore)
			assert_vector(_game.chick.position).is_equal_approx(shore, Vector2(0.15, 0.15))
			GameFixture.run(_game, 3.0)
			var friend := _game.friend.chick
			assert_float(friend.position.distance_to(_game.chick.position)).is_less(3.0)
			# Nad vodou nezůstane, stojí na břehu nebo na posledním leknínu.
			assert_bool(friend.leap.is_airborne()).is_false()
			var is_dry := _game.map.is_dry(friend.position, friend.data.radius)
			assert_bool(is_dry or _song.holds(friend.position)).is_true()
		assert_array(_seen).not_contains([&"splashed"])


## Rovně se už jezero v těžší hře projít nedá a skok nikdy nemíří tam, kde leknín není.
func test_path_needs_jumping_and_jumps_aim_only_at_it() -> void:
	for id in CHICKS:
		_open(id)
		_song.finish()
		if id == JULI:
			_game.chick.position = WEST
			GameFixture.run(_game, 6.0, Vector2.RIGHT)
			assert_float(_game.chick.position.x).is_less(12.0)
		var allowed: Array = Array(_song.crossing).map(_place)
		for pad in _song.crossing:
			for i in 32:
				var aim := _song.hop_target(_place(pad), Vector2.from_angle(TAU * i / 32.0))
				assert_bool(aim == Vector2.INF or allowed.has(aim)).is_true()


## Po písničce doplave na bližší břeh, i když vyšlo z toho druhého a cestou jsou lekníny.
func test_after_the_song_the_chick_swims_to_the_nearer_shore() -> void:
	_open(JULI)
	_song.finish()
	for place: Vector2 in [_place(7), _place(2), _place(12), _place(4), _place(9), _place(5)]:
		for start: Vector2 in [WEST, EAST]:
			_game._appear_at(start)
			_game.chick.position = place
			assert_bool(_game.is_in_water()).is_true()
			var middle := (WEST.x + EAST.x) / 2.0
			var out := _swim()
			(
				assert_bool(out.x < middle)
				. override_failure_message("z %s, vyšlo z %s" % [place, start])
				. is_equal(place.x < middle)
			)


## Dokud není hotová žádná sloka, proud vrací na břeh, odkud kuřátko vyšlo.
func test_before_the_first_verse_the_current_brings_the_chick_back() -> void:
	for id in CHICKS:
		_open(id)
		_game._appear_at(WEST)
		_game.chick.position = Vector2(18.2, -3.0)
		assert_float(_swim().x).is_less(12.0)


## Z nálezu: kdo spadl uprostřed cesty, začínal od břehu. Teď vyleze na nejbližší hotový leknín.
func test_during_the_song_the_chick_swims_to_the_nearest_finished_leaf() -> void:
	# Hotové sloky, kde spadne, kam doplave.
	var falls: Array[Vector3i] = [
		Vector3i(1, 9, 8),
		Vector3i(1, 3, 8),
		Vector3i(1, 4, 8),
		Vector3i(2, 15, 9),
		Vector3i(2, 11, 4),
	]
	for id in CHICKS:
		for fall: Vector3i in falls:
			_open(id)
			_game._appear_at(WEST)
			_song.verses = fall.x
			_game.chick.position = _place(fall.y)
			assert_bool(_game.is_in_water()).is_true()
			for _i in 200:
				_game.tick(TICK)
				if not _game.is_in_water():
					break
			var message := "%s po pádu u leknínu %d" % [id, fall.y]
			var gap := _game.chick.position.distance_to(_place(fall.z))
			assert_float(gap).override_failure_message(message).is_less(MapData.PAD_RADIUS + 0.01)
			assert_bool(_song.is_over()).is_false()
			# Odtud rovnou skáče dál na začátek sloky.
			_hop_to(_place(_song.next_pad()))
			assert_int(_song._steps).override_failure_message(message).is_equal(1)


## Kdo skočí do vody hned u břehu, vyleze na břeh, i když má uprostřed hotové lekníny.
func test_near_the_shore_the_chick_swims_ashore() -> void:
	for id in CHICKS:
		_open(id)
		_game._appear_at(Vector2(9.5, -6.0))
		_song.verses = 2
		_game.chick.position = Vector2(11.0, -6.0)
		assert_float(_swim().x).is_less(10.5)


## Usne ve vodě uprostřed písničky: ráno je na hotovém leknínu, ne na začátku ani na druhém břehu.
func test_night_in_the_water_during_the_song_ends_on_a_finished_leaf() -> void:
	for id in CHICKS:
		_open(id)
		_game._appear_at(WEST)
		_song.verses = 2
		_game.chick.position = _place(11)
		_game.tick(TICK)
		_game._night.fall_asleep(_game.level, false)
		assert_bool(_game.is_in_water()).is_false()
		assert_vector(_game.chick.position).is_equal(_place(4))


## Zpátky doprostřed vedou hotové lekníny. Kdo míří trochu vedle, neskočí na špatný.
func test_way_back_to_the_verse_aims_at_finished_leaves() -> void:
	for id in CHICKS:
		_open(id)
		_song.verses = 2
		for step: Vector2i in [Vector2i(6, 1), Vector2i(1, 8), Vector2i(8, 9)]:
			var way := _place(step.x).direction_to(_place(step.y))
			for degrees in range(-35, 36, 5):
				var aim := _song.hop_target(_place(step.x), way.rotated(deg_to_rad(degrees)))
				var message := "%s z %d vedle o %d°" % [id, step.x, degrees]
				assert_bool(_song.holds(aim)).override_failure_message(message).is_true()
		# Až na sloku dosáhne, platí hádanka jako dřív: vedle je vedle.
		assert_vector(_song.hop_target(_place(4), Vector2.RIGHT)).is_equal(_place(5))


## Usne ve vodě: ráno je na bližším břehu.
func test_night_in_the_water_ends_on_the_nearer_shore() -> void:
	_open(JULI)
	_song.finish()
	_game._appear_at(WEST)
	_game.chick.position = _place(5)
	_game.tick(TICK)
	_game._night.fall_asleep(_game.level, false)
	assert_bool(_game.is_in_water()).is_false()
	assert_float(_game.chick.position.x).is_greater(18.0)


func test_picture_of_a_lost_leaf_sinks_and_stays_away() -> void:
	for id in CHICKS:
		_open(id)
		var pads: LilyPads = auto_free(LilyPads.new(_song, _game.map.pads))
		add_child(pads)
		_song.land(_place(7))
		pads.sink(_place(7))
		pads.refresh(0.1)
		assert_float(pads._scales[7]).is_between(0.2, LilyPads.RESTING - 0.05)
		for _i in 80:
			pads.refresh(TICK)
		var is_lost := pads._scales[7] < 0.02
		assert_bool(is_lost).is_equal(id == JULI)
		_song.finish()
		for _i in 80:
			pads.refresh(TICK)
		for pad in 18:
			assert_bool(pads._scales[pad] < 0.02).is_equal(_song.is_gone(pad))
		# Po načtení už se nic nepotápí. A když žába dozpívává, voda nesvítí.
		var again: LilyPads = auto_free(LilyPads.new(_song, _game.map.pads))
		add_child(again)
		_song.lit = 16
		again.refresh(TICK)
		assert_float(again._scales[16]).is_equal(0.0)
		assert_bool(again._glow.visible).is_false()
