class_name StoryProps
extends Node3D
## Věci z veverčina úkolu: dřívko, prkénko před dutinou a tajný pařez. Jen ukazuje, co se stalo.

const STUMP_WIDTH := 1.75
const STICK_WIDTH := 1.35
const BOARD_WIDTH := 1.3
## Dřívko leží trochu stranou, aby zpod kamene kousek vykukoval.
const STICK_ASIDE := Vector2(0.62, 0.1)
const BOARD_HEIGHT := 2.25
const BOARD_ASIDE := 0.5
const LID_FROM := Vector3(0, 0.75, 0.0)
const LID_ASIDE := Vector2(1.15, 0.45)
const SICKLE_WIDTH := 0.85

var _stick: Sprite3D
var _board: Sprite3D
var _closed: Sprite3D
var _opened: Sprite3D
var _lid: Sprite3D
var _sickle: Sprite3D


func build(map: MapData) -> void:
	_stick = Picture.stand(self, "scenery/stick", Vector2.ZERO, STICK_WIDTH, 0.1)
	var along := Picture.along()
	_board = Picture.stand(self, "scenery/board", Vector2.ZERO, BOARD_WIDTH, 0.0)
	_board.position = Vector3(map.tree.x + BOARD_ASIDE, 0, map.tree.y + 1.3) + along * BOARD_HEIGHT
	Picture.shadow(self, 0.9, map.stump)
	var at := map.stump + Vector2(0, 0.4)
	_closed = Picture.stand(self, "scenery/stump", at, STUMP_WIDTH, 0.05)
	_opened = Picture.stand(self, "scenery/stump_open", at, STUMP_WIDTH, 0.05)
	Picture.cast_from(_closed)
	Picture.cast_from(_opened)
	_lid = Picture.stand(self, "scenery/stump_lid", map.stump + LID_ASIDE, 0.86, 0.1)
	_sickle = Sprite3D.new()
	_sickle.texture = load("res://assets/ui/sickle.svg")
	_sickle.pixel_size = SICKLE_WIDTH / _sickle.texture.get_width()
	_sickle.rotation.x = Picture.TILT
	_sickle.position = Vector3(at.x, 0, at.y + 0.02) + along * 1.2
	add_child(_sickle)


func refresh(stick: Vector2, has_board: bool, is_open: bool, has_sickle: bool) -> void:
	_stick.visible = stick.is_finite()
	if _stick.visible:
		_stick.position = Vector3(stick.x + STICK_ASIDE.x, Picture.LIFT, stick.y + STICK_ASIDE.y)
	_board.visible = has_board
	_closed.visible = not is_open
	_opened.visible = is_open
	_lid.visible = is_open
	_sickle.visible = is_open and has_sickle


## Pařez se pod zaťukáním otřese.
func shake_stump() -> void:
	var swing := func(t: float) -> void: _closed.rotation.z = sin(t * 26.0) * (1.0 - t) * 0.05
	create_tween().tween_method(swing, 0.0, 1.0, 0.5)


## Víko odskočí z pařezu do trávy.
func open_stump() -> void:
	var to := _lid.position
	var from := to - Vector3(LID_ASIDE.x, 0, LID_ASIDE.y) + LID_FROM
	Picture.fly(_lid, from, to, 0.9, 0.7)
	var spin := create_tween()
	spin.tween_property(_lid, "rotation:z", 0.0, 0.7).from(TAU)
	spin.tween_property(_lid, "scale", Vector3.ONE, 0.2).from(Vector3(1.15, 0.8, 1.0))


## Prkénko si veverka přitluče na místo.
func place_board() -> void:
	create_tween().tween_property(_board, "scale", Vector3.ONE, 0.35).from(Vector3(0.3, 1.5, 1.0))


## Oříšek vyklouzne, ťukne o prkénko a odrazí se zpátky do dutiny.
func catch_acorn() -> void:
	var up := Picture.along()
	var hit := _board.position + up * 0.4
	var acorn := Picture.stand(self, "scenery/acorn", Vector2.ZERO, 0.34, 0.1)
	Picture.fly(acorn, hit + up * 0.7, hit, 0.1, 0.3)
	var swing := func(t: float) -> void: _board.rotation.z = sin(t * 24.0) * (1.0 - t) * 0.08
	var tween := create_tween()
	tween.tween_interval(0.3)
	tween.tween_callback(
		func() -> void: Picture.fly(acorn, hit, hit + up * 0.45 + Vector3(-0.35, 0, 0), 0.15, 0.4)
	)
	tween.tween_method(swing, 0.0, 1.0, 0.45)
	tween.tween_callback(acorn.queue_free)
