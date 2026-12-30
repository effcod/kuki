extends "res://tests/finale_suite.gd"
## Obě tabulky ze zadání docs/specs/024-finale.md: děj, jeho čísla, přeskočení a uložení.

## Kuřátka pod křídly spí s hlavou nahoře, aby jim bylo vidět do obličeje.
const ASLEEP: Array[String] = ["sleep", "doze"]

# Máma je zachráněná a přivítání skončilo → animace začne


func test_finale_starts_when_the_welcome_is_over() -> void:
	for id in CHICKS:
		_start(id)
		GameFixture.run(_game, 2.0)
		assert_object(_game.finale).is_null()
		_game.chick.remember(&"mother_free")
		_game.tick(TICK)
		assert_object(_game.finale).is_not_null()


func test_finale_starts_in_the_bear_forest_and_moves_the_family_home() -> void:
	_start()
	_game.visit(&"bear_forest")
	var travels := [0]
	_game.travelled.connect(func() -> void: travels[0] += 1)
	_game.chick.remember(&"mother_free")
	_game.tick(TICK)
	assert_bool(_game.level is BearLevel).is_true()
	# Nejdřív se tam, kde se našli, zatmí.
	GameFixture.run(_game, 1.1)
	assert_float(_game.finale.shade()).is_greater(0.95)
	GameFixture.run(_game, 0.2)
	assert_bool(_game.level is MeadowLevel).is_true()
	assert_int(travels[0]).is_equal(1)
	assert_vector(_game.wolf.character.position).is_equal(BED)


func test_wolf_walking_with_the_chick_goes_to_bed() -> void:
	_start()
	_game.chick.position = Vector2(-3.0, 0.5)
	_game.whistle()
	GameFixture.run(_game, 8.0)
	assert_float(_game.wolf.character.position.distance_to(BED)).is_greater(2.0)
	_game.chick.remember(&"mother_free")
	_play_to(1.0)
	_game.tick(TICK)
	_play_to(1.0)
	assert_vector(_game.wolf.character.position).is_equal(BED)
	assert_str(_action(_game.wolf.character)).is_equal("doze")


# 0–12 s podvečer, 12–16 blesk a fotka, 16–26 v domečku, 26–38 stará fotografie,
# 38–50 spánek, 50–68 titulky


func test_every_part_starts_at_its_second() -> void:
	var starts: Dictionary[StringName, float] = {
		&"evening": 0.0, &"flash": 12.0, &"carry": 16.0, &"face_1": 26.0, &"snuggle": 38.0
	}
	starts[&"titles"] = 50.0
	for id in CHICKS:
		_free_mother(id)
		var seen: Dictionary[StringName, float] = {}
		_play_to(0.0)
		while _game.finale:
			seen.get_or_add(_game.finale.step(), _time)
			_play_to(_time + TICK / 2.0)
		for step in starts:
			assert_float(seen[step]).is_equal_approx(starts[step], 0.15)
		assert_float(_time).is_equal_approx(68.0, 0.15)


func test_sounds_belong_to_their_parts() -> void:
	_finish()
	var parts: Dictionary[StringName, Vector2] = {
		&"mother_happy": Vector2(0, 12),
		&"family_peeped": Vector2(0, 12),
		&"wolf_sniffed": Vector2(0, 12),
		&"photo_flashed": Vector2(11.9, 12.1),
		&"photo_hung": Vector2(16, 26),
		&"photo_seen": Vector2(16, 26),
		&"face_lit_1": Vector2(26, 38),
		&"face_lit_2": Vector2(26, 38),
		&"face_lit_3": Vector2(26, 38),
		&"owl_hooted": Vector2(38, 50),
		&"family_breathed": Vector2(38, 50),
	}
	for kind in parts:
		assert_float(_heard_at(kind)).override_failure_message(kind).is_between(
			parts[kind].x - 0.1, parts[kind].y + 0.1
		)
	assert_float(_heard_at(&"face_lit_1")).is_less(_heard_at(&"face_lit_2"))
	assert_float(_heard_at(&"face_lit_2")).is_less(_heard_at(&"face_lit_3"))
	assert_int(_heard[&"photo_hung"].size()).is_equal(2)
	assert_int(_heard[&"family_breathed"].size()).is_greater_equal(2)


func test_family_cuddles_and_the_wolf_joins_the_photo() -> void:
	for id in CHICKS:
		_free_mother(id)
		_play_to(1.0)
		assert_str(_action(_game.wolf.character)).is_equal("doze")
		assert_vector(_game.wolf.character.position).is_equal(BED)
		_play_to(11.0)
		var mother := _game.meadow.mother.character
		assert_str(_action(mother)).is_equal("hug")
		for chick: Character in [_game.chick, _game.friend.chick]:
			assert_str(_action(chick)).is_equal("curl")
			assert_float(chick.position.distance_to(mother.position)).is_less(1.3)
		assert_str(_action(_game.wolf.character)).is_equal("nosy")
		# Čumák míří k rodině, ta je od pelíšku vpravo.
		assert_float(_game.wolf.character.facing.x).is_greater(0.8)
		assert_float(_game.darkness()).is_between(0.2, 0.4)


func test_picture_is_still_only_after_the_flash() -> void:
	_free_mother()
	_play_to(11.0)
	assert_bool(_game.finale.is_frozen()).is_false()
	_play_to(13.0)
	assert_bool(_game.finale.is_frozen()).is_true()
	_play_to(17.0)
	assert_bool(_game.finale.is_frozen()).is_false()


func test_played_chick_carries_the_photo_and_hangs_it() -> void:
	for id in CHICKS:
		_free_mother(id)
		_play_to(17.5)
		assert_bool(_game.finale.is_inside()).is_true()
		assert_str(String(_game.chick.carrying)).is_equal("photo")
		assert_str(String(_game.friend.chick.carrying)).is_equal("")
		_play_to(25.0)
		assert_str(String(_game.chick.carrying)).is_equal("")


func test_everyone_falls_asleep_and_the_owl_scares_nobody() -> void:
	_free_mother()
	_play_to(44.5)
	var family: Array[Character] = [
		_game.chick, _game.friend.chick, _game.meadow.mother.character, _game.wolf.character
	]
	for one in family:
		assert_array(ASLEEP).contains([_action(one)])
	assert_float(_game.darkness()).is_greater(0.4)
	# Sova zahouká a kuřátko jen otevře oči, ostatní spí dál.
	_play_to(46.5)
	assert_str(_action(family[0])).is_equal("curl")
	for one: Character in family.slice(1):
		assert_array(ASLEEP).contains([_action(one)])
	_play_to(49.5)
	assert_array(ASLEEP).contains([_action(family[0])])


# Hráč nic nedělá → dohraje se sama, asi za minutu


func test_it_plays_by_itself_in_about_a_minute() -> void:
	for id in CHICKS:
		_free_mother(id)
		var seconds := 0.0
		while _game.finale and seconds < 120.0:
			_game.tick(TICK)
			seconds += TICK
		assert_float(seconds).is_between(60.0, 75.0)


func test_player_cannot_disturb_it() -> void:
	var places: Array[Vector2] = []
	for wanted: Vector2 in [Vector2.ZERO, Vector2.RIGHT]:
		_free_mother()
		# I tam, kde kuřátko samo jde a nic jiného nedělá.
		for second: float in [3.0, 9.0, 17.5]:
			_play_to(second)
			for _i in 9:
				if wanted != Vector2.ZERO:
					_game.act()
					_game.help()
					_game.whistle()
				_game.tick(TICK, wanted)
				_time += TICK
			places.append(_game.chick.position)
	assert_array(places.slice(0, 3)).is_equal(places.slice(3))
	assert_array(_heard.keys()).not_contains([&"whistled"])


# Hráč zmáčkne » → přeskočí se rovnou na ráno


func test_skipping_leads_straight_to_the_morning() -> void:
	for second: float in [0.0, 5.0, 13.0, 18.0, 30.0, 48.0, 55.0]:
		_free_mother()
		_game.chick.carrying = &""
		_play_to(second)
		_game.finale.skip()
		_game.tick(TICK)
		assert_object(_game.finale).is_null()
		assert_float(_game.darkness()).is_equal(0.0)
		assert_bool(_game.chick.deeds.has(&"finale_seen")).is_true()
		assert_str(String(_game.chick.carrying)).is_equal("")
		var before := _game.chick.position
		GameFixture.run(_game, 0.5, Vector2(0.6, 1))
		assert_float(_game.chick.position.distance_to(before)).is_greater(0.5)


func test_chick_gets_back_what_it_carried() -> void:
	_start()
	_game.chick.carrying = &"stick"
	_game.chick.remember(&"mother_free")
	_game.tick(TICK)
	_play_to(5.0)
	assert_str(String(_game.chick.carrying)).is_equal("")
	_play_to(100.0)
	assert_str(String(_game.chick.carrying)).is_equal("stick")


# Hráč hru vypne uprostřed → příště začne animace znovu


func test_turned_off_in_the_middle_it_starts_again() -> void:
	for id in CHICKS:
		_free_mother(id)
		_game._save()
		_play_to(40.0)
		assert_bool(_game.chick.deeds.has(&"finale_seen")).is_false()
		_load(id)
		assert_object(_game.finale).is_not_null()
		# Rovnou u domečku, odcházet už není odkud.
		assert_str(String(_game.finale.step())).is_equal("evening")
		assert_vector(_game.wolf.character.position).is_equal(BED)
		_time = 0.0
		_play_to(100.0)
		assert_float(_time).is_equal_approx(68.0, 0.15)
		assert_bool(_game.chick.deeds.has(&"finale_seen")).is_true()


# Animace skončila → hra se uloží a znovu se nespustí


func test_it_is_saved_and_never_plays_again() -> void:
	for id in CHICKS:
		_finish(id)
		GameFixture.run(_game, 3.0)
		assert_object(_game.finale).is_null()
		_load(id)
		assert_bool(_game.is_new).is_false()
		assert_bool(_game.chick.deeds.has(&"finale_seen")).is_true()
		GameFixture.run(_game, 3.0)
		assert_object(_game.finale).is_null()


# Hraje se za Maju → všechno je stejné, jen si kuřátka vymění role


func test_the_other_chick_only_swaps_the_roles() -> void:
	var places: Array[Array] = []
	for id in CHICKS:
		_free_mother(id)
		var seen := []
		for second: float in [1.0, 8.0, 18.0, 22.0, 30.0, 42.0, 48.0]:
			_play_to(second)
			for one: Character in [_game.chick, _game.friend.chick]:
				seen.append([one.position.snapped(Vector2.ONE * 0.1), one.action()])
		assert_str(String(_game.chick.data.id)).is_equal(String(id))
		places.append(seen)
	assert_array(places[0]).is_equal(places[1])
