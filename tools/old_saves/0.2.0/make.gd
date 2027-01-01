extends SceneTree
## Zahraje hru 0.2.0 a v šesti chvílích si odloží její uloženou hru. Jsou schválně nepříjemné:
## večer, skoro bez energie, s jedním srdíčkem nebo s duhovou žížalkou v bříšku.
## godot --headless --path HRA -s res://tests/make.gd -- SLOZKA [JMENO...]

const PlayfulBot := preload("res://tests/playful_bot.gd")
const SAVE := "user://made.json"

var _folder: String
var _failed: bool = false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	Game.rocks_dice = func() -> int: return 20200
	var games: Dictionary[String, Callable] = {
		"1_first_morning": _first_morning,
		"2_meadow_evening": _meadow_evening,
		"3_web_tired": _web_tired,
		"4_wolf_asleep": _wolf_asleep,
		"5_bear_defeat": _bear_defeat,
		"6_finished": _finished,
	}
	for name in games:
		if args.size() == 1 or args.has(name):
			var bot: PlayfulBot = games[name].call()
			_keep(bot, name)
	quit(1 if _failed else 0)


## Kuřátko se vylíhlo a hráč s ním ještě nevykročil.
func _first_morning() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.EASY)
	bot.play(func() -> bool: return bot.game.hatching == null)
	return bot


## Večer na louce: natrénovaný skok i let, záhony vyjedené, v zobáčku dřívko pro veverku
## a právě snědená duhová žížalka.
func _meadow_evening() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.HARD)
	bot.game.chick.nickname = "Žofka"
	bot.trains_on = &"meadow"
	bot.play(func() -> bool: return bot.game.chick.carrying == &"stick")
	bot.eat_everything()
	bot.wait_until(DayClock.DUSK)
	while bot.is_ok() and not bot.has_seen(&"rainbow_worm_found"):
		bot.roll_a_rock()
	return bot


## Uprostřed žabí písničky, po noci v hnízdě, večer a skoro bez energie.
func _web_tired() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.EASY)
	bot.trains_on = &"meadow"
	bot.sleeps_on = &"web_meadow"
	bot.play(func() -> bool: return bot.nights.has(&"web_meadow") and not bot.game.is_sleeping())
	bot.play(func() -> bool: return bot.has_seen(&"verse_done"))
	bot.return_to_shore()
	bot.walk_to(bot.spot_by(bot.place(&"bed") + Vector2(3, 0), 1.0))
	bot.tire(0.25)
	bot.wait_until(DayClock.DUSK)
	bot.roll_a_rock()
	if bot.game.level.rocks.places == bot.game.level.rocks.rocks:
		bot.give_up("Kámen se neodvalil")
	return bot


## Vlk mu s posledním srdíčkem dává píšťalku a ono přitom únavou usne.
func _wolf_asleep() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.HARD)
	bot.play(func() -> bool: return bot.game.chick.things.has(&"rod"))
	bot.lose_hearts(bot.place(&"wolf"), 1.65, 1)
	bot.play(func() -> bool: return bot.has_seen(&"fish_thrown"))
	bot.tire(0.02)
	bot.play(func() -> bool: return bot.has_seen(&"trap_opened"))
	bot.tire(0.003)
	var wolf := bot.game.wolf.character.brain
	bot.wait_for(func() -> bool: return wolf.current != null and wolf.current.kind == &"give", 20.0)
	bot.tire(0.0)
	bot.wait_for(func() -> bool: return bot.has_seen(FreeWolf.GIFT), 2.0)
	if not bot.game.is_sleeping():
		bot.give_up("Píšťalku dostalo vzhůru")
	return bot


## Večer ho medvěd připravil o všechna srdíčka, začíná znovu u vchodu a je unavené.
func _bear_defeat() -> PlayfulBot:
	var bot := _open(&"rainbow", DifficultyData.HARD)
	bot.game.chick.nickname = "Bublinka"
	bot.trains_on = &"meadow"
	bot.play(func() -> bool: return bot.has_seen(&"feather_found"))
	bot.tire(0.2)
	bot.wait_until(DayClock.DUSK)
	bot.lose_all(Vector2.ZERO, 1.9)
	bot.wait_for(func() -> bool: return not bot.game.is_defeated(), 10.0)
	return bot


## Dohraný příběh. Kuřátko si hraje dál, umí létat a večer se vrátilo na louku.
func _finished() -> PlayfulBot:
	var bot := _open(&"red", DifficultyData.EASY)
	bot.play(func() -> bool: return bot.game.chick.deeds.has(Letter.ENDED))
	bot.trains_on = &"meadow"
	bot.play(func() -> bool: return bot.trains_on.is_empty())
	bot.travel_to(&"web_meadow")
	bot.wait_until(DayClock.DUSK)
	bot.travel_to(&"meadow")
	return bot


func _open(chick: StringName, difficulty: StringName) -> PlayfulBot:
	SaveFile.new(SAVE).erase()
	var bot := PlayfulBot.new()
	bot.open(chick, difficulty, SAVE)
	return bot


func _keep(bot: PlayfulBot, name: String) -> void:
	if not bot.is_ok():
		_failed = true
		push_error("%s: %s" % [name, bot.trouble])
		return
	DirAccess.copy_absolute(SAVE, _folder.path_join(name + ".json"))
	var clock := bot.game.clock
	var energy := bot.game.chick.energy.value
	print("%s: %s, den %d %.2f, energie %.3f" % [name, bot.where(), clock.day, clock.time, energy])
