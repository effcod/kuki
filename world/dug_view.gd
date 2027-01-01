class_name DugView
extends Node3D
## Hnědá půda, kterou kuřátko vyhrabalo v trávě: co se na ní hýbe. Půdu samotnou kreslí zem
## a rostliny v ní mizí, viz Meadow.holes. Tady se jen počítá, jak velká a rozrytá zrovna
## je, a kuřátko z ní vytahuje žížalku.

## Kolik míst zem nakreslí, stejně je dlouhé pole v ground.gdshader a plants.gdshader.
const MOST := 12
## Jak rychle se půda po hrábnutí otevře a prohloubí, za vteřinu.
const OPENS := 5.0
const DEEPENS := 2.5
## Jaký díl celistvé půdy po každém dalším hrábnutí zbude.
const WHOLE := 0.6
## Žížalka vykoukne, kuřátko ji vytáhne a sní, ve vteřinách od nálezu.
const PEEKS := 0.15
const PULLED := 0.75
const EATEN := 1.05
const WORM_SIZE := 0.8
## Kde před kuřátkem vyleze. Za ním by nebyla vidět. A jak daleko od středu půdy nejvýš.
const BEFORE := Vector2(0.3, 0.3)
const INSIDE := 0.9

## Co je z půdy vidět: x, y, jak je otevřená a jak rozrytá, obojí od 0.0 do 1.0.
var holes := PackedVector4Array()

var _dug: DugGround
var _looks: Dictionary[DugSpot, Vector2] = {}
var _worm := WormBody.new(Vector2.ZERO, WORM_SIZE)
var _worm_from: Vector3
## Kdo ji tahá.
var _eats: ChickBody
## Jak dlouho už kuřátko žížalku tahá. INF znamená, že netahá žádnou.
var _pulls: float = INF


func _init(dug: DugGround) -> void:
	_dug = dug
	add_child(_worm)
	for spot in dug.spots:
		_looks[spot] = _wanted(spot)


func refresh(delta: float) -> void:
	holes.clear()
	var looks: Dictionary[DugSpot, Vector2] = {}
	for spot: DugSpot in _dug.spots.slice(-MOST):
		var look: Vector2 = _looks.get(spot, Vector2.ZERO)
		var wanted := _wanted(spot)
		look.x = move_toward(look.x, wanted.x, delta * OPENS)
		look.y = move_toward(look.y, wanted.y, delta * DEEPENS)
		looks[spot] = look
		holes.append(Vector4(spot.position.x, spot.position.y, look.x, look.y))
	_looks = looks
	_pull(delta)


## Ukáže ve tmě žížalku, ze stejného důvodu jako AdviceView.rehearse(). Všechny na mapě kreslí
## stejný shader, stačí jedna. Schová ji první refresh().
func rehearse(at: Vector3) -> void:
	_worm.position = at
	_worm.peek(1.0)


## Kuřátko chick stojící v at našlo v půdě kolem spot žížalku. Zmizí mu v zobáčku.
func pull_worm(spot: Vector2, at: Vector2, chick: ChickBody, is_rainbow: bool) -> void:
	_eats = chick
	var there := at + BEFORE * Vector2(chick.side, 1.0) - spot
	there = spot + there.limit_length(Tuning.DUG_RADIUS * INSIDE)
	_worm_from = Vector3(there.x, 0, there.y)
	_worm.is_rainbow = is_rainbow
	_pulls = 0.0


func _pull(delta: float) -> void:
	if _pulls >= EATEN:
		_worm.hide()
		return
	_pulls += delta
	if _pulls < PEEKS:
		_worm.peek(_pulls / PEEKS, _pulls)
	else:
		_worm.pull_out(minf(1.0, (_pulls - PEEKS) / (PULLED - PEEKS)), _pulls)
	var eaten := clampf((_pulls - PULLED) / (EATEN - PULLED), 0.0, 1.0)
	_worm.position = _worm_from.lerp(_eats.beak(), eaten)
	_worm.scale = Vector3.ONE * maxf(0.05, 1.0 - eaten)


static func _wanted(spot: DugSpot) -> Vector2:
	return Vector2(1.0 - spot.overgrown, 1.0 - pow(WHOLE, spot.digs - 1))
