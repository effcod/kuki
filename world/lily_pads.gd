class_name LilyPads
extends Node3D
## Velké lekníny na jezeře. Rozsvítí se, když zní jejich tón, a potopí se pod nesprávným skokem.
## Které už se nevynoří, ví FrogSong.

const SIZE := 1.75
const RESTING := 0.72
const LIT := 1.14
const CHANGE_SPEED := 7.0
const SINK_SECONDS := 1.6
const PALE := Color(0.8, 0.9, 0.86)
const BRIGHT := Color(1.06, 1.1, 0.96)
const SHINING := Color(1.35, 1.35, 0.75)

var _song: FrogSong
var _pads: PackedVector3Array
var _multi := MultiMesh.new()
var _glow: MeshInstance3D
var _scales: Array[float] = []
var _colors: Array[Color] = []
var _sunk: int = -1
var _sunk_left: float = 0.0
var _time: float = 0.0


func _init(song: FrogSong, pads: PackedVector3Array) -> void:
	_song = song
	_pads = pads


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = Picture.texture("plants/pad")
	material.render_priority = -2
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * SIZE
	mesh.material = material
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_colors = true
	_multi.mesh = mesh
	# Poslední leknín navíc je žabí.
	_multi.instance_count = _pads.size() + 1
	_place(_pads.size(), _song.frog.position, 1.1, BRIGHT)
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = _multi
	add_child(leaves)
	_glow = Picture.dot(self, SIZE * 1.7, Color(1.0, 0.9, 0.35, 0.42), true)
	_glow.rotation.x = -PI / 2.0
	for i in _pads.size():
		_scales.append(0.0 if _song.is_gone(i) else RESTING)
		_colors.append(PALE)


## Leknín na tomhle místě se pod kuřátkem potopí.
func sink(at: Vector2) -> void:
	for i in _pads.size():
		if at.distance_to(Vector2(_pads[i].x, _pads[i].y)) < 0.1:
			_sunk = i
			_sunk_left = SINK_SECONDS


## Potopený leknín se vynoří hned a vyhoupne kuřátko zpátky.
func rise() -> void:
	_sunk_left = 0.0


func refresh(delta: float) -> void:
	_time += delta
	_sunk_left -= delta
	var shining := _song.lit if _song.lit >= 0 else _song.hint()
	var pulse := 1.0 if _song.lit >= 0 else 0.55 + 0.35 * sin(_time * 4.0)
	# Žába po dozpívání doříká i lekníny, které už se potopily. Voda ale nesvítí.
	_glow.visible = shining >= 0 and not _song.is_gone(shining)
	if _glow.visible:
		_glow.position = Vector3(_pads[shining].x, 0.06, _pads[shining].y)
		_glow.scale = Vector3.ONE * lerpf(0.75, 1.0, pulse)
	for i in _pads.size():
		var size := RESTING
		var color := PALE
		if _song.is_gone(i) or (i == _sunk and _sunk_left > 0.0):
			size = 0.0
		elif i == shining:
			size = lerpf(1.0, LIT, pulse)
			color = PALE.lerp(SHINING, pulse)
		elif _song.is_solid(i):
			size = 1.0
			color = BRIGHT
		var share := 1.0 - exp(-CHANGE_SPEED * delta)
		_scales[i] = lerpf(_scales[i], size, share)
		_colors[i] = _colors[i].lerp(color, share)
		_place(i, Vector2(_pads[i].x, _pads[i].y), _scales[i], _colors[i])


## Každý leknín je jinak natočený a na vlnkách se jemně houpe.
func _place(index: int, at: Vector2, size: float, color: Color) -> void:
	var turn := Basis(Vector3.UP, index * 2.4 + 0.05 * sin(_time * 1.3 + index))
	var place := Vector3(at.x, Picture.LIFT * 0.6, at.y)
	_multi.set_instance_transform(
		index, Transform3D(turn.scaled(Vector3.ONE * maxf(0.01, size)), place)
	)
	_multi.set_instance_color(index, color)
