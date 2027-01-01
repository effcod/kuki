extends SceneTree
## Zahraje hru 0.3.0 a v šesti chvílích si odloží její uloženou hru: s oběma bílými pírky, jen s tím
## z louky i bez nich, v travnatém domečku dřív, než myška stihla dát klíč, a dohranou.
## godot --headless --path HRA -s res://tests/make.gd -- SLOZKA [JMENO...]

const PlayfulBot := preload("res://tests/playful_bot.gd")
const SAVE := "user://made.json"

var _folder: String
var _failed: bool = false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	Game.rocks_dice = func() -> int: return 30300
	var games: Dictionary[String, Callable] = {
		"1_meadow_feather": _meadow_feather,
		"2_grass_house": _grass_house,
		"3_both_feathers": _both_feathers,
		"4_wolf_trapped": _wolf_trapped,
		"5_bear_defeat": _bear_defeat,
		"6_finished": _finished,
	}
	for name in games:
		if args.size() == 1 or args.has(name):
			var bot: PlayfulBot = games[name].call()
			_keep(bot, name)
	quit(1 if _failed else 0)


## Louka po probdělé noci: pírko z louky, první mávnutí a veverka ještě nemá dost vody.
func _meadow_feather() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.HARD)
	bot.game.chick.nickname = "Žofka"
	bot.play(func() -> bool: return bot.game.meadow.water.cups == 1)
	bot.take_feather()
	while bot.is_ok() and not bot.has_seen(&"flapped"):
		bot.fly()
	bot.wait_for_morning()
	bot.save_by_a_rock()
	return bot


## Myška ho večer dovedla k travnatému domečku a ono si v něm lehlo dřív, než mu dala klíč.
func _grass_house() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.game.chick.nickname = "Bublinka"
	bot.play(func() -> bool: return bot.has_seen(&"mouse_freed"))
	bot.wait_until(DayClock.DUSK)
	bot.play(func() -> bool: return bot.nights.has(&"web_meadow") and not bot.game.is_sleeping())
	if (bot.game.level as WebLevel).key_given:
		bot.give_up("Klíč dostalo dřív, než usnulo")
	return bot


## Obě pírka, natrénovaný skok i let. Má klíč, vyspalo se v domečku a na jezeře ještě nebylo.
func _both_feathers() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.EASY)
	_take_both(bot)
	bot.play(func() -> bool: return bot.game.chick.things.has(&"key"))
	bot.wait_until(DayClock.DUSK)
	bot.play(func() -> bool: return bot.nights.has(&"web_meadow") and not bot.game.is_sleeping())
	return bot


## U vlka v pasti s prutem a posledním srdíčkem, unavené. Pírko má jen z louky a ještě nemávlo.
func _wolf_trapped() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.HARD)
	bot.take_feather()
	bot.play(func() -> bool: return bot.game.chick.things.has(&"rod"))
	bot.lose_hearts(bot.place(&"wolf"), 1.65, 1)
	bot.tire(0.1)
	bot.save_by_a_rock()
	return bot


## Obě pírka. Po dvou nocích venku ho medvěd připravil o všechna srdíčka.
func _bear_defeat() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.HARD)
	_take_both(bot)
	bot.sleeps_on = &"wolf_forest"
	bot.play(func() -> bool: return bot.has_seen(&"feather_found"))
	bot.sleeps_on = &"bear_forest"
	bot.play(func() -> bool: return bot.nights.has(&"bear_forest") and not bot.game.is_sleeping())
	bot.lose_all(Vector2.ZERO, 1.9)
	bot.wait_for(func() -> bool: return not bot.game.is_defeated(), 10.0)
	return bot


## Dohraný příběh bez jediného pírka. Kuřátko se vrátilo na louku.
func _finished() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.leaves_feather = true
	bot.play(func() -> bool: return bot.game.chick.deeds.has(Letter.ENDED))
	bot.travel_to(&"web_meadow")
	bot.travel_to(&"meadow")
	return bot


func _take_both(bot: PlayfulBot) -> void:
	bot.trains_on = &"meadow"
	bot.play(func() -> bool: return bot.game.hatching == null and bot.trains_on.is_empty())
	bot.take_feather()
	bot.play(func() -> bool: return bot.where() == &"web_meadow")
	bot.take_feather()


func _open(chick: StringName, difficulty: StringName) -> PlayfulBot:
	SaveFile.new(SAVE).erase()
	var bot := PlayfulBot.new()
	bot.open(chick, difficulty, SAVE)
	bot.play(func() -> bool: return bot.game.hatching == null)
	return bot


func _keep(bot: PlayfulBot, name: String) -> void:
	if not bot.is_ok():
		_failed = true
		push_error("%s: %s" % [name, bot.trouble])
		return
	DirAccess.copy_absolute(SAVE, _folder.path_join(name + ".json"))
	var clock := bot.game.clock
	var energy := bot.game.chick.energy.value
	print(
		(
			"%s: %s, den %d %.2f, energie %.3f, pírek %d"
			% [name, bot.where(), clock.day, clock.time, energy, bot.game.chick.leap.feathers]
		)
	)
