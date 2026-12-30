extends GdUnitTestSuite
## Splávek sám o sobě: kolik je času na klepnutí a co se stane při klepnutí jindy.
## Řádky tabulky ze zadání docs/specs/015-rod-and-fish.md.

## Do kolika vteřin musí rybu mít i ten, kdo jen mačká dokola.
const LONGEST_CATCH := 45.0


func _new_fishing(random_seed: int = 5) -> Fishing:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var fishing := Fishing.new(random, [0.9, 1.3, 1.8])
	fishing.cast(Vector2.ZERO)
	return fishing


func _until_bite(fishing: Fishing) -> float:
	var passed := 0.0
	while fishing.tick(0.01) != &"fish_bites":
		passed += 0.01
		assert_float(passed).is_less(5.0)
	return passed


## Kolik vteřin záběr vydrží.
func _length_of_bite(fishing: Fishing) -> float:
	_until_bite(fishing)
	var passed := 0.0
	while fishing.is_biting():
		fishing.tick(0.01)
		passed += 0.01
	return passed


func test_player_has_nine_tenths_of_a_second_and_more_after_failures() -> void:
	var fishing := _new_fishing()
	for seconds: float in [0.9, 0.9, 1.3, 1.3, 1.8, 1.8, 1.8]:
		assert_float(_length_of_bite(fishing)).is_equal_approx(seconds, 0.02)


## Klepnutí mimo záběr nic neubere a záběr kvůli němu nepřijde jindy (H132).
func test_tap_outside_a_bite_changes_nothing() -> void:
	var fishing := _new_fishing()
	var calm := _new_fishing()
	for tug in 3:
		_until_bite(calm)
		while not fishing.is_biting():
			assert_str(String(fishing.tap())).is_empty()
			fishing.tick(0.01)
		assert_int(fishing.tugs).is_equal(tug)
		assert_int(fishing.misses).is_equal(0)
		assert_float(fishing._left).is_equal(calm._left)
		var what := "fish_caught" if tug == 2 else "fish_tugged"
		assert_str(String(fishing.tap())).is_equal(what)
		calm.tap()


func test_missed_bite_keeps_what_the_player_already_has() -> void:
	var fishing := _new_fishing()
	for tug in 3:
		_length_of_bite(fishing)
		assert_int(fishing.misses).is_equal(tug + 1)
		assert_int(fishing.tugs).is_equal(tug)
		_until_bite(fishing)
		var what := "fish_caught" if tug == 2 else "fish_tugged"
		assert_str(String(fishing.tap())).is_equal(what)


## Kdo jen mačká pořád dokola, rybu chytí také, ať mačká jakkoli rychle.
func test_steady_tapping_always_catches_the_fish() -> void:
	for pause: float in [0.15, 0.3, 0.5, 0.8, 1.0, 1.3, 1.6, 2.0]:
		for random_seed in 40:
			var fishing := _new_fishing(random_seed)
			var passed := 0.0
			var next_tap := pause
			while fishing.tugs < Fishing.NEEDED and passed < LONGEST_CATCH:
				fishing.tick(0.01)
				passed += 0.01
				if passed >= next_tap:
					fishing.tap()
					next_tap += pause
			var message := "každých %s s, náhoda %d" % [pause, random_seed]
			assert_int(fishing.tugs).override_failure_message(message).is_equal(Fishing.NEEDED)


func test_random_waiting_comes_from_outside() -> void:
	assert_float(_until_bite(_new_fishing(1))).is_equal(_until_bite(_new_fishing(1)))
	assert_float(_until_bite(_new_fishing(1))).is_not_equal(_until_bite(_new_fishing(2)))
