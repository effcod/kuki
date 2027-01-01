extends GdUnitTestSuite
## Kde u okraje obrazu bublina je a jak velkou má šipku, jen z čísel,
## podle zadání docs/specs/044-who-needs-me.md.

const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720)]


func test_arrow_grows_only_behind_the_edge() -> void:
	var screen := Vector2(1280, 720)
	for row: Array in [[1280, 0.0], [1300, 0.5], [1320, 1.0]]:
		var x: float = row[0]
		var size: float = row[1]
		var arrow := ScreenEdge.arrow(ScreenEdge.hidden(Vector2(x, 300), screen))
		assert_float(arrow).is_equal_approx(size, 0.001)
	# Těsně za okrajem je bublina naproti zvířeti, daleko na čáře ze středu k němu.
	var near := ScreenEdge.hold(Vector2(1330, 300), 5.0, screen)
	assert_vector(near).is_equal_approx(Vector2(1234, 300), Vector2(3, 3))
	var far := ScreenEdge.hold(Vector2(640 + 5000, 360 - 1000), 4400.0, screen)
	assert_vector(far).is_equal_approx(Vector2(1204, 360 - 564 * 0.2), Vector2(0.1, 0.1))


## Ukazatel dne sahá od x = 954 a dolů do 81. Kdo je za ním, vidět není, stejně jako ten, komu by se
## v pruhu 45 bodů nahoře bublina nad hlavu nevešla.
func test_arrow_leads_to_somebody_behind_the_gauges() -> void:
	var screen := Vector2(1280, 720)
	var day: Array[Rect2] = [Rect2(954, 0, 326, 81)]
	for row: Array in [
		[Vector2(1100, 82), 0.0],
		[Vector2(1100, 61), 20.0],
		[Vector2(1100, 41), 40.0],
		[Vector2(1100, 5), 76.0],
		[Vector2(1275, 41), 40.0],
		[Vector2(960, 50), 6.0],
		[Vector2(700, 46), 0.0],
		[Vector2(700, 25), 20.0],
		[Vector2(700, -20), 65.0],
	]:
		var at: Vector2 = row[0]
		var away: float = row[1]
		var message := "z místa %s" % at
		var found := ScreenEdge.hidden(at, screen, day)
		assert_float(found).override_failure_message(message).is_equal_approx(away, 0.02)


## Dvě místa skoro stejně dobrá: bublina přeběhne, až když je to druhé lepší o 60 bodů.
func test_bubble_changes_its_place_only_for_a_much_better_one() -> void:
	var screen := Vector2(1280, 720)
	var wall: Array[Rect2] = [Rect2(540, 260, 200, 200)]
	var above := Vector2(640, 188)
	var below := Vector2(640, 532)
	for row: Array in [[330.0, above], [331.0, above], [389.0, above], [391.0, below]]:
		var y: float = row[0]
		var place: Vector2 = row[1]
		var free := HeadIcon.beside(Vector2(640, y), wall, screen, 72.0, 76.0, above)
		assert_vector(free).override_failure_message("%s: %s" % [y, free]).is_equal(place)


## Zvíře odchází z obrazu na kteroukoli stranu: bublina nikde neposkočí ani se nezmenší.
func test_bubble_slides_from_over_the_head_to_the_edge() -> void:
	for size in SCREENS:
		var screen := Vector2(size)
		for i in 48:
			var way := Vector2.from_angle(TAU * i / 48.0)
			var before := Vector2.INF
			var arrow := 0.0
			for far in range(0, 3000, 2):
				var body := screen / 2.0 + way * far
				var away := ScreenEdge.hidden(body, screen)
				var place := ScreenEdge.hold(body - Vector2(0, 70), away, screen)
				if before.is_finite():
					assert_float(place.distance_to(before)).is_less(6.0)
				assert_float(ScreenEdge.arrow(away)).is_greater_equal(arrow)
				arrow = ScreenEdge.arrow(away)
				before = place
