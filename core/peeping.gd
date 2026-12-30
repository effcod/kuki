class_name Peeping
extends RefCounted
## Kuřátko pípne a kdo je blízko, jeden po druhém odpoví. Nic jiného se tím ve hře nezmění.
## Kdo a jak odpovídá, říká Level.replies.

const HEARD_TO := 8.0
## Jak daleko je slyšet odpověď, i kdyby kuřátko mezitím popošlo.
const LOUD := 14.0
## Jak rychle po sobě jde pípat.
const EVERY := 0.5
const ANSWERS_AFTER := 0.6
const NEXT_AFTER := 0.5
## Po posledním, kdo odpověděl, mají všichni chvíli pokoj, i když kuřátko pípá dál.
const RESTS := 3.0

var _until_peep: float = 0.0
var _until_answer: float = 0.0
var _rests: float = 0.0
## Kdo ještě odpoví, jako jména událostí.
var _waiting: Array[StringName] = []


func can_start() -> bool:
	return _until_peep <= 0.0


## Kuřátko píplo na místě at. replies jsou odpovědi všech, kdo by teď mohli.
func start(at: Vector2, replies: Array[WorldEvent]) -> void:
	_until_peep = EVERY
	if _rests > 0.0:
		return
	var near := replies.filter(
		func(reply: WorldEvent) -> bool: return at.distance_to(reply.position) <= HEARD_TO
	)
	near.sort_custom(
		func(a: WorldEvent, b: WorldEvent) -> bool:
			return at.distance_to(a.position) < at.distance_to(b.position)
	)
	for reply: WorldEvent in near:
		_waiting.append(reply.kind)
	if not _waiting.is_empty():
		_until_answer = ANSWERS_AFTER
		_rests = ANSWERS_AFTER + NEXT_AFTER * _waiting.size() + RESTS


func is_waiting() -> bool:
	return not _waiting.is_empty()


## Vrátí odpověď toho, kdo je na řadě. Kdo mezitím nemůže, ten mlčí.
func tick(delta: float, replies: Array[WorldEvent]) -> Array[WorldEvent]:
	_until_peep = maxf(0.0, _until_peep - delta)
	_rests = maxf(0.0, _rests - delta)
	if not is_waiting():
		return []
	_until_answer -= delta
	if _until_answer > 0.0:
		return []
	_until_answer = NEXT_AFTER
	var kind: StringName = _waiting.pop_front()
	return replies.filter(func(reply: WorldEvent) -> bool: return reply.kind == kind)


func hush() -> void:
	_waiting.clear()
