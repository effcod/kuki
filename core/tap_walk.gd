class_name TapWalk
extends RefCounted
## Vede kuřátko tam, kam hráč ťukl: kolem překážek, po rampě domečku i po pevných leknínech,
## obloukem kolem těch, kdo by mu ublížili. Kam se dojít nedá, tam jen co nejblíž.
## Říká jen směr, jde se stejně jako s joystickem, viz ChickWalk. Kdy cesta končí jinak než
## příchodem, rozhoduje Game.

## Jak často se dívá, jestli na cestě něco nepřibylo nebo se cíl nepohnul.
const LOOKS_EVERY := 0.25
const CLOSE := 0.08
## Jak přesně a jak daleko od vody se dochází na roh cesty po leknínech.
const EXACT := 0.01
const BY_WATER := 0.3
## Před koncem zpomalí, aby cíl nepřešlo.
const SLOWS := 5.0
## Kdo se za tolik vteřin nepohnul aspoň o tolik metrů, dál to nezkouší.
const GIVES_UP_AFTER := 0.8
const MOVES := 0.25
## Přes celou mapu dojde i unavené kuřátko dřív. Déle by to znamenalo, že chodí sem a tam.
const LONGEST := 60.0
## O kolik metrů blíž k cíli musí být cesta kolem spícího medvěda, aby se jí dala přednost.
const WORTH := 0.3
const SPARE := 0.1
## Leknín drží až do kraje, cesta ale nevede přesně po něm.
const PAD := MapData.PAD_RADIUS - 0.03
## Na kolik kousků se dělí okraj mapy, když se na něm hledá nejbližší místo.
const EDGE_PARTS := 180

var goal: TapGoal
## Čeká kuřátko, až medvěd zavře oko?
var is_waiting: bool = false
var _chick: Character
var _level: Level
## Cesta, která se vyhne nebezpečným, a cesta bez ohledu na ně. Každá má svou síť, při každém
## pohledu by se jinak přepočítávala. Založení trvá pár milisekund, proto až když je potřeba.
var _finders: Dictionary[bool, Pathfinder] = {}
var _way := PackedVector2Array()
var _until_look: float = 0.0
## Co na mapě stálo a kde byl cíl, když se cesta hledala.
var _seen := PackedVector3Array()
var _has_pads: bool = false
var _mark: Vector2
var _stands: float = 0.0
var _walks: float = 0.0


func _init(chick: Character) -> void:
	_chick = chick


func enter(level: Level) -> void:
	_level = level
	_finders.clear()
	stop()


func go(to: TapGoal) -> void:
	goal = to
	_mark = _chick.position
	_stands = 0.0
	_walks = 0.0
	is_waiting = false
	_seen.clear()
	_look()


func stop() -> void:
	goal = null
	is_waiting = false
	_way.clear()


func is_going() -> bool:
	return goal != null


## Směr, kterým má kuřátko jít. Nula, když je na místě nebo zrovna jít nemůže.
func steer(delta: float) -> Vector2:
	if not is_going() or _is_waiting_for_bear():
		return Vector2.ZERO
	if not _can_walk():
		# Až bude zase moct, stojí možná jinde.
		_seen.clear()
		_until_look = 0.0
		return Vector2.ZERO
	_until_look -= delta
	if _until_look <= 0.0:
		_look()
	# Než kuřátko poprvé vykročí, rychlost ještě nemá.
	var step := maxf(_chick.top_speed * _chick.pace * delta, 0.001)
	# U vody se roh nesmí uříznout, kuřátko by sklouzlo z leknínu jinam.
	var is_careful := _has_pads and _is_by_water()
	var turns_at := EXACT if is_careful else maxf(CLOSE, step)
	while _way.size() > 1 and _chick.position.distance_to(_way[0]) <= turns_at:
		_way.remove_at(0)
	if _way.size() == 1 and _chick.position.distance_to(_way[0]) <= CLOSE:
		_way.clear()
		if goal.who:
			# Brouček mohl mezi dvěma pohledy uskočit jinam, kuřátko by se zastavilo na prázdném místě.
			_look()
	if has_arrived() or _is_in_vain(delta):
		return Vector2.ZERO
	var gap := _way[0] - _chick.position
	if _way.size() == 1:
		return (gap * SLOWS).limit_length(1.0)
	return (gap / step).limit_length(1.0) if is_careful else gap.normalized()


func _is_by_water() -> bool:
	return _level.map.water_distance(_chick.position) < _chick.data.radius + BY_WATER


## Blíž už kuřátko nedojde, nebo je blízko dost.
func has_arrived() -> bool:
	if not is_going() or not _can_walk():
		return false
	return _way.is_empty() or _chick.position.distance_to(goal.at()) <= goal.near


## Ve vzduchu, při činnosti ani v proudu jezera kuřátko nikdo nevede.
func _can_walk() -> bool:
	if _chick.brain.is_holding() or _chick.leap.is_airborne():
		return false
	if not _level.map.has_current or _level.map.is_dry(_chick.position, _chick.data.radius):
		return true
	return _level.song.holds(_chick.position)


## S joystickem hráč pustí směr, když medvěd otevře oko. Kdo jen ťuká, za toho kuřátko počká samo
## a vyrazí, až medvěd oko zavře. Když se medvěd přesto vzbudí, dál ho musí poslat hráč.
func _is_waiting_for_bear() -> bool:
	if is_waiting and _level.is_alarmed and not _is_watched():
		stop()
		return true
	is_waiting = _is_watched()
	return is_waiting


func _is_watched() -> bool:
	return _level is BearLevel and (_level as BearLevel).bear.is_watching_chick()


## Přešlapovat na místě kuřátko nesmí. Když to nejde ani po novém pohledu, skončí tam, kde je.
func _is_in_vain(delta: float) -> bool:
	_walks += delta
	_stands += delta
	if _chick.position.distance_to(_mark) >= MOVES:
		_mark = _chick.position
		_stands = 0.0
	elif _stands > GIVES_UP_AFTER / 2.0:
		_seen.clear()
	if _stands > GIVES_UP_AFTER or _walks > LONGEST:
		stop()
	return not is_going()


func _look() -> void:
	_until_look = LOOKS_EVERY
	var walls := _level.obstacles()
	var pads := _solid_pads()
	_has_pads = not pads.is_empty()
	var to := goal.at()
	var now := pads.duplicate()
	now.append(Vector3(to.x, to.y, 0.0))
	for wall in walls:
		now.append(Vector3(wall.position.x, wall.position.y, wall.radius))
	if now == _seen:
		return
	_seen = now
	_way = _find(to, walls, pads)


func _find(to: Vector2, walls: Array[ObstacleData], pads: PackedVector3Array) -> PackedVector2Array:
	var map := _level.map
	var from := _chick.position
	var way := PackedVector2Array()
	if map.is_on_home(from):
		var leaves_to := to if map.is_on_home(to) else map.door
		way.append_array(_through_home(from, leaves_to))
		if map.is_on_home(to):
			return way
		from = map.door
	if map.is_on_home(to):
		way.append_array(_path(from, map.door, walls, pads))
		way.append_array(_through_home(map.door, to))
	else:
		way.append_array(_path(from, to, walls, pads))
	return way


## V domečku a na rampě se chodí jen po home_route.
func _through_home(from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := _level.map.home_route
	var first := _nearest_on(route, from)
	var last := _nearest_on(route, to)
	var way := PackedVector2Array()
	if first != last:
		var side := signi(last - first)
		for i in range(first + side, last + side, side):
			way.append(route[i])
	way.append(to)
	return way


func _nearest_on(route: PackedVector2Array, place: Vector2) -> int:
	var nearest := 0
	for i in route.size():
		if place.distance_to(route[i]) < place.distance_to(route[nearest]):
			nearest = i
	return nearest


func _path(
	from: Vector2, to: Vector2, walls: Array[ObstacleData], pads: PackedVector3Array
) -> PackedVector2Array:
	# Ťuknout jde i za okraj louky.
	var inside := _inside(to)
	var others := walls + _other_gates(inside)
	var foes := _foes(from, inside)
	if foes.is_empty():
		return _finder(false).closest(from, to, others, pads)
	var around := _finder(true).closest(from, to, others + foes, pads)
	if around[-1].distance_to(to) <= WORTH:
		return around
	var straight := _finder(false).closest(from, to, others, pads)
	var is_closer := straight[-1].distance_to(to) < around[-1].distance_to(to) - WORTH
	return straight if is_closer else around


func _finder(is_careful: bool) -> Pathfinder:
	if not _finders.has(is_careful):
		_finders[is_careful] = Pathfinder.new(_level.map, _chick.data.radius)
	return _finders[is_careful]


## Kdo ťukl jinam, nesmí cestou omylem přejít na jinou mapu.
func _other_gates(to: Vector2) -> Array[ObstacleData]:
	var those: Array[ObstacleData] = []
	for gate in _level.map.gates:
		if not _level.is_gate_open(gate) or gate.has(to):
			continue
		for at in gate.circles(_level.map.half_size.x):
			var radius := GateData.COVER + SPARE - _chick.data.radius
			those.append(ObstacleData.create(&"gate", at, radius))
	return those


## Kdo ťukl přímo k nim, nebo už u nich stojí, dostane se tam i odtud.
func _foes(from: Vector2, to: Vector2) -> Array[ObstacleData]:
	var those: Array[ObstacleData] = []
	for foe in NextStep.foes(_level, _chick):
		var gap := minf(from.distance_to(foe.position), to.distance_to(foe.position))
		foe.radius = minf(foe.radius, gap - _chick.data.radius - SPARE)
		if foe.radius > 0.0:
			those.append(foe)
	return those


func _solid_pads() -> PackedVector3Array:
	var pads := PackedVector3Array()
	for i in _level.map.pads.size():
		if _level.song.is_solid(i):
			pads.append(Vector3(_level.map.pads[i].x, _level.map.pads[i].y, PAD))
	return pads


## Místo samo, nebo když je za okrajem louky, nejbližší místo na něm.
func _inside(place: Vector2) -> Vector2:
	var oval := _level.map.half_size - Vector2.ONE * _chick.data.radius
	if (place / oval).length() <= 1.0:
		return place
	var best := Vector2.INF
	for i in EDGE_PARTS:
		var there := oval * Vector2.from_angle(TAU * i / EDGE_PARTS)
		if place.distance_to(there) < place.distance_to(best):
			best = there
	return best
