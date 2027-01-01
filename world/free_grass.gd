class_name FreeGrass
extends RefCounted
## Kde na mapě smí něco růst: volná tráva, místo kolem úkolů a posekané průchody.
## Nic nesází a náhodu nemá, jen odpovídá. Sází MeadowPlants.

## Kolem čeho roste nízká tráva.
const RINGED: Array[StringName] = [
	&"rock", &"tree", &"mailbox", &"lantern", &"bowl", &"stump", &"nest", &"thorns"
]
## Kolem míst úkolů a věcí, na které hráč kouká, zůstává volno: poloměr v metrech.
const CLEAR := 1.4
## Podle začátku jména místa, třeba burrow_1. Dírou v křoví je vidět i to, co roste za ním.
const CLEAR_MORE: Dictionary[StringName, float] = {
	&"web": 2.7, &"den": 2.0, &"leaves": 2.0, &"thicket": 3.0, &"burrow": 3.0, &"tree": 3.0
}
## Volno kolem místa je posunuté k hráči, protože co roste před věcí, to ji zakrývá.
const CLEAR_IN_FRONT := 0.4

var _map: MapData
## Místa, kde nemá růst nic navíc: x, y a poloměr.
var _clear := PackedVector3Array()
var _ratios: Dictionary[String, float] = {}


func _init(map: MapData) -> void:
	_map = map
	_find_clear_places()


func is_free(place: Vector2, gap: float) -> bool:
	var is_by_ramp := place.distance_to(_map.door) < 1.6
	var is_inside := (place / _map.half_size).length() < 0.97 and not is_by_ramp
	return is_inside and _map.ground_at(place) == MapData.GRASS and not is_near_obstacle(place, gap)


func is_near_obstacle(place: Vector2, gap: float) -> bool:
	if place.distance_to(_map.stone) < _map.stone_radius + gap:
		return true
	for obstacle in _map.obstacles:
		var size := obstacle.radius
		if obstacle.kind == &"dark_spruce":
			# Kytky rostou až ke kmeni, i když se kuřátko zastaví dál, u větví.
			size = minf(size, GateData.TREE_RADIUS)
		if place.distance_to(obstacle.position) < size + gap:
			return true
	for gate in _map.gates:
		for tree in gate.trees:
			if place.distance_to(tree) < GateData.TREE_RADIUS + gap:
				return true
	return false


## Zakrývala by rostlina na tomhle místě něco důležitého?
func is_kept_clear(place: Vector2) -> bool:
	return is_in(_clear, place - Vector2(0, CLEAR_IN_FRONT))


## Trs před stopami na cestě by je zakryl.
func is_on_tracks(place: Vector2) -> bool:
	for thing in _map.scenery:
		var away := (place - thing.position).abs()
		if thing.picture in Picture.LYING and away.x < thing.width * 0.6 and away.y < 0.9:
			return true
	return false


func is_by_soil(place: Vector2, gap: float) -> bool:
	for soil in _map.soils:
		if place.distance_to(Vector2(soil.x, soil.y)) < soil.z + gap:
			return true
	return false


## Průchod, který by rostlina zakryla, jinak null.
## Obrázky stojí, vyšší proto zakryje cestu i z dálky.
func way_hidden_by(picture: String, at: Vector2, width: float) -> GateData:
	for gate in _map.gates:
		var along := (at - gate.place).dot(Meadow.out_of(gate))
		var down := at.y - gate.place.y
		var up := Meadow.WAY_UP + 0.3 * sin(at.x * 2.1)
		if along < Meadow.WAY_START or along > Meadow.WAY_LENGTH or down < -up:
			continue
		var reach := height(picture, width) * Meadow.DEPTH_PER_HEIGHT + _map.path_half_width
		if down < maxf(Meadow.WAY_DOWN, reach):
			return gate
	return null


## Výška obrázku, který je široký width metrů.
## Poměr stran si pamatuje, načítat obrázek pokaždé je pomalé.
func height(picture: String, width: float) -> float:
	if not _ratios.has(picture):
		var size := Picture.texture(picture).get_size()
		_ratios[picture] = size.y / size.x
	return width * _ratios[picture]


static func circle(center: Vector2, radius: float) -> Vector3:
	return Vector3(center.x, center.y, radius)


static func is_in(circles: PackedVector3Array, place: Vector2) -> bool:
	for spot in circles:
		if place.distance_to(Vector2(spot.x, spot.y)) < spot.z:
			return true
	return false


func _find_clear_places() -> void:
	for place in _map.places:
		var radius: float = CLEAR_MORE.get(StringName(place.get_slice("_", 0)), CLEAR)
		_clear.append(circle(_map.places[place], radius))
	for place: Vector2 in [_map.bowl, _map.gift, _map.stone, _map.stump, _map.exit]:
		if place.is_finite():
			_clear.append(circle(place, CLEAR))
	for thing in _map.scenery:
		_clear.append(circle(thing.position, thing.width * 0.5 + 0.3))
	for obstacle in _map.obstacles:
		if obstacle.kind in RINGED:
			_clear.append(circle(obstacle.position, obstacle.radius + 0.6))
		if obstacle is RockData:
			for place: Vector2 in (obstacle as RockData).rolls_to:
				_clear.append(circle(place, obstacle.radius + 0.3))
