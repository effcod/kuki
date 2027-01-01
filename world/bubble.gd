class_name Bubble
extends RefCounted
## Bublina nad postavou: co v ní je a kde ve 3D má být. Prázdná ikona znamená, že teď nic nechce.

var icon: StringName
var place: Vector3
## Místo bubliny řada tolika ikon, prvních done je vybarvených. Nula znamená obyčejnou bublinu.
var total: int = 0
var done: int = 0
## Co ten někdo chce od hráče. S přáním se bublina drží u okraje obrazu a šipka ukazuje k němu.
## Kdo hráče nepotřebuje (spí, honí, raduje se), má ho prázdné.
var wish: StringName = &""
## Kde ten, kdo něco chce, stojí. Podle toho se pozná, jestli je na obrazovce vidět.
var stands: Vector3
## Událost ze Sounds.EVENTS, kterou na sebe upozorňuje. Kdo volá už v core/, ten ji tu nemá.
var call_sound: StringName = &""


func _init(what: StringName, at: Vector3) -> void:
	icon = what
	place = at


## Bublina zvířete s úkolem. Co chce, říká jeho přání, ikona nad hlavou může být i radost.
static func of(who: Character, body: Body) -> Bubble:
	var bubble := Bubble.new(who.icon(), body.position + body.above_head())
	return bubble.asks(who.wish, body.position)


func asks(what: StringName, at: Vector3) -> Bubble:
	wish = what
	stands = at
	return self


## Střed toho, komu bublina patří.
func middle() -> Vector3:
	return stands.lerp(place, 0.5)
