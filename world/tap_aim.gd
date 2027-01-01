class_name TapAim
extends RefCounted
## Co bylo pod prstem ve chvíli, kdy ho hráč položil. Než ho zvedne, kamera s kuřátkem popojede.

## Místo na obrazovce.
var at: Vector2
var is_chick: bool = false
## Kam se má jít, null, když nikam: je tam tlačítko, ukazatel nebo nebe.
var goal: TapGoal
## Odkud se kamera dívala při prvním z ťuknutí na tenhle cíl.
var view: Transform3D


func _init(where: Vector2) -> void:
	at = where
