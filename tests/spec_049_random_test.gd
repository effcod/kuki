extends GdUnitTestSuite
## Zadání 049: kdo jen náhodně ťuká, nikde neuvázne, neprojde překážkou a nepřešlapuje.

const STARTS := 12
const TAPS := 6
## Kam na obrazovce se dá od kuřátka dosáhnout prstem.
const REACH := Vector2(9.0, 6.0)
## O kolik metrů dál od cíle než nejbližší dosažitelné místo smí kuřátko skončit.
const NEARLY := 0.4
## O kolik víc smí kuřátko ujít, než cesta na začátku měří.
const LONGER := 1.15
const PATIENCE := 60.0
## Skoro vyčerpané kuřátko jde nejpomaleji a dělá nejkratší kroky.
const TIRED := 0.12

var _game: Game
var _random := RandomNumberGenerator.new()
var _woken: Array[StringName] = []
var _energy: float = 1.0


func _open(map: StringName, opened: bool) -> void:
	_random.seed = 5
	_woken.clear()
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 100000.0
	_game.visit(map)
	if opened:
		_game.level.cuts = Level.CUTS_NEEDED
		if _game.level is WebLevel:
			_game.level.song.verses = 3
	_game.happened.connect(_hear)


func _hear(event: WorldEvent) -> void:
	if event.kind in [&"spider_woke", &"bear_woke", &"heart_lost", &"wolf_growled"]:
		_woken.append(event.kind)


func test_meadow() -> void:
	_wander(&"meadow", false)
	_wander(&"meadow", true)


func test_web_meadow() -> void:
	_wander(&"web_meadow", false)
	_wander(&"web_meadow", true)


func test_wolf_forest() -> void:
	_wander(&"wolf_forest", false)


func test_bear_forest() -> void:
	_wander(&"bear_forest", false)


func _wander(map: StringName, opened: bool) -> void:
	_open(map, opened)
	var cells := GameFixture.reachable(_game, _game.chick.position, _game.level.obstacles())
	# Domeček má vlastní cestu po rampě, sem se ťuká jen vedle něj.
	var places: Array = cells.keys().filter(
		func(cell: Vector2i) -> bool:
			return not _game.map.is_on_home(Vector2(cell) * GameFixture.CELL)
	)
	for start in STARTS:
		# Každé druhé je unavené a za šera.
		var is_tired := start % 2 == 1
		_energy = TIRED if is_tired else 1.0
		_game.clock.time = DayClock.DUSK + 0.01 if is_tired else 0.2
		var cell: Vector2i = places[_random.randi_range(0, places.size() - 1)]
		_game.chick.position = Vector2(cell) * GameFixture.CELL
		if _is_by_foe(_game.chick.position) or _is_by_gate(_game.chick.position):
			continue
		for tap in TAPS:
			var away := Vector2(_random.randf_range(-1, 1), _random.randf_range(-1, 1)) * REACH
			var to := _game.chick.position + away
			if _is_by_foe(to) or _is_by_gate(to):
				continue
			var trouble := _follow(to, places)
			if not trouble.is_empty():
				fail("%s, začátek %d, ťuknutí %d na %s: %s" % [map, start, tap, to, trouble])
				return


## Ťukne a počká, až kuřátko dojde. Vrátí, co bylo špatně.
func _follow(to: Vector2, places: Array) -> String:
	var chick := _game.chick
	var from := chick.position
	var map := _game.map
	chick.energy.value = _energy
	assert_bool(_game.go(TapGoal.new(to))).is_true()
	var expected := 0.0
	var last := from
	for place in _game._tap_walk._way:
		expected += last.distance_to(place)
		last = place
	var walked := 0.0
	var seconds := 0.0
	var turns := 0
	var way := Vector2.ZERO
	while _game.is_going:
		var before := chick.position
		chick.energy.value = _energy
		_game.tick(GameFixture.TICK)
		seconds += GameFixture.TICK
		if not _may_stand(chick.position):
			return "vešlo do překážky na %s" % chick.position
		var moved := chick.position - before
		walked += moved.length()
		if moved.length() > 0.01:
			turns += int(way.dot(moved.normalized()) < -0.3)
			way = moved.normalized()
		if seconds > PATIENCE:
			return "za %d s nedošlo, je na %s" % [PATIENCE, chick.position]
	if _game.map != map or not _woken.is_empty():
		return "cestou se stalo %s, mapa %s" % [_woken, _game.map.id()]
	if turns > 2 or walked > expected * LONGER + 0.3:
		return "%d× se otočilo, ušlo %.1f m, cesta měří %.1f m" % [turns, walked, expected]
	return _is_near_enough(to, places)


func _is_near_enough(to: Vector2, places: Array) -> String:
	var best := INF
	for cell: Vector2i in places:
		best = minf(best, (Vector2(cell) * GameFixture.CELL).distance_to(to))
	var rest := _game.chick.position.distance_to(to)
	return (
		"" if rest <= best + NEARLY else "skončilo %.2f m od cíle, jde to na %.2f m" % [rest, best]
	)


func _may_stand(place: Vector2) -> bool:
	var walkable := Walkable.new(_game.map)
	var is_on_pad := _game.level.song.can_step(place)
	return walkable.is_free(
		place, _game.chick.data.radius - 0.01, _game.level.obstacles(), is_on_pad
	)


## Kdo ťukne přímo k medvědovi, pavoukovi nebo vlkovi, dojde k nim. To zkouší spec_049_test.gd.
func _is_by_foe(place: Vector2) -> bool:
	return NextStep.foes(_game.level, _game.chick).any(
		func(foe: ObstacleData) -> bool: return place.distance_to(foe.position) < foe.radius + 0.8
	)


func _is_by_gate(place: Vector2) -> bool:
	return _game.map.gates.any(
		func(gate: GateData) -> bool:
			return (
				place.distance_to(gate.place) < gate.reach + 0.2
				or absf(place.x) > absf(gate.place.x)
			)
	)
