class_name Thicket
extends MeshInstance3D
## Houští s tmavou dírou uprostřed. Kdo stojí za ním, ten z díry vykukuje, viz thicket.gdshader.

const PICTURE := "scenery/thicket"
const SINK := 0.05

var _height: float


## at je místo na zemi, width šířka v metrech.
func _init(at: Vector2, width: float) -> void:
	var image := Picture.texture(PICTURE)
	var material := ShaderMaterial.new()
	material.shader = load("res://world/thicket.gdshader")
	material.set_shader_parameter("picture", image)
	_height = width * image.get_height() / image.get_width()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, _height)
	quad.center_offset = Vector3(0, _height * (0.5 - SINK), 0)
	quad.material = material
	mesh = quad
	position = Vector3(at.x, Picture.LIFT, at.y)
	rotation.x = Picture.TILT
	Picture.cast(self, image, quad.size, quad.center_offset.y)


## Vršek křoví uprostřed.
func top() -> Vector3:
	return position + Picture.along() * _height * (1.0 - SINK)
