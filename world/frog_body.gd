class_name FrogBody
extends Body
## Malovaná žába na leknínu. Při každém tónu se nafoukne a poskočí.

const SIZE := 1.5
const PUFF_SECONDS := 0.45

var _picture: Sprite3D
var _puff: float = 0.0


func _ready() -> void:
	_picture = Picture.stand(self, "animals/frog", Vector2.ZERO, SIZE)
	Picture.shadow(self, 0.75)


func croak() -> void:
	_puff = 1.0


func above_head() -> Vector3:
	return Picture.along() * (SIZE * 1.1)


func _animate(_blend: float) -> void:
	_puff = move_toward(_puff, 0.0, _delta / PUFF_SECONDS)
	var stretch := 1.0 + 0.015 * sin(_since * 2.2)
	var hop := 0.0
	if _action == &"cheer":
		hop = 0.4 * absf(sin(_since * 7.0))
	var swell := 0.16 * sin(_puff * PI)
	_picture.position = Vector3(0, Picture.LIFT, 0) + Picture.along() * hop
	_picture.flip_h = side < 0.0
	_picture.scale = Vector3(1.0 + swell, stretch + swell * 0.5, 1.0)
