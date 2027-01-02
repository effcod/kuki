class_name WaterQuest
extends RefCounted
## Veverka má žízeň a kuřátko jí v zobáčku nanosí vodu do korýtka. Poprvé je to první úkol, potom
## se korýtko za pár dní vyprázdní a veverka si řekne znovu.

const NEEDED := Tuning.WATER_CUPS
const BOWL_REACH := 1.1
const SHORE_REACH := 0.45
## Tolik vody v korýtku zbývá, když už by měla být pryč, ale veverka si o další zatím neřekne.
const LAST_SIP := 0.4

## Kolik vody už v korýtku je. Poslední zobáček ho naplní.
var cups: int = 0:
	set(value):
		cups = clampi(value, 0, NEEDED)
		if cups == NEEDED:
			_fill()
## První voda je hotová a příběh šel dál. Zůstane to tak, i když je korýtko zase prázdné nebo se
## počet v ladění později zvýší.
var solved: bool = false
## Kolikátý je den.
var day: int = 1
## Den, kdy se korýtko naplnilo, a den, kdy bude mít veverka zase žízeň. Nula znamená, že plné není.
var poured_on: int = 0
var thirsty_on: int = 0
var _map: MapData
var _random := RandomNumberGenerator.new()


func _init(map: MapData) -> void:
	_map = map
	_random.randomize()


## Co může kuřátko na tomhle místě s vodou udělat: nabrat, nalít, nebo nic.
func offer(at: Vector2, radius: float, carrying: bool) -> StringName:
	if is_full():
		return &""
	if carrying:
		return &"pour" if at.distance_to(_map.bowl) <= BOWL_REACH else &""
	return &"drink" if _map.water_distance(at) <= radius + SHORE_REACH else &""


func pour() -> void:
	cups += 1


## Ráno, kdy má veverka zase žízeň, je korýtko prázdné. Když ještě chce něco do příběhu, počká se.
func dry_out(may_ask: bool) -> void:
	if is_full() and may_ask and day >= thirsty_on:
		cups = 0
		poured_on = 0
		thirsty_on = 0


func is_full() -> bool:
	return thirsty_on > 0


## Kolik je v korýtku vody, 0.0 až 1.0. Od nalití jí každé ráno ubude.
func level() -> float:
	if not is_full():
		return float(cups) / NEEDED
	var days := maxi(1, thirsty_on - poured_on)
	return lerpf(LAST_SIP, 1.0, clampf(float(thirsty_on - day) / days, 0.0, 1.0))


## Za kolik dní po nalití má veverka zase žízeň, vybrané podle náhodného čísla.
static func days_to_thirst(number: int) -> int:
	var days := Tuning.THIRSTY_AFTER_DAYS
	return days.x + number % (maxi(0, days.y - days.x) + 1)


func _fill() -> void:
	solved = true
	if not is_full():
		poured_on = day
		thirsty_on = day + days_to_thirst(_random.randi())
