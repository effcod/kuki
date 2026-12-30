class_name RockData
extends ObstacleData
## Kámen, který jde odvalit. Pod ním může být duhová žížalka.

## Kam se smí skutálet. Na všech těch místech nechá volnou cestu, vodu, hlínu i ostatní věci,
## ať už se předtím odvalil kterýkoli jiný kámen. Hlídá to tests/rainbow_worm_test.gd
## a tests/scattered_rocks_test.gd.
@export var rolls_to: PackedVector2Array
## Kde pod ním žížalka je. Trochu stranou, aby ji nezakrylo kuřátko, které ho odvalilo.
@export var worm: Vector2


## Vejdou se na mapu oba kameny, ať se odvalí kamkoli, a projde se mezi nimi?
func leaves_room_for(other: RockData, room: float) -> bool:
	for mine in _lies_at():
		for theirs in other._lies_at():
			if mine.distance_to(theirs) < radius + other.radius + room:
				return false
	return true


func _lies_at() -> PackedVector2Array:
	var places := rolls_to.duplicate()
	places.append(position)
	return places
