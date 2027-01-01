extends GdUnitTestSuite
## Dřívko, ryba, kapka, klíč a píšťalka v zobáčku kuřátka (H141).

const FACE_CELL := 0.1
const SHAPE_STEPS := 24


## Co kuřátko nese, je celé před tváří. Porovná se s povrchem hlavy v jejích osách.
func test_carried_things_do_not_go_through_the_head() -> void:
	for id: StringName in Main.SAVES:
		var body: ChickBody = auto_free(ChickBody.new())
		add_child(body)
		body.build(id)
		GameFixture.keep_assets()
		var face := _face_of(body)
		var shapes: Dictionary[Sprite3D, PackedVector2Array] = {}
		for thing: Sprite3D in [body._stick, body._fish, body._drop, body._key, body._whistle]:
			shapes[thing] = _shape_of(thing)
		for action: StringName in [
			&"idle", &"walk", &"jump", &"fly", &"take", &"give", &"open", &"sneak", &"cry"
		]:
			for turn in 8:
				var chick := Character.new(GameFixture.chick(), Vector2.ZERO)
				chick.facing = Vector2.from_angle(TAU * turn / 8.0)
				if action == &"walk":
					chick.walking = true
				else:
					chick.brain.start(Intent.new(action, 99, 100.0))
				for _i in 20:
					body.refresh(chick, GameFixture.TICK, Vector3.ZERO)
				for thing: Sprite3D in shapes:
					var note := (
						"%s %s %d %s" % [id, action, turn, thing.texture.resource_path.get_file()]
					)
					var gap := _gap_from(face, body, thing, shapes[thing])
					assert_float(gap).override_failure_message(note).is_greater(-0.02)


## Nejpřednější bod tváře v každém políčku. Klíč je místo na tváři po FACE_CELL.
func _face_of(body: ChickBody) -> Dictionary[Vector2i, float]:
	var face: Dictionary[Vector2i, float] = {}
	for mesh: MeshInstance3D in body._model.find_children("*", "MeshInstance3D", true, false):
		var points: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for point in points:
			var cell := Vector2i((Vector2(point.x, point.y) / FACE_CELL).round())
			# Do špičky zobáčku se věc zakousnout smí, do tváře ne.
			if absi(cell.x) > 1 or cell.y > 3 or cell.y < 1:
				face[cell] = maxf(_front(face, cell), point.z)
	return face


## Mimo hlavu nic nepřekáží.
func _front(face: Dictionary[Vector2i, float], cell: Vector2i) -> float:
	return face[cell] if face.has(cell) else -INF


## O kolik je věc před tváří. Záporné číslo znamená, že do ní zasahuje.
func _gap_from(
	face: Dictionary[Vector2i, float], body: ChickBody, thing: Sprite3D, shape: PackedVector2Array
) -> float:
	var to_model := body._rest(&"head") * thing.transform
	if thing.billboard == BaseMaterial3D.BILLBOARD_ENABLED:
		# Čelem ke kameře se otáčí kolem svého středu, tak se počítá se všemi natočeními.
		var middle := Vector2i((Vector2(to_model.origin.x, to_model.origin.y) / FACE_CELL).round())
		var half := thing.texture.get_width() * thing.pixel_size * 0.36
		return to_model.origin.z - half - _front(face, middle)
	var gap := INF
	for from_middle in shape:
		var point := to_model * Vector3(from_middle.x, from_middle.y, 0)
		var cell := Vector2i((Vector2(point.x, point.y) / FACE_CELL).round())
		gap = minf(gap, point.z - _front(face, cell))
	return gap


## Kde na věci něco je, měřeno od jejího středu. Průhledné rohy obrázku nevadí.
func _shape_of(thing: Sprite3D) -> PackedVector2Array:
	var shape := PackedVector2Array()
	var image := thing.texture.get_image()
	var size := Vector2(image.get_size())
	var turned := Vector2(-1 if thing.flip_h else 1, 1 if thing.flip_v else -1)
	for x in SHAPE_STEPS:
		for y in SHAPE_STEPS:
			var pixel := size * (Vector2(x, y) + Vector2.ONE / 2.0) / SHAPE_STEPS
			if image.get_pixelv(Vector2i(pixel)).a > 0.5:
				shape.append((pixel - size / 2.0) * thing.pixel_size * turned)
	return shape
