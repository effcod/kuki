class_name RockView
extends Node3D
## Kameny, které jdou odvalit, a co po nich zůstane: důlek a někdy i duhová žížalka.
## A řada nad kuřátkem, kolik strčení zbývá.

const WORM_SIZE := 0.8
## Kuřátko ji po nálezu chvilku vytahuje a pak ji má v zobáčku.
const PULLS_AFTER := 0.2
const PULLS := 0.6
const ROLL_SPEED := 5.0

var _level: Level
var _rocks: WormRocks
var _stones: Array[Node3D] = []
var _worms: Array[WormBody] = []
var _hollows: Array[HollowView] = []
var _time: float = 0.0
## Naposledy ukázaná řada strčení. Po odvalení mizí celá vybarvená.
var _pushes: Vector2i


func _init(level: Level) -> void:
	_level = level
	_rocks = level.rocks


func _ready() -> void:
	for i in _rocks.rocks.size():
		var rock := _rocks.rocks[i]
		# Pod kamenem, který ještě leží, čeká celý.
		var hollow := HollowView.new(rock, _rocks.hole_left(i) if _rocks.is_rolled(i) else 1.0)
		add_child(hollow)
		_hollows.append(hollow)
		var stone := Node3D.new()
		stone.position = _ground(_rocks.places[i].position)
		add_child(stone)
		Picture.shadow(stone, rock.radius * 1.3, Vector2(0, 0.2))
		Picture.cast_from(stand(stone, rock))
		_stones.append(stone)
		var worm := WormBody.new(rock.worm, WORM_SIZE)
		worm.is_rainbow = true
		add_child(worm)
		_worms.append(worm)


static func stand(stone: Node3D, rock: RockData) -> Sprite3D:
	var at := Vector2(0, rock.radius * 0.7)
	return Picture.stand(stone, picture_of(rock.radius), at, rock.radius * 2.5, 0.08)


## Malý kámen vypadá jako oblázek, aby bylo poznat, kolik strčení chce.
static func picture_of(radius: float) -> String:
	return "scenery/pebble" if radius < Tuning.SMALL_ROCK_BELOW else "scenery/rock"


func refresh(delta: float) -> void:
	_time += delta
	for i in _stones.size():
		_hollows[i].visible = _rocks.is_rolled(i)
		if _hollows[i].visible:
			_hollows[i].refresh(_rocks.hole_left(i), delta)
		var to := _ground(_rocks.places[i].position)
		_stones[i].position = _stones[i].position.lerp(to, minf(1.0, delta * ROLL_SPEED))
		if _rocks.is_worm_out(i):
			# Vykoukne, až když je kámen z cesty a důlek celý, a rozhlíží se.
			var share := clampf(1.6 - _stones[i].position.distance_to(to) * 1.6, 0.0, 1.0)
			share = minf(share, _hollows[i].left)
			_worms[i].peek(share, _time + i)


func react(event: WorldEvent) -> void:
	match event.kind:
		&"stone_shaken":
			var index := _index_at(event.position)
			if index >= 0:
				swing(_stones[index], _rocks.pushes(index))
		&"stone_rolled", &"rock_rolled", &"rock_empty":
			_pushes.y = _pushes.x
		&"rainbow_worm_found":
			for i in _worms.size():
				if _rocks.rocks[i].worm == event.target:
					var tween := _worms[i].create_tween()
					var pull := func(share: float) -> void: _worms[i].pull_out(share, _time + i)
					tween.tween_method(pull, 0.0, 1.0, PULLS).set_delay(PULLS_AFTER)
					tween.tween_callback(_worms[i].hide)


## Řada strčení na místě at, každé hotové se vybarví. Těžší hra ji neukazuje.
func bubbles(at: Vector3) -> Array[Bubble]:
	var pushes := _level.pushes
	if pushes.x > 0:
		_pushes = pushes
	# Dokud se nestrkalo, řada v seznamu není. Pak už zůstane, aby měla kde zmizet.
	if _pushes.x == 0:
		return []
	var row := Bubble.new(&"push" if pushes.x > 0 else &"", at)
	row.total = _pushes.x
	row.done = _pushes.y
	return [row]


func _index_at(place: Vector2) -> int:
	for i in _rocks.rocks.size():
		if _rocks.rocks[i].position == place:
			return i
	return -1


## Kámen se zakýve, s každým pokusem víc. V pushes je, kolik strčení chce a kolik jich má za sebou.
## I kámen na jedno strčení, kterému něco stojí v cestě, se zakýve tak, že je to vidět.
static func swing(stone: Node3D, pushes: Vector2i) -> void:
	var strength := (pushes.y + 1.0) / (pushes.x + 1.0)
	var tween := stone.create_tween()
	var turn := func(t: float) -> void:
		stone.rotation.z = sin(t * 18.0) * (1.0 - t) * lerpf(0.04, 0.22, strength)
	tween.tween_method(turn, 0.0, 1.0, 0.8)


func _ground(place: Vector2) -> Vector3:
	return Vector3(place.x, 0, place.y)
