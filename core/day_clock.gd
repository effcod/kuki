class_name DayClock
extends RefCounted
## Herní čas. Den začíná ránem (0.0), pak se stmívá a nakonec je noc. Jak co trvá, je v Tuning.

## Jak dlouhý je den, ve vteřinách. Co má trvat část dne, počítá se z tohohle čísla nebo z time,
## vlastní délku dne nikdo jiný nemá.
const DAY_SECONDS := Tuning.DAY_SECONDS
## Od kdy se stmívá, od kdy je noc a od kdy se v noci rozednívá, jako část dne.
const DUSK := Tuning.DAYLIGHT_SECONDS / DAY_SECONDS
const NIGHT := DUSK + Tuning.DUSK_SECONDS / DAY_SECONDS
const DAWN := 1.0 - Tuning.DAWN_SECONDS / DAY_SECONDS

var day: int = 1
## Část dne od 0.0 (ráno) do 1.0 (další ráno).
var time: float = 0.0
var day_seconds: float


func _init(seconds: float = DAY_SECONDS) -> void:
	day_seconds = seconds


func advance(delta: float) -> void:
	time += delta / day_seconds
	while time >= 1.0:
		time -= 1.0
		day += 1


func start_next_morning() -> void:
	day += 1
	time = 0.0


func is_dusk() -> bool:
	return time >= DUSK


func is_night() -> bool:
	return time >= NIGHT


## Kolik vteřin zbývá do noci. V noci nula.
func seconds_to_night() -> float:
	return maxf(0.0, (NIGHT - time) * day_seconds)


## Jak hluboká je noc: 0.0 ve dne, za šera přibývá a od NIGHT je 1.0. Ráno se zase rozední.
func darkness() -> float:
	return smoothstep(DUSK, NIGHT, time) * (1.0 - smoothstep(DAWN, 1.0, time))
