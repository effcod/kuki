class_name RockData
extends ObstacleData
## Kámen, který jde odvalit. Pod ním může být duhová žížalka.

## Kam se smí skutálet. Na všech těch místech nechá volnou cestu, vodu, hlínu i ostatní věci,
## ať už se předtím odvalil kterýkoli jiný kámen. Hlídá to tests/rainbow_worm_test.gd.
@export var rolls_to: PackedVector2Array
## Kde pod ním žížalka je. Trochu stranou, aby ji nezakrylo kuřátko, které ho odvalilo.
@export var worm: Vector2
