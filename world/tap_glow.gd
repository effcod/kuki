class_name TapGlow
extends Node3D
## Ťuknutá věc se krátce rozzáří, ať je jasné, na co kuřátko jde. Světlo je pro všechny stejné,
## nová věc proto svoje nepotřebuje.

const SECONDS := 0.7
const COLOR := Color(1.0, 0.86, 0.45)
const STRENGTH := 0.9
## O kolik je světlo větší než věc, jaké je nejmenší a o kolik za tu chvíli vyroste.
const AROUND := 1.7
const SMALLEST := 1.1
const GROWS := 0.2
## Odkud ke kraji slábne. Prostředek zakrývá věc sama, vidět je jen okolo ní.
const FADES_FROM := 0.4
const ABOVE_GROUND := 0.03

var _goal: TapGoal
var _left: float = 0.0
var _paint: StandardMaterial3D


func _init() -> void:
	var light := Picture.dot(self, 1.0, Color.WHITE, true)
	_paint = light.mesh.surface_get_material(0)
	_paint.no_depth_test = false
	_paint.render_priority = -1
	var fade := _paint.albedo_texture as GradientTexture2D
	fade.gradient.set_offset(0, FADES_FROM)
	rotation.x = -PI / 2.0
	hide()


func light_up(goal: TapGoal) -> void:
	_goal = goal
	_left = SECONDS


## Zvíře mezitím smí popojít, světlo jde s ním. Leží na zemi tam, kde ho kamera uvidí za věcí:
## před ní by černého vlka přebarvilo na bílo a stojící by se do země zařízlo.
func refresh(delta: float) -> void:
	_left = maxf(0.0, _left - delta)
	visible = _left > 0.0
	if not visible:
		_goal = null
		return
	var share := 1.0 - _left / SECONDS
	var foot := Vector3(_goal.seen_at().x, 0, _goal.seen_at().y)
	var bottom := _on_ground(foot + Picture.along() * _goal.lifted)
	var top := _on_ground(foot + Picture.along() * (_goal.lifted + _goal.tall))
	position = (bottom + top) / 2.0 + Vector3.UP * ABOVE_GROUND
	var size := Vector2(2.0 * _goal.wide, bottom.z - top.z).maxf(SMALLEST) * AROUND
	size *= 1.0 + GROWS * share
	scale = Vector3(size.x, size.y, 1.0)
	_paint.albedo_color = Color(COLOR, STRENGTH * sin(PI * sqrt(share)))


## Místo na zemi, které je na obrazovce za bodem point.
func _on_ground(point: Vector3) -> Vector3:
	var look := get_viewport().get_camera_3d().global_basis.z
	return point - look * (point.y / look.y)
