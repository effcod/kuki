class_name Hunger
extends RefCounted
## Kdy si postava říká o jídlo. Čím méně má energie, tím je to naléhavější. Hranice jsou v Tuning.

const SHOWN_SECONDS := 5.0
const BLINK_SECONDS := 1.0
## Bez energie jde chodit, jak dlouho hráč chce. Častější pískání by ho trápilo.
const PEEP_EVERY := 10.0
const BLINKING := 2
const STARVING := 3

## 0 = spokojená, 3 = bez energie.
var level: int = 0
var _shown_left: float = 0.0
var _until_peep: float = 0.0


## Vrátí true, když má postava zapískat.
func tick(delta: float, energy: float) -> bool:
	var before := level
	if energy <= 0.0:
		level = STARVING
	elif energy < Tuning.HUNGER_BLINKS_BELOW:
		level = BLINKING
	else:
		level = 1 if energy < Tuning.HUNGRY_BELOW else 0
	_shown_left = maxf(0.0, _shown_left - delta)
	if level > before:
		_shown_left = SHOWN_SECONDS
		_until_peep = 0.0
	elif level < before:
		_shown_left = 0.0
	if level < STARVING:
		return false
	_until_peep -= delta
	if _until_peep > 0.0:
		return false
	_until_peep = PEEP_EVERY
	return true


## Právě si říká o jídlo, i když ikona při blikání zrovna není vidět.
func is_calling() -> bool:
	return level == STARVING or _shown_left > 0.0


func icon() -> StringName:
	if not is_calling():
		return &""
	var passed := SHOWN_SECONDS - _shown_left
	var is_off := level == BLINKING and fmod(passed, BLINK_SECONDS) >= BLINK_SECONDS / 2.0
	return &"" if is_off else &"worm"
