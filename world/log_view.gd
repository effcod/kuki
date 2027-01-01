class_name LogView
extends Node3D
## Díry v kůře spadlých kmenů a pařezů, ze kterých vykukují žížalky. S každým hrábnutím kousek
## kůry odpadne a díra je větší, vyjedená zůstane prázdná, dokud nová žížalka nedoroste.

const HOLE_COLOR := Color(0.62, 0.5, 0.42)
## O kolik je díra před středem kmene, těsně před jeho obrázkem.
const IN_FRONT := 0.47
## Kde je na obrázku přední strana: kolik metrů stranou a jak vysoko.
const BARK: Dictionary[StringName, Vector2] = {
	&"log": Vector2(-0.25, 0.8),
	&"stump": Vector2(0.0, 0.5),
}
## Šířka díry podle počtu hrábnutí.
const HOLES: Array[float] = [0.5, 0.66, 0.82, 0.9]
const WORM_SIZE := 0.66
## Žížalka je kulatá, bez posunu ke kameře by jí půlka byla za kůrou.
const WORM_COMES_OUT := 0.12
const MOVES := 9.0

var _spots: Array[FoodSpot] = []
var _holes: Array[Sprite3D] = []
var _worms: Array[WormBody] = []
## Jak dlouho ještě která žížalka bude vykukovat.
var _peeks: Array[float] = []


func _init(level: Level) -> void:
	for spot in level.food.spots:
		var at := Vector2.ZERO
		for thing in level.map.obstacles:
			if thing.position == spot.position and BARK.has(thing.kind):
				at = BARK[thing.kind]
		if at == Vector2.ZERO:
			continue
		_spots.append(spot)
		var place := spot.position + Vector2(at.x, IN_FRONT)
		var hole := Picture.stand(self, "scenery/hollow", place, 1.0)
		hole.centered = true
		hole.offset = Vector2.ZERO
		hole.modulate = HOLE_COLOR
		hole.scale = Vector3.ONE * HOLES[0]
		Picture.lift(hole, at.y)
		var worm := WormBody.new(place, WORM_SIZE)
		add_child(worm)
		Picture.lift(worm, at.y - 0.1)
		worm.position += Picture.toward() * WORM_COMES_OUT
		_holes.append(hole)
		_worms.append(worm)
		_peeks.append(0.0)


func refresh(delta: float) -> void:
	for i in _spots.size():
		_peeks[i] = maxf(0.0, _peeks[i] - delta)
		var size := HOLES[mini(_spots[i].digs, HOLES.size() - 1)]
		_holes[i].scale = _holes[i].scale.lerp(Vector3.ONE * size, minf(1.0, delta * MOVES))
		_worms[i].is_rainbow = _spots[i].is_rainbow
		_worms[i].peek_once(1.0 if _spots[i].is_eaten else 1.0 - _peeks[i] / WormBody.PEEK_SECONDS)


func react(event: WorldEvent) -> void:
	for i in _spots.size():
		if event.kind == &"bark_rustled" and _spots[i].position == event.position:
			_peeks[i] = WormBody.PEEK_SECONDS
