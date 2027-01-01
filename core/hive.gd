class_name Hive
extends RefCounted
## Včelí úl na dubu. Shodit jde jen po medvědovi, který nespí, a až třetím výskokem.

const NEEDED := 3
## Odkud pod něj kuřátko vyskočí. Doskočí přesně pod něj, viz Level.hop_to.
const REACH := 1.5
const HEARD_TO := 14.0
## Že úl spadl, je znát na celé mapě.
const KNOWN_TO := 60.0
## Za jak dlouho po pádu včely vyletí a jak rychle letí.
const BEES_AFTER := 0.5
const BEES_SPEED := 9.0

var place: Vector2
## Kolik výskoků se už povedlo. Vydrží, i když vlk odběhne nebo se vyspí.
var hits: int = 0
var _until_hit: float = INF


func _init(at: Vector2) -> void:
	place = at


func is_there() -> bool:
	return hits < NEEDED


func drop() -> void:
	hits = NEEDED


func is_under(chick: Character) -> bool:
	return is_hit_from(chick.position)


func is_hit_from(at: Vector2) -> bool:
	return is_there() and at.distance_to(place) <= REACH


## Kuřátko pod ním vyskočilo, v půlce skoku do něj strčí hlavou.
func jump_at(chick: Character) -> void:
	_until_hit = chick.leap.seconds_left() / 2.0


func forget_jump() -> void:
	_until_hit = INF


## Vrátí, co se úlu stalo. Za spícím medvědem by včely neletěly, proto se jen zahoupe.
func tick(delta: float, is_bear_up: bool) -> Array[WorldEvent]:
	_until_hit -= delta
	if _until_hit > 0.0:
		return []
	forget_jump()
	if not is_bear_up:
		return [WorldEvent.new(&"hive_swayed", place, HEARD_TO)]
	hits += 1
	if is_there():
		return [WorldEvent.new(&"hive_shaken", place, HEARD_TO)]
	return [WorldEvent.new(&"hive_fell", place, KNOWN_TO)]


## Za jak dlouho jsou včely z úlu na daném místě.
func bees_need(to: Vector2) -> float:
	return BEES_AFTER + place.distance_to(to) / BEES_SPEED
