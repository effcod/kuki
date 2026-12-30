class_name Hearts
extends RefCounted
## Životy postavy. Spánek je nedoplní, vrátí se jen tomu, kdo přijde o všechny (H73, H78).

const START := 3
## Čtvrté srdíčko je za záchranu mámy (H107).
const MOST := 4

## Kolik srdíček se postavě nejvýš vejde.
var most: int = START:
	set(new_value):
		most = clampi(new_value, START, MOST)
		value = mini(value, most)
var value: int = START:
	set(new_value):
		value = clampi(new_value, 0, most)


func lose() -> void:
	value -= 1


func refill() -> void:
	value = most


func is_empty() -> bool:
	return value == 0
