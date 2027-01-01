class_name BeetleChase
extends RefCounted
## Jedna honička s broučkem: jak dlouho trvá, kdy uskočí, kdy vyrazí a kdy je unavený.
## Kudy poběží, ví Beetle. Čísla druhů jsou v Tuning.

## Jak blízko musí kuřátko být, aby před ním uskočil. Je to dřív, než ho jde chytit tlačítkem
## (Beetle.CATCH_WITHIN).
const TOO_CLOSE := 1.7
## Kdo při sprintu vběhl do kouta a má kuřátko takhle blízko, uskočí znovu.
const CORNERED := 1.2
## Jak dlouho skok do strany trvá a jak rychlý je proti běžícímu kuřátku.
const JUMPS_FOR := 0.3
const JUMP_SPEED := 2.0
## Kdo uskočit nestihl, zkusí to znovu až za tolik vteřin. Kuřátko ho mezitím obvykle má.
const MISSES_FOR := 1.5
## Zalézt smí až tolik vteřin potom, co ho kuřátko mělo na dosah tlačítka. Zmizel by pod prstem.
const GRACE := 0.6

## Kolik vteřin se honí. Když má brouček klid, zase to ubývá.
var lasts: float = 0.0
var _kind: StringName
var _random: RandomNumberGenerator
var _jump: float = 0.0
var _sprint: float = 0.0
var _tired: float = 0.0
## Kolikrát už uskočil. Honička ho unavuje.
var _jumps: int = 0
var _missed: float = 0.0
var _since_reach: float = INF


func _init(kind: StringName, random: RandomNumberGenerator) -> void:
	_kind = kind
	_random = random


## Vrátí true ve chvíli, kdy brouček uskočí.
func tick(delta: float, is_scared: bool, gap: float) -> bool:
	lasts = lasts + delta if is_scared else maxf(0.0, lasts - delta)
	_since_reach = 0.0 if gap <= Beetle.CATCH_WITHIN else _since_reach + delta
	if _jump > 0.0:
		_jump -= delta
	elif _sprint > 0.0:
		_sprint -= delta
		if _sprint <= 0.0:
			var tires := Tuning.BEETLE_TIRED_FOR
			_tired = _random.randf_range(tires.x, tires.y) + Tuning.BEETLE_TIRES_BY * _jumps
		elif gap <= CORNERED:
			_jump = JUMPS_FOR
			return true
	elif _tired > 0.0:
		_tired -= delta
	elif _missed > 0.0:
		_missed -= delta
	elif is_scared and gap <= TOO_CLOSE and Tuning.BEETLE_JUMPS[_kind] > 0.0:
		return _try_to_jump()
	return false


func _try_to_jump() -> bool:
	if _random.randf() >= Tuning.BEETLE_JUMPS[_kind] - Tuning.BEETLE_JUMPS_LESS[_kind] * _jumps:
		_missed = MISSES_FOR
		return false
	_jumps += 1
	_jump = JUMPS_FOR
	_sprint = Tuning.BEETLE_SPRINTS_FOR[_kind]
	return true


func is_jumping() -> bool:
	return _jump > 0.0


func is_sprinting() -> bool:
	return _jump <= 0.0 and _sprint > 0.0


## Jak vysoko je ve skoku, od 0.0 do 1.0.
func height() -> float:
	return sin(PI * clampf(_jump / JUMPS_FOR, 0.0, 1.0))


## Jak rychle teď běží. 1.0 je rychlost běžícího kuřátka.
func speed() -> float:
	if is_jumping():
		return JUMP_SPEED
	if _sprint > 0.0:
		return Tuning.BEETLE_SPRINT_SPEED
	return Tuning.BEETLE_TIRED_SPEED if _tired > 0.0 else Tuning.BEETLE_SPEED[_kind]


func wants_to_hide() -> bool:
	var most := Tuning.BEETLE_HIDES_AFTER[_kind]
	return most > 0.0 and lasts >= most


func may_hide() -> bool:
	return wants_to_hide() and _since_reach >= GRACE
