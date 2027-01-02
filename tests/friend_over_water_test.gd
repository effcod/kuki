extends GdUnitTestSuite
## Druhé kuřátko nad vodou a v ní, řádky zadání docs/specs/051-friend-over-water.md.

## Odkud (x, y) a kterým směrem (z, w) se na každé mapě s vodou letí.
## Chybí-li nová mapa, řekne to první test.
const FLIGHTS: Dictionary[StringName, Array] = {
	&"meadow": [Vector4(4.6, 5.0, 1, 0), Vector4(8.0, 1.8, 0, 1)],
	&"web_meadow": [Vector4(9.0, 5.0, 1, 0), Vector4(20.0, -5.0, -1, 0)],
	&"wolf_forest": [Vector4(-8.6, 7.8, 1, 0), Vector4(-4.4, 5.0, 0, 1)],
}
const MIDDLE: Dictionary[StringName, Vector2] = {
	&"meadow": Vector2(8.0, 5.0), &"wolf_forest": Vector2(-4.4, 7.9)
}

var _game: Game
var _friend: Character


func after() -> void:
	GameFixture.forget_save()


func _open(map: StringName, at: Vector2, chick: String = "red") -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	_game.clock.day_seconds = 100000.0
	_game.chick.remember(&"trap_open")
	_game.chick.remember(Friend.FREE)
	_game.visit(map)
	_game.chick.position = at
	_friend = _game.friend.chick
	_game.friend.arrive()


## Hráč se odněkud s rozběhem vznese nad vodu, druhé kuřátko je u něj.
func _take_off(flight: Vector4, skill: float) -> void:
	_game.chick.position = Vector2(flight.x, flight.y)
	_game.friend.arrive()
	_game.chick.leap.flight_skill = skill
	_game.chick.leap.running = 2.0
	_game.chick.facing = Vector2(flight.z, flight.w)
	_game.jump()
	assert_bool(_game.chick.leap.flying).is_true()


func _gap() -> float:
	return _friend.position.distance_to(_game.chick.position)


## Stojí na nohou ve vodě vedle hráče.
func _is_wading() -> bool:
	return _is_over_water() and not _friend.leap.is_airborne()


func _is_over_water() -> bool:
	return (
		not _game.map.is_dry(_friend.position, 0.4) and not _game.level.song.holds(_friend.position)
	)


## Hráč jde a po chvíli skočí nebo vzlétne. Vrátí, kolikrát se druhé kuřátko otočilo zpátky.
func _turns(seconds: float, way: Vector2, jumps_after: float = INF) -> int:
	var turns := 0
	var last := Vector2.ZERO
	var has_jumped := false
	for i in roundi(seconds / GameFixture.TICK):
		if not has_jumped and i * GameFixture.TICK >= jumps_after:
			has_jumped = true
			_game.jump()
		var before := _friend.position
		_game.tick(GameFixture.TICK, way)
		assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()
		var step := _friend.position - before
		if step.length() > 0.002:
			turns += int(last.dot(step.normalized()) < -0.3)
			last = step.normalized()
	return turns


func test_every_map_with_water_is_checked() -> void:
	for id in DirAccess.get_directories_at("res://content/maps"):
		var map: MapData = load("res://content/maps/%s/map.tres" % id)
		assert_bool(FLIGHTS.has(StringName(id))).override_failure_message(id).is_equal(
			is_finite(map.water_distance(Vector2.ZERO))
		)


func test_flies_smoothly_over_the_pond_behind_the_player() -> void:
	for skill: float in [0.0, 0.5, 1.0]:
		for jumps_after: float in [1.2, INF]:
			for y: float in [4.2, 5.0, 5.8]:
				_open(&"meadow", Vector2(2.6, y))
				_game.chick.leap.flight_skill = skill
				var turns := _turns(9.0, Vector2.RIGHT, jumps_after)
				var what := "let %s, skok %s, y %s: %d" % [skill, jumps_after, y, turns]
				assert_int(turns).override_failure_message(what).is_less_equal(2)


func test_flies_smoothly_on_every_map() -> void:
	for map in FLIGHTS:
		for flight: Vector4 in FLIGHTS[map]:
			for skill: float in [0.0, 0.6]:
				_open(map, Vector2(flight.x, flight.y))
				_take_off(flight, skill)
				var turns := _turns(7.0, Vector2(flight.z, flight.w))
				var what := "%s %s, let %s: %d" % [map, flight, skill, turns]
				assert_int(turns).override_failure_message(what).is_less_equal(2)
				assert_float(_gap()).override_failure_message(what).is_less(3.0)


func test_stands_in_the_water_next_to_the_standing_player() -> void:
	for map in MIDDLE:
		_open(map, MIDDLE[map])
		_turns(2.0, Vector2.ZERO)
		var place := _friend.position
		_turns(6.0, Vector2.ZERO)
		assert_vector(_friend.position).is_equal(place)
		assert_float(_gap()).is_between(1.0, 2.6)
		assert_bool(_is_wading()).is_true()


func test_flutters_above_the_lake_where_the_current_would_carry_it_away() -> void:
	_open(&"web_meadow", Vector2(14.3, 3.0))
	_turns(2.0, Vector2.ZERO)
	assert_bool(_is_over_water()).is_true()
	assert_bool(_friend.leap.is_airborne()).is_true()


## Přeletí k hráči z dálky a vedle něj dosedne do vody.
func test_flies_to_the_player_far_in_the_water_and_lands_there() -> void:
	_open(&"meadow", Vector2(4.6, 5.0))
	_game.chick.position = Vector2(9.2, 5.0)
	var has_flown := false
	for _i in roundi(3.0 / GameFixture.TICK):
		_turns(GameFixture.TICK, Vector2.ZERO)
		has_flown = has_flown or (_is_over_water() and _friend.leap.is_airborne())
	assert_bool(has_flown).is_true()
	assert_bool(_is_wading()).is_true()


## Mezi kuřátka v rybníku vejde vlk. Než odejde, hráč zastaví, druhé ho nevidí a stopa vede
## jen vodou.
func test_reaches_the_standing_player_after_the_wolf_got_in_the_way() -> void:
	_open(&"meadow", Vector2(9.56, 5.23))
	_friend.position = Vector2(11.87, 4.54)
	_game.friend.resume()
	_game.chick.remember(FreeWolf.FREE)
	_game.wolf.phase = &"staying"
	_game.wolf.stays_left = 20.0
	while _game.chick.position.x > 8.47:
		_game.wolf.character.position = Vector2(11.82, 5.64)
		_game.wolf.character.facing = Vector2(-0.99, -0.15)
		_game.wolf.character.walking = false
		_turns(GameFixture.TICK, Vector2.LEFT)
	assert_bool(_game.friend._trail.sees).is_false()
	_game.wolf.character.position = Vector2(3.0, 0.0)
	_turns(3.0, Vector2.ZERO)
	assert_bool(_is_wading()).is_true()
	assert_float(_gap()).is_less(2.6)


func test_a_jump_in_the_water_does_not_send_it_ashore() -> void:
	_open(&"meadow", Vector2(8.0, 5.0))
	_turns(2.0, Vector2.ZERO)
	assert_int(_turns(1.5, Vector2.RIGHT, 0.0)).is_less_equal(1)
	assert_float(_gap()).is_less(2.6)
	assert_bool(_is_wading()).is_true()


func test_lands_on_dry_ground_when_the_player_stops_on_the_shore() -> void:
	for map in MIDDLE:
		for side in 12:
			_open(map, MIDDLE[map])
			_turns(1.0, Vector2.ZERO)
			var way := Vector2.from_angle(TAU * side / 12.0)
			for _i in 300:
				if _game.map.is_dry(_game.chick.position, 0.4):
					break
				_game.tick(GameFixture.TICK, way)
			_turns(2.0, Vector2.ZERO)
			var place := _friend.position
			var what := (
				"%s, strana %d: hráč %s, druhé %s" % [map, side, _game.chick.position, place]
			)
			assert_bool(_is_over_water()).override_failure_message(what).is_false()
			assert_bool(_friend.leap.is_airborne()).override_failure_message(what).is_false()
			assert_float(_gap()).override_failure_message(what).is_less(3.0)
			_turns(3.0, Vector2.ZERO)
			assert_vector(_friend.position).override_failure_message(what).is_equal(place)


func test_flies_to_a_pad_next_to_the_waiting_player() -> void:
	_open(&"web_meadow", Vector2(9.0, 0.2))
	_game.level.song.finish()
	var pad := _game.map.pads[_game.level.song.crossing[2]]
	_game.chick.position = Vector2(pad.x, pad.y)
	_turns(2.0, Vector2.ZERO)
	assert_float(_gap()).is_less(2.6)
	assert_bool(_game.level.song.holds(_friend.position)).is_true()
	assert_bool(_friend.leap.is_airborne()).is_false()


## Místa hned vedle spícího hráče mu na břehu zavírá vlk, musí si najít jiné.
func test_sleeps_on_the_shore_after_a_night_that_came_in_the_water() -> void:
	_open(&"meadow", Vector2(9.5, 3.8))
	_friend.position = Vector2(8.0, 3.8)
	_game.friend.resume()
	_game.chick.remember(FreeWolf.FREE)
	_game.wolf.phase = &"staying"
	_game.wolf.stays_left = 20.0
	_game.wolf.character.position = Vector2(7.6, 2.41)
	_game.wolf.character.facing = Vector2.RIGHT
	_turns(GameFixture.TICK, Vector2.ZERO)
	assert_bool(_is_over_water()).is_true()
	_game._night.fall_asleep(_game.level, false)
	_turns(2.0, Vector2.ZERO)
	assert_str(String(_friend.action())).is_equal("sleep")
	assert_bool(_is_over_water()).is_false()
	assert_bool(_friend.leap.is_airborne()).is_false()


## Náhodná hra kolem vody: nikde nezůstane viset a u stojícího hráče nepobíhá.
func test_random_play_by_the_water_never_leaves_it_hanging() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 51
	for map in FLIGHTS:
		var start: Vector4 = FLIGHTS[map][0]
		_open(map, Vector2(start.x, start.y), "rainbow")
		for leg in 40:
			_game.chick.energy.value = 1.0
			if leg % 4 == 0:
				var flight: Vector4 = FLIGHTS[map][random.randi_range(0, 1)]
				_take_off(flight, random.randf())
			var way := Vector2.from_angle(random.randf() * TAU)
			_turns(random.randf_range(0.5, 2.5), way, random.randf_range(0.0, 4.0))
			if leg % 2 == 0:
				continue
			# Hráč se zastaví, proud ho může ještě donést ke kraji.
			_turns(3.0, Vector2.ZERO)
			var what := (
				"%s, kus %d: hráč %s, druhé %s" % [map, leg, _game.chick.position, _friend.position]
			)
			assert_int(_turns(3.0, Vector2.ZERO)).override_failure_message(what).is_less_equal(1)
			if not _game.friend._place.is_over_water(_game.chick.position):
				assert_bool(_is_over_water()).override_failure_message(what).is_false()
