class_name Picture
extends RefCounted
## Malované obrázky postavené na louku čelem ke kameře. Barvu podle denní doby řeší Daylight.

## Obrázky jsou zakloněné, aby se na ně šikmá kamera dívala skoro kolmo.
const TILT := -0.75
const LIFT := 0.03


## Jedna věc, se kterou se hýbe. width je šířka v metrech, sink podíl výšky pod zemí.
static func stand(
	parent: Node3D, picture: String, at: Vector2, width: float, sink: float = 0.06
) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture(picture)
	var pixels := sprite.texture.get_size()
	sprite.pixel_size = width / pixels.x
	sprite.centered = false
	sprite.offset = Vector2(-pixels.x / 2.0, -pixels.y * sink)
	sprite.rotation.x = TILT
	sprite.position = Vector3(at.x, LIFT, at.y)
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(sprite)
	return sprite


## Směr nahoru po zakloněném obrázku.
static func along() -> Vector3:
	return Vector3(0, cos(TILT), sin(TILT))


## Směr kolmo z obrázku ven, ke kameře.
static func toward() -> Vector3:
	return Vector3(0, -sin(TILT), cos(TILT))


## Zvedne obrázek nad zem v jeho vlastní rovině.
static func lift(picture: Node3D, height: float) -> void:
	picture.position += along() * height


## Mnoho stejných věcí najednou, aby to zvládl i starší telefon.
## places: x a z na louce, šířka v metrech; záporná šířka obrázek zrcadlí.
static func crowd(
	parent: Node3D, picture: String, places: PackedVector3Array, sink: float
) -> MultiMeshInstance3D:
	var image := texture(picture)
	var ratio := image.get_size().y / image.get_size().x
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.0, ratio)
	mesh.center_offset = Vector3(0, ratio * (0.5 - sink), 0)
	mesh.material = _paint(image)
	# Kreslí se odzadu dopředu, jinak by měkké okraje překryly věci za nimi.
	var ordered := Array(places)
	ordered.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y < b.y)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = ordered.size()
	for i in ordered.size():
		var place: Vector3 = ordered[i]
		var size := Vector3(place.z, absf(place.z), 1.0)
		var turn := Basis(Vector3.RIGHT, TILT) * Basis.from_scale(size)
		multi.set_instance_transform(i, Transform3D(turn, Vector3(place.x, LIFT, place.y)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	parent.add_child(node)
	return node


## Měkký stín na zemi. Drží věci na louce, aby nevypadaly přilepené.
static func shadow(parent: Node3D, radius: float, at: Vector2 = Vector2.ZERO) -> void:
	shadows(parent, PackedVector3Array([Vector3(at.x, at.y, radius)]))


## Mnoho stínů jedním kreslením: x a z na louce a poloměr.
static func shadows(parent: Node3D, places: PackedVector3Array) -> void:
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(0.06, 0.14, 0.02, 0.5))
	fade.gradient.set_color(1, Color(0.06, 0.14, 0.02, 0.0))
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var material := _paint(fade)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = -1
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.0, 1.2)
	mesh.material = material
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		var size := Basis.from_scale(Vector3(places[i].z, 1.0, places[i].z))
		var at := Vector3(places[i].x, LIFT / 2.0, places[i].y)
		multi.set_instance_transform(i, Transform3D(size, at))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	parent.add_child(node)


## Světlý kruh na hladině kolem toho, kdo stojí ve vodě.
static func ripple(parent: Node3D, radius: float) -> void:
	var ring := GradientTexture2D.new()
	ring.gradient = Gradient.new()
	ring.gradient.offsets = PackedFloat32Array([0.0, 0.6, 0.78, 0.9])
	var foam := Color(0.88, 0.97, 1.0)
	ring.gradient.colors = PackedColorArray(
		[Color(foam, 0.35), Color(foam, 0.25), Color(foam, 0.75), Color(foam, 0.0)]
	)
	ring.fill = GradientTexture2D.FILL_RADIAL
	ring.fill_from = Vector2(0.5, 0.5)
	ring.fill_to = Vector2(1.0, 0.5)
	var material := _paint(ring)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(2.0, 1.5) * radius
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = LIFT / 2.0
	parent.add_child(node)


## Přeletí obloukem z místa na místo.
static func fly(what: Node3D, from: Vector3, to: Vector3, height: float, seconds: float) -> void:
	var move := func(t: float) -> void:
		what.position = from.lerp(to, t) + Vector3.UP * height * 4.0 * t * (1.0 - t)
	move.call(0.0)
	what.create_tween().tween_method(move, 0.0, 1.0, seconds)


## Drobnost, kterou postava nese. Vždy čelem ke kameře. Zapisuje se do hloubky jako postava sama,
## jinak by ji přemalovala i tráva, která roste až za ní.
static func carried(parent: Node3D, picture: Texture2D, width: float) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = picture
	sprite.pixel_size = width / picture.get_width()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	parent.add_child(sprite)
	return sprite


## Kulatá tečka čelem ke kameře. Zářící má měkký okraj a zesvětluje, co je za ní.
static func dot(parent: Node3D, size: float, color: Color, glowing: bool = false) -> MeshInstance3D:
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0 if glowing else 0.85, 1.0])
	fade.gradient.colors = PackedColorArray([color, Color(color, 0.0)])
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = fade
	if glowing:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.no_depth_test = true
	else:
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	parent.add_child(node)
	return node


static func texture(picture: String) -> Texture2D:
	return load("res://assets/%s.png" % picture)


## Barva pro věc, která leží naplocho na zemi, pod stíny i postavami.
static func flat(picture: String) -> StandardMaterial3D:
	var material := _paint(texture(picture))
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = -2
	return material


static func _paint(image: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_texture = image
	return material
