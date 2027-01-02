class_name StorySaves
extends RefCounted
## Uložené hry z různých míst příběhu pro testy, které začínají uprostřed. Jsou jen na jednom místě:
## kdo změní příběh, upraví je tady.

const ROCKS_SEED := 20120


## Hotový level 1, myška je doma a žába čeká s písničkou.
static func at_the_lake(verses: int = 0) -> SaveData:
	var saved := SaveData.new()
	saved.day = 2
	saved.quest_solved = true
	saved.water_cups = WaterQuest.NEEDED
	saved.water_done = true
	saved.poured_on = 2
	saved.thirsty_on = 4
	saved.stone_tries = StoneQuest.NEEDED
	saved.stone_rolled = true
	saved.stick_given = true
	saved.stick = Vector2(6.0, -2.4)
	saved.stump_open = true
	saved.sickle_taken = true
	saved.meadow_cuts = Level.CUTS_NEEDED
	saved.map = &"web_meadow"
	saved.things = [&"sickle", Reunion.FEATHER, &"key"]
	saved.web_cuts = WebLevel.WEB_CUTS
	saved.nest_shown = true
	saved.key_given = true
	saved.spider_home = true
	saved.frog_verses = verses
	saved.deeds = [FamilyFeather.FOUND, WebLevel.MOUSE_FREE, &"leaves_cleared"]
	saved.rocks_seed = ROCKS_SEED
	return saved


## Past je otevřená, píšťalku vlk ještě nedal a druhé kuřátko čeká v roští.
static func after_the_trap() -> SaveData:
	var saved := at_the_lake(3)
	saved.energy = 0.9225
	saved.jump_skill = 0.36
	saved.map = &"wolf_forest"
	saved.things = [Reunion.FEATHER]
	saved.deeds.append_array([&"saw_forest", &"branch_cut", &"wolf_fed", &"trap_open"])
	return saved


## Medvěd utekl, máma je pořád ve stromě.
static func before_the_finale() -> SaveData:
	var saved := after_the_trap()
	saved.map = &"bear_forest"
	saved.things = [Reunion.FEATHER, &"whistle"]
	saved.nights_outside = 1
	saved.deeds.append_array([&"wolf_free", Friend.FREE, FallenLog.TRIED])
	saved.deeds.append_array([FreeWolf.CALLED, BearLevel.BEAR_GONE])
	return saved


## Máma je venku, po načtení hned začne závěr.
static func at_the_finale() -> SaveData:
	var saved := before_the_finale()
	saved.things = [&"whistle"]
	saved.hearts = Hearts.MOST
	saved.most_hearts = Hearts.MOST
	saved.deeds.append(BearLevel.MOTHER)
	return saved


## Ráno po závěru.
static func after_the_finale() -> SaveData:
	var saved := at_the_finale()
	saved.day = 3
	saved.map = &"meadow"
	saved.nights_outside = 0
	saved.deeds.append(Finale.SEEN)
	return saved


static func put(saved: SaveData, path: String = GameFixture.save_path()) -> void:
	SaveFile.new(path).write(saved)
