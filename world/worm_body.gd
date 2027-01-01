class_name WormBody
extends Node3D
## Žížalka, obyčejná nebo duhová. Počátek je v zemi, kde vylézá. Hlínu, díru ani stín nekreslí
## a sama se nehýbe: jak moc je venku, jí říká ten, kdo ji postavil. Nová je schovaná.
## Model a kostru vyrábí tools/build_small_animals.sh worm.

## Jak vysoko při velikosti 1.0 kouká, v metrech podél těla.
const HEIGHT := 0.6
## Celá i s tím, co je v zemi.
const LENGTH := 1.0
## Jak dlouho trvá jedno vykouknutí, viz peek_once().
const PEEK_SECONDS := 2.4
## Zakloněná ke kameře, aby jí bylo shora vidět do obličeje.
const TILT := -0.5
const LOOKS_EVERY := 1.2
## O kolik radiánů se celá ohne do strany, když se rozhlíží, a když visí a mrská se.
const SWAY := 0.8
const WHIPS := 2.0
## Jak moc je předkloněná, dokud není celá venku.
const CURLS := 1.3
## O kolik se natáhne, než ji hlína pustí, a kdy to je.
const STRETCH := 0.25
const LETS_GO := 0.5
## Jak vysoko nad zemí nakonec visí.
const HANGS := 0.12
## Ohýbá se jen to, co je takhle vysoko nad zemí. Jinak by v díře jezdila do stran.
const BENDS_ABOVE := 0.2
const BLINKS_EVERY := 1.9
const BLINK := 0.13
const MODEL := "res://assets/animals/worm_model.glb"
const COATS: Dictionary[bool, String] = {
	false: "animals/worm_model", true: "animals/worm_model_rainbow"
}

var is_rainbow: bool = false:
	set(value):
		if value != is_rainbow:
			is_rainbow = value
			_paint()

var _tilted := Node3D.new()
var _model: Node3D
var _skeleton: Skeleton3D
var _material := ShaderMaterial.new()
var _size: float
## Dokud na mapě nějaká žížalka je, zůstává v paměti všechno a další se postaví bez čtení z disku.
var _kept: Array[Resource] = []


## at je místo na louce, výš ji zvedne Picture.lift().
func _init(at: Vector2, size: float = 1.0) -> void:
	position = Vector3(at.x, 0, at.y)
	_size = size
	var scene: PackedScene = load(MODEL)
	_kept.append(scene)
	for coat: String in COATS.values():
		_kept.append_array([Picture.texture(coat), Picture.texture(coat + "_blink")])
	_model = scene.instantiate()
	_tilted.rotation.x = TILT
	add_child(_tilted)
	_tilted.add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	_material.shader = load("res://world/worm.gdshader")
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _material
	_paint()
	hide()


## Kouká ze země: share 0.0 je celá schovaná, 1.0 venku. time jsou vteřiny, podle nich se rozhlíží.
func peek(share: float, time: float = 0.0) -> void:
	_pose(share, 0.0, time)


## Jednou vykoukne, rozhlédne se a schová se, t je od 0.0 do 1.0.
func peek_once(t: float) -> void:
	peek(minf(1.0, 2.2 * sin(PI * clampf(t, 0.0, 1.0))), t * PEEK_SECONDS)


## Kuřátko ji tahá ven: share 0.0 je vykouklá jako peek(1.0), 1.0 visí celá nad zemí a mrská se.
func pull_out(share: float, time: float = 0.0) -> void:
	_pose(1.0, share, time)


func _paint() -> void:
	var coat := COATS[is_rainbow]
	_material.set_shader_parameter("open_eyes", Picture.texture(coat))
	_material.set_shader_parameter("closed_eyes", Picture.texture(coat + "_blink"))


func _pose(out: float, pulled: float, time: float) -> void:
	visible = out > 0.03
	if not visible:
		return
	var is_free := smoothstep(LETS_GO, 1.0, pulled)
	var stretch := 1.0 + STRETCH * (smoothstep(0.0, LETS_GO, pulled) - is_free)
	# Kolik modelu je nad zemí.
	var shown := lerpf(HEIGHT * out, LENGTH + HANGS, is_free)
	var turn := time / LOOKS_EVERY * TAU
	var count := _skeleton.get_bone_count()
	var head := Transform3D.IDENTITY
	for bone in count:
		var along := float(bone) / (count - 1)
		var height := shown - LENGTH * (1.0 - along)
		var sway := SWAY * sin(turn - along * 2.0) * smoothstep(0.0, BENDS_ABOVE, height)
		var whip := WHIPS * sin(turn * 2.0 + along * 4.0)
		var curl := CURLS * (1.0 - out) * smoothstep(0.0, BENDS_ABOVE, height)
		var angles := Vector3(curl, 0, lerpf(sway, whip, is_free)) / count
		ModelBody.bend(_skeleton, bone, angles)
		head = head * _skeleton.get_bone_pose(bone)
	_model.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)) * _size
	# Vykouklá drží na místě patou, vytažená hlavou.
	var aside := Vector3(head.origin.x, 0, head.origin.z) * is_free
	_model.position = Vector3.UP * (shown - LENGTH) * _size - aside * _size
	_material.set_shader_parameter("buried", -(_tilted.basis * _model.position).y)
	_material.set_shader_parameter("blink", float(fmod(time, BLINKS_EVERY) > BLINKS_EVERY - BLINK))
