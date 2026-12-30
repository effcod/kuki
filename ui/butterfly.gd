class_name Butterfly
extends Control
## Motýlek, který občas proletí obrazovkou z jedné strany na druhou. Je jen na okrasu.

const FIRST_AFTER := 2.5
const PAUSE_FROM := 7.0
const PAUSE_TO := 15.0
const FLIGHT_SECONDS := 7.5
const SIZE := 0.72
## Kousek za okrajem, kde už motýlek není vidět.
const OUTSIDE := 90.0
const FLAPS := 13.0

var _wing: Texture2D = load("res://assets/animals/butterfly_wing.png")
var _body: Texture2D = load("res://assets/animals/butterfly_body.png")
var _wait: float = FIRST_AFTER
var _flown: float = 0.0
var _direction: float = 1.0
var _height: float = 0.5
var _phase: float = 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	if not visible:
		_wait -= delta
		if _wait <= 0.0:
			_start()
		return
	_flown += delta
	if _flown >= FLIGHT_SECONDS:
		visible = false
		_wait = randf_range(PAUSE_FROM, PAUSE_TO)
	queue_redraw()


func _start() -> void:
	_flown = 0.0
	_direction = 1.0 if randf() < 0.5 else -1.0
	_height = randf_range(0.35, 0.6)
	_phase = randf_range(0.0, TAU)
	visible = true


## Kde je po dané době letu. Poletuje nahoru a dolů a chvílemi se zdrží.
func place(seconds: float) -> Vector2:
	var way := seconds / FLIGHT_SECONDS
	way += 0.035 * sin(way * TAU * 3.0)
	var x := lerpf(-OUTSIDE, size.x + OUTSIDE, way if _direction > 0.0 else 1.0 - way)
	var waves := 0.13 * sin(seconds * 1.5 + _phase) + 0.035 * sin(seconds * 4.7)
	return Vector2(x, size.y * (_height + waves))


func _draw() -> void:
	var at := place(_flown)
	var ahead := place(_flown + 0.12) - at
	# Napůl po směru letu a napůl hlavou vzhůru, aby byla vidět křídla.
	var turn := Vector2.UP.angle_to(ahead.normalized() + Vector2.UP * 0.7)
	var open := 0.6 + 0.4 * sin(_flown * FLAPS)
	var middle := Vector2(0, -82.0)
	# Vzdálenější křídlo je kvůli pohledu ze strany o něco užší.
	for side: float in [-1.0, 1.0]:
		var width := open * (0.75 if side == _direction else 1.0)
		draw_set_transform(at, turn, Vector2(side * width, 1.0) * SIZE)
		draw_texture(_wing, middle)
	draw_set_transform(at, turn, Vector2.ONE * SIZE)
	draw_texture(_body, Vector2(-_body.get_width() / 2.0, -64.0))
	draw_set_transform(Vector2.ZERO)
