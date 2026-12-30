class_name MouseBody
extends Body
## Malovaná myška: nejdřív visí v pavučině, potom hopká před kuřátkem.

const SIZE := 1.05
const HANGS := 1.15
const FALL_SECONDS := 0.5
## Jak dlouho trvá jedno přičichnutí k zemi. MouseLife.SNIFFS_FOR jich má mít celý počet.
const SNIFF_SECONDS := 0.8

## Jestli je ještě chycená. Nastavuje příběh mapy.
var is_caught: bool = true

var _picture: Sprite3D
var _awake: Texture2D
var _asleep: Texture2D
var _shadow := Node3D.new()
var _key: Sprite3D
var _up: float = HANGS


func _ready() -> void:
	_picture = Picture.stand(self, "animals/mouse", Vector2.ZERO, SIZE)
	_awake = _picture.texture
	_asleep = Picture.texture("animals/mouse_asleep")
	add_child(_shadow)
	Picture.shadow(_shadow, 0.5)
	_key = Picture.carried(self, load("res://assets/ui/key.svg") as Texture2D, 0.55)


func above_head() -> Vector3:
	return Picture.along() * (_up + SIZE * 1.15)


func _animate(_blend: float) -> void:
	var hop := 0.0
	var lean := 0.0
	var stretch := 1.0 + 0.02 * sin(_since * 5.0)
	_up = move_toward(_up, HANGS if is_caught else 0.0, _delta * HANGS / FALL_SECONDS)
	if is_caught:
		# Mrská sebou a pavučina ji nepustí.
		lean = 0.16 * sin(_since * 11.0) * maxf(0.0, sin(_since * 1.7))
	else:
		match _action:
			&"walk":
				var step := fmod(_since, 0.32) / 0.32
				hop = 0.26 * sin(step * PI)
				lean = 0.22 - 0.3 * step
				stretch = 1.0 + 0.1 * sin(step * PI)
			&"cheer":
				hop = 0.34 * absf(sin(_since * 9.0))
				lean = 0.1 * sin(_since * 9.0)
			&"sniff":
				# Skloní se k zemi a zavrtí čumáčkem.
				var down := pow(sin(PI * fmod(_since, SNIFF_SECONDS) / SNIFF_SECONDS), 0.6)
				lean = 0.34 * down + 0.03 * sin(_since * 34.0) * down
				stretch = 1.0 - 0.08 * down
			&"sleep":
				# Schoulí se a pomalu oddechuje.
				lean = 0.16
				stretch = 0.84 + 0.04 * sin(_since * 1.7)
	_picture.texture = _asleep if _action == &"sleep" else _awake
	_picture.position = Vector3(0, Picture.LIFT, 0) + Picture.along() * (_up + hop)
	_picture.rotation.z = -lean * side
	_picture.flip_h = side < 0.0
	_picture.scale = Vector3(2.0 - stretch, stretch, 1.0)
	_shadow.visible = _up < 0.2
	_key.visible = _carrying == &"key"
	_key.position = _picture.position + Picture.along() * 0.55 + Vector3(0.55 * side, 0, 0.1)
