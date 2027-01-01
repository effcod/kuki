extends GdUnitTestSuite
## Snazší lekníny v lehčí hře, řádky tabulky ze zadání docs/specs/048-easier-pads.md. Že těžší hra
## zůstala stejná, hlídá záznam lake v recording_test.gd a lily_path_test.gd. Nepřesný hráč a
## skutečná scéna jsou ve spec_048_player_test.gd.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const WEST := Vector2(9.0, 0.1)
const EAST := Vector2(20.0, 0.1)
const STRAIGHT: Array[int] = [6, 7, 8, 9, 10, 11]
const ZIGZAG: Array[int] = [6, 1, 8, 15, 10, 11]
const WAYS := 8

var _game: Game
var _song: FrogSong
var _seen: Array[StringName] = []


func before_test() -> void:
	_open(&"rainbow")


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName, verses: int = 0, difficulty: StringName = DifficultyData.EASY) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()), difficulty)
	_game.visit(&"web_meadow")
	_watch(verses)


func _watch(verses: int) -> void:
	_game.clock.day_seconds = 100000.0
	_song = _game.level.song
	_song.verses = verses
	# Po volání myšky by se kuřátko otočilo za ní.
	(_game.level as WebLevel)._until_squeak = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _place(pad: int) -> Vector2:
	return Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)


func _is_dry() -> bool:
	return _game.map.is_dry(_game.chick.position, _game.chick.data.radius)


## Postaví kuřátko, jako by tam došlo, odpočaté.
func _stand(at: Vector2) -> void:
	_game._appear_at(at)
	_game.chick.energy.value = 1.0
	_game.chick.leap.running = 0.0
	# Rada by kuřátko po půl minutě na místě otočila k dalšímu kroku.
	_game.advice.forget()


## Skočí tím směrem, drží ho, a když spadne, počká, až je zase na nohou. Vrátí, za jak dlouho.
func _jump(way: Vector2) -> float:
	while _game.chick.brain.is_holding():
		_game.tick(TICK)
	_game.chick.facing = way.normalized()
	_game.jump()
	for i in 240:
		_game.tick(TICK, way)
		if not _game.chick.leap.is_airborne() and not _game.is_in_water():
			return i * TICK
	return INF


## Zazpívá sloku až k leknínu s tímhle pořadím a stojí na posledním, který drží.
func _sing(verse: int, steps: int) -> int:
	_song.verses = verse
	var last := -1 if verse == 0 else _game.map.songs[verse - 1][-1]
	for i in steps:
		last = _game.map.songs[verse][i]
		_song.land(_place(last))
	return last


func _solid() -> Array:
	return range(_game.map.pads.size()).filter(_song.is_solid)


# --- řada, která zůstane


func test_straight_row_stays_only_in_the_easier_game() -> void:
	for id in CHICKS:
		for difficulty in DifficultyData.ALL:
			var row := STRAIGHT if difficulty == DifficultyData.EASY else ZIGZAG
			_open(id, 0, difficulty)
			_stand(WEST)
			for verse in _game.map.songs:
				for pad in verse:
					_jump(_place(pad) - _game.chick.position)
			assert_bool(_song.is_over()).is_true()
			assert_array(_solid()).contains_exactly_in_any_order(row)
			assert_array(Array(_song.crossing)).is_equal(row)
			assert_bool(_game.is_in_water()).is_false()
			# Přelet jezera písničku dokončí jako dřív (H54, H62).
			_open(id, 0, difficulty)
			_stand(EAST)
			_game.tick(TICK)
			assert_array(_seen).contains([&"song_done"])
			assert_array(_solid()).contains_exactly_in_any_order(row)


## Hra z verze 0.1.2 před písničkou, uprostřed a po ní.
func test_games_from_older_versions_get_the_easier_pads_too() -> void:
	for verses in 4:
		GameFixture.forget_save()
		var saved: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://tests/saves/0.1.2/2_level_2.json")
		)
		saved["frog_verses"] = verses
		var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
		file.store_string(JSON.stringify(saved))
		file.close()
		var data: CharacterData = load("res://content/chicks/rainbow/chick.tres")
		_game = Game.new(data, SaveFile.new(GameFixture.save_path()), DifficultyData.HARD)
		assert_int(_game.level.song.verses).is_equal(verses)
		_watch(verses)
		_stand(WEST)
		if verses == 3:
			assert_array(_solid()).is_equal(STRAIGHT)
			assert_float(_cross(Vector2.RIGHT, 0)).is_less(9.0)
			assert_float(_cross(Vector2.LEFT, 12)).is_less(9.0)
			continue
		var last := _sing(verses, 1)
		_stand(_place(last))
		# Vedle leží leknín, který teď na řadě není.
		_jump(Vector2.LEFT if verses == 1 else Vector2.RIGHT)
		assert_array(_seen).contains([&"pad_sank", &"bounced_back"])
		assert_vector(_game.chick.position).is_equal(_place(last))
		assert_int(_song._steps).is_equal(1)


## Drží směr a každých pár kroků skočí, 0 znamená nikdy. Vrátí, za kolik vteřin je na druhém břehu.
func _cross(way: Vector2, every: int) -> float:
	for i in range(1, 450):
		if every > 0 and i % every == 0:
			_game.jump()
		_game.tick(TICK, way)
		var x := _game.chick.position.x
		if (x > 19.3 if way.x > 0.0 else x < 9.8) and _is_dry():
			return i * TICK
	return INF


## Stačí držet směr. Kdo přitom skáče, ať v jakémkoli rytmu, přejde taky, i unavený a večer.
func test_the_lake_is_crossed_just_by_holding_the_way_and_jumping_at_any_time() -> void:
	for id in CHICKS:
		for tired: bool in [false, true]:
			_open(id, 3)
			if tired:
				_game.clock.time = lerpf(DayClock.DUSK, DayClock.NIGHT, 0.2)
			for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
				for every: int in [0, 1, 3, 7, 12, 20, 33, 50]:
					for row: float in [-0.5, 0.1, 0.6]:
						_stand(Vector2(WEST.x if way.x > 0.0 else EAST.x, row))
						_game.chick.energy.value = 0.1 if tired else 1.0
						var message := "%s %s po %d z řádky %s" % [id, way, every, row]
						assert_float(_cross(way, every)).override_failure_message(message).is_less(
							14.0 if tired else 9.0
						)


## I kdo skáče daleko od řady, se na ni dostane. Bez skoku se tam zastaví o vodu.
func test_jumping_beside_the_row_ends_on_it_not_on_the_shore() -> void:
	for id in CHICKS:
		_open(id, 3)
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
			for every: int in [1, 7, 20, 50]:
				for row: float in [-2.0, -1.4, 1.4, 2.0]:
					_stand(Vector2(WEST.x if way.x > 0.0 else EAST.x, row))
					var message := "%s %s po %d z řádky %s" % [id, way, every, row]
					assert_float(_cross(way, every)).override_failure_message(message).is_less(12.0)


# --- špatný skok


## Z každého leknínu, na kterém kuřátko v písničce i po ní může stát, do všech stran: buď je
## o leknín dál, nebo na svém. Na břehu je jen ten, kdo na něj doskočil, ne kdo spadl.
func test_jump_to_any_side_never_ends_ashore_after_a_fall() -> void:
	var falls := 0
	for state: Vector2i in _states():
		_open(CHICKS[state.y % 2])
		_sing(state.x, state.y)
		for pad: int in _solid():
			for i in 16:
				_song.verses = state.x
				_song._steps = state.y
				_stand(_place(pad))
				_seen.clear()
				var way := Vector2.from_angle(TAU * i / 16.0)
				var seconds := _jump(way)
				var message := "%s z %d směrem %d" % [state, pad, i]
				assert_float(seconds).override_failure_message(message).is_less(2.6)
				if not _seen.has(&"splashed"):
					continue
				falls += 1
				assert_array(_seen).override_failure_message(message).contains([&"bounced_back"])
				var gap := _game.chick.position.distance_to(_place(pad))
				assert_float(gap).override_failure_message(message).is_less(0.01)
				assert_int(_song.verses).is_equal(state.x)
				assert_int(_song._steps).override_failure_message(message).is_equal(state.y)
				# Dívá se zase tam, kam chtělo.
				assert_float(_game.chick.facing.dot(way)).is_greater(0.99)
	assert_int(falls).is_greater(250)


## Totéž, když dojde až na kraj a skočí teprve tam. Sousední leknín, který nedrží, je mu tam blíž
## než ten jeho. Kdo už umí skákat dál, spadne dál od řady a blíž k břehu.
func test_late_jump_from_the_edge_returns_to_the_same_pad() -> void:
	var falls := 0
	for state: Vector2i in _states():
		_open(CHICKS[state.y % 2])
		_sing(state.x, state.y)
		for pad: int in _solid():
			for i in WAYS:
				for skill: float in [0.0, 0.7]:
					_song.verses = state.x
					_song._steps = state.y
					var way := _ray(i)
					_stand(_place(pad) + way * 0.79)
					var is_other_near := func(other: int) -> bool:
						return (
							other != pad and _place(other).distance_to(_game.chick.position) < 0.79
						)
					if _is_dry() or _solid().any(is_other_near):
						continue
					_game.chick.leap.jump_skill = skill
					_seen.clear()
					_jump(way)
					if not _seen.has(&"splashed"):
						continue
					falls += 1
					var message := "%s z kraje %d směrem %d, umí %.1f" % [state, pad, i, skill]
					var gap := _game.chick.position.distance_to(_place(pad))
					assert_float(gap).override_failure_message(message).is_less(0.01)
					assert_int(_song.verses).is_equal(state.x)
					assert_int(_song._steps).override_failure_message(message).is_equal(state.y)
	assert_int(falls).is_greater(300)


## Na kraji leknínu, kde už je sousední blíž, se míří stejně jako ze středu, jinak by kuřátko
## skočilo jen doprostřed svého. Kdo tam jen poskočí na místě, dopadne zase na svůj a soused se
## nepotopí.
func test_edge_of_a_pad_still_belongs_to_it() -> void:
	_sing(0, 2)
	var edge := _place(1) + Vector2(0.75, 0.0)
	assert_vector(_song.hop_target(_place(1), Vector2.LEFT)).is_equal(_place(0))
	assert_vector(_song.hop_target(edge, Vector2.LEFT)).is_equal(_place(0))
	_stand(edge)
	_game.chick.facing = Vector2.UP
	_game.jump()
	GameFixture.run(_game, 1.5)
	assert_array(_seen).contains([&"landed"])
	assert_array(_seen).not_contains([&"pad_sank", &"splashed"])
	assert_int(_song._mistakes).is_equal(0)


## Nepřesný hráč na to přišel: skok z leknínu 17 přeletí cíp druhého břehu a skončí ve vodě za ním.
## Písničku tím nedokončí, jeho leknín se nepotopí a kuřátko je zase na něm.
func test_jump_over_the_far_shore_returns_to_the_same_pad() -> void:
	for id in CHICKS:
		_open(id)
		_sing(2, 4)
		for x: float in [18.3, 18.5, 18.7, 18.75]:
			_stand(Vector2(x, 1.45))
			_seen.clear()
			assert_float(_jump(Vector2.DOWN)).is_less(2.6)
			assert_array(_seen).contains([&"splashed", &"bounced_back"])
			assert_array(_seen).not_contains([&"song_done"])
			assert_vector(_game.chick.position).is_equal(_place(17))
			assert_int(_song.next_pad()).is_equal(11)
		# Kdo na druhý břeh doskočí, má písničku hotovou jako dřív (H54).
		_stand(Vector2(18.85, 1.45))
		_seen.clear()
		_jump(Vector2.RIGHT)
		assert_array(_seen).contains([&"song_done"])
		assert_bool(_is_dry()).is_true()


## Kraj prvního leknínu leží i na břehu a z rozběhu se odtud vzlétne. Kdo let stočí do vody, je
## zase na něm, i když má jiný leknín nebo břeh blíž.
func test_flight_from_the_edge_of_a_pad_returns_to_it() -> void:
	for id in CHICKS:
		for verses: int in [1, 3]:
			_open(id, verses)
			_stand(Vector2(10.0, 0.1))
			assert_bool(_is_dry() and _song.holds(_game.chick.position)).is_true()
			_game.chick.leap.flight_skill = 1.0
			_game.chick.leap.running = 1.0
			_game.chick.facing = Vector2.RIGHT
			_game.jump()
			assert_bool(_game.chick.leap.flying).is_true()
			while _game.chick.leap.is_airborne():
				_game.tick(TICK, Vector2(1.0, 1.0).normalized())
			assert_array(_seen).contains([&"splashed"])
			while _game.is_in_water() or _game.chick.leap.is_airborne():
				_game.tick(TICK)
			assert_vector(_game.chick.position).is_equal_approx(_place(6), Vector2.ONE * 0.01)


## Každý stav písničky, ve kterém aspoň jeden leknín drží: hotové sloky a tóny rozdělané.
func _states() -> Array[Vector2i]:
	var states: Array[Vector2i] = []
	for verse in _game.map.songs.size():
		for steps in _game.map.songs[verse].size():
			if verse + steps > 0:
				states.append(Vector2i(verse, steps))
	states.append(Vector2i(_game.map.songs.size(), 0))
	return states


## Sloka pokračuje a žába zazpívá, co z ní zbývá. Po dvou chybách další leknín svítí jako dřív.
func test_after_a_mistake_the_verse_goes_on_and_the_frog_sings_the_rest() -> void:
	_stand(Vector2(9.6, 0.0))
	GameFixture.run(_game, 4.0)
	_jump(Vector2.RIGHT)
	assert_int(_song.next_pad()).is_equal(1)
	_seen.clear()
	_jump(Vector2.RIGHT)
	assert_array(_seen).contains([&"pad_sank", &"splashed", &"bounced_back"])
	assert_int(_song.next_pad()).is_equal(1)
	assert_int(_song.hint()).is_equal(-1)
	_seen.clear()
	GameFixture.run(_game, 3.0)
	var tones := _seen.filter(func(kind: StringName) -> bool: return kind.begins_with("tone_"))
	assert_array(tones).contains_exactly([&"tone_5", &"tone_4"])
	_jump(Vector2.RIGHT)
	assert_int(_song.hint()).is_equal(1)
	_jump(_place(1) - _place(6))
	_jump(_place(8) - _place(1))
	assert_int(_song.verses).is_equal(1)


## Dokud nedrží žádný leknín, a kdo spadl daleko od nich, vyleze na břeh, odkud skočil.
func test_fall_from_the_shore() -> void:
	for id in CHICKS:
		_open(id)
		_stand(Vector2(9.7, 1.5))
		_jump(Vector2.RIGHT)
		assert_array(_seen).contains([&"splashed"])
		assert_array(_seen).not_contains([&"bounced_back"])
		assert_bool(_is_dry()).is_true()
		assert_float(_game.chick.position.x).is_less(11.0)
		for verses: int in [1, 2, 3]:
			_open(id, verses)
			_stand(Vector2(9.7, 1.5))
			_jump(Vector2.RIGHT)
			assert_array(_seen).contains([&"splashed"])
			assert_bool(_song.holds(_game.chick.position)).is_true()
			_stand(Vector2(9.3, -7.0))
			_jump(Vector2.RIGHT)
			assert_bool(_song.holds(_game.chick.position)).is_false()
			assert_bool(_is_dry()).is_true()


# --- uvíznout nejde


## Ze všech leknínů, které drží, se šipkami dostane zpátky na břeh, i uprostřed písničky.
func test_who_wants_back_ashore_gets_there_from_every_pad() -> void:
	for state in _states():
		_open(&"rainbow")
		_sing(state.x, state.y)
		for pad: int in _solid():
			_stand(_place(pad))
			for next: int in _way_home(pad):
				_game.chick.facing = _arrow(_place(next) - _game.chick.position)
				_jump(_game.chick.facing)
			var message := "%s z leknínu %d" % [state, pad]
			var gap := _game.chick.position.distance_to(_place(6))
			assert_float(gap).override_failure_message(message).is_less(0.01)
			GameFixture.run(_game, 1.0, Vector2.LEFT)
			assert_bool(_is_dry()).override_failure_message(message).is_true()
			assert_bool(_song.holds(_game.chick.position)).is_false()
			assert_array(_seen).not_contains([&"splashed"])


## Nejkratší cesta na první leknín po těch, které drží, jen v osmi směrech.
func _way_home(from: int) -> Array[int]:
	var came: Dictionary[int, int] = {from: from}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var pad: int = queue.pop_front()
		for i in WAYS:
			var place := _song.hop_target(_place(pad), Vector2.from_angle(TAU * i / WAYS))
			for next: int in _solid():
				var gap := _place(next) - _place(pad)
				if place == _place(next) and not came.has(next) and _arrow(gap) == _ray(i):
					came[next] = pad
					queue.append(next)
	assert_bool(came.has(6)).override_failure_message("z %d se domů nejde" % from).is_true()
	var way: Array[int] = []
	var at := 6
	while came.has(at) and at != from:
		way.push_front(at)
		at = came[at]
	return way


func _ray(index: int) -> Vector2:
	return Vector2.from_angle(TAU * index / WAYS)


func _arrow(way: Vector2) -> Vector2:
	return _ray(posmod(roundi(way.angle() / TAU * WAYS), WAYS))


## Stará chyba: na (18,8; 0,6) nešlo doprava ani dolů. Z kteréhokoli místa na okraji leknínů teď
## stačí držet směr a kuřátko se po okraji sveze k dalšímu leknínu a na břeh.
func test_from_any_edge_of_the_row_the_chick_slides_on() -> void:
	_open(&"rainbow", 3)
	for pad in STRAIGHT:
		for i in 12:
			for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
				_stand(_place(pad) + Vector2.from_angle(TAU * i / 12.0) * 0.79)
				var message := "%s z kraje %d leknínu %d" % [way, i, pad]
				assert_float(_cross(way, 0)).override_failure_message(message).is_less(9.0)
	_stand(Vector2(18.8, 0.6))
	GameFixture.run(_game, 0.5, Vector2.DOWN)
	assert_float(_game.chick.position.distance_to(Vector2(18.8, 0.6))).is_greater(0.1)
	assert_bool(_game.is_in_water()).is_false()


## Pěšky se ani tak z leknínu spadnout nedá a na špatný se nedojde.
func test_sliding_never_ends_in_the_water_or_on_a_wrong_pad() -> void:
	for state in _states():
		_open(&"rainbow")
		_sing(state.x, state.y)
		for pad: int in _solid():
			for i in WAYS:
				# Kdo z posledních leknínů dojde na druhý břeh, má písničku za sebou jako po přeletu.
				_song.verses = state.x
				_song._steps = state.y
				_stand(_place(pad))
				GameFixture.run(_game, 0.5, Vector2.from_angle(TAU * (i + 0.3) / WAYS))
				assert_bool(_game.is_in_water()).is_false()
		assert_array(_seen).not_contains([&"pad_sank", &"splashed"])


# --- noc, porážka a let


## Usne ve vodě, ve skoku i cestou zpátky: ráno je na leknínu, ze kterého skočilo,
## i když má jiný blíž.
func test_night_during_a_wrong_jump_ends_on_the_same_pad() -> void:
	for id in CHICKS:
		for wait: float in [0.1, 0.4, 0.7, 1.2, 1.6]:
			_open(id, 2)
			_sing(2, 2)
			_stand(_place(10))
			var way := _place(10).direction_to(_place(5))
			_game.chick.facing = way
			_game.jump()
			GameFixture.run(_game, wait, way)
			_game.clock.time = DayClock.NIGHT
			_game.tick(TICK)
			assert_bool(_game.is_sleeping()).is_true()
			GameFixture.run(_game, Night.SLEEP_SECONDS + 0.5)
			assert_bool(_game.is_sleeping()).is_false()
			var message := "%s usnulo po %.1f s" % [id, wait]
			var gap := _game.chick.position.distance_to(_place(10))
			assert_float(gap).override_failure_message(message).is_less(MapData.PAD_RADIUS)


## Usnulo, zrovna když ho leknín vyhupoval. Ráno se po skoku dívá, kam skočilo, ne kam chtělo večer.
func test_bounce_cut_short_by_the_night_does_not_turn_the_chick_later() -> void:
	_sing(2, 2)
	_stand(_place(10))
	var wrong := _place(10).direction_to(_place(5))
	_game.chick.facing = wrong
	_game.jump()
	while not _seen.has(&"bounced_back"):
		_game.tick(TICK, wrong)
	_game.tick(TICK)
	assert_bool(_game.chick.leap.is_airborne()).is_true()
	_game.clock.time = DayClock.NIGHT
	_game.tick(TICK)
	GameFixture.run(_game, Night.SLEEP_SECONDS + 0.5)
	assert_bool(_game.is_sleeping()).is_false()
	# Hráč míří mezi lekníny, kuřátko se ve skoku otočí k tomu, na který letí.
	_stand(_place(10))
	while _game.chick.brain.is_holding():
		_game.tick(TICK)
	var aimed := Vector2.from_angle(_place(10).angle_to_point(_place(9)) + 0.4)
	_game.chick.facing = aimed
	_game.jump()
	GameFixture.run(_game, 1.2)
	assert_vector(_game.chick.position).is_equal(_place(9))
	assert_float(_game.chick.facing.dot(aimed)).is_less(0.95)


## O srdíčka se tu v lehčí hře přijít nedá. Kdyby ano, začne se u vchodu a nic kuřátko nevrátí.
func test_defeat_on_a_pad_ends_at_the_door() -> void:
	_open(&"rainbow", 1)
	assert_dict(_game.level.hits).is_empty()
	_stand(_place(8))
	_game.chick.facing = Vector2.RIGHT
	_game.jump()
	GameFixture.run(_game, 0.7, Vector2.RIGHT)
	while not _game.chick.hearts.is_empty():
		_game._hurt(_place(9), 2.0)
	GameFixture.run(_game, Defeat.SECONDS + 1.0)
	assert_vector(_game.chick.position).is_equal(_game.map.door)
	assert_bool(_game.is_in_water()).is_false()


## Let ze břehu, který nestačí na druhou stranu: během písničky zpátky, po ní na nejbližší leknín.
func test_short_flight_over_the_lake() -> void:
	for id in CHICKS:
		for verses: int in [0, 3]:
			_open(id, verses)
			_stand(Vector2(4.8, 0.2))
			GameFixture.run(_game, 1.2, Vector2.RIGHT)
			_game.jump()
			assert_bool(_game.chick.leap.flying).is_true()
			# Lehce šikmo, ať nedopadne rovnou na řadu.
			while _game.chick.leap.is_airborne():
				_game.tick(TICK, Vector2(1.0, 0.35).normalized())
			assert_array(_seen).contains([&"splashed"])
			while _game.is_in_water():
				_game.tick(TICK)
			assert_array(_seen).not_contains([&"bounced_back"])
			assert_bool(_song.holds(_game.chick.position)).is_equal(verses == 3)
			assert_bool(_is_dry()).is_equal(verses == 0)
