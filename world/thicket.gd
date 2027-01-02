class_name Thicket
extends MeshInstance3D
## Houští s tmavou dírou uprostřed. Kdo stojí za ním, ten z díry vykukuje, viz thicket.gdshader.
## Díru zavírají větve. S každou odtaženou je větší.

const PICTURE := "scenery/thicket"
const SINK := 0.05
const BRANCH := "scenery/stick"
const BRANCH_WIDTH := 2.2
## Kde větve přes díru leží: jak daleko od středu, jak vysoko a jak jsou natočené.
const BRANCHES: Array[Vector3] = [
	Vector3(-0.15, 0.95, -0.75), Vector3(0.2, 0.65, 0.5), Vector3(0.0, 0.3, -0.25)
]
const GROWN := 1.45
const GROWS_BY := 1.6
## O kolik blíž ke kameře větve jsou, než houští.
const IN_FRONT := 0.12

var _height: float
var _paint := ShaderMaterial.new()
var _branches: Array[Sprite3D] = []
var _grown: float = -1.0


## at je místo na zemi, width šířka v metrech.
func _init(at: Vector2, width: float) -> void:
	var image := Picture.texture(PICTURE)
	_paint.shader = load("res://world/thicket.gdshader")
	_paint.set_shader_parameter("picture", image)
	_height = width * image.get_height() / image.get_width()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, _height)
	quad.center_offset = Vector3(0, _height * (0.5 - SINK), 0)
	quad.material = _paint
	mesh = quad
	position = Vector3(at.x, Picture.LIFT, at.y)
	rotation.x = Picture.TILT
	Picture.cast(self, image, quad.size, quad.center_offset.y)
	for place in BRANCHES:
		var branch := Picture.stand(self, BRANCH, Vector2.ZERO, BRANCH_WIDTH, 0.5)
		branch.rotation = Vector3(0, 0, place.z)
		branch.position = Vector3(place.x, place.y, IN_FRONT)
		_branches.append(branch)


## closed je díl větví, které díru ještě zavírají, od 0.0 do 1.0. Poprvé se ukáže hned.
func refresh(closed: float, delta: float) -> void:
	var left := ceili(closed * _branches.size())
	for i in _branches.size():
		_branches[i].visible = i >= _branches.size() - left
	var wanted := 1.0 - closed
	_grown = move_toward(_grown, wanted, delta * GROWS_BY) if _grown >= 0.0 else wanted
	_paint.set_shader_parameter("grown", lerpf(1.0, GROWN, _grown))


## Kde je větev, která jde z díry ven jako další po tolika odtažených.
func branch_at(pulled: int) -> Transform3D:
	return transform * _branches[clampi(pulled, 0, _branches.size() - 1)].transform


## Vršek křoví uprostřed.
func top() -> Vector3:
	return position + Picture.along() * _height * (1.0 - SINK)
