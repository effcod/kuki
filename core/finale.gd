class_name Finale
extends RefCounted
## Závěr hry: rodina se večer před domečkem vyfotí, kuřátko fotku pověsí doma vedle té staré,
## všichni usnou a ráno se hraje dál. Drží děj, kdo kde stojí a co dělá.
## Obraz podle něj ukazuje world/finale_view.gd. Začne po skutku AFTER, končí skutkem SEEN.

signal happened(event: WorldEvent)
## Obrazovka je tmavá a rodina se právě přenáší k domečku.
signal goes_home

const AFTER := &"mother_free"
const SEEN := &"finale_seen"
const PRIORITY := 90
const FOREVER := 1000.0

## Kroky děje po řadě: jméno, trvání v sekundách a co je na začátku slyšet.
## První jen zatmí obraz tam, kde se rodina potkala. Od druhého se počítá čas ze zadání.
const STEPS: Array[Array] = [
	[&"leave", 1.2, &""],
	[&"evening", 2.4, &"mother_happy"],
	[&"gather", 2.6, &""],
	[&"cuddle", 3.8, &"family_peeped"],
	[&"nosy", 3.2, &"wolf_sniffed"],
	[&"flash", 4.0, &"photo_flashed"],
	[&"carry", 2.8, &""],
	[&"hang", 2.6, &""],
	[&"admire", 4.6, &"photo_seen"],
	[&"face_1", 3.6, &"face_lit_1"],
	[&"face_2", 3.6, &"face_lit_2"],
	[&"face_3", 4.8, &"face_lit_3"],
	[&"snuggle", 3.4, &"family_yawned"],
	[&"asleep", 3.6, &""],
	[&"owl", 5.0, &"owl_hooted"],
	[&"titles", 18.0, &""],
]
## Co kdo od daného kroku dělá: hráčovo kuřátko, druhé kuřátko, máma, vlk. Prázdné znamená, že
## stojí nebo jde. Krok, který tu není, nic nemění.
const ACTS: Dictionary[StringName, Array] = {
	&"evening": [&"enjoy", &"enjoy", &"cluck", &"doze"],
	&"gather": [&"", &"", &"hug", &"doze"],
	&"cuddle": [&"curl", &"curl", &"hug", &"doze"],
	&"nosy": [&"curl", &"curl", &"hug", &"nosy"],
	&"carry": [&"", &"", &"", &"sleep"],
	&"hang": [&"gaze", &"gaze", &"", &"sleep"],
	&"admire": [&"gaze", &"gaze", &"", &"sleep"],
	&"face_1": [&"enjoy", &"gaze", &"", &"sleep"],
	&"face_2": [&"gaze", &"enjoy", &"", &"sleep"],
	&"face_3": [&"gaze", &"gaze", &"cluck", &"sleep"],
	&"snuggle": [&"curl", &"curl", &"hug", &"sleep"],
	&"asleep": [&"doze", &"doze", &"sleep", &"sleep"],
}
## Kde kdo na začátku záběru stojí, posun od místa na mapě: hráčovo kuřátko, druhé, máma.
const SPOTS: Dictionary[StringName, Array] = {
	&"evening": [&"family", Vector2(-1.0, 1.55), Vector2(1.9, 0.9), Vector2.ZERO],
	&"carry": [&"room_door", Vector2(0.0, 0.1), Vector2(0.8, 1.15), Vector2.INF],
	&"snuggle": [&"room_family", Vector2.INF, Vector2.INF, Vector2.ZERO],
}
## Kam kuřátka při chůzi dojdou: hráčovo a druhé. Prázdné místo je pod máminým křídlem.
const WALKS: Dictionary[StringName, Array] = {
	&"gather": [&"", &""],
	&"carry": [&"room_photo_new", &"room_photo_old"],
}
## Kam se kdo dívá: hráčovo kuřátko, druhé, máma, vlk. Bez záznamu tam, kam předtím.
const LOOKS: Dictionary[StringName, Array] = {
	&"evening": [Vector2(1, 0.1), Vector2(-1, 0.1), Vector2(0.15, 1), Vector2(1, 0.25)],
	&"carry": [Vector2(-1, 0), Vector2(-1, 0), Vector2(1, 0.6)],
	&"hang": [Vector2(0.1, -1), Vector2(-0.8, -0.7), Vector2(1, 0.3)],
	&"admire": [Vector2(0.45, 1), Vector2(-0.6, 0.8), Vector2(1, 0.3)],
	&"face_1": [Vector2(0.9, -0.5), Vector2(-0.2, -1), Vector2(1, 0.1)],
}
## Hráčovo kuřátko stojí mámě po levé straně obrazovky, druhé po pravé.
const SIDES: Array[float] = [-1.0, 1.0]
## Kam si kuřátko stoupne pod křídlo, stejně jako MotherBody.CHICK_PLACE.
const UNDER_WING := Vector2(1.1, -0.46)
const WALK := 1.05
const CLOSE := 0.03
## Kdy v kroku hang kuřátko fotku pustí a kdy ji o zeď dvakrát přiklepne.
const LETS_GO := 0.5
const KNOCKS: Array[float] = [1.15, 1.6]
## Jak často ve spánku někdo oddychuje.
const BREATH := 2.6
## Sova zahouká a kuřátko jen otevře oči: odkdy a dokdy v kroku owl.
const LISTENS := Vector2(0.7, 2.7)
## Zatmění mezi záběry: za jak dlouho se krok rozední a jak dlouho před koncem začne tmavnout.
const FADES: Dictionary[StringName, Vector2] = {
	&"leave": Vector2(0.0, 1.0),
	&"evening": Vector2(1.0, 0.0),
	&"flash": Vector2(0.0, 0.5),
	&"carry": Vector2(0.6, 0.0),
	&"face_3": Vector2(0.0, 0.7),
	&"snuggle": Vector2(0.9, 0.0),
	&"titles": Vector2(0.0, 1.2),
}
## Jaká je tma od daného kroku: 0.0 den, 1.0 noc.
const NIGHTFALL: Dictionary[StringName, float] = {
	&"evening": 0.24,
	&"gather": 0.26,
	&"cuddle": 0.3,
	&"nosy": 0.33,
	&"flash": 0.33,
	&"carry": 0.42,
	&"face_1": 0.44,
	&"snuggle": 0.48,
	&"asleep": 0.52,
	&"owl": 0.58,
	&"titles": 0.8
}

## Jak dlouho trvá současný krok.
var passed: float = 0.0

var _chicks: Array[Character]
var _mother: Character
var _wolf: Character
var _map: MapData
var _at: int = -1
var _darkness: float
## Co mělo kuřátko v zobáčku. V záběru by to překáželo, ráno to má zpátky.
var _carried: Array[StringName] = []
var _knocks: int = 0
var _breaths: int = 0


## darkness je tma, ve které přivítání skončilo, map louka s domečkem.
func _init(chicks: Array[Character], mother: Character, wolf: Character, map: MapData) -> void:
	_chicks = chicks
	_mother = mother
	_wolf = wolf
	_map = map
	for chick in _chicks:
		_carried.append(chick.carrying)
	_next()


static func is_due(chick: Character) -> bool:
	return chick.deeds.has(AFTER) and not chick.deeds.has(SEEN)


## Pro prohlížení závěru: kuřátko má za sebou všechno, co se do té doby stalo.
static func prepare(chick: Character) -> void:
	BearLevel.prepare(chick)
	Reunion.give_feather(chick)
	chick.remember(&"saw_forest")
	chick.remember(AFTER)


func step() -> StringName:
	return STEPS[_at][0] if not is_over() else &""


## Jestli děj už došel k danému kroku nebo za něj.
func has_reached(name: StringName) -> bool:
	return _at >= STEPS.find_custom(func(parts: Array) -> bool: return parts[0] == name)


func is_over() -> bool:
	return _at >= STEPS.size()


## Rodina už je u domečku.
func is_at_home() -> bool:
	return _at > 0 and not is_over()


## Rodina je uvnitř domečku.
func is_inside() -> bool:
	return has_reached(&"carry") and not is_over()


## Obraz po cvaknutí spouště ztuhne.
func is_frozen() -> bool:
	return step() == &"flash"


## Máma má obě kuřátka pod křídly.
func is_tucked() -> bool:
	return step() in [&"cuddle", &"nosy", &"flash"] or has_reached(&"snuggle")


## Kolik ze současného kroku uběhlo, od 0.0 do 1.0.
func progress() -> float:
	return clampf(passed / _seconds(), 0.0, 1.0) if not is_over() else 0.0


func darkness() -> float:
	if step() == &"leave":
		return _darkness
	var from: float = NIGHTFALL[&"evening"]
	for i in range(1, _at + 1):
		var name: StringName = STEPS[i][0]
		var dark: float = NIGHTFALL.get(name, from)
		if i == _at:
			return lerpf(from, dark, smoothstep(0.0, 1.0, progress()))
		from = dark
	return 0.0


## Zatmění mezi záběry, 1.0 je tma.
func shade() -> float:
	var fade: Vector2 = FADES.get(step(), Vector2.ZERO)
	var dark := 0.0
	if fade.x > 0.0:
		dark = 1.0 - smoothstep(0.0, fade.x, passed)
	if fade.y > 0.0:
		dark = maxf(dark, smoothstep(_seconds() - fade.y, _seconds(), passed))
	return dark


## Hra se načetla uprostřed. Rodina je rovnou u domečku, odcházet nemusí.
func start_at_home() -> void:
	if step() == &"leave":
		_next()


func skip() -> void:
	_at = STEPS.size()
	for i in _chicks.size():
		_chicks[i].brain.stop()
		_chicks[i].walking = false
		_chicks[i].carrying = _carried[i]


func tick(delta: float) -> void:
	if is_over():
		return
	passed += delta
	for actor: Character in _actors():
		actor.brain.tick(delta)
	_walk(delta)
	match step():
		&"hang":
			if _knocks < KNOCKS.size() and passed >= KNOCKS[_knocks]:
				_knocks += 1
				_tell(&"photo_hung")
		&"asleep":
			_breathe()
		&"owl":
			var listens := passed > LISTENS.x and passed < LISTENS.y
			_act(_chicks[0], &"curl" if listens else &"doze")
			_breathe()
	if passed >= _seconds():
		# Zbytek snímku patří dalšímu kroku, jinak by se časy na pomalém telefonu posouvaly.
		var rest := passed - _seconds()
		_next()
		passed = rest


## Tma, ze které se odchází. Nastaví ji hra, aby se obraz na začátku nezměnil skokem.
func start_from(dark: float) -> void:
	_darkness = dark


func _next() -> void:
	_at += 1
	passed = 0.0
	if is_over():
		skip()
		return
	if step() == &"evening":
		goes_home.emit()
		for chick in _chicks:
			chick.carrying = &""
	_take_spots()
	_look()
	var acts: Array = ACTS.get(step(), [])
	for i in acts.size():
		var act: StringName = acts[i]
		_act(_actors()[i], act)
	if step() == &"carry":
		_chicks[0].carrying = &"photo"
	elif step() == &"admire":
		_chicks[0].carrying = &""
	var sound: StringName = STEPS[_at][2]
	if not sound.is_empty():
		_tell(sound)


func _take_spots() -> void:
	if not SPOTS.has(step()):
		return
	var spots: Array = SPOTS[step()]
	var from := _map.places[spots[0]]
	var mother: Vector2 = spots[3]
	_mother.position = from + mother if mother.is_finite() else _map.places[&"room_mother"]
	_mother.walking = false
	for i in _chicks.size():
		var spot: Vector2 = spots[i + 1]
		_chicks[i].position = from + spot if spot.is_finite() else _under_wing(i)
		if not spot.is_finite():
			_chicks[i].facing = _by_mother(i)


func _look() -> void:
	var looks: Array = LOOKS.get(step(), [])
	for i in looks.size():
		var look: Vector2 = looks[i]
		_actors()[i].facing = look.normalized()


## Kuřátka jdou každé na své místo. Kdo došel, otočí se, kam patří, a počká.
func _walk(delta: float) -> void:
	for i in _chicks.size():
		var chick := _chicks[i]
		chick.walking = false
		if not WALKS.has(step()):
			continue
		var place: StringName = WALKS[step()][i]
		var target := _under_wing(i) if place.is_empty() else _map.places[place]
		if chick.position.distance_to(target) > CLOSE:
			chick.walking = true
			chick.look_at(target)
			var far := chick.data.walk_speed * WALK * delta
			chick.position = chick.position.move_toward(target, far)
		elif place.is_empty():
			chick.position = target
			chick.facing = _by_mother(i)
			_act(chick, &"curl")
		else:
			var look: Vector2 = LOOKS[&"hang"][i]
			chick.facing = look.normalized()


func _breathe() -> void:
	if passed >= _breaths * BREATH + 0.6:
		_breaths += 1
		_tell(&"family_breathed")


func _under_wing(index: int) -> Vector2:
	return _mother.position + UNDER_WING * Vector2(SIDES[index], 1)


## Pod křídlem se kuřátko dívá k hráči a trochu k mámě.
func _by_mother(index: int) -> Vector2:
	return Vector2(-0.5 * SIDES[index], 1).normalized()


func _act(actor: Character, action: StringName) -> void:
	var current := actor.brain.current.kind if actor.brain.current else &""
	if current == action:
		return
	actor.brain.stop()
	if not action.is_empty():
		actor.brain.start(Intent.new(action, PRIORITY, FOREVER))


func _actors() -> Array[Character]:
	return _chicks + ([_mother, _wolf] as Array[Character])


func _seconds() -> float:
	return STEPS[_at][1]


func _tell(kind: StringName) -> void:
	happened.emit(WorldEvent.new(kind, _chicks[0].position))
