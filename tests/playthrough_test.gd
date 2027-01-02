extends GdUnitTestSuite
## Celá hra v kuse za obě kuřátka a obě náročnosti (docs/specs/040-safety-net.md). Den je opravdu
## dlouhý, nic se nepřeskakuje a hráč smí jen to, co dítě: chodit a mačkat tlačítka.

const LONGEST := 1500.0
## Co se musí stát, v tomhle pořadí. Po ztrátě srdíček se něco stane znovu, počítá se poprvé.
const STORY: Array[StringName] = [
	&"egg_opened",
	&"thirst_gone",
	&"stone_rolled",
	&"stick_given",
	&"board_placed",
	&"sickle_found",
	&"feather_found",
	&"grass_opened",
	&"mouse_freed",
	&"key_given",
	&"leaves_cleared",
	&"song_done",
	&"rod_made",
	&"fish_caught",
	&"fish_thrown",
	&"trap_opened",
	&"friend_came_out",
	&"log_budged",
	&"hive_fell",
	&"bear_left",
	&"log_moved",
	&"heart_gained",
	&"family_met",
	&"photo_flashed",
	&"green_feather_found",
	&"story_ended"
]

var _bot: StoryBot


## Jde jen za příběhem: nejí, nehladí se, bílé pírko mine a spát nechodí. Usne, leda když ho uspí
## hra sama.
class HurriedBot:
	extends StoryBot

	func _food() -> NextStep:
		return null

	func _may_pet() -> bool:
		return false

	func _is_bedtime() -> bool:
		return false


## Jen tady po cestě běhají broučci jako ve hře. Náhodu jim nastaví SameDice.
func before() -> void:
	Game.beetles_on_map = Tuning.BEETLES_ON_MAP


func before_test() -> void:
	GameFixture.forget_save()
	_bot = StoryBot.new()
	_bot.limit = LONGEST


func after() -> void:
	Game.beetles_on_map = 0
	GameFixture.forget_save()


## Noc v domečku, porážka od medvěda, načtení po klíči.
func test_red_chick_finishes_the_easy_game() -> void:
	_bot.sleeps_on = &"meadow"
	_bot.restarts_after = &"key_given"
	_bot.loses_on = &"bear_forest"
	_finish(&"red", DifficultyData.EASY)
	_check(&"meadow", &"log_budged")


## Noc v hnízdě, porážka od pavouka, načtení po srpu. Medvědí les potichu a bez vlka.
func test_red_chick_finishes_the_hard_game() -> void:
	_bot.restarts_after = &"sickle_found"
	_bot.loses_on = &"web_meadow"
	_bot.goes_quietly = true
	_bot.sleeps_on = &"web_meadow"
	_finish(&"red", DifficultyData.HARD)
	_check(&"web_meadow", &"mouse_freed")


## Noc venku, porážka od vlka v pasti, načtení, než vlk stihne dát píšťalku. Medvědí les potichu.
func test_rainbow_chick_finishes_the_easy_game() -> void:
	_bot.loses_on = &"wolf_forest"
	_bot.goes_quietly = true
	_bot.restarts_after = &"trap_opened"
	_bot.sleeps_on = &"wolf_forest"
	_finish(&"rainbow", DifficultyData.EASY)
	_check(&"wolf_forest", &"rod_made")


## Noc v medvědím lese, porážka od medvěda, načtení s rybou.
func test_rainbow_chick_finishes_the_hard_game() -> void:
	_bot.restarts_after = &"fish_caught"
	_bot.sleeps_on = &"bear_forest"
	_bot.loses_on = &"bear_forest"
	_finish(&"rainbow", DifficultyData.HARD)
	_check(&"bear_forest", &"log_budged")


## Kdo nejí a nechodí spát, hru dohraje taky. Těžší hra bere energie víc a kuřátko, kterému nikdo
## nepomůže z vajíčka, začíná hladové.
func test_hungry_chick_that_never_goes_to_bed_finishes_the_hard_game() -> void:
	_bot = HurriedBot.new()
	_bot.limit = LONGEST
	_bot.helps_to_hatch = false
	_bot.takes_white_feather = false
	# Na konci už je zase odpočaté, další ráno po závěru totiž začíná s plnou energií.
	var least: Array[float] = [Energy.FULL]
	_bot.after_tick = func() -> void: least[0] = minf(least[0], _bot.game.chick.energy.value)
	_finish(&"red", DifficultyData.HARD)
	var happened := _bot.seen.keys().filter(func(kind: StringName) -> bool: return STORY.has(kind))
	assert_array(happened).is_equal(STORY)
	assert_int(_bot.game.chick.leap.feathers).is_equal(0)
	assert_float(least[0]).is_less(Tuning.HUNGER_BLINKS_BELOW)
	assert_array(_bot.seen.keys()).not_contains([DugGround.DUG, &"worm_found"])


func _finish(chick: StringName, difficulty: StringName) -> void:
	_bot.open(chick, difficulty, GameFixture.save_path())
	assert_float(_bot.game.clock.day_seconds).is_equal(DayClock.DAY_SECONDS)
	_bot.play(func() -> bool: return _bot.game.chick.deeds.has(Letter.ENDED))
	assert_str(_bot.trouble).is_empty()


## slept_on je mapa, na které kuřátko prospalo noc, again to, co po porážce muselo udělat znovu.
func _check(slept_on: StringName, again: StringName) -> void:
	var chick := _bot.game.chick
	var happened := _bot.seen.keys().filter(func(kind: StringName) -> bool: return STORY.has(kind))
	assert_array(happened).is_equal(STORY)
	assert_int(_bot.nights.get(slept_on, 0)).is_greater_equal(1)
	assert_int(_bot.game.clock.day).is_greater_equal(3)
	assert_int(_bot.defeats.size()).is_equal(1)
	assert_int(_bot.seen[again]).is_equal(2)
	assert_int(_bot.seen[FamilyFeather.FOUND]).is_equal(1)
	assert_bool(_bot.kept_after_restart).is_true()
	assert_int(chick.hearts.value).is_equal(4)
	assert_int(chick.leap.feathers).is_equal(Tuning.WHITE_FEATHERS)
	assert_array(chick.things).contains_exactly_in_any_order([&"whistle", &"feather_green"])
	# Kdo hru teď vypne, najde ji dohranou.
	_bot.restart()
	assert_array(_bot.game.chick.deeds).contains([Finale.SEEN, Letter.TAKEN, Letter.ENDED])
	assert_object(_bot.game.finale).is_null()
