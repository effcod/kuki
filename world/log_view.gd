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
const WORM_WIDTH := 1.15
const MOVES := 9.0

var _spots: Array[FoodSpot] = []
var _holes: Array[Sprite3D] = []
var _worms: Array[Sprite3D] = []
## Jak dlouho ještě která žížalka bude vykukovat.
var _peeks: Array[float] = []


func _init(level: Level) -> void:
	_spots = level.food.spots.filter(func(spot: FoodSpot) -> bool: return spot.is_log)
	for spot in _spots:
		var at := Vector2.ZERO
		for thing in level.map.obstacles:
			if thing.position == spot.position:
				at = BARK[thing.kind]
		var place := spot.position + Vector2(at.x, IN_FRONT)
		var hole := Picture.stand(self, "scenery/hollow", place, 1.0)
		hole.centered = true
		hole.offset = Vector2.ZERO
		hole.modulate = HOLE_COLOR
		hole.scale = Vector3.ONE * HOLES[0]
		Picture.lift(hole, at.y)
		var worm := FoodView.worm(self, place + Vector2(0, 0.03), WORM_WIDTH)
		# Spodní okraj výřezu s kousky hlíny by v díře byl vidět jako čárka.
		worm.region_rect.size.y *= 0.9
		Picture.lift(worm, at.y - 0.1)
		_holes.append(hole)
		_worms.append(worm)
		_peeks.append(0.0)


func refresh(delta: float) -> void:
	for i in _spots.size():
		_peeks[i] = maxf(0.0, _peeks[i] - delta)
		var size := HOLES[mini(_spots[i].digs, HOLES.size() - 1)]
		_holes[i].scale = _holes[i].scale.lerp(Vector3.ONE * size, minf(1.0, delta * MOVES))
		FoodView.peek(_worms[i], _spots[i], 1.0 - _peeks[i] / FoodView.WIGGLE_SECONDS)


func react(event: WorldEvent) -> void:
	for i in _spots.size():
		if event.kind == &"tuft_wiggled" and _spots[i].position == event.position:
			_peeks[i] = FoodView.WIGGLE_SECONDS
