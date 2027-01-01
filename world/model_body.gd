class_name ModelBody
extends Body
## Postava s 3D modelem a kostrou. Pózy a pohyby počítají potomci, tady je, co mají společné.

## Trochu zakloněná ke kameře, aby jí bylo shora vidět do obličeje.
const TILT := -0.42
const TURN_SPEED := 12.0
const ON_GROUND := 0.05

var _tilted := Node3D.new()
var _model: Node3D
var _skeleton: Skeleton3D
var _material := ShaderMaterial.new()
var _shadow := Node3D.new()
var _meshes: Array[MeshInstance3D] = []
## Stín vržený na louku, další průchod téhož modelu.
var _cast := ShaderMaterial.new()
var _yaw: float = 0.0
## Obrázky s jiným výrazem podle činnosti a ten, který je zrovna vidět.
var _faces: Dictionary[StringName, Texture2D] = {}
var _face: Texture2D


## Postaví model podle jména v assets/, třeba animals/wolf_model.
## Vedle něj musí být barvy a zavřené oči.
func _load_model(picture: String, size: float) -> void:
	var scene: PackedScene = load("res://assets/%s.glb" % picture)
	_model = scene.instantiate()
	_model.scale = Vector3.ONE * size
	_tilted.rotation.x = TILT
	add_child(_tilted)
	_tilted.add_child(_model)
	_face = Picture.texture(picture)
	_faces[&""] = _face
	_material.shader = load("res://world/chick.gdshader")
	_material.set_shader_parameter("open_eyes", _face)
	_material.set_shader_parameter("closed_eyes", Picture.texture(picture + "_blink"))
	_cast.shader = load("res://world/cast_body.gdshader")
	_cast.render_priority = -1
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _material
		_meshes.append(mesh)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]
	add_child(_shadow)


## Stín padá jen na louku. V domečku, na větvi a ve vodě pro něj rovná zem není.
func refresh(character: Character, delta: float, place: Vector3) -> void:
	super(character, delta, place)
	_material.next_pass = _cast if _shadow.visible and absf(place.y) < ON_GROUND else null


## O kolik později, než kde stojí, se kreslí. Kdo je v pavučině, musí být vidět před ní.
func _draw_after(offset: float) -> void:
	for mesh in _meshes:
		mesh.sorting_offset = offset


## Při těchto činnostech má jiný výraz. Dokud obrázek není hotový, tváří se jako vždycky.
func _add_face(picture: String, actions: Array[StringName]) -> void:
	if not ResourceLoader.exists("res://assets/%s.png" % picture):
		return
	for action in actions:
		_faces[action] = Picture.texture(picture)


func _show_face() -> void:
	var face: Texture2D = _faces.get(_action, _faces[&""])
	if face != _face:
		_face = face
		_material.set_shader_parameter("open_eyes", face)


func _blink(is_closed: bool) -> void:
	_material.set_shader_parameter("blink", 1.0 if is_closed else 0.0)


func _turn_to(yaw: float, blend: float) -> void:
	_yaw = lerp_angle(_yaw, yaw, blend * TURN_SPEED / BLEND_SPEED)


## Uzel, který se hýbe s kostí. Dá se na něj něco pověsit.
func _attach(bone_name: StringName) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.bone_name = bone_name
	_skeleton.add_child(holder)
	return holder


## Věc, kterou drží kost. place je místo na modelu, jak stojí bez pózy, width šířka v osách modelu.
func _held(holder: BoneAttachment3D, picture: Texture2D, width: float, place: Vector3) -> Sprite3D:
	var sprite := Picture.carried(holder, picture, width)
	sprite.position = _rest(holder.bone_name).affine_inverse() * place
	return sprite


## Kde je kost, když model stojí bez pózy.
func _rest(bone_name: StringName) -> Transform3D:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone_name))


## Ohne kost o úhly v osách modelu, ať je sama natočená jakkoli.
func _bend(bone_name: StringName, angles: Vector3) -> void:
	bend(_skeleton, _skeleton.find_bone(bone_name), angles)


static func bend(skeleton: Skeleton3D, bone: int, angles: Vector3) -> void:
	var rest := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
	var turn := rest.inverse() * Basis.from_euler(angles) * rest
	var own := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, own * turn.get_rotation_quaternion())
