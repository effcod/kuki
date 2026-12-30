class_name HiveView
extends Story
## Úl na dubu, včely kolem něj a roj, který vyžene medvěda. Bublina hráče dovede pod úl a potom
## ke kládě.

const WIDTH := 1.1
## Kde visí: posun od místa pod ním a jak vysoko má spodek.
const UP := 1.45
const BEHIND := 0.55
const FALLEN := "scenery/hive_fallen"
const FALLEN_WIDTH := 1.5
const FALLEN_AT := Vector2(-1.5, 0.1)
const LEAVES := 6
const BEE := "animals/bee"
const BEE_WIDTH := 0.38
const BEES := 5
const SWARM := 16
const BUZZES_TO := 10.0
## Jak dlouho se po strčení houpe a o kolik.
const SWINGS_FOR := 1.6
const SWING := 0.28
## Kde v medvědovi má roj střed.
const ON_BEAR := Vector3(0, 1.7, 0.4)
## Kde je cíl ještě na obrazovce. Kdo je od něj dál, uvidí bublinu na té straně, kam má jít.
const IN_SIGHT := Vector2(6.5, 4.0)
const GUIDE_FROM := Vector2(-5.0, -3.2)
const GUIDE_TO := Vector2(5.0, 3.6)
const BUTTONS_FROM := Vector2(1.5, 1.6)
const GUIDE_UP := 1.2
const HIVE_BUBBLE := Vector3(0, 2.7, -1.6)
const LOG_BUBBLE := Vector3(0, 1.5, 0)

## Vlk medvěda drží a je čas běžet k úlu. První chvíli ho ukazuje samo kuřátko.
var leads_to_hive: bool = false
var _level: BearLevel
var _pivot := Node3D.new()
var _bees: Array[Sprite3D] = []
## Roj už vyletěl za medvědem, a kde je jeho střed.
var _is_out: bool = false
var _center: Vector3
var _seconds: float = 0.0
var _swing: float = 0.0


func _init(level: BearLevel) -> void:
	_level = level


func _ready() -> void:
	add_child(_pivot)
	var under := _level.hive.place
	if not _level.hive.is_there():
		_lay_down()
		return
	var hive := Picture.stand(_pivot, "scenery/hive", Vector2.ZERO, WIDTH, 0.0)
	var height := hive.pixel_size * hive.texture.get_height()
	# Houpe se kolem větve, za kterou visí.
	hive.position = Vector3.ZERO
	hive.offset.y = -hive.texture.get_height()
	var tree := _level.map.places[&"hive_tree"]
	_pivot.position = Vector3(under.x, Picture.LIFT, tree.y + BEHIND)
	Picture.lift(_pivot, UP + height)
	_center = _pivot.position - Vector3(0, 0.6, -0.3)
	for i in BEES:
		_bees.append(_bee())


func refresh(_darkness: float, delta: float) -> void:
	_seconds += delta
	_swing = move_toward(_swing, 0.0, delta / SWINGS_FOR)
	_pivot.rotation.z = sin(_seconds * 9.0) * _swing * SWING
	if _is_out:
		_hunt(delta)
	for i in _bees.size():
		_fly_around(_bees[i], i)


func react(event: WorldEvent) -> void:
	match event.kind:
		&"hive_swayed":
			_swing = 0.6
		&"hive_shaken":
			_swing = 1.0
			_shed(2)
		&"hive_fell":
			_fall()


## Co má hráč udělat: běžet k úlu, vyskočit pod ním, nebo si ke kládě zavolat vlka.
func bubble() -> Bubble:
	var hive := _level.hive.place
	if _level.hints.has(&"jump"):
		return Bubble.new(&"jump", Vector3(hive.x, 0, hive.y) + HIVE_BUBBLE)
	if _level.is_bear_gone() and _level.hints.has(&"whistle"):
		return _guide(&"whistle", _level.map.places[&"log"], LOG_BUBBLE)
	if _level.is_wolf_waiting:
		return _guide(&"wolf", _level.map.places[&"log"], LOG_BUBBLE)
	if leads_to_hive and _level.bear.phase == &"held" and _level.hive.is_there():
		return _guide(&"hive", hive, HIVE_BUBBLE)
	return Bubble.new(&"", position)


func buzz() -> float:
	if _bees.is_empty():
		return 0.0
	var bees := Vector2(_center.x, _center.z)
	return clampf(1.0 - _chick_at().distance_to(bees) / BUZZES_TO, 0.0, 1.0)


## Bublina nad cílem. Když je daleko, aspoň na té straně obrazovky, kde cíl je.
func _guide(icon: StringName, to: Vector2, above: Vector3) -> Bubble:
	var way := to - _chick_at()
	if absf(way.x) <= IN_SIGHT.x and absf(way.y) <= IN_SIGHT.y:
		return Bubble.new(icon, Vector3(to.x, 0, to.y) + above)
	var near := way.clamp(GUIDE_FROM, GUIDE_TO)
	# Vpravo dole jsou tlačítka.
	if near.x > BUTTONS_FROM.x:
		near.y = minf(near.y, BUTTONS_FROM.y)
	var at := _chick_at() + near
	return Bubble.new(icon, Vector3(at.x, GUIDE_UP, at.y))


func _chick_at() -> Vector2:
	return Vector2(chick.position.x, chick.position.z)


func _bee() -> Sprite3D:
	return Picture.carried(self, Picture.texture(BEE), BEE_WIDTH)


## Každá včela krouží jinak rychle a jinak vysoko.
func _fly_around(bee: Sprite3D, i: int) -> void:
	var turn := _seconds * (2.3 + 0.37 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0) + i * 1.9
	var far := 0.7 + 0.13 * (i % 5)
	var up := 0.4 * sin(_seconds * (3.1 + 0.4 * (i % 3)) + i)
	var before := bee.position.x
	bee.position = _center + Vector3(cos(turn) * far, up, sin(turn) * far * 0.6)
	bee.flip_h = bee.position.x < before


## Utrhne se a spadne vedle kuřátka. Z trávy pak vyletí celý roj.
func _fall() -> void:
	var from := _pivot.position
	var at := _level.hive.place + FALLEN_AT
	var to := Vector3(at.x, Picture.LIFT, at.y)
	var fall := func(t: float) -> void:
		_pivot.position = from.lerp(to, t * t)
		_pivot.rotation.z = t * 1.2
	var tween := create_tween()
	tween.tween_method(fall, 0.0, 1.0, Hive.BEES_AFTER)
	tween.tween_callback(_lay_down)
	tween.tween_callback(_swarm_out.bind(to))
	_shed(LEAVES)


func _lay_down() -> void:
	_pivot.visible = false
	var at := _level.hive.place + FALLEN_AT
	Picture.shadow(self, FALLEN_WIDTH * 0.5, at)
	Picture.stand(self, FALLEN, at, FALLEN_WIDTH, 0.08)


func _swarm_out(from: Vector3) -> void:
	_is_out = true
	_center = from
	for i in SWARM:
		_bees.append(_bee())


## Letí za medvědem rovnou nad zemí, i když utíká. Nikoho jiného si nevšimne.
func _hunt(delta: float) -> void:
	var bear := _level.bear.character
	var to := Vector3(bear.position.x, 0, bear.position.y) + ON_BEAR
	_center = _center.move_toward(to, Hive.BEES_SPEED * delta)
	if _level.is_bear_gone():
		for bee in _bees:
			bee.queue_free()
		_bees.clear()


func _shed(count: int) -> void:
	for i in count:
		var from := _pivot.position + Vector3(randf_range(-0.6, 0.6), 0, 0.1)
		var to := Vector3(from.x + randf_range(-0.8, 0.8), 0, _level.hive.place.y - 0.2)
		_throw_leaf(from, to, 0.2, randf_range(0.7, 1.1))
