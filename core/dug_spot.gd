class_name DugSpot
extends RefCounted
## Kulaté místo s hnědou půdou, které kuřátko vyhrabalo v zelené trávě. Samo zase zaroste.

## Jak dlouho trvá, než tráva půdu zavře.
const OVERGROWS_IN := 4.0

## Střed půdy na mapě, poloměr je Tuning.DUG_RADIUS.
var position: Vector2
## Kolikrát tu kuřátko hráblo, od jedné.
var digs: int = 1
## Žížalka je venku, místo už nic nenabízí a brzy začne zarůstat.
var is_empty: bool = false
## Jak moc už je zarostlé: 0.0 čerstvá půda, 1.0 samá tráva.
var overgrown: float = 0.0
var _until_overgrowing: float = Tuning.DUG_OVERGROWS_AFTER


func _init(at: Vector2) -> void:
	position = at


## Další hrábnutí. I půda, která už zarůstala, je zase čerstvá.
func dig(has_worm: bool) -> void:
	digs += 1
	is_empty = has_worm
	overgrown = 0.0
	_until_overgrowing = (
		Tuning.DUG_OVERGROWS_AFTER_WORM if has_worm else Tuning.DUG_OVERGROWS_AFTER
	)


## Od téhle chvíle zarůstá.
func overgrow() -> void:
	_until_overgrowing = minf(_until_overgrowing, 0.0)


func is_overgrowing() -> bool:
	return _until_overgrowing <= 0.0


func tick(delta: float) -> void:
	_until_overgrowing -= delta
	overgrown = clampf(-_until_overgrowing / OVERGROWS_IN, 0.0, 1.0)
