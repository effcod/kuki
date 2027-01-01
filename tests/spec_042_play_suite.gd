class_name MainButtonPlaySuite
extends GdUnitTestSuite
## Společná příprava sad spec_042_play_*: robot projde celou hru ve skutečné scéně.

const WIDE := Vector2i(1600, 720)
const LONGEST := 1800.0
## Co musí hráč v příběhu aspoň jednou zmáčknout. Všechno jde hlavním tlačítkem.
const NEEDED: Array[StringName] = [
	&"jump",
	&"drink",
	&"pour",
	&"push",
	&"stick",
	&"give",
	&"sickle",
	&"cut",
	&"dig",
	&"sleep",
	&"rod",
	&"bite",
	&"fish",
	&"key",
	&"whistle",
	&"mailbox"
]
## Všechno, co jde v příběhu získat.
const THINGS: Array[StringName] = [
	&"stick", &"sickle", &"key", &"rod", &"fish", &"whistle", &"feather", &"feather_green"
]
## Místo věcí, které přijdou v dalších verzích, ať je jich na obrazovce naráz devět.
const KEEPSAKES: Array[StringName] = [&"leaf", &"hive", &"joy", &"bear", &"mouse", &"wolf"]

var _bot: SceneBot
var _size: Vector2i


func before_test() -> void:
	GameFixture.forget_everything()
	_size = get_tree().root.size


func after_test() -> void:
	_bot.close()
	get_tree().root.size = _size
	WalkHint.uses_fingers = OS.has_feature("mobile")
	GameFixture.forget_everything()


func _play(
	how: SceneBot.Plays, chick: StringName, difficulty: StringName, more: Array[StringName] = []
) -> void:
	_bot = SceneBot.new(self, how)
	_bot.limit = LONGEST
	_bot.sleeps_on = &"meadow"
	_bot.open(chick, difficulty, GameFixture.save_path())
	_bot.game.chick.things.append_array(more)
	if how == SceneBot.Plays.TOUCH:
		assert_vector(_bot.controls().size).is_equal(Vector2(WIDE))
	while _bot.is_ok() and not _is_done():
		var pause := _bot.seconds + 10.0
		_bot.play(func() -> bool: return _is_done() or _bot.seconds >= pause)
		# Bez snímků enginu by se nahromadila práce za celou hru a její úklid trval déle než test.
		await get_tree().process_frame
	assert_str(_bot.trouble).is_empty()
	assert_array(_bot.pressed.keys()).contains(NEEDED)
	assert_array(_bot.taken).contains(THINGS)


func _is_done() -> bool:
	return _bot.game.chick.deeds.has(Letter.ENDED)
