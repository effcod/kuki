extends GdUnitTestSuite
## Delší let s mávnutím nesmí přeskočit příběh ani kuřátko uvěznit (docs/specs/064-wing-flap.md).

const TICK := GameFixture.TICK
const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
const CELL := GameFixture.CELL
const WAYS := 16
## Krok kuřátka, jak blízko jsou dvě místa totéž a jak daleko od konce letu se cesta hledá.
const STEP := 0.09
const SAME := 0.02
const NEARBY := 5.0
## Každé kolikáté políčko se zkusí jako místo vzletu.
const EVERY := 37

var _game: Game


func after_test() -> void:
	GameFixture.forget_everything()


func _open(map: StringName, feathers: int, chick: StringName = &"rainbow") -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % chick) as CharacterData)
	_game.clock.day_seconds = 100000.0
	if map != &"meadow":
		_game.visit(map)
	_game.chick.leap.flight_skill = 1.0
	_game.chick.leap.feathers = feathers


## Políčka, na která se dá dostat ode dveří po zemi, nebo i vzduchem a vodou.
func _cells(by_air: bool) -> Dictionary[Vector2i, bool]:
	var walkable := Walkable.new(_game.map)
	var walls := _game.level.obstacles()
	var start := Vector2i((_game.map.door / CELL).round())
	var cells: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + side
			var place := Vector2(next) * CELL
			if cells.has(next):
				continue
			if walkable.is_free(place, _game.chick.data.radius, walls, by_air):
				cells[next] = true
				queue.append(next)
	return cells


## Dojde odsud kuřátko pěšky na políčko sítě? Škvíru užší než políčko síť nevidí, zkouší se proto
## opravdové kroky.
func _leads_to(cells: Dictionary[Vector2i, bool], from: Vector2) -> bool:
	var near: MapData = _game.map.duplicate()
	near.obstacles = (_game.map.obstacles + _game.level.obstacles()).filter(
		func(wall: ObstacleData) -> bool:
			return wall.position.distance_to(from) < wall.radius + NEARBY
	)
	var walkable := Walkable.new(near)
	var seen: Dictionary[Vector2i, bool] = {}
	var queue: Array[Vector2] = [from]
	while not queue.is_empty():
		var at: Vector2 = queue.pop_front()
		if _is_among(cells, at):
			return true
		for i in WAYS:
			var step := Vector2.from_angle(TAU * i / WAYS) * STEP
			var next := walkable.move(at, step, _game.chick.data.radius)
			var mark := Vector2i((next / SAME).round())
			if next.distance_to(from) < NEARBY - STEP and not seen.has(mark):
				seen[mark] = true
				queue.append(next)
	return false


func _is_among(cells: Dictionary[Vector2i, bool], place: Vector2) -> bool:
	var middle := Vector2i((place / CELL).round())
	for x in range(-1, 2):
		for y in range(-1, 2):
			if cells.has(middle + Vector2i(x, y)):
				return true
	return false


## Jeden let na konec, bez ostatních postav. Mávne v polovině a pak znovu těsně před dopadem.
func _fly(from: Vector2, way: Vector2) -> Vector2:
	var chick := _game.chick
	_game._walk.stop()
	_game._walk.put(from)
	chick.facing = way
	chick.leap.running = 10.0
	chick.leap.start()
	var half := chick.leap.flight_seconds() / 2.0
	var speed := chick.data.walk_speed * Leap.FLIGHT_SPEED
	while chick.leap.is_airborne():
		if chick.leap.seconds_left() < (half if chick.leap.flaps_left() == 2 else TICK * 2.0):
			chick.leap.flap(speed)
		_game._walk.tick(TICK, way, false)
		_game._walk.tick_leap(TICK)
	return chick.position


## Překážky platí i ve vzduchu, delší let tedy může přeskočit jen vodu. Kolem ní se všude dá
## obejít, kromě jezera, a to se přeletí i bez pírek. Mávnutí proto nikde zakázané být nemusí.
func test_longer_flight_gets_nowhere_new() -> void:
	for map in MAPS:
		_open(map, 0)
		var on_foot := _cells(false)
		var by_air := _cells(true)
		if _game.map.has_current:
			for side: float in [1.0, -1.0]:
				var bank := Vector2(14.6 - 5.4 * side, 0.1)
				var far := _fly(bank, Vector2.RIGHT * side)
				assert_float(far.x * side).override_failure_message(map).is_greater(
					bank.x * side + 9
				)
				assert_bool(_game.map.is_dry(far, 0.4)).is_true()
		else:
			for cell in by_air:
				var is_dry := _game.map.is_dry(Vector2(cell) * CELL, 0.4)
				if is_dry and not _is_among(on_foot, Vector2(cell) * CELL):
					fail("%s: na %s se dá jen vzduchem" % [map, Vector2(cell) * CELL])
		for gate in _game.map.gates:
			if gate.is_closed_at_first():
				assert_bool(_is_among(by_air, gate.place)).override_failure_message(map).is_false()
		_game.chick.leap.feathers = Tuning.WHITE_FEATHERS
		var places: Array[Vector2i] = by_air.keys()
		var flights := 0
		for i in range(0, places.size(), EVERY):
			var from := Vector2(places[i]) * CELL
			if not _game.map.is_dry(from, 0.4) or _game.map.is_on_home(from):
				continue
			var end := _fly(from, Vector2.from_angle(TAU * (flights % WAYS) / WAYS))
			flights += 1
			if not _leads_to(by_air, end):
				fail("%s: let z %s skončil na %s" % [map, from, end])
		assert_int(flights).is_greater(100)


## Kdo lítá a mává jak ho napadne, při honičkách i při scénách, nesmí nikde uvíznout.
func test_wild_flapping_never_traps_the_chick() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 64
	for map in MAPS:
		for chick: StringName in [&"red", &"rainbow"]:
			_open(map, Tuning.WHITE_FEATHERS, chick)
			var flaps: Array[Vector2] = []
			_game.happened.connect(
				func(event: WorldEvent) -> void:
					if event.kind == &"flapped":
						flaps.append(event.position)
			)
			var mark := _game.chick.position
			var stands := 0.0
			var way := Vector2.RIGHT
			for i in roundi(90.0 / TICK):
				if i % 40 == 0:
					way = Vector2.from_angle(dice.randf() * TAU)
				if dice.randf() < 0.1:
					_game.jump()
				_game.chick.energy.value = 1.0
				_game.chick.hearts.value = _game.chick.hearts.most
				_game.tick(TICK, way)
				stands += TICK
				if _game.chick.position.distance_to(mark) > 0.5:
					mark = _game.chick.position
					stands = 0.0
				if stands > 15.0:
					fail("%s, %s: uvízlo na %s" % [map, chick, mark])
					break
			assert_int(flaps.size()).override_failure_message(map).is_greater(5)
