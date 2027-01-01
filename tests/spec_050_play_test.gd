extends GdUnitTestSuite
## Celá hra od vajíčka do konce jen ťukáním (docs/specs/050-tap-things.md), bez joysticku.
## Z tlačítek je potřeba jen skok pod úlem a první hrábnutí v trávě.

const WIDE := Vector2i(1600, 720)
## Na co všechno se cestou musí aspoň jednou ťuknout.
const NEEDED: Array[StringName] = [
	&"ground",
	&"water",
	&"bowl",
	&"stone",
	&"stick",
	&"tree",
	&"stump",
	&"grass",
	&"home",
	&"dug",
	&"gate",
	&"mouse",
	&"leaves",
	&"pad",
	&"white_feather",
	&"bush",
	&"trapped_wolf",
	&"log",
	&"hive",
	&"mailbox"
]

var _bot: TapBot
var _size: Vector2i


func before_test() -> void:
	GameFixture.forget_everything()
	_size = get_tree().root.size


func after_test() -> void:
	_bot.close()
	get_tree().root.size = _size
	WalkHint.uses_fingers = OS.has_feature("mobile")
	GameFixture.forget_everything()


func test_whole_game_by_tapping_only() -> void:
	get_tree().root.size = WIDE
	_bot = TapBot.new(self)
	_bot.limit = 1800.0
	_bot.sleeps_on = &"meadow"
	_bot.open(&"rainbow", DifficultyData.EASY, GameFixture.save_path())
	var was_hungry := false
	while _bot.is_ok() and not _is_done():
		# Kdo se vyspí v posteli, v lehčí hře hlad mít nemusí. Ve druhém levelu ho proto dostane,
		# ale až tam, kde místo nenabízí nic jiného. U pavučiny se hrabat nedá.
		if not was_hungry and _bot.where() == &"web_meadow" and _bot.offered().is_empty():
			was_hungry = true
			_bot.game.chick.energy.value = 0.0
		# Bez snímků enginu by se nahromadila práce za celou hru, viz MainButtonPlaySuite.
		var pause := _bot.seconds + 10.0
		_bot.play(func() -> bool: return _is_done() or _bot.seconds >= pause)
		await get_tree().process_frame
	assert_str(_bot.trouble).is_empty()
	assert_array(_bot.taps.keys()).contains(NEEDED)
	assert_array(_bot.pressed.keys()).contains_exactly_in_any_order([&"jump", ChickActions.GRASS])


func _is_done() -> bool:
	return _bot.game.chick.deeds.has(Letter.ENDED)
