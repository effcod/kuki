extends "res://tests/finale_view_suite.gd"
## Obraz závěru hry: fotka na zdi, rozzářené postavy, záběry a ráno.

const COMPUTER := 16.0 / 9.0
const WIDEST := 20.0 / 9.0
## Volná stěna na obrázku domečku: mezi rohem a starou fotografií, pod lucernou a nad pírkem.
const FREE_WALL := Rect2(766, 453, 120, 143)


func _is_in_picture(point: Vector3, wide: float) -> bool:
	var camera := _main._camera
	var most := tan(deg_to_rad(camera.fov / 2.0))
	var seen := camera.basis.inverse() * (point - camera.position)
	return absf(seen.y) < -seen.z * most and absf(seen.x) < -seen.z * most * wide


## Rohy fotky přepočtené na body obrázku domečku.
func _corners(photo: WallPhoto) -> Array[Vector2]:
	var house := Picture.texture("scenery/coop").get_size()
	var meters := Meadow.HOUSE_WIDTH / house.x
	var size := photo.texture.get_size() * photo.pixel_size / 2.0
	var home := _main.game.map.home
	var up := Vector3(0, cos(Picture.TILT), sin(Picture.TILT))
	var points: Array[Vector2] = []
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var place := photo.transform * Vector3(size.x * x, size.y * y, 0)
			var from := place - Vector3(home.x, Picture.LIFT, home.y)
			var right := from.x / meters + house.x / 2.0
			points.append(
				Vector2(right, house.y * (1.0 - Meadow.HOUSE_SINK) - from.dot(up) / meters)
			)
	return points


# 0–12 s


func test_wolf_puts_his_nose_into_the_photo() -> void:
	_begin()
	_play_to(11.8)
	var wolf := _main._company._wolf._body
	assert_bool(_is_in_picture(wolf.position + wolf.snout(), FinaleView.PHOTO_SIDE)).is_true()
	assert_float(wolf._lids.x).is_less(0.1)


## Na počítači i na nejširším telefonu jsou vidět všechny hlavy.
func test_the_whole_family_is_in_every_shot() -> void:
	_begin()
	for second: float in [2.0, 5.0, 8.0, 11.0, 13.0, 42.0, 46.0, 54.0, 60.0]:
		_play_to(second)
		var heads: Array[Vector3] = [_main._chick.position + Vector3(0, 1.1, 0)]
		heads.append(_main._company._friend.position + Vector3(0, 1.1, 0))
		heads.append(_view()._mother.position + Vector3(0, 1.9, 0))
		for wide: float in [COMPUTER, WIDEST]:
			for i in heads.size():
				(
					assert_bool(_is_in_picture(heads[i], wide))
					. override_failure_message("%.0f s, hlava %d není v záběru" % [second, i])
					. is_true()
				)


func test_family_hides_bars_and_shows_the_skip_button() -> void:
	_begin()
	_play_to(5.0)
	assert_bool(_main._hud.is_story).is_true()
	assert_bool(_main._controls.is_story).is_true()
	assert_bool(_home().visible).is_false()
	_main._controls.skip_pressed.emit()
	_step()
	_step()
	_main._show_ui()
	assert_object(_main.game.finale).is_null()
	assert_object(_main._finale).is_null()
	assert_bool(_main._hud.is_story).is_false()
	assert_bool(_main._controls.is_story).is_false()


# 12–16 s


func test_flash_freezes_the_picture_and_turns_it_into_a_photo() -> void:
	for id in CHICKS:
		_begin(id)
		_play_to(12.2)
		var screen := _view()._screen
		assert_float(screen.flash).is_greater(0.8)
		assert_float(screen.photo_shown).is_equal(0.0)
		var pose := _main._chick.crown()
		var camera := _main._camera.transform
		_play_to(13.8)
		assert_float(screen.flash).is_equal(0.0)
		assert_float(screen.photo_shown).is_equal(1.0)
		assert_vector(_main._chick.crown().origin).is_equal(pose.origin)
		assert_vector(_main._camera.transform.origin).is_equal_approx(
			camera.origin, Vector3.ONE * 0.05
		)
		assert_str(screen.photo.resource_path).contains("photo_family_%s" % id)
		_play_to(17.0)
		assert_float(screen.photo_shown).is_equal(0.0)


## Fotka vznikla ve hře nástrojem v repozitáři, pro každé hrané kuřátko jedna.
func test_photos_come_from_the_game() -> void:
	var catalog: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://assets/catalog.json")
	)
	for id in CHICKS:
		var record: Dictionary = catalog["scenery/photo_family_%s.png" % id]
		assert_str(record["tool"]).is_equal("tools/make_family_photo.sh")
		assert_str(record["license"]).is_equal("vlastní")


# 16–26 s


func test_chick_hangs_the_photo_next_to_the_old_one() -> void:
	for id in CHICKS:
		_begin(id)
		_play_to(15.0)
		assert_bool(_view()._photo.visible).is_false()
		_play_to(18.0)
		var photo := _view()._photo
		assert_bool(photo.visible).is_true()
		assert_float(photo.position.distance_to(_main._chick.position)).is_less(2.0)
		_play_to(25.0)
		assert_float(photo.position.distance_to(photo._on_wall.origin)).is_less(0.01)


func test_both_photos_are_whole_and_do_not_overlap() -> void:
	for id in CHICKS:
		_finish(id)
		_check_wall(id)
		_open(id)
		_step()
		_check_wall(id)


func _check_wall(id: StringName) -> void:
	var photo := _home()._photo
	assert_bool(photo.is_visible_in_tree()).is_true()
	assert_str(photo.texture.resource_path).contains("photo_family_%s" % id)
	for corner in _corners(photo):
		(
			assert_bool(FREE_WALL.has_point(corner))
			. override_failure_message("Roh fotky je na %s" % corner)
			. is_true()
		)


func test_no_new_photo_before_the_finale() -> void:
	_open()
	_step()
	assert_bool(_home()._photo.is_visible_in_tree()).is_false()
	assert_bool(_home()._mother.is_visible_in_tree()).is_false()
	assert_bool(_home()._feather.is_visible_in_tree()).is_false()


# 26–38 s


func test_the_three_who_are_together_light_up_one_after_another() -> void:
	var heroes: Dictionary[StringName, Vector3] = {
		&"red": Vector3(1, 0, 0), &"rainbow": Vector3(0, 1, 0)
	}
	for id in CHICKS:
		_begin(id)
		# Druhé kuřátko už na fotografii svítí, hráč s ním doma byl.
		_main.game.meadow.photo.restore(_main.game.chick.deeds)
		_play_to(25.0)
		assert_vector(_photo_light("lit")).is_equal(Vector3(1, 1, 0))
		assert_float(_photo_light("glow").length()).is_less(0.6)
		var friend := Vector3(1, 1, 0) - heroes[id]
		var shining: Array[Vector3] = [heroes[id], friend, Vector3(0, 0, 1)]
		var seconds: Array[float] = [28.0, 31.5, 35.5]
		for i in seconds.size():
			_play_to(seconds[i])
			assert_float(_photo_light("glow").dot(shining[i])).is_greater(0.9)
			assert_float(_photo_light("lit").z).is_equal(1.0 if i == 2 else 0.0)
		_play_to(39.0)
		assert_vector(_photo_light("lit")).is_equal(Vector3.ONE)


## Vyskočí jen ten, kdo je na řadě, a pod ním zůstane prázdné místo, ne druhá postava.
func test_who_lights_up_leaps_out_of_the_photo() -> void:
	var orders: Dictionary[StringName, Array] = {&"red": [0, 1, 2], &"rainbow": [1, 0, 2]}
	for id in CHICKS:
		_begin(id)
		_play_to(25.9)
		var photo := (_main._story as MeadowStory)._old_photo
		var starts: Array[float] = [26.0, 29.6, 33.2]
		for i in starts.size():
			var who: int = orders[id][i]
			var figure := photo._figures[who]
			(
				assert_bool(photo._figures.any(func(one: Sprite3D) -> bool: return one.visible))
				. is_false()
			)
			var highest := 0.0
			var biggest := 0.0
			var turned := 0.0
			while _time < starts[i] + 2.4:
				_play_to(_time + STEP)
				for other in photo._figures:
					assert_bool(other.visible and other != figure).is_false()
				if not figure.visible:
					continue
				var feet := Vector3(photo.FEET[who].x, 238.0 - photo.FEET[who].y, 0)
				var place := (
					(feet + Vector3(figure.offset.x, figure.offset.y, 0)) * figure.pixel_size
				)
				var moved := figure.transform * place - photo._rest * place
				var high := moved.dot(Picture.along())
				highest = maxf(highest, high)
				biggest = maxf(biggest, figure.scale.x)
				turned = maxf(turned, absf(figure.transform.basis.x.angle_to(Vector3.RIGHT)))
				if high > 0.03:
					assert_float(_photo_light("away")[who]).is_equal(1.0)
			assert_float(highest).is_between(0.05, 0.2)
			assert_float(biggest).is_greater(1.1)
			assert_float(turned).is_greater(0.08)
		assert_vector(_photo_light("away")).is_equal(Vector3.ZERO)


## Máma na fotografii stojí za kuřátky. Vyskočí celá i s bříškem a nohama a kuřátka zůstanou
## před ní, nic z ní nesmí být vyříznuté (H331).
func test_mother_leaps_out_whole_from_behind_the_chicks() -> void:
	_begin()
	_play_to(34.3)
	var photo := (_main._story as MeadowStory)._old_photo
	var figure := photo._figures[OldPhotoView.MOTHER]
	assert_bool(figure.visible).is_true()
	var paint: ShaderMaterial = figure.material_override
	assert_bool(paint.get_shader_parameter("has_whole")).is_true()
	# Obraz ví, o kolik se máma posunula, jinak by kuřátka před ní zakrývala jiné místo.
	var leap: Transform3D = paint.get_shader_parameter("leap")
	assert_bool((photo._rest * leap).is_equal_approx(figure.transform)).is_true()
	var whole: Texture2D = paint.get_shader_parameter("whole")
	var chicks: Texture2D = paint.get_shader_parameter("in_front")
	var mother := _pixels(whole)
	var in_front := _pixels(chicks)
	var masks := _pixels(Picture.texture(OldPhotoView.LIGHTS))
	assert_vector(mother.get_size()).is_equal(masks.get_size())
	# Bříško za bílým a za žlutým kuřátkem a noha za žlutým.
	for hidden: Vector2i in [Vector2i(132, 165), Vector2i(150, 175), Vector2i(154, 203)]:
		assert_float(mother.get_pixelv(hidden).a).is_greater(0.9)
		assert_float(in_front.get_pixelv(hidden).r).is_greater(0.9)
		assert_float(masks.get_pixelv(hidden).b).is_less(0.45)
	# Dolní kraj bříška a noha vedle kuřátek jsou vidět pořád.
	for seen: Vector2i in [Vector2i(190, 190), Vector2i(180, 204)]:
		assert_float(mother.get_pixelv(seen).a).is_greater(0.9)
		assert_float(in_front.get_pixelv(seen).r).is_less(0.1)
		assert_float(masks.get_pixelv(seen).b).is_greater(0.9)


func _pixels(texture: Texture2D) -> Image:
	var image := texture.get_image()
	if image.is_compressed():
		image.decompress()
	return image


## Kdo se od vysvobození druhého kuřátka domů nevrátil, vidí ho rozsvítit se až v závěru.
func test_friend_that_nobody_saw_yet_steps_out_of_the_shadow() -> void:
	for id in CHICKS:
		_begin(id)
		_play_to(29.0)
		assert_float(_photo_light("lit").dot(Vector3(1, 1, 0))).is_equal(1.0)
		_play_to(31.5)
		assert_vector(_photo_light("lit")).is_equal(Vector3(1, 1, 0))


func _photo_light(what: String) -> Vector3:
	return (_main._story as MeadowStory)._old_photo._light.get_shader_parameter(what)


## Místa jsou na výřezu staré fotografie: Juli, Maja, máma a ti, kdo zůstanou ve stínu.
func test_father_and_the_other_three_stay_in_the_dark() -> void:
	var masks := Picture.texture("scenery/photo_lights").get_image()
	masks.decompress()
	var juli := masks.get_pixel(28, 165)
	var maja := masks.get_pixel(62, 170)
	var mother := masks.get_pixel(190, 160)
	assert_bool(juli.r > 0.9 and juli.g < 0.3 and juli.b < 0.1).is_true()
	assert_bool(maja.g > 0.9 and maja.r < 0.3 and maja.b < 0.1).is_true()
	assert_bool(mother.b > 0.9 and mother.r < 0.1 and mother.g < 0.1).is_true()
	for place: Vector2i in [
		Vector2i(75, 75),
		Vector2i(90, 110),
		Vector2i(98, 180),
		Vector2i(120, 185),
		Vector2i(150, 195)
	]:
		var light := masks.get_pixelv(place)
		assert_float(maxf(light.r, maxf(light.g, light.b))).is_less(0.3)
		assert_float(light.a).is_greater(0.9)


# 38–50 s


func test_mother_covers_both_with_her_wings() -> void:
	_begin()
	for second: float in [11.0, 42.0, 49.0]:
		_play_to(second)
		assert_bool(_view()._mother.tucks_left).is_true()
		assert_bool(_view()._mother.tucks_right).is_true()
		assert_bool(_view()._mother.is_settled()).is_true()
	assert_vector(Finale.UNDER_WING).is_equal(MotherBody.CHICK_PLACE)


func test_sleeping_faces_are_not_covered() -> void:
	_begin()
	_play_to(44.0)
	var mother := BodyShape.new(_view()._mother)
	for body: ChickBody in [_main._chick, _main._company._friend]:
		var hidden := BodyShape.new(body).share_hidden_by(mother, [&"head"], mother.bones)
		assert_float(hidden).is_less(0.4)


func test_mother_sits_behind_the_railing() -> void:
	_begin()
	_play_to(10.0)
	assert_bool(_view()._rail.visible).is_false()
	_play_to(42.0)
	assert_bool(_view()._rail.visible).is_true()
	assert_bool(_view()._rail.no_depth_test).is_true()


# Potom


func test_mailbox_calls_until_the_feather_is_taken() -> void:
	_finish()
	assert_str(String(_home().bubbles()[0].icon)).is_equal("alert")
	assert_bool(_home()._feather.is_visible_in_tree()).is_true()
	assert_bool(_home()._mother.is_visible_in_tree()).is_true()
	_main.game.chick.position = _main.game.meadow.letter.at + Vector2(0, 0.9)
	_step()
	_main._show_ui()
	assert_str(String(_main._controls.action_icon)).is_equal("mailbox")
	_main.game.act()
	for _i in 45:
		_step()
	_main._show_ui()
	assert_str(String(_main._controls.action_icon)).is_empty()
	assert_array(_main._hud.things).contains([&"feather_green"])
	assert_array(_home().bubbles()).is_empty()
	assert_bool(_home()._feather.visible).is_false()
	assert_str(String(_main.game.chick.icon())).is_equal("photo_father")


## Doma leží hlavou k rodině, ráno v pelíšku zase tak, jako každý jiný den.
## Pokaždé leží rovně celý, nezkroutí se mu jen krk.
func test_wolf_sleeps_as_usual_in_the_morning() -> void:
	_begin()
	_play_to(20.0)
	assert_float(_wolf_turned(_main.game.wolf.character.facing)).is_less(0.05)
	_play_to(100.0)
	_step()
	assert_float(_wolf_turned(Vector2(-0.8, 0.6))).is_less(0.05)


## O kolik radiánů leží tělo vlka jinak, než má.
func _wolf_turned(facing: Vector2) -> float:
	var body := _main._company._wolf._body
	return absf(angle_difference(body._yaw, atan2(facing.x, facing.y)))


func test_leaving_to_menu_keeps_the_place() -> void:
	_begin()
	_play_to(30.0)
	var step := _main.game.finale.step()
	var lit := _photo_light("lit")
	_main.leave_to_menu()
	_open()
	_step()
	assert_str(String(_main.game.finale.step())).is_equal(String(step))
	assert_object(_view()).is_not_null()
	assert_vector(_photo_light("lit")).is_equal_approx(lit, Vector3.ONE * 0.2)
