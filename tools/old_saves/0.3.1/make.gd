extends SceneTree
## Zahraje hru 0.3.1 a v devíti chvílích si odloží její uloženou hru. Čtyři z nich jsou uprostřed
## toho, co je od 0.3.2 kratší: druhá voda ze tří, páté strčení z osmi, druhé říznutí ze tří a les
## bez medvěda těsně před přivítáním s mámou.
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
		"1_two_waters": _two_waters,
		"2_stone_pushed": _stone_pushed,
		"3_web_cut": _web_cut,
		"4_grass_house": _grass_house,
		"5_white_feather": _white_feather,
		"6_wolf_trapped": _wolf_trapped,
		"7_bear_defeat": _bear_defeat,
		"8_before_mother": _before_mother,
		"9_finished": _finished,
	}
	for name in games:
		if args.size() == 1 or args.has(name):
			var bot: PlayfulBot = games[name].call()
			_keep(bot, name)
	quit(1 if _failed else 0)


## Louka po probdělé noci, veverka má dvě vody ze tří.
func _two_waters() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.HARD)
	bot.game.chick.nickname = "Žofka"
	bot.play(func() -> bool: return bot.game.meadow.water.cups == 2)
	bot.wait_for_morning()
	bot.save_by_a_rock()
	return bot


## Pětkrát strčilo do kamene s dřívkem a šlo zkusit jiný.
func _stone_pushed() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.play(func() -> bool: return bot.game.meadow.stone_quest.tries == 5)
	bot.save_by_a_rock()
	return bot


## Dvakrát řízlo do pavučiny, myška v ní pořád visí.
func _web_cut() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.EASY)
	bot.play(
		func() -> bool:
			return bot.where() == &"web_meadow" and (bot.game.level as WebLevel).web_cuts == 2
	)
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


## Bílé pírko, natrénovaný skok i let a první mávnutí. Vyspalo se v domečku.
func _white_feather() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.EASY)
	_train(bot)
	bot.play(func() -> bool: return bot.has_seen(WhiteFeather.FOUND))
	while bot.is_ok() and not bot.has_seen(WhiteFeather.FLAPPED):
		bot.fly()
	bot.wait_until(DayClock.DUSK)
	# Pírko je za jezerem, domeček před ním.
	while bot.is_ok() and not bot._cross_to(bot.place(WebLevel.BED)):
		bot.step()
	bot.play(func() -> bool: return bot.nights.has(&"web_meadow") and not bot.game.is_sleeping())
	return bot


## U vlka v pasti s prutem a posledním srdíčkem, unavené. Pírko má a ještě nemávlo. Pod kamenem
## našlo žížalku a nechalo ji v důlku.
func _wolf_trapped() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.HARD)
	bot.play(func() -> bool: return bot.game.chick.things.has(&"rod"))
	bot.lose_hearts(bot.place(&"wolf"), 1.65, 1)
	bot.tire(0.1)
	bot.leaves_worms = true
	bot.save_by_a_rock()
	return bot


## Po dvou nocích venku ho medvěd připravil o všechna srdíčka.
func _bear_defeat() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.HARD)
	_train(bot)
	bot.sleeps_on = &"wolf_forest"
	bot.play(func() -> bool: return bot.has_seen(&"feather_found"))
	bot.sleeps_on = &"bear_forest"
	bot.play(func() -> bool: return bot.nights.has(&"bear_forest") and not bot.game.is_sleeping())
	bot.lose_all(Vector2.ZERO, 1.9)
	bot.wait_for(func() -> bool: return not bot.game.is_defeated(), 10.0)
	return bot


## Medvěda právě vyhnaly včely, vlk běží ke kládě a přivítání ještě nezačalo.
func _before_mother() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.HARD)
	bot.play(func() -> bool: return bot.has_seen(&"bear_left"))
	if (bot.game.level as BearLevel).reunion.is_on():
		bot.give_up("Přivítání už běží")
	return bot


## Dohraný příběh bez bílého pírka. Kuřátko se vrátilo na louku.
func _finished() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.takes_white_feather = false
	bot.play(func() -> bool: return bot.game.chick.deeds.has(Letter.ENDED))
	bot.travel_to(&"web_meadow")
	bot.travel_to(&"meadow")
	return bot


func _train(bot: PlayfulBot) -> void:
	bot.trains_on = &"meadow"
	bot.play(func() -> bool: return bot.game.hatching == null and bot.trains_on.is_empty())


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
	print(
		(
			"%s: %s, den %d %.2f, energie %.3f, pírek %d"
			% [
				name,
				bot.where(),
				clock.day,
				clock.time,
				bot.game.chick.energy.value,
				bot.game.chick.leap.feathers
			]
		)
	)
