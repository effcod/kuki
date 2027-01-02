extends GdUnitTestSuite
## Duhové žížalky pod kameny na louce, zadání docs/specs/031-rainbow-worm.md.

const JULI := &"red"
const MAJA := &"rainbow"
const CHICKS: Array[StringName] = [JULI, MAJA]
const COSTS: Dictionary[StringName, float] = {MAJA: 0.0133, JULI: 0.0267}
const CHANCES: Dictionary[StringName, float] = {MAJA: 0.75, JULI: 0.5}
const SIDES := 24

var _game: Game
var _seen: Array[StringName] = []
## Co padne pod dalším kamenem. Nula znamená, že žížalka je pod každým.
var _luck: float = 0.0


func before_test() -> void:
	_luck = 0.0


func after() -> void:
	Main.chosen = JULI
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	GameFixture.forget_save()
	_load(id)


func _load(id: StringName) -> void:
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_rocks().luck = _fall
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _fall() -> float:
	return _luck


func _rocks() -> WormRocks:
	return _game.meadow.rocks


## Místa kolem kamene, ze kterých do něj kuřátko může strčit.
func _sides(index: int) -> Array[Vector2]:
	var rock := _rocks().rocks[index]
	var walkable := Walkable.new(_game.map)
	var sides: Array[Vector2] = []
	for i in SIDES:
		var way := Vector2.from_angle(TAU * i / SIDES)
		for gap: float in [0.42, 0.65]:
			var place := rock.position + way * (rock.radius + gap)
			if walkable.is_free(place, 0.4, _game.meadow.obstacles()):
				sides.append(place)
	return sides


func _stand_by(index: int) -> void:
	for place in _sides(index):
		_game.chick.position = place
		if _rocks().rock_here() == index and _game.context() == &"push":
			return
	fail("Ke kameni %d se nedá postavit." % index)


func _push() -> void:
	assert_str(String(_game.context())).is_equal("push")
	_game.act()
	GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 1.7)


func _needed(index: int) -> int:
	return WormRocks.needed(_rocks().rocks[index])


func _roll(index: int) -> void:
	_stand_by(index)
	_rocks().tries[index] = _needed(index) - 1
	_push()
	assert_bool(_rocks().is_rolled(index)).is_true()


func _eat(index: int) -> void:
	assert_bool(GameFixture.walk_to(_game, _rocks().rocks[index].worm, 1.2)).is_true()
	assert_str(String(_game.context())).is_equal("dig")
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 1.5)


## Malý kámen chce strčení nejmíň, velký nejvíc. Řada nad hlavou je jen v lehčí hře a jen u kamene,
## do kterého se strká víckrát.
func test_every_rock_rolls_away_after_as_many_pushes_as_its_size_needs() -> void:
	for id in CHICKS:
		for index in 4:
			_open(id)
			_stand_by(index)
			var needed := _needed(index)
			for i in needed:
				assert_bool(_rocks().is_rolled(index)).is_false()
				if i > 0:
					var row := Vector2i(needed, i) if id == MAJA else Vector2i.ZERO
					assert_vector(_game.meadow.pushes).is_equal(row)
				_push()
			assert_bool(_rocks().is_rolled(index)).is_true()
			assert_bool(_rocks().is_worm_out(index)).is_true()
			assert_float(1.0 - _game.chick.energy.value).is_equal_approx(needed * COSTS[id], 0.001)
			assert_array(_seen).contains([&"rock_rolled"])
			assert_array(_seen).not_contains([&"stone_rolled"])


## Podle obrázku se pozná, kolik strčení kámen chce, hranice je proto u obojího stejná.
func test_rock_looks_small_exactly_when_it_rolls_like_a_small_one() -> void:
	for more: float in [-0.01, 0.0, 0.01]:
		var rock := RockData.new()
		rock.radius = Tuning.SMALL_ROCK_BELOW + more
		var stone: Node3D = auto_free(Node3D.new())
		var picture := RockView.stand(stone, rock).texture.resource_path.get_file()
		var is_small := more < 0.0
		assert_str(picture).is_equal("pebble.png" if is_small else "rock.png")
		var pushes := Tuning.SMALL_ROCK_PUSHES if is_small else Tuning.MEDIUM_ROCK_PUSHES
		assert_int(WormRocks.needed(rock)).is_equal(pushes)


func test_the_worm_fills_the_energy_and_keeps_it_full_until_the_night() -> void:
	for id in CHICKS:
		_open(id)
		_roll(0)
		_game.chick.energy.value = 0.2
		_eat(0)
		assert_array(_seen).contains([&"rainbow_worm_found"])
		assert_float(_game.chick.energy.value).is_equal(1.0)
		assert_bool(_game.chick.energy.is_rainbow).is_true()
		_stand_by(1)
		_push()
		_game.jump()
		GameFixture.run(_game, 1.0)
		GameFixture.run(_game, 3.0, Vector2.RIGHT)
		_game.visit(&"web_meadow")
		GameFixture.run(_game, 3.0, Vector2.RIGHT)
		assert_float(_game.chick.energy.value).is_equal(1.0)
		assert_bool(_game.chick.energy.is_rainbow).is_true()
		_game.visit(&"meadow")
		GameFixture.stand_by_nest(_game)
		GameFixture.run(_game, Night.AFTER_JUMP)
		_game._night.is_still_home = false
		_game.act()
		GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
		assert_int(_game.clock.day).is_equal(2)
		# Duhová žížalka je jídlo jako každé jiné, ráno je proto plná energie.
		assert_float(_game.chick.energy.value).is_equal_approx(1.0, 0.01)
		assert_bool(_game.chick.energy.is_rainbow).is_false()
		GameFixture.go_out(_game)
		GameFixture.run(_game, 3.0, Vector2.DOWN)
		assert_float(_game.chick.energy.value).is_less(1.0)


func test_one_rock_gives_one_worm_even_after_loading() -> void:
	for id in CHICKS:
		_open(id)
		_roll(0)
		_roll(3)
		_eat(0)
		var places: Array[Vector2] = []
		for place in _rocks().places:
			places.append(place.position)
		_game.chick.position = GameFixture.nest(_game)
		_game._night.fall_asleep(_game.level, true)
		GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
		_load(id)
		for i in 4:
			assert_vector(_rocks().places[i].position).is_equal(places[i])
			assert_bool(_rocks().is_rolled(i)).is_equal(i in [0, 3])
			assert_bool(_rocks().is_worm_out(i)).is_equal(i == 3)
		GameFixture.go_out(_game)
		assert_bool(GameFixture.walk_to(_game, _rocks().rocks[0].worm, 1.2)).is_true()
		assert_int(_rocks().worm_here()).is_equal(-1)
		_eat(3)
		assert_bool(_game.chick.energy.is_rainbow).is_true()


## Maja ji najde pod třemi kameny ze čtyř, Juli pod každým druhým. Každý kámen padá zvlášť.
func test_worm_is_there_with_the_chance_of_the_chick() -> void:
	for id in CHICKS:
		_open(id)
		_luck = CHANCES[id] - 0.001
		_roll(0)
		_luck = CHANCES[id]
		_roll(1)
		_luck = 1.0
		_roll(2)
		_luck = 0.0
		_roll(3)
		for i in 4:
			assert_bool(_rocks().is_worm_out(i)).is_equal(i in [0, 3])


func test_empty_hollow_offers_nothing_and_stays_empty() -> void:
	for id in CHICKS:
		_open(id)
		_luck = 1.0
		_roll(0)
		assert_array(_seen).contains([&"rock_empty"])
		assert_array(_seen).not_contains([&"rock_rolled"])
		_check_empty()
		# Co jednou padlo, se nemění, i kdyby teď štěstí přálo.
		_luck = 0.0
		_game.visit(&"web_meadow")
		_game.visit(&"meadow")
		_check_empty()
		_game.visit(&"web_meadow")
		_game.chick.hearts.value = 1
		_game._hurt(_game.chick.position + Vector2(1, 0), 1.0)
		GameFixture.run(_game, Game.DEFEAT_SECONDS + 0.5)
		assert_bool(_game.is_defeated()).is_false()
		_game.visit(&"meadow")
		_check_empty()
		_game._save()
		_load(id)
		_check_empty()


func _check_empty() -> void:
	assert_bool(_rocks().is_rolled(0)).is_true()
	assert_bool(_rocks().is_worm_out(0)).is_false()
	_game.chick.position = _rocks().rocks[0].worm
	GameFixture.run(_game, 0.1)
	assert_int(_rocks().worm_here()).is_equal(-1)
	assert_str(String(_game.context())).is_not_equal("dig")
	assert_bool(_game.chick.energy.is_rainbow).is_false()


## Hra uložená dřív, než žížalka začala chybět, má pod odvaleným kamenem dál tu svou.
func test_rock_rolled_in_an_older_game_keeps_its_worm() -> void:
	_open(JULI)
	_luck = 1.0
	_game.chick.remember(StringName(WormRocks.ROLLED % [0, 0]))
	_game._save()
	_load(JULI)
	assert_bool(_rocks().is_worm_out(0)).is_true()


## Závěr hry končí ránem, a to duha mizí jako po každém spánku.
func test_the_morning_after_the_finale_is_without_the_rainbow() -> void:
	_open(MAJA)
	_game.chick.energy.eat_rainbow()
	_game._begin_finale()
	_game._end_finale()
	assert_bool(_game.chick.energy.is_rainbow).is_false()
	assert_float(_game.chick.energy.value).is_equal(1.0)


## Máma i vlčí pelíšek mají u domečku volno, ať už se kámen odvalil kdykoli, i pro kuřátko.
func test_rocks_roll_away_from_mother_and_the_bed_of_the_wolf() -> void:
	_open(MAJA)
	var radii: Dictionary[StringName, float] = {&"mother": 0.7, &"wolf_bed": 1.3}
	for rock in _rocks().rocks:
		for to in rock.rolls_to:
			for place in radii:
				var gap := to.distance_to(_game.map.places[place]) - rock.radius - radii[place]
				assert_float(gap).override_failure_message("%s %s" % [to, place]).is_greater(0.8)


func test_new_game_starts_with_the_rocks_in_place() -> void:
	_open(MAJA)
	_roll(2)
	_open(MAJA)
	assert_bool(_rocks().is_rolled(2)).is_false()
	var shared: MapData = load("res://content/maps/meadow/map.tres")
	assert_bool(shared.obstacles.has(_rocks().rocks[2])).is_true()


## Ať strčí odkudkoli, kámen kuřátko nepřejede ani nezavře a pod ním je hned vidět žížalka.
func test_rock_never_rolls_over_the_chick() -> void:
	for index in 4:
		_open(MAJA)
		var sides := _sides(index)
		assert_int(sides.size()).is_greater(12)
		for place in sides:
			_open(MAJA)
			_game.chick.position = place
			if _rocks().rock_here() != index or _game.context() != &"push":
				continue
			_roll_from(index, place)


func _roll_from(index: int, place: Vector2) -> void:
	var message := "%d z %s" % [index, place]
	_rocks().tries[index] = _needed(index) - 1
	_game.act()
	GameFixture.run(_game, MeadowLevel.PUSH_SECONDS + 0.1)
	assert_bool(_rocks().is_rolled(index)).override_failure_message(message).is_true()
	var rock := _rocks().places[index]
	assert_float(place.distance_to(rock.position)).override_failure_message(message).is_greater(
		rock.radius + 0.4
	)
	assert_float(_rocks().rocks[index].worm.distance_to(rock.position)).is_greater(rock.radius)


## Všechny možnosti, kam se dvojice kamenů u sebe může odvalit. Obě dvojice jsou daleko od sebe.
func test_rolled_rocks_close_no_way() -> void:
	_open(MAJA)
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(2, 3)]:
		for first in range(-1, _rocks().rocks[pair.x].rolls_to.size()):
			for second in range(-1, _rocks().rocks[pair.y].rolls_to.size()):
				_open(MAJA)
				if first >= 0:
					_game.chick.remember(StringName(WormRocks.ROLLED % [pair.x, first]))
				if second >= 0:
					_game.chick.remember(StringName(WormRocks.ROLLED % [pair.y, second]))
				_rocks().restore(_game.chick.deeds)
				_check_ways("%s %d %d" % [pair, first, second])


func _check_ways(message: String) -> void:
	var map := _game.map
	var cells := GameFixture.reachable(_game, map.door, [_game.meadow.stone])
	var goals: Array[Vector2] = [map.stone + Vector2(0, 1.1), map.exit + Vector2(-1.2, 0)]
	goals.append_array([map.bowl + Vector2(-0.2, 0.9), map.gift, map.stump + Vector2(0, 1.1)])
	for i in 4:
		if _rocks().is_rolled(i):
			goals.append(_rocks().rocks[i].worm)
	for goal in goals:
		var is_near := cells.keys().any(
			func(cell: Vector2i) -> bool: return goal.distance_to(Vector2(cell) * 0.25) < 0.75
		)
		assert_bool(is_near).override_failure_message("%s: %s" % [message, goal]).is_true()
	for i in 4:
		var rock := _rocks().places[i]
		if not _rocks().is_rolled(i):
			continue
		assert_float(map.water_distance(rock.position)).is_greater(rock.radius)
		for other: ObstacleData in map.obstacles + _game.meadow.obstacles():
			if other != rock:
				var gap := rock.position.distance_to(other.position) - other.radius
				assert_float(gap).override_failure_message(message).is_greater(rock.radius)


## Ztráta srdíček vrací jen level, ve kterém k ní došlo. Duha se ráno ztratí jako po každé noci.
func test_losing_all_hearts_keeps_the_rocks_rolled_and_the_worm_eaten() -> void:
	_open(JULI)
	_roll(0)
	_roll(1)
	_eat(0)
	_game.visit(&"web_meadow")
	for _i in 3:
		_game._hurt(_game.chick.position + Vector2(1, 0), 1.0)
		GameFixture.run(_game, 1.0)
	GameFixture.run(_game, Game.DEFEAT_SECONDS + 0.5)
	assert_bool(_game.is_defeated()).is_false()
	assert_int(_game.clock.day).is_equal(2)
	assert_bool(_game.chick.energy.is_rainbow).is_false()
	_game.visit(&"meadow")
	assert_bool(_rocks().is_rolled(0)).is_true()
	assert_bool(_rocks().is_worm_out(0)).is_false()
	assert_bool(_rocks().is_worm_out(1)).is_true()
	assert_bool(_rocks().is_rolled(2)).is_false()


func test_the_meter_is_rainbow_only_after_the_worm_and_the_picture_follows_the_rock() -> void:
	Main.chosen = MAJA
	# Jiná sada ve stejném Godotu mohla nechat těžší hru, kameny by pak potřebovaly víc strčení.
	Main.difficulty = GameFixture.difficulty_of(MAJA)
	var main: Main = (load("res://world/main.tscn") as PackedScene).instantiate()
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	main.opens_menu = false
	add_child(main)
	main.set_process(false)
	_game = main.game
	_rocks().luck = _fall
	main._process(0.03)
	assert_bool(main._hud.is_rainbow).is_false()
	var view := (main._story as MeadowStory)._rocks
	assert_bool(view._worms[0].visible).is_false()
	assert_bool(view._hollows[0].visible).is_false()
	_roll(0)
	for _i in 60:
		main._process(0.03)
	assert_bool(view._worms[0].visible).is_true()
	var at := _rocks().places[0].position
	assert_vector(view._stones[0].position).is_equal_approx(
		Vector3(at.x, 0, at.y), Vector3.ONE * 0.05
	)
	_eat(0)
	main._process(0.03)
	assert_bool(main._hud.is_rainbow).is_true()
	# Pod dalším kamenem nic není. Důlek je vidět hned a kuřátko nad ním zavrtí hlavou.
	_luck = 1.0
	_roll(1)
	main._process(0.03)
	assert_bool(view._hollows[1].visible).is_true()
	assert_bool(view._worms[1].visible).is_false()
	main.free()
