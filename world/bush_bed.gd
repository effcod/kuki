class_name BushBed
extends RefCounted
## Spaní a krčení v díře v křoví: kdo v něm leží, kouká z něj i ráno, dokud ho hráč nepošle dál.
## Kdy a kde se v křoví spí, rozhoduje core/, tady je k tomu obraz.

## Druhé kuřátko si vleze dovnitř, když je hráčovu takhle blízko.
const FRIEND_NEAR := 5.0
## Při čem se dá zůstat schovaný, i zapískat jde z díry. Co jiného hráč začne, to musí být
## vidět venku.
const QUIET: Array[StringName] = [&"enjoy", &"startle", &"call"]

## Kuřátko v křoví spí, nebo se tam vyspalo a hráč ho ještě neposlal dál.
var is_used: bool = false


## sleeps_here říká, že postel kuřátka je v křoví, is_disturbed, že v něm teď ráno zůstat nemůže.
func watch(who: Character, sleeps_here: bool, is_disturbed: bool) -> void:
	if sleeps_here and who.action() == &"sleep":
		is_used = true
	elif is_used:
		is_used = not (is_disturbed or who.walking) and is_calm(who)


## Neskáče, nepláče a nedělá nic, co by mělo být vidět venku.
static func is_calm(who: Character) -> bool:
	var is_busy := who.brain.is_holding() and not QUIET.has(who.action())
	return not (who.leap.is_airborne() or who.is_crying() or is_busy)


## Posune obě kuřátka do díry, nebo z ní. inside je místo v díře pro hráčovo a pro druhé.
static func move_both(
	chick: ChickBody, friend: ChickBody, bush: Thicket, inside: Array[Vector3], delta: float
) -> void:
	_move(chick, bush, inside[0], bush != null, delta)
	if friend and friend.who:
		var gap := friend.who.position.distance_to(chick.who.position)
		var hides := bush != null and friend.visible and gap <= FRIEND_NEAR
		_move(friend, bush, inside[1], hides, delta)


## Tělo kuřátka přežije změnu mapy, schované na ní zůstat nesmí.
static func let_out(bodies: Array[ChickBody]) -> void:
	for body in bodies:
		if body:
			body.hiding = null


static func _move(
	body: ChickBody, bush: Thicket, inside: Vector3, hides: bool, delta: float
) -> void:
	var at := body.who.position
	if body.hiding == null:
		if not hides:
			return
		body.hiding = Hiding.new(at, bush, inside)
	body.hiding.is_wanted = hides
	body.hiding.inside_action = &"doze" if body.who.action() == &"sleep" else &"peek"
	if not body.hiding.move(at, delta):
		body.hiding = null
