extends GdUnitTestSuite
## Velké soubory první mapy se načtou předem a mapa je pak najde v paměti.


func test_all_files_exist() -> void:
	for file in Ahead.FILES:
		assert_bool(ResourceLoader.exists(file)).override_failure_message(file).is_true()


func test_files_wait_in_memory() -> void:
	Ahead.start()
	Ahead.take()
	for file in Ahead.FILES:
		assert_bool(ResourceLoader.has_cached(file)).override_failure_message(file).is_true()


func test_second_start_loads_nothing_again() -> void:
	Ahead.start()
	Ahead.take()
	var kept := Ahead._kept.size()
	Ahead.start()
	Ahead.take()
	assert_int(Ahead._kept.size()).is_equal(kept)
