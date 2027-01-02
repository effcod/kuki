extends GdUnitTestSuite
## Přechod na další mapu zabírá konec cesty v celé šířce (H782).

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
const STEP := 0.25
## O kolik nejméně je od přechodu ten, kdo se na mapě objeví.
const SAFE := 0.5

var _game: Game


func after() -> void:
	GameFixture.forget_save()


## Všechny přechody jsou otevřené: tráva posekaná, vlk i druhé kuřátko venku.
func _open(map: StringName) -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.meadow.cuts = Level.CUTS_NEEDED
	_game.visit(map)
	_game.tick(GameFixture.TICK)


func _is_free(place: Vector2) -> bool:
	var walls := _game.level.obstacles()
	return Walkable.new(_game.map).is_free(place, _game.chick.data.radius, walls)


## Místa přes celou šířku cesty: od začátku přechodu až po okraj mapy.
func _places_in(gate: GateData) -> Array[Vector2]:
	var places: Array[Vector2] = []
	var start := gate.place - gate.out() * (gate.reach - 0.01)
	for row in floori((Tuning.GATE_UP + Tuning.GATE_DOWN) / STEP) + 1:
		for column in 20:
			var aside := Vector2(0.0, row * STEP - Tuning.GATE_UP + 0.01)
			var place := start + gate.out() * column * STEP + aside
			if _is_free(place):
				places.append(place)
	return places


func test_every_gate_takes_the_whole_width_of_the_road() -> void:
	for map in MAPS:
		_open(map)
		for gate in _game.map.gates:
			_game.visit(map)
			var places := _places_in(gate)
			assert_int(places.size()).is_greater(20)
			for place in places:
				_game.visit(map)
				_game._walk.put(place)
				_game.tick(GameFixture.TICK)
				var message := "%s %s" % [map, place]
				assert_str(_game.map.id()).override_failure_message(message).is_equal(gate.leads_to)
				# Kdo jde dál stejným směrem, nevrátí se.
				assert_float(_nearest_gate()).override_failure_message(message).is_greater(SAFE)
				if place.x == places[0].x:
					GameFixture.run(_game, 0.5, gate.out())
					assert_str(_game.map.id()).is_equal(gate.leads_to)


func _nearest_gate() -> float:
	var nearest := INF
	for gate in _game.map.gates:
		nearest = minf(nearest, gate.distance(_game.chick.position))
		nearest = minf(nearest, gate.distance(_game.map.door))
	return nearest


func test_nobody_passes_beside_the_road_or_before_it() -> void:
	for map in MAPS:
		_open(map)
		for gate in _game.map.gates:
			var before := gate.place - gate.out() * (gate.reach + 0.05)
			for place: Vector2 in [
				before,
				before + Vector2(0, Tuning.GATE_DOWN),
				gate.place - Vector2(0, Tuning.GATE_UP + 0.1),
				gate.place + Vector2(0, Tuning.GATE_DOWN + 0.1),
			]:
				_game._walk.put(place)
				assert_object(_game.level.gate_here()).is_null()


## Zarostlý přechod nepustí ani toho, kdo stojí vedle trsu.
func test_closed_gate_stays_closed_in_its_whole_width() -> void:
	_game = GameFixture.new_game()
	for place in _places_in(_game.map.gates[0]):
		_game._walk.put(place)
		assert_object(_game.level.gate_here()).is_null()


## Kdo ťukl vedle cesty, obejde přechod, kdo na její kraj, přejde.
func test_a_tap_passes_only_at_the_end_of_the_road() -> void:
	var gone_around := 0
	for map in MAPS:
		_open(map)
		var level := _game.level
		for gate in level.map.gates:
			_game.visit(map)
			var beside := gate.place - gate.out() * 0.4
			var up := beside - Vector2(0, Tuning.GATE_UP + 0.4)
			var down := beside + Vector2(0, Tuning.GATE_DOWN + 0.4)
			# Někde vedle cesty stojí keř.
			if _is_free(up) and _is_free(down):
				gone_around += 1
				for to: Vector2 in [up, down]:
					_tap(map, up + down - to, to)
					var message := "%s %s %s" % [map, to, _game.chick.position]
					assert_object(_game.level).override_failure_message(message).is_same(level)
					var gap := _game.chick.position.distance_to(to)
					assert_float(gap).override_failure_message(message).is_less(0.3)
			for aside: float in [0.2 - Tuning.GATE_UP, Tuning.GATE_DOWN - 0.2]:
				var beyond := gate.place + gate.out() * 1.5 + Vector2(0, aside)
				_tap(map, gate.place - gate.out() * 3.0, beyond)
				var message := "%s %s" % [map, beyond]
				assert_str(_game.map.id()).override_failure_message(message).is_equal(gate.leads_to)
	assert_int(gone_around).is_greater(1)


func _tap(map: StringName, from: Vector2, to: Vector2) -> void:
	_game.visit(map)
	_game._walk.put(from)
	assert_bool(_game.go(TapGoal.new(to))).is_true()
	for _i in roundi(8.0 / GameFixture.TICK):
		_game.tick(GameFixture.TICK)
		if not _game.is_going:
			return
