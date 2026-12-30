class_name Bubble
extends RefCounted
## Bublina nad postavou: co v ní je a kde ve 3D má být. Prázdná ikona znamená, že teď nic nechce.

var icon: StringName
var place: Vector3
## Místo bubliny řada tolika ikon, prvních done je vybarvených. Nula znamená obyčejnou bublinu.
var total: int = 0
var done: int = 0


func _init(what: StringName, at: Vector3) -> void:
	icon = what
	place = at
