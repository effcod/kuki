class_name ReunionView
extends Node3D
## Přivítání s mámou: její tělo, záběry kamery a srdíčko navíc. Kdo co dělá, určuje Reunion.

## Záběry od daného kroku: místo uprostřed a díl běžné vzdálenosti kamery.
const SHOTS: Dictionary[StringName, Vector4] = {
	&"gather": Vector4(11.9, 0.6, -2.9, 0.9),
	&"hush": Vector4(13.3, 1.0, -4.2, 0.68),
	&"peek": Vector4(13.2, 1.2, -4.9, 0.5),
	&"spot": Vector4(13.4, 1.0, -3.7, 0.66),
	&"run": Vector4(13.4, 1.0, -3.2, 0.62),
	&"hug": Vector4(13.2, 1.1, -2.5, 0.49),
	&"heart": Vector4(13.2, 1.25, -2.5, 0.54),
}
## Dokud jsou kuřátka od klády dál, drží se kamera jich.
const FILMS_FROM := 8.0
## Kdy se v tichu ze tmy za kmenem vynoří kousek tváře, za jak dlouho a odkud.
const COMES_AT := 1.3
const COMES_FOR := 0.9
const COMES_FROM := -0.12
## O kolik v dutině dřepí níž, aby jí spodek zakryl trávník, a za jak dlouho z ní vyběhne.
const SITS_LOW := -0.25
const STANDS_IN := 0.35
## Odkud vyletí srdíčko, posun od mámy.
const GIFT_AT := Vector3(0, 2.3, 0.4)
## Kde na druhém kuřátku jeho srdíčko skončí, posun od jeho nohou.
const FRIEND_GIFT_AT := Vector3(0, 1.0, 0.3)
## Máma v lese zůstane, než se po přivítání zatmí. Tmu dělá krok leave ve Finale.
const LEAVES_AFTER := 1.3
## Objetí za šera nebo v noci má barvu teplého západu slunce, viz Daylight.SUNSET.
const WARM_DUSK := 0.35

var _reunion: Reunion
var _mother: MotherBody
var _since_over: float = 0.0
## Kolik vteřin už je máma ze stromu venku. Podle toho přijde a zase odezní zlaté světlo.
var _since_run: float = 0.0


func _init(reunion: Reunion, is_mother_free: bool) -> void:
	_reunion = reunion
	_since_run = INF if is_mother_free or reunion.has_reached(&"hug") else 0.0
	# Kdo na mapu přijde po přivítání, mámu tu podruhé nenajde.
	_since_over = LEAVES_AFTER if reunion.is_over() else 0.0


## Přivítání je vidět, i chvilku po tom, co skončí.
func is_on() -> bool:
	return _reunion.is_on() or (_reunion.is_over() and _since_over < LEAVES_AFTER)


func refresh(delta: float) -> void:
	if _reunion.has_reached(&"run"):
		_since_run += delta
	if _reunion.is_over():
		_since_over += delta
	if not is_on() or not _is_mother_out():
		_hide_mother()
		return
	var mother := _reunion.mother
	var place := Vector3(mother.position.x, 0, mother.position.y)
	var comes := 1.0
	if _reunion.step() == &"hush":
		comes = smoothstep(0.0, COMES_FOR, _reunion.passed - COMES_AT)
		place.x += COMES_FROM * (1.0 - comes)
	if _mother == null:
		_mother = MotherBody.new()
		add_child(_mother)
	_mother.tucks_left = _reunion.is_tucked()
	_mother.tucks_right = _reunion.is_tucked()
	var loved := _reunion.loved()
	_mother.looks_to = signf(loved.position.x - mother.position.x) if loved else 0.0
	place.y = SITS_LOW
	if _reunion.has_reached(&"run"):
		var ran := _reunion.passed if _reunion.step() == &"run" else INF
		place.y *= 1.0 - smoothstep(0.0, STANDS_IN, ran)
	_mother.dark = 1.0 - comes
	_mother.refresh(mother, delta, place)


## Kam se dívá kamera. S nulou na konci sleduje kuřátko jako jindy.
func shot(chick: Vector2) -> Vector4:
	if not is_on():
		return Vector4.ZERO
	var from: Vector4 = SHOTS[&"gather"]
	if _reunion.step() == &"gather" and chick.distance_to(Vector2(from.x, from.z)) > FILMS_FROM:
		return Vector4.ZERO
	var found := from
	for step in SHOTS:
		if _reunion.has_reached(step):
			found = SHOTS[step]
	return found


## Srdíčko navíc: místo, odkud letí, a kolik cesty má za sebou.
func gift() -> Vector4:
	var from := Vector3(_reunion.mother.position.x, 0, _reunion.mother.position.y) + GIFT_AT
	return Vector4(from.x, from.y, from.z, _reunion.gift())


## Srdíčko pro druhé kuřátko: místo, kam letí, a kolik cesty má za sebou.
func friend_gift() -> Vector4:
	if _reunion.friend_gift() <= 0.0:
		return Vector4.ZERO
	var at := _reunion.loved().position
	var to := Vector3(at.x, 0, at.y) + FRIEND_GIFT_AT
	return Vector4(to.x, to.y, to.z, _reunion.friend_gift())


## Zlaté světlo nastoupí, chvíli drží a odezní.
func sunny() -> float:
	var fades_at := Tuning.GOLDEN_LIGHT_RISES + Tuning.GOLDEN_LIGHT_HOLDS
	var rises := smoothstep(0.0, Tuning.GOLDEN_LIGHT_RISES, _since_run)
	return rises - smoothstep(fades_at, fades_at + Tuning.GOLDEN_LIGHT_FADES, _since_run)


func dusk(darkness: float) -> float:
	return lerpf(darkness, minf(darkness, WARM_DUSK), sunny())


## Než máma vykoukne, je ticho. Hudba začne, až když vyběhne.
func mood() -> StringName:
	if _reunion.has_reached(&"run"):
		return &"finale"
	return &"" if _reunion.has_reached(&"drop") else &"calm"


func _is_mother_out() -> bool:
	return (
		_reunion.has_reached(&"hush") and (_reunion.step() != &"hush" or _reunion.passed > COMES_AT)
	)


func _hide_mother() -> void:
	if _mother:
		_mother.queue_free()
		_mother = null
