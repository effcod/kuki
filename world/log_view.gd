class_name LogView
extends Node3D
## Žížalky, které vykukují ze spadlých kmenů a pařezů. Kmen je dutý, na pařezu je malá štěrbina.
## Spodek žížalky zakrývá okraj díry, viz front_rim.gdshader. Vyjedená díra zůstane prázdná,
## dokud nová žížalka nedoroste.

## Kde je obrázek kmene a pařezu před středem překážky, totéž má Meadow a mapy.
const LOG_AT := 0.4
const STUMP_AT := 0.42
## O kolik je štěrbina před pařezem.
const IN_FRONT := 0.02
const SLIT_WIDTH := 0.35
## Jak vysoko na pařezu je spodek štěrbiny.
const SLIT_UP := 0.3
## Kde žížalka vylézá: kolik metrů stranou od středu a jak vysoko.
const HOLES: Dictionary[StringName, Vector2] = {
	&"log": Vector2(-1.1, 0.065),
	&"stump": Vector2(0.0, 0.445),
}
const WORM_SIZES: Dictionary[StringName, float] = {&"log": 0.8, &"stump": 0.46}
## Žížalka je kulatá, bez posunu ke kameře by jí půlka byla za kůrou.
const WORM_COMES_OUT := 0.12

var _spots: Array[FoodSpot] = []
var _worms: Array[WormBody] = []
var _sizes: Array[float] = []
## Jak dlouho ještě která žížalka bude vykukovat.
var _peeks: Array[float] = []


func _init(level: Level) -> void:
	for spot in level.food.spots:
		for thing in level.map.obstacles:
			if thing.position == spot.position and HOLES.has(thing.kind):
				_add(spot, thing.kind)


func refresh(delta: float) -> void:
	for i in _spots.size():
		_peeks[i] = maxf(0.0, _peeks[i] - delta)
		_worms[i].is_rainbow = _spots[i].is_rainbow
		_worms[i].peek_once(1.0 if _spots[i].is_eaten else 1.0 - _peeks[i] / WormBody.PEEK_SECONDS)


func react(event: WorldEvent) -> void:
	for i in _spots.size():
		if event.kind == &"bark_rustled" and _spots[i].position == event.position:
			_peeks[i] = WormBody.PEEK_SECONDS


## Odkud z kmene nebo pařezu se středem v at žížalka vylézá a jak je velká (w).
## Nula, když tam žádný není.
func hole_at(at: Vector2) -> Vector4:
	for i in _spots.size():
		if _spots[i].position == at:
			var hole := _worms[i].position
			return Vector4(hole.x, hole.y, hole.z, _sizes[i])
	return Vector4.ZERO


func _add(spot: FoodSpot, kind: StringName) -> void:
	var hole := HOLES[kind]
	var place := spot.position + Vector2(0, LOG_AT)
	if kind == &"log":
		_rim("scenery/log_rim", place, Meadow.WIDE_THINGS[&"log"][1])
	else:
		place = spot.position + Vector2(0, STUMP_AT + IN_FRONT)
		Picture.lift(Picture.stand(self, "scenery/slit", place, SLIT_WIDTH, 0.0), SLIT_UP)
		Picture.lift(_rim("scenery/slit_lip", place, SLIT_WIDTH, 0.0), SLIT_UP)
	var worm := WormBody.new(place + Vector2(hole.x, 0), WORM_SIZES[kind])
	add_child(worm)
	Picture.lift(worm, hole.y)
	worm.position += Picture.toward() * WORM_COMES_OUT
	_spots.append(spot)
	_worms.append(worm)
	_sizes.append(WORM_SIZES[kind])
	_peeks.append(0.0)


func _rim(picture: String, at: Vector2, width: float, sink: float = 0.05) -> Sprite3D:
	var rim := Picture.stand(self, picture, at, width, sink)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://world/front_rim.gdshader")
	paint.set_shader_parameter("picture", rim.texture)
	rim.material_override = paint
	return rim
