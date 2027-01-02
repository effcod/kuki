extends ReunionViewSuite
## Odchod na úvodní obrazovku uprostřed přivítání, za obě kuřátka. Zbytek je v reunion_view_test.gd.
## Vlastní soubor má kvůli délce, viz verify.sh.


## Odchod do menu uprostřed a návrat: přivítání pokračuje od stejného místa.
func test_menu_in_the_middle_changes_nothing() -> void:
	for id in CHICKS:
		for step: StringName in [
			&"gather", &"hush", &"peek", &"run", &"hug", &"friend_heart", &"heart"
		]:
			_open(id)
			_run_to(step, 0.2)
			var game := _main.game
			_main.leave_to_menu()
			_main.free()
			_show_main()
			assert_object(_main.game).is_same(game)
			assert_bool(_level.is_leading).is_true()
			_run(TICK)
			var is_hidden := step in [&"gather", &"hush"]
			assert_bool(_mother() == null).is_equal(is_hidden)
			_run_to_end()
			assert_int(_main.game.chick.hearts.value).is_equal(4)
			await _next_frame()
