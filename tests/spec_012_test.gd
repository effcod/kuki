extends GdUnitTestSuite
## Zadání 012: nadpis a motýlek na úvodní obrazovce.

const STEP := 1.0 / 30.0
const SCREEN := Vector2(1280, 720)


## Nadpis, který si pamatuje, jak velká písmena naposledy nakreslil.
class WatchedTitle:
	extends Title

	var sizes: Array[float] = []

	func _draw() -> void:
		sizes.clear()
		super()

	func _pop(t: float) -> float:
		sizes.append(super(t))
		return sizes[-1]


func _butterfly() -> Butterfly:
	var butterfly: Butterfly = auto_free(Butterfly.new())
	add_child(butterfly)
	butterfly.set_process(false)
	butterfly.size = SCREEN
	return butterfly


## Kolik vteřin trvá, než se motýlek ukáže, nebo zmizí.
func _seconds_until(butterfly: Butterfly, is_seen: bool) -> float:
	var seconds := 0.0
	while butterfly.visible != is_seen and seconds < 60.0:
		butterfly._process(STEP)
		seconds += STEP
	return seconds


## Nechá motýlka létat, dokud nebude u daného místa, a vrátí, kde právě je.
func _fly_over(butterfly: Butterfly, spot: Vector2) -> Vector2:
	for _i in 100:
		_seconds_until(butterfly, true)
		var flown := 0.0
		while butterfly.visible:
			if butterfly.place(flown).distance_to(spot) < 100.0:
				return butterfly.place(flown)
			butterfly._process(STEP)
			flown += STEP
	return Vector2.INF


func test_butterfly_flies_by_now_and_then() -> void:
	var butterfly := _butterfly()
	assert_bool(butterfly.visible).is_false()
	assert_float(_seconds_until(butterfly, true)).is_between(2.0, 4.0)
	# Přestávka je náhodná, meze ukáže až hodně průletů.
	for _i in 100:
		assert_float(_seconds_until(butterfly, false)).is_less(Butterfly.FLIGHT_SECONDS + 0.1)
		assert_float(_seconds_until(butterfly, true)).is_between(6.9, 15.1)


func test_butterfly_crosses_the_whole_screen() -> void:
	var butterfly := _butterfly()
	var directions: Dictionary[float, bool] = {}
	for _i in 30:
		_seconds_until(butterfly, true)
		var ends: Array[float] = [
			butterfly.place(0.0).x, butterfly.place(Butterfly.FLIGHT_SECONDS).x
		]
		directions[signf(ends[1] - ends[0])] = true
		ends.sort()
		assert_float(ends[0]).is_less(0.0)
		assert_float(ends[1]).is_greater(SCREEN.x)
		for part in 20:
			var at := butterfly.place(Butterfly.FLIGHT_SECONDS * part / 20.0)
			assert_float(at.y).is_between(0.0, SCREEN.y)
		_seconds_until(butterfly, false)
	assert_int(directions.size()).is_equal(2)


func test_chick_can_be_chosen_through_the_butterfly() -> void:
	var choose: Choose = auto_free((load("res://world/choose.tscn") as PackedScene).instantiate())
	choose.opens_game = false
	add_child(choose)
	# Rozehraná hra se otevře hned, bez otázky na náročnost.
	choose._games[&"rainbow"] = &"easy"
	await await_idle_frame()
	var butterfly := choose.find_children("*", "Butterfly", true, false)[0] as Butterfly
	butterfly.set_process(false)
	var touch := InputEventScreenTouch.new()
	touch.position = _fly_over(butterfly, choose.center_of(&"rainbow"))
	touch.pressed = true
	assert_bool(touch.position.is_finite()).is_true()
	choose.get_viewport().push_input(touch, true)
	assert_str(String(choose.chosen)).is_equal("rainbow")


func test_letters_jump_in_one_after_another_and_stay() -> void:
	var title: WatchedTitle = auto_free(WatchedTitle.new())
	add_child(title)
	title.set_process(false)
	var shown: Array[int] = []
	var has_overgrown := false
	for _i in 20:
		title._process(0.1)
		await await_idle_frame()
		var count := title.sizes.filter(func(size: float) -> bool: return size > 0.0).size()
		if not shown.has(count):
			shown.append(count)
		has_overgrown = has_overgrown or title.sizes[0] > 1.0
	assert_array(shown).is_equal([1, 2, 3, 4, 5])
	assert_bool(has_overgrown).is_true()
	assert_array(title.sizes).is_equal([1.0, 1.0, 1.0, 1.0, 1.0])
	assert_int(Title.TILTS.size()).is_equal(Title.LETTERS.size())
