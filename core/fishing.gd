class_name Fishing
extends RefCounted
## Chytání ryby. Splávek se občas potopí a hráč musí včas klepnout, celkem třikrát.
## Klepnutí jindy ani zmeškaný záběr nic neberou (H132).

const NEEDED := 3
const CAST_SECONDS := 0.7
const SOONEST := 1.2
const LATEST := 2.8
const MISSES_PER_HELP := 2

## Kde na hladině je splávek.
var spot: Vector2 = Vector2.INF
## cast, waiting nebo biting
var phase: StringName = &"cast"
## Kolikrát už hráč klepnul včas a kolik záběrů zmeškal.
var tugs: int = 0
var misses: int = 0
var _left: float = 0.0
var _random: RandomNumberGenerator
## Kolik vteřin je na klepnutí, viz DifficultyData.
var _windows: Array[float]


func _init(random: RandomNumberGenerator, windows: Array[float]) -> void:
	_random = random
	_windows = windows


func cast(to: Vector2) -> void:
	spot = to
	tugs = 0
	phase = &"cast"
	_left = CAST_SECONDS


func is_biting() -> bool:
	return phase == &"biting"


## Kolik času má hráč na klepnutí, když se splávek potopí.
func window() -> float:
	return _windows[mini(floori(float(misses) / MISSES_PER_HELP), _windows.size() - 1)]


## Vrátí jméno události, prázdné znamená, že se nic nestalo.
func tick(delta: float) -> StringName:
	_left -= delta
	if _left > 0.0:
		return &""
	if phase == &"waiting":
		phase = &"biting"
		_left = window()
		return &"fish_bites"
	var was_biting := is_biting()
	_wait()
	if not was_biting:
		return &""
	misses += 1
	return &"fish_missed"


## Hráč klepnul. Mimo záběr se nestane nic, další záběr přijde, kdy měl.
func tap() -> StringName:
	if not is_biting():
		return &""
	tugs += 1
	_wait()
	return &"fish_caught" if tugs >= NEEDED else &"fish_tugged"


func _wait() -> void:
	phase = &"waiting"
	_left = _random.randf_range(SOONEST, LATEST)
