class_name Passage
extends RefCounted
## Přechod na jinou mapu: starý obraz se zatmí, ve tmě se kus po kuse postaví nový a rozední se.
## Mezi kusy stavby se kreslí, stopy ve tmě se proto hýbou. Čas mu dává hlavní scéna.

## Zatmění a rozednění dohromady. Kdo začíná ve tmě, má všechno na rozednění.
const SECONDS := 0.7
const DARKENS := 0.15
## Od kdy je tma dlouhá, takže se v ní ukážou stopy, a za jak dlouho se vynoří.
const SLOW := 0.5
const STEPS_APPEAR := 0.2
## Jak dlouho se smí v jednom snímku stavět. Dokud nejsou stopy, nemá se co zaseknout a časté
## kreslení by stavbu jen zdrželo. Potom zbývá čas na třicet snímků za vteřinu.
const BUDGET_USEC := 100000
const BUDGET_WITH_STEPS_USEC := 16000

## Testy, které přechod nezkoušejí, mají mapu hned, bez zatmívání a čekání.
static var is_instant: bool = false
## Skutečný čas v mikrovteřinách, testy si podstrčí vlastní. Herní na čekání nestačí: z dlouhého
## snímku předá Godot do _process() jen kousek.
static var clock: Callable = Time.get_ticks_usec

## 1.0 je tma. Hra se otevírá do tmy. Zatmít jde i bez stavby, třeba po závěru. Čekání z minulé
## stavby se tím vynuluje, takže se neukážou její stopy a rozednění má celý čas.
var shade: float = 1.0:
	set(value):
		if value > shade and not is_building():
			_waited = 0.0
			_lightens = SECONDS
		shade = value
## Hráč ještě nic nevidí. Co v téhle chvíli zmáčkne, neplatí.
var is_dark: bool = false
var _parts: Array[Callable] = []
## Kolik skutečných vteřin už je tma, a kdy se to měřilo naposledy.
var _waited: float = 0.0
var _measured_at: int = 0
var _lightens: float = SECONDS


## Kus stavby, který vrátí false, ještě nemá hotovo a v dalším snímku se zavolá znovu.
## Nový přechod nahradí ten rozdělaný.
func begin(parts: Array[Callable]) -> void:
	_parts = parts
	_waited = 0.0
	_measure()
	_lightens = SECONDS - DARKENS * (1.0 - shade)
	is_dark = true
	if is_instant:
		while is_building():
			_build()
			OS.delay_msec(1)
		shade = 1.0
		_lightens = SECONDS
		is_dark = false


## Kus stavby takhle přidá další, půjdou hned po něm.
func insert(parts: Array[Callable]) -> void:
	for i in parts.size():
		_parts.insert(1 + i, parts[i])


func is_building() -> bool:
	return not _parts.is_empty()


## Staví se, až když je tma vidět, tedy nejdřív snímek po tom, co se zatmělo.
func tick(delta: float) -> void:
	var passed := _measure()
	if not is_building():
		is_dark = false
		shade = move_toward(shade, 0.0, minf(delta, Main.LONGEST_FRAME) / _lightens)
	elif shade < 1.0:
		shade = move_toward(shade, 1.0, delta / DARKENS)
	else:
		_waited += passed
		_build()


## Hráč se vrátil z jiné aplikace. Čas, který tam byl, se do čekání nepočítá.
func come_back() -> void:
	_measure()


## Kolik skutečných vteřin uběhlo od minulého měření.
func _measure() -> float:
	var now: int = clock.call()
	var passed := (now - _measured_at) / 1000000.0
	_measured_at = now
	return passed


## Jak moc jsou vidět stopy. Při rychlém přechodu vůbec a při rozednění už ne, ležely by přes
## kuřátko.
func steps() -> float:
	return clampf((_waited - SLOW) / STEPS_APPEAR, 0.0, 1.0) if shade >= 1.0 else 0.0


func _build() -> void:
	var budget := BUDGET_USEC if _waited <= SLOW else BUDGET_WITH_STEPS_USEC
	var until := Time.get_ticks_usec() + budget
	while is_building() and Time.get_ticks_usec() < until:
		var result: Variant = _parts[0].call()
		if result is bool and not result:
			return
		_parts.pop_front()
