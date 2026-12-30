class_name Energy
extends RefCounted
## Energie postavy od 0.0 do 1.0.

const FULL := 1.0
const AFTER_NIGHT_OUTSIDE := 0.5
## Ráno po dni bez jídla nebo po druhé a další noci venku. A první ráno, když se kuřátko
## z vajíčka dostalo samo.
const AFTER_BAD_NIGHT := 0.3
const TIRED_BELOW := 0.35
const SLOWEST := 0.5

## Postava snědla duhovou žížalku a až do rána se neunaví.
var is_rainbow: bool = false
var value: float = FULL:
	set(new_value):
		value = clampf(new_value, 0.0, FULL)


func spend(amount: float) -> void:
	if not is_rainbow:
		value -= amount


func gain(amount: float) -> void:
	value += amount


func eat_rainbow() -> void:
	value = FULL
	is_rainbow = true


## nights_outside je počet nocí venku za sebou včetně té poslední, doma nula.
func rest(has_eaten: bool, nights_outside: int) -> void:
	is_rainbow = false
	if not has_eaten or nights_outside > 1:
		value = AFTER_BAD_NIGHT
	else:
		value = AFTER_NIGHT_OUTSIDE if nights_outside == 1 else FULL


## Unavená postava chodí pomaleji, ale nikdy se nezastaví úplně.
func speed_factor() -> float:
	return lerpf(SLOWEST, 1.0, clampf(value / TIRED_BELOW, 0.0, 1.0))
