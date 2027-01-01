class_name BeetleBody
extends ModelBody
## 3D brouček. Model a kostru vyrábí tools/build_small_animals.sh, běh se počítá tady a mají ho
## všechny druhy stejný, liší se jen modelem.

## Je nízký, kamera mu na záda vidí i tak. Zakloněný víc by vypadal, že stojí na zadku.
const LEAN := -0.21
const SHADOW := 0.24
## Kolik metrů uběhne za jeden krok a kolik kroků za vteřinu nejvýš udělá. Rychleji by nohy kmitaly.
const STRIDE := 0.42
const MOST_STEPS := 6.5
## Díl kroku, po který noha stojí. Ve zbytku se zvedne a přenese dopředu.
const STANDS := 0.55
## O kolik radiánů se noha v kyčli otočí dopředu a dozadu a jak vysoko se zvedne.
const SWING := 0.3
const LIFTS := 0.34
## Přední a zadní noha jednoho boku jdou s prostřední druhého, brouček tak pořád stojí na třech.
const LEGS: Dictionary[StringName, float] = {
	&"leg1_l": 0.0, &"leg2_r": 0.0, &"leg3_l": 0.0, &"leg1_r": 0.5, &"leg2_l": 0.5, &"leg3_r": 0.5
}
## Delší posun za snímek není běh, brouček se objevil jinde.
const TELEPORT := 1.0

var _was := Vector3.INF
var _phase: float = 0.0
## Jak moc běží, od 0.0 do 1.0.
var _going: float = 0.0


## Postaví broučka podle druhu z Tuning, model je v assets/animals/.
func build(kind: StringName) -> void:
	_load_model("animals/beetle_%s_model" % kind, Tuning.BEETLE_SCALE)
	_tilted.rotation.x = LEAN
	_tilted.position.y = Picture.LIFT
	Picture.shadow(_shadow, SHADOW)


func above_head() -> Vector3:
	return Picture.along() * 0.9


func _animate(blend: float) -> void:
	var moved := (position - _was) * Vector3(1, 0, 1)
	var has_jumped := not _was.is_finite() or moved.length() > TELEPORT
	_was = position
	if has_jumped:
		moved = Vector3.ZERO
	var is_going := moved.length() > 0.1 * _delta
	_going = move_toward(_going, 1.0 if is_going else 0.0, _delta * 8.0)
	_phase = fposmod(_phase + minf(moved.length() / STRIDE, MOST_STEPS * _delta), 1.0)
	_turn_to(atan2(_facing.x, _facing.y), 1.0 if has_jumped else blend)
	_blink(fmod(_since, 2.7) > 2.58)
	_run()


func _run() -> void:
	var turn := _phase * TAU
	var breath := (1.0 - _going) * sin(_since * 3.0)
	_model.rotation = Vector3(0, _yaw + 0.05 * sin(turn) * _going, 0.05 * cos(turn) * _going)
	_model.position.y = (0.018 * absf(sin(turn)) * _going + 0.004 * breath) * Tuning.BEETLE_SCALE
	# Kusadla zvedá a rozhlíží se, i když stojí.
	var looks := 0.22 * sin(_since * 1.9) * (1.0 - _going)
	_bend(&"head", Vector3(-0.05 * sin(turn * 2.0) * _going + 0.05 * breath, looks, 0))
	for leg in LEGS:
		_step(leg, fposmod(_phase + LEGS[leg], 1.0))


func _step(leg: StringName, phase: float) -> void:
	var ahead := 1.0 - 2.0 * phase / STANDS
	var up := 0.0
	if phase > STANDS:
		var share := (phase - STANDS) / (1.0 - STANDS)
		ahead = -cos(PI * share)
		up = sin(PI * share)
	# Levá noha míří po ose x, pravá proti ní, stejný úhel by je vedl každou jinam.
	var out := signf(_rest(leg).origin.x)
	_bend(leg, Vector3(0, -SWING * ahead, LIFTS * up) * out * _going)
