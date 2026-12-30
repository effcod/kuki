class_name NestView
extends Node3D
## Travnatý domeček na spaní. Kuřátka v něm leží mezi jeho dvěma díly: celý je pod nimi,
## okraj otvoru se slámou před nimi. Dokud ho myška neukáže, zakrývá ho vysoká tráva.

const WIDTH := 4.5
## Spodní roh domečku je na obrázku blíž ke kameře než místo na spaní.
const CORNER := 0.72
## O kolik je obrázek blíž ke kameře, aby břicho kuřátka slámu neprotínalo.
const IN_FRONT := 0.3
const SINK := 0.02
const SHADE := 2.3
## Co domeček na zemi zabírá, měřeno od místa na spaní. Nic v něm neroste.
const GROUND := Rect2(-2.3, -3.1, 4.6, 3.7)
## O kolik dál do stran a dozadu nerostou kytky a trsy. Kamera vidí domeček i zešikma a rostlina
## vedle něj nebo za ním by se kreslila přes jeho stěnu.
const HEM := Vector2(1.0, 0.5)
const COVER_WIDTH := 2.5
## Řady trsů, které ho zakrývají: jak daleko od místa na spaní, kolik trsů a do jaké šířky.
const COVER: Array[Vector3] = [
	Vector3(-2.6, 4, 1.2), Vector3(-1.9, 5, 1.6), Vector3(-1.2, 5, 1.7), Vector3(-0.6, 4, 1.3)
]

var _house := Node3D.new()
var _cover := Node3D.new()


func build(bed: Vector2) -> void:
	add_child(_house)
	add_child(_cover)
	var corner := bed + Vector2(0, CORNER)
	Picture.shadow(_house, SHADE, bed - Vector2(0, 0.3))
	# Oba díly musí být na stejném místě, jinak by se při pohledu ze strany rozešly.
	var whole := Picture.stand_inside(_house, "scenery/grass_nest", corner, WIDTH, SINK)
	var front := Picture.stand(_house, "scenery/grass_nest_front", corner, WIDTH, SINK)
	for part: Sprite3D in [whole, front]:
		part.position += Picture.toward() * IN_FRONT
	for row in COVER:
		for i in int(row.y):
			var side := lerpf(-row.z, row.z, i / (row.y - 1.0))
			var at := bed + Vector2(side, row.x + 0.12 * (i % 2))
			Picture.stand(_cover, "plants/tall_grass", at, COVER_WIDTH, 0.1)


func refresh(is_shown: bool) -> void:
	_house.visible = is_shown
	_cover.visible = not is_shown


## Je to místo, které domeček na zemi zabírá?
static func covers(bed: Vector2, place: Vector2) -> bool:
	return GROUND.has_point(place - bed)


## Kreslila by se kytka nebo trs z tohoto místa přes domeček?
static func is_beside(bed: Vector2, place: Vector2) -> bool:
	return GROUND.grow_individual(HEM.x, HEM.y, HEM.x, 0.0).has_point(place - bed)
