extends GdUnitTestSuite
## Domečky ze dvou dílů drží z každé strany pohromadě: vnitřek a přední díl jsou na stejném místě
## a vnitřek má jen hloubku roviny za nimi, viz inside.gdshader (H335, H336).

const AT := Vector2(3.0, -2.0)
## Odkud všude se kamera na domeček dívá: posun od něj na zemi.
const VIEWS: Array[Vector2] = [
	Vector2.ZERO, Vector2(-7, 0), Vector2(7, 0), Vector2(-4, -4), Vector2(4, -4), Vector2(3, 4)
]


## Obrázky, které stojí v rodiči, bez stínu na zemi.
func _pictures(parent: Node3D, picture: String) -> Array[Sprite3D]:
	var found: Array[Sprite3D] = []
	for sprite: Sprite3D in parent.find_children("*", "Sprite3D", true, false):
		if sprite.texture == Picture.texture(picture):
			found.append(sprite)
	return found


## Vnitřek je z každé strany na obrazovce přesně pod předním dílem.
func _check_together(inside: Sprite3D, front: Sprite3D) -> void:
	assert_vector(inside.texture.get_size()).is_equal(front.texture.get_size())
	assert_vector(inside.global_position).is_equal_approx(
		front.global_position, Vector3.ONE * 0.001
	)
	assert_bool(inside.global_basis.is_equal_approx(front.global_basis)).is_true()
	assert_float(inside.pixel_size).is_equal_approx(front.pixel_size, 0.00001)
	assert_vector(inside.offset).is_equal_approx(front.offset, Vector2.ONE * 0.01)
	assert_float(inside.sorting_offset).is_less(front.sorting_offset)


## Vzdálenost od kamery, ve které je bod obrázku pro ostatní: na rovině z inside.gdshader.
func _depth(inside: Sprite3D, place: Vector3, camera: Vector3) -> float:
	var paint := inside.material_override as ShaderMaterial
	var at: Vector3 = paint.get_shader_parameter("plane_at")
	var faces := Vector3.UP
	if paint.get_shader_parameter("plane_faces") != null:
		faces = paint.get_shader_parameter("plane_faces")
	var ray := place - camera
	return ray.length() * (1.0 + (at - place).dot(faces) / ray.dot(faces))


## Kdo stojí za obrázkem na zemi, toho vnitřek z žádné strany nezakryje, ani od hlavy k patě.
func _check_hides_nobody(inside: Sprite3D, feet: Vector2) -> void:
	for view in VIEWS:
		var camera := Vector3(AT.x + view.x, 0, AT.y + view.y) + FollowCamera.OFFSET
		for height: float in [0.1, 0.7, 1.4]:
			var place := Vector3(feet.x, height, feet.y)
			assert_float(_depth(inside, place, camera)).is_greater(place.distance_to(camera))


func test_the_grass_house_holds_together_and_hides_nobody() -> void:
	var view: NestView = auto_free(NestView.new())
	add_child(view)
	view.build(AT)
	var inside := _pictures(view, "scenery/grass_nest")[0]
	_check_together(inside, _pictures(view, "scenery/grass_nest_front")[0])
	for feet: Vector2 in [AT, AT + Vector2(-2.2, 0), AT + Vector2(2.2, 0), AT + Vector2(0, 1.2)]:
		_check_hides_nobody(inside, feet)


func test_the_wolf_bed_holds_together_and_hides_nobody() -> void:
	var view: WolfBedView = auto_free(WolfBedView.new())
	add_child(view)
	view.build(AT)
	var inside := _pictures(view, "scenery/wolf_bed")[0]
	_check_together(inside, _pictures(view, "scenery/wolf_bed_front")[0])
	_check_hides_nobody(inside, AT)


## Podlaha i zadní stěna dutiny jsou za mámou a obě přesně za otvorem ve stromu.
func test_the_dark_in_the_hollow_stays_behind_its_edge() -> void:
	var story: Node3D = auto_free(Node3D.new())
	add_child(story)
	BearStory.build_tree(story, AT)
	var dark := _pictures(story, "scenery/mother_tree_dark")
	assert_int(dark.size()).is_equal(2)
	for inside in dark:
		_check_together(inside, _pictures(story, "scenery/mother_tree")[0])
		_check_hides_nobody(inside, AT + Reunion.INSIDE)
