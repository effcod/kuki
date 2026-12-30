class_name Hunger
extends RefCounted
## Kdy si postava říká o jídlo. Čím méně má energie, tím je to naléhavější.

## Pod těmito hodnotami energie bliká a nepřestane.
const BLINKS_BELOW := 0.3
const STARVES_BELOW := 0.1
const SHOWN_SECONDS := 5.0
const BLINK_SECONDS := 1.0
const PEEP_EVERY := 2.5
const BLINKING := 2
const STARVING := 3

## Pod touhle energií se připomene poprvé.
var reminds_below: float = 0.5
## 0 = spokojená, 3 = vyčerpaná.
var level: int = 0
var _shown_left: float = 0.0
var _until_peep: float = 0.0


## Vrátí true, když má postava zapískat.
func tick(delta: float, energy: float) -> bool:
	var before := level
	var limits: Array[float] = [reminds_below, BLINKS_BELOW, STARVES_BELOW]
	level = limits.filter(func(limit: float) -> bool: return energy < limit).size()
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
