class_name OldPhoto
extends RefCounted
## Stará fotografie rodiny v domečku. Koho kuřátko našlo, ten na ní svítí, ostatní jsou ve stínu.
## Kdo přibyl, rozsvítí se, až když je kuřátko doma a vidí to. Nic se neukládá, po načtení hry
## se to pozná ze skutků. V závěru hry postavy rozsvěcí děj, viz watch().

const LIT := &"photo_lit"
## Na koho kuřátko čeká a po kterém skutku je ten u něj.
const FOUND: Dictionary[StringName, StringName] = {
	&"friend": Friend.JOINS_AFTER, &"mother": Finale.SEEN
}
## Kdo se rozzáří při které události závěru.
const IN_FINALE: Dictionary[StringName, StringName] = {
	&"face_lit_1": &"hero", &"face_lit_2": &"friend", &"face_lit_3": &"mother"
}
## Odkud od dveří je na fotografii vidět a jak dlouho musí být kuřátko doma, aby se rozsvítila.
const SEEN_FROM := 2.5
## O kolik níž než dveře smí stát. Potom fotografie vyjede nahoru z obrazovky a zakryjí ji srdíčka.
const BELOW_DOOR := 0.3
const WAITS := 1.0
const LIGHTS_IN := 0.9
const LONG_AGO := 1000.0

## Jak moc kdo svítí, od 0.0 do 1.0. Kdo tu není, je ve stínu.
var light: Dictionary[StringName, float] = {&"hero": 1.0}
## Kolik vteřin je to od chvíle, kdy se kdo rozzářil.
var since: Dictionary[StringName, float] = {}
var _map: MapData
var _chick: Character
var _at_home: float = 0.0


func _init(map: MapData, chick: Character) -> void:
	_map = map
	_chick = chick


## Koho kuřátko našlo před uložením hry, ten po načtení rovnou svítí.
func restore(deeds: Array[StringName]) -> void:
	for who in FOUND:
		if deeds.has(FOUND[who]):
			light[who] = 1.0


func tick(delta: float) -> Array[WorldEvent]:
	_at_home = _at_home + delta if _is_seen() else 0.0
	if _at_home < WAITS:
		return []
	for who in FOUND:
		if not light.has(who) and _chick.deeds.has(FOUND[who]):
			# Když jich přibylo víc, další přijde na řadu za chvíli.
			_at_home = 0.0
			_shine(who)
			return [WorldEvent.new(LIT, _chick.position)]
	return []


## Co se rozsvítilo, dosvítí, i když kuřátko mezitím usne nebo běží závěr.
func rest(delta: float) -> void:
	for who in since:
		since[who] = minf(LONG_AGO, since[who] + delta)
		light[who] = minf(1.0, light[who] + delta / LIGHTS_IN)


## Závěr hry postavy na fotografii ukazuje jednu po druhé.
func watch(event: WorldEvent) -> void:
	if IN_FINALE.has(event.kind):
		_shine(IN_FINALE[event.kind])


func _shine(who: StringName) -> void:
	light[who] = light.get(who, 0.0)
	since[who] = 0.0


func _is_seen() -> bool:
	var at := _chick.position
	var is_by_door := at.distance_to(_map.door) <= SEEN_FROM and at.y <= _map.door.y + BELOW_DOOR
	return _map.is_on_home(at) or is_by_door
