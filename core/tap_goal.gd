class_name TapGoal
extends RefCounted
## Kam kuřátko po ťuknutí jde a co udělá, až tam dojde. Zem i věci na ní jsou pro TapWalk stejné.

## STAY jen dojde. ACT udělá, co tam nabízí hlavní tlačítko, a když nic, zůstane stát.
## JUMP skočí tam, kam se po příchodu dívá, třeba na leknín.
enum Then { STAY, ACT, JUMP }

var place: Vector2
## Za kým se jde, i když mezitím popojde. Potom place neplatí.
var who: Character
var then := Then.STAY
## Jak blízko k cíli stačí dojít. Nula znamená až na místo, nebo co nejblíž, když se na něj nedá.
var near: float = 0.0
## Na které straně od toho, za kým se jde, se zastaví. Nula znamená kdekoli, jakmile je dost blízko.
var aside: Vector2 = Vector2.ZERO
## K čemu se po příchodu otočí, když je to jinde než cíl.
var faces: Vector2 = Vector2.INF
## Jak se věc jmenuje, viz TapThings. Prázdné znamená zem.
var what: StringName = &""
## Kde je věc na mapě, polovina její šířky, výška a jak vysoko nad zemí začíná, v metrech.
## Co má výšku nula, leží na zemi a je to kruh.
var stands: Vector2 = Vector2.INF
var wide: float = 0.0
var tall: float = 0.0
var lifted: float = 0.0
## Jde s ní odtud něco dělat? Platí až po settle().
var is_useful: bool = false
## Je to postel nebo hnědá půda, na které kuřátko stojí a může ji použít? Zakrývá ji, pohlazení
## proto platí jen pro jeho tělo a zbytek obrázku patří jí.
var is_under_chick: bool = false
## Dostane tenhle cíl a doplní do něj, odkud věc použít.
var finds := Callable()
## Kam na zem prst opravdu mířil, viz settle().
var touched: Vector2 = Vector2.INF


func _init(where: Vector2, what_then: Then = Then.STAY) -> void:
	place = where
	then = what_then


static func follow(whom: Character, what_then: Then = Then.STAY) -> TapGoal:
	var goal := TapGoal.new(whom.position, what_then)
	goal.who = whom
	return goal


## Jde se sem a má to smysl, i když se tam pak nic nezmáčkne.
func goes_to(where: Vector2) -> TapGoal:
	place = where
	is_useful = true
	return self


## Kde cíl právě teď je.
func at() -> Vector2:
	return who.position + aside if who else place


func looks_to() -> Vector2:
	if faces.is_finite():
		return faces
	return who.position if who else place


## Jak vysoko sahá obrázek.
func top() -> float:
	return lifted + tall


## Najde, odkud věc použít. Zkoušet to u všech věcí na mapě by trvalo dlouho, volá se proto až
## u té, která je u prstu. at_ground je místo na zemi pod prstem.
func settle(at_ground: Vector2 = Vector2.INF) -> void:
	if at_ground.is_finite():
		touched = at_ground
	if finds.is_valid():
		finds.call(self)
		finds = Callable()


## Kde je právě teď vidět.
func seen_at() -> Vector2:
	if who:
		return who.position
	return stands if stands.is_finite() else place
