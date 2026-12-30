class_name SpiderBody
extends Body
## Malovaný pavouk: spustí se na vlákně, opraví pavučinu, odkráčí a spí.

const SIZE := 3.0
const DROP := 7.0
## Jak daleko vyrazí, když kousne. Klapne přesně, když kousnutí platí.
const LUNGE := 0.6

## Jak vysoko ještě visí, 1.0 až 0.0, a jestli právě opravuje. Nastavuje příběh mapy.
var hanging: float = 0.0
var is_mending: bool = false

var _picture: Sprite3D
var _shadow := Node3D.new()
var _thread: MeshInstance3D


func _ready() -> void:
	_picture = Picture.stand(self, "animals/spider", Vector2.ZERO, SIZE)
	add_child(_shadow)
	Picture.shadow(_shadow, 1.5)
	var line := QuadMesh.new()
	line.size = Vector2(0.04, DROP)
	line.center_offset = Vector3(0, DROP / 2.0, 0)
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.95, 0.97, 0.95)
	line.material = white
	_thread = MeshInstance3D.new()
	_thread.mesh = line
	_thread.rotation.x = Picture.TILT
	add_child(_thread)


func above_head() -> Vector3:
	# Vztyčenému pavoukovi by bublina zakryla obličej.
	return Picture.along() * (SIZE * 0.62 * maxf(1.0, _picture.scale.y))


func _animate(_blend: float) -> void:
	var up := DROP * hanging * hanging
	var lean := 0.0
	# Ve spánku pomalu dýchá.
	var stretch := 1.0 + 0.03 * sin(_since * 1.6)
	var lunge := 0.0
	if is_mending:
		up = 0.5 + 0.35 * sin(_since * 3.0)
		lean = 0.12 * sin(_since * 7.0)
	elif _action == &"walk":
		up = 0.07 * absf(sin(_since * 12.0))
		lean = 0.05 * sin(_since * 12.0)
	else:
		match _action:
			&"sleep":
				# Že spí, je poznat jen podle toho: přikrčí se a oddechuje víc.
				stretch += 0.03 * sin(_since * 1.6) - 0.14
			&"stand":
				stretch += 0.08 + 0.16 * sin(PI * clampf(_since * 2.5, 0.0, 1.0))
			&"rush", &"glare":
				# Vztyčí se a dupe nohama.
				up = 0.16 * absf(sin(_since * 9.0))
				lean = 0.09 * sin(_since * 18.0)
				stretch += 0.22 * smoothstep(0.0, 0.2, _since)
			&"bite":
				var snap := smoothstep(0.0, SpiderDen.SNAPS_AFTER, _since)
				snap *= 1.0 - smoothstep(0.2, SpiderDen.BITE_SECONDS, _since)
				lunge = LUNGE * snap
				stretch += 0.22 - 0.3 * snap
	_picture.position = Vector3(0, Picture.LIFT, 0) + Picture.along() * up
	_picture.position += Vector3(_facing.x, 0, _facing.y) * lunge
	_picture.rotation.z = lean
	_picture.scale = Vector3(2.0 - stretch, stretch, 1.0)
	_thread.visible = hanging > 0.0
	_thread.position = _picture.position + Picture.along() * 1.1
	_shadow.visible = hanging < 0.3
