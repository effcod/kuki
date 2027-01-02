class_name BurrowView
extends Story
## Křoví na schování v medvědím lese. Když medvěd honí a kuřátko je u křoví, vleze do něj
## a kouká ven z tmavé díry. Druhé kuřátko, které je poblízku, se schová s ním.
## Stejnou cestou si tam obě vlezou, když se v křoví dá spát.
## Jestli medvěd kuřátko ztratil, rozhoduje jen Bear, tady je k tomu obraz.

const WIDTH := 5.4
## Posun obrázku proti místu burrow na mapě a o kolik je zvednutý.
const AT := Vector2(0, -0.3)
const UP := 0.09
const LEAVES := 7
## Kde se v díře krčí hráčovo a kde druhé kuřátko.
const INSIDE: Array[Vector3] = [Vector3(-0.22, -0.8, -0.3), Vector3(0.36, -0.72, -0.6)]
## Kdy se kuřátko odváží ven: medvěd už chvíli odchází a je dost daleko.
const BEAR_LEFT_FOR := 0.8
const BEAR_FAR := 5.0
## Kdo míří aspoň trochu ke křoví, ten se jde schovat. Ostatní odcházejí.
const TOWARD := 0.3
const CENTER := Vector2(0, -0.8)
## Takhle daleko do stran od středu křoví za ním není kuřátko vůbec vidět.
const COVERS := 2.3

var _level: BearLevel
var _bushes: Array[Thicket] = []
## Z čeho jsou křoví v core/ složená.
var _walls: Array[ObstacleData] = []
## Křoví, ve kterém kuřátko je, -1 v žádném.
var _bush: int = -1
var _left_for: float = 0.0
var _bed := BushBed.new()


func _init(level: BearLevel) -> void:
	_level = level


func _ready() -> void:
	for obstacle in _level.map.obstacles:
		if obstacle.kind == Bear.BURROW:
			_walls.append(obstacle)
	while _level.map.places.has(_name_of(_bushes.size())):
		var bush := Thicket.new(_level.map.places[_name_of(_bushes.size())] + AT, WIDTH)
		Picture.lift(bush, UP)
		add_child(bush)
		_bushes.append(bush)


func _exit_tree() -> void:
	BushBed.let_out([chick, friend])


func refresh(_darkness: float, delta: float) -> void:
	if chick == null or chick.who == null:
		return
	_left_for = _left_for + delta if _level.bear.phase == &"returning" else 0.0
	_bed.watch(chick.who, _level.sleeps_in_shelter, _level.is_leading or _is_hunted())
	var bush := _nearest(chick.who.position) if _bed.is_used else _bush_by(chick.who)
	if _bush < 0:
		if _bed.is_used or (bush >= 0 and _is_hunted() and _can_hide(bush)):
			_bush = bush
			_rustle()
	elif bush != _bush or not (_bed.is_used or _stays_hidden()):
		_rustle()
		_bush = -1
	var hides_in := _bushes[_bush] if _bush >= 0 else null
	BushBed.move_both(chick, friend, hides_in, INSIDE, delta)


## Je hráčovo kuřátko u některého křoví?
func is_chick_near() -> bool:
	return chick != null and chick.who != null and _bush_by(chick.who) >= 0


static func _name_of(bush: int) -> StringName:
	return StringName("burrow_%d" % (bush + 1))


func _stays_hidden() -> bool:
	return _can_hide(_bush) and (not _is_bear_gone() or _waits_for_player())


## Křoví, u kterého kuřátko stojí, stejně daleko, jak to počítá Bear.is_chick_safe().
func _bush_by(who: Character) -> int:
	for wall in _walls:
		var reach := wall.radius + who.data.radius + _level.bear.data.burrow_reach
		if who.position.distance_to(wall.position) <= reach:
			return _nearest(wall.position)
	return -1


func _nearest(at: Vector2) -> int:
	var best := 0
	for i in _bushes.size():
		if _distance(i, at) < _distance(best, at):
			best = i
	return best


func _distance(bush: int, at: Vector2) -> float:
	return at.distance_to(_level.map.places[_name_of(bush)])


func _is_hunted() -> bool:
	return _level.bear.is_hunting() or _level.bear.phase == &"searching"


func _is_bear_gone() -> bool:
	if _level.bear.phase == &"returning":
		return _left_for >= BEAR_LEFT_FOR and _level.bear.distance() >= BEAR_FAR
	return not _is_hunted()


## Kdo do křoví vlezl zezadu, toho by venku nebylo vidět. Kouká proto z díry, dokud ho hráč
## nepošle dál.
func _waits_for_player() -> bool:
	var away := chick.who.position - _level.map.places[_name_of(_bush)]
	return away.y < CENTER.y and absf(away.x) < COVERS and not chick.who.walking


func _can_hide(bush: int) -> bool:
	var who := chick.who
	if not BushBed.is_calm(who):
		return false
	var way := who.position.direction_to(_level.map.places[_name_of(bush)] + CENTER)
	return not who.walking or who.facing.dot(way) >= TOWARD


## Křoví se zachvěje a spadne z něj pár lístků.
func _rustle() -> void:
	var bush := _bushes[_bush]
	_shake(bush)
	_drop_leaves(bush.position + Vector3(0, 1.5, -0.4), 1.6, LEAVES)
