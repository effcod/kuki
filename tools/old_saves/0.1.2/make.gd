extends SceneTree
## Zahraje hru 0.1.2 a v šesti místech příběhu si odloží její uloženou hru.
## godot --headless --path HRA -s res://tests/make.gd -- SLOZKA

const SAVE := "user://made.json"

var _folder: String


func _initialize() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	Game.rocks_dice = func() -> int: return 20120
	_start()
	_level_2()
	_after_trap()
	_before_finale()
	_finale()
	_after_finale()
	quit()


## Hned první ráno, ještě nic není hotové.
func _start() -> void:
	var bot := _open(&"red", DifficultyData.HARD)
	bot.play(func() -> bool: return bot.game.hatching == null)
	_keep(bot, "1_start")


## Má klíč, uklizené listí a jednu sloku písničky, spalo v hnízdě a vrátilo se pro něco na louku.
func _level_2() -> void:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.game.chick.nickname = "Bublinka"
	bot.sleeps_on = &"web_meadow"
	bot.play(func() -> bool: return bot.nights.has(&"web_meadow") and not bot.game.is_sleeping())
	bot.play(func() -> bool: return bot.has_seen(&"verse_done"))
	for pad: int in [1, 6]:
		var leaf := Vector2(bot.game.map.pads[pad].x, bot.game.map.pads[pad].y)
		bot.wait_for(func() -> bool: return not bot.is_busy(), 5.0)
		bot.step(bot.at().direction_to(leaf))
		bot.jump_and_land()
	bot.follow([StoryBot.SHORES[0]], 0.4)
	for map: StringName in [&"meadow", &"web_meadow"]:
		bot.travel_to(map)
	_keep(bot, "2_level_2")


## Past je otevřená, píšťalku ještě nemá.
func _after_trap() -> void:
	var bot := _open(&"red", DifficultyData.EASY)
	bot.loses_on = &"wolf_forest"
	bot.play(func() -> bool: return bot.has_seen(&"trap_opened"))
	_keep(bot, "3_after_trap")


## Medvěd je pryč, máma ještě v zavaleném stromě.
func _before_finale() -> void:
	var bot := _open(&"rainbow", DifficultyData.HARD)
	bot.play(func() -> bool: return bot.has_seen(&"bear_left"))
	_keep(bot, "4_before_finale")


## Přivítání skončilo, závěr ještě neběžel.
func _finale() -> void:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.play(func() -> bool: return bot.has_seen(&"family_met"))
	_keep(bot, "5_finale")


## Ráno po závěru, pírko je ještě ve schránce.
func _after_finale() -> void:
	var bot := _open(&"red", DifficultyData.HARD)
	bot.game.chick.nickname = "Žofka"
	bot.play(func() -> bool: return bot.game.chick.deeds.has(Finale.SEEN))
	_keep(bot, "6_after_finale")


func _open(chick: StringName, difficulty: StringName) -> StoryBot:
	SaveFile.new(SAVE).erase()
	var bot := StoryBot.new()
	bot.open(chick, difficulty, SAVE)
	return bot


func _keep(bot: StoryBot, name: String) -> void:
	if not bot.is_ok():
		push_error("%s: %s" % [name, bot.trouble])
		return
	DirAccess.copy_absolute(SAVE, _folder.path_join(name + ".json"))
	print("%s: %s, den %d" % [name, bot.where(), bot.game.clock.day])
