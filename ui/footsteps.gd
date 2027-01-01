class_name Footsteps
extends Control
## Stopy kuřátka, které samy jdou tmou, dokud se staví mapa. Hráč podle nich pozná, že hra žije.

const STEP_SECONDS := 0.26
## Jak dlouho je jedna stopa vidět, než zmizí.
const LASTS := 1.5
## Kolik stop vede přes střed obrazovky, než jde kuřátko znovu od začátku.
const STEPS := 11
const STRIDE := 64.0
const ASIDE := 19.0
const COLOR := Color("f3e3b8")
const PAD := 5.0
## Prsty ptačí stopy: směr od patky, odkud a kam vede. Kuřátko jde doprava, prostřední je nejdelší
## a poslední míří dozadu. Patky se nedotýkají, spojené s ní by vypadaly jako šipka dozadu.
const TOES: Array[Vector3] = [
	Vector3(0.0, 11, 44), Vector3(0.64, 11, 34), Vector3(-0.64, 11, 34), Vector3(PI, 10, 15)
]
## Tloušťka prstu u patky a na špičce. Uprostřed je o něco silnější, ten vzadu míň.
const TOE_FROM := 2.4
const TOE_TO := 1.4
const TOE_BELLY := 2.6
const BACK_BELLY := 0.9
const TOE_DOTS := 16

## 0.0 znamená, že stopy nejsou vidět a začnou znovu první stopou.
var strength: float = 0.0
var goes_left: bool = false

var _time: float = 0.0


func _process(delta: float) -> void:
	visible = strength > 0.0
	# Po zaseknutém snímku kuřátko pokračuje dalším krokem, nepřeskočí jich několik.
	_time = _time + minf(delta, STEP_SECONDS) if visible else 0.0
	queue_redraw()


func _draw() -> void:
	var last := floori(_time / STEP_SECONDS)
	for i in range(maxi(0, last - floori(LASTS / STEP_SECONDS)), last + 1):
		var age := _time - i * STEP_SECONDS
		var pressed := lerpf(0.5, 1.0, smoothstep(0.0, 0.1, age))
		# Čím starší, tím menší: i z nehybné řady je vidět, kterým koncem jde dopředu.
		_draw_foot(i, strength * pressed * sqrt(clampf(1.0 - age / LASTS, 0.0, 1.0)))


## Stopa se objevuje i ztrácí velikostí. V průhledné by bylo vidět, z čeho je složená.
func _draw_foot(index: int, grown: float) -> void:
	var ahead := -1.0 if goes_left else 1.0
	var side := 1.0 if index % 2 == 0 else -1.0
	var along := (index % STEPS - (STEPS - 1) / 2.0) * STRIDE
	var heel := size / 2.0 + Vector2(along * ahead, side * ASIDE)
	for toe in TOES:
		var way := Vector2.from_angle(toe.x) * Vector2(ahead, 1.0)
		var belly := BACK_BELLY if way.x * ahead < 0.0 else TOE_BELLY
		for i in TOE_DOTS + 1:
			var share := float(i) / TOE_DOTS
			var half := lerpf(TOE_FROM, TOE_TO, share) + belly * sin(share * PI)
			var at := heel + way * lerpf(toe.y, toe.z, share) * grown
			draw_circle(at, half * grown, COLOR, true, -1.0, true)
	draw_circle(heel, PAD * grown, COLOR, true, -1.0, true)
