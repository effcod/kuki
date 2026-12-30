class_name BlockedTreeView
extends Node3D
## Kláda před dutým stromem a máma v něm: ze tmy jsou vidět jen oči, které občas mrknou.

const LOG_WIDTH := 3.4
const LOG_SINK := 0.05
const LOG_AT := Vector2(0, 0.45)
## Kde jsou ve tmě oči: posun od vchodu, výška, vzdálenost od sebe a velikost.
const EYES_AT := Vector2(0.1, -1.2)
const EYES_UP := 1.25
const EYES_APART := 0.19
const EYE_SIZE := 0.3
const PUPIL_SIZE := 0.17
const EYES_SECONDS := 4.5
const EYES_OPEN := 0.25
const WOBBLE := 0.045

var _trunk: FallenLog
var _log := Node3D.new()
var _picture: Sprite3D
var _eyes := Node3D.new()
var _looking: Tween


func _init(trunk: FallenLog, places: Dictionary[StringName, Vector2]) -> void:
	_trunk = trunk
	var at := places[&"log"]
	add_child(_log)
	Picture.shadow(_log, LOG_WIDTH * 0.5, at + Vector2(0, 0.1))
	_picture = Picture.stand(_log, "scenery/fallen_log", at + LOG_AT, LOG_WIDTH, LOG_SINK)
	Picture.cast_from(_picture)
	var tree := places[&"tree"] + EYES_AT
	_eyes.position = Vector3(tree.x, EYES_UP, tree.y)
	_eyes.scale.y = 0.0
	_eyes.visible = false
	add_child(_eyes)
	for side: float in [-1.0, 1.0]:
		var eye := Picture.dot(_eyes, EYE_SIZE, Color("fff6e0"))
		eye.position.x = side * EYES_APART
		var pupil := Picture.dot(_eyes, PUPIL_SIZE, Color("2a1a12"))
		pupil.position = Vector3(side * EYES_APART * 0.9, 0.0, 0.03)


## Odtažená kláda zůstane ležet vedle vchodu.
func refresh() -> void:
	var away := _trunk.offset()
	_log.position = Vector3(away.x, 0, away.y)


func react(event: WorldEvent) -> void:
	match event.kind:
		&"mother_heard", &"mother_called":
			_blink()
		&"log_heaved":
			_wobble()
		&"mother_peeked":
			_close_eyes()


## Máma z tmy vychází, samotné oči už k ní nepatří.
func _close_eyes() -> void:
	if _looking:
		_looking.kill()
	_eyes.hide()


## Oči se ve tmě otevřou, dvakrát mrknou a zase zmizí.
func _blink() -> void:
	if _looking:
		_looking.kill()
	_eyes.visible = true
	var look := func(t: float) -> void:
		var open := (
			smoothstep(0.0, EYES_OPEN, t) * (1.0 - smoothstep(-EYES_OPEN, 0.0, t - EYES_SECONDS))
		)
		for at: float in [1.2, 1.6, 3.2]:
			open *= smoothstep(0.03, 0.12, absf(t - at))
		_eyes.scale.y = maxf(0.02, open)
	_looking = create_tween()
	_looking.tween_method(look, 0.0, EYES_SECONDS, EYES_SECONDS)
	_looking.tween_callback(_eyes.hide)


## Zakýve se, trochu poodjede a vrátí se na místo.
func _wobble() -> void:
	var home := _picture.position
	var swing := func(t: float) -> void:
		var strength := sin(clampf(t / FallenLog.PUSH_SECONDS, 0.0, 1.0) * PI)
		_picture.rotation.z = sin(t * 11.0) * strength * WOBBLE
		_picture.position = home + Vector3(sin(t * 11.0) * 0.05, 0, -0.08) * strength
	create_tween().tween_method(swing, 0.0, FallenLog.PUSH_SECONDS, FallenLog.PUSH_SECONDS)
