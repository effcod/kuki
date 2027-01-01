extends GdUnitTestSuite
## Při chytání je nad kuřátkem jen řada tří rybek (H310), záběr je přesto dobře poznat.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const BY_POND := Vector2(-4.6, 5.4)
## Kdy je šero a měsíček jindy zve do postele.
const DUSK := 0.7
const ENERGY: Dictionary[StringName, float] = {&"": 1.0, &"worm": 0.05, &"sleep": 0.15}

var _main: Main
var _level: ForestLevel
var _rod: FishingView


func after_test() -> void:
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	if is_instance_valid(_main):
		_main.free()
	Main._paused.clear()
	GameFixture.forget_save()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	_main.opens_menu = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	var game := _main.game
	game.clock.day_seconds = 100000.0
	game.visit(&"wolf_forest")
	_main._show_map()
	_level = game.level as ForestLevel
	_rod = (_main._story as ForestStory)._fishing
	game.chick.things = [&"rod"]
	game.chick.remember(&"branch_cut")
	game.chick.position = BY_POND
	# Než si kuřátko všimne vlka a zase se uklidní.
	_step(4.0)


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)


## Co říkají bubliny u kuřátka: ta jeho a řada z rybaření. Prázdné jméno znamená, že není vidět.
func _shown() -> Array[StringName]:
	var shown: Array[StringName] = []
	for _i in 60:
		_main._show_ui()
	if _main._chick_icon.visible:
		shown.append(_main._chick_icon._kind)
	for icon: HeadIcon in _main._animal_icons.get_children():
		if icon.visible and absf(icon.position.x - _main._chick_icon.position.x) < 150.0:
			shown.append(icon._kind if icon._total == 0 else &"row")
	return shown


func test_only_the_row_of_fish_is_above_a_fishing_chick() -> void:
	for id in CHICKS:
		# Hlad i únava večer jindy mají nad kuřátkem svoji bublinu.
		for trouble: StringName in [&"", &"worm", &"sleep"]:
			_open(id)
			_main.game.chick.energy.value = ENERGY[trouble]
			_main.game.clock.time = DUSK if trouble == &"sleep" else 0.3
			# Žížalka se ukáže jen na chvíli, měsíček až po ní.
			_step(Hunger.SHOWN_SECONDS + 0.5 if trouble == &"sleep" else 0.2)
			var before: Array[StringName] = [trouble]
			assert_array(_shown()).is_equal(before if trouble else [] as Array[StringName])
			_main.game.act()
			_step(0.9)
			var bites := 0
			while bites < 3:
				var was := _level.fishing.is_biting()
				assert_bool(_level.is_fishing()).is_true()
				assert_array(_shown()).is_equal([&"row"] as Array[StringName])
				_step(0.1)
				if _level.fishing.is_biting() and not was:
					bites += 1


## Při záběru se potopí splávek, prut se ohne a kuřátko se zapře. Mimo záběr nic z toho.
func test_bite_is_clear_without_the_icon() -> void:
	for id in CHICKS:
		_open(id)
		_main.game.act()
		_step(0.9)
		var chick := _main._chick
		assert_float(chick.rod_turn).is_greater(ChickBody.ROD_PULLED)
		assert_float(_rod._dive).is_less(0.05)
		assert_str(String(_main._controls.action_icon)).is_empty()
		while not _level.fishing.is_biting():
			_step()
		_step(0.3)
		assert_float(chick.rod_turn).is_less(ChickBody.ROD_PULLED)
		assert_float(_rod._dive).is_greater(0.9)
		assert_str(String(_main._controls.action_icon)).is_equal("bite")
