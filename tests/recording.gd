class_name Recording
extends RefCounted
## Záznam chování hry: co se kdy stalo a kde kdo byl. Se stejnou náhodou a stejným hráčem vyjde
## pokaždé stejně, takže rozdíl znamená, že se hra chová jinak. Uložené záznamy jsou
## v tests/records, porovnává je recording_test.gd a znovu je vyrobí tools/record.sh.

const FOLDER := "res://tests/records/"
const NAMES: Array[StringName] = [
	&"story_red_hard", &"story_rainbow_easy", &"spider", &"bear", &"friend", &"lake"
]
const SAVES := "res://tests/saves/0.1.2/"
## Po kolika krocích hry se píše, kdo kde je. Události se píšou ve svém kroku.
const EVERY := 5

var bot := StoryBot.new()
var lines := PackedStringArray()
var _step: int = 0
## Co se o kom napsalo naposledy. Kdo se nezměnil, znovu se nepíše.
var _last: Dictionary[String, String] = {}
var _path: String


func _init(path: String) -> void:
	_path = path
	bot.after_tick = _after_tick
	bot.on_event = _on_event
	bot.on_open = _on_open


## Odehraje pojmenovaný kus hry a vrátí jeho záznam.
func play(name: StringName) -> PackedStringArray:
	match name:
		&"story_red_hard":
			bot.helps_to_hatch = false
			bot.loses_on = &"web_meadow"
			bot.restarts_after = &"fish_caught"
			_play_story(&"red", DifficultyData.HARD)
		&"story_rainbow_easy":
			bot.loses_on = &"wolf_forest"
			bot.sleeps_on = &"web_meadow"
			bot.restarts_after = &"feather_found"
			_play_story(&"rainbow", DifficultyData.EASY)
		&"spider":
			_play_spider()
		&"bear":
			_play_bear()
		&"friend":
			_play_friend()
		&"lake":
			_play_lake()
	if not bot.is_ok():
		lines.append("Hráč se zasekl: " + bot.trouble)
	return lines


## První místo, kde se záznamy liší, a co se v něm liší. Prázdné znamená, že jsou stejné.
static func difference(was: PackedStringArray, now: PackedStringArray) -> String:
	for i in maxi(was.size(), now.size()):
		var old := was[i] if i < was.size() else "konec záznamu"
		var new := now[i] if i < now.size() else "konec záznamu"
		if old != new:
			var before := now.slice(maxi(0, i - 3), i)
			return (
				"První rozdíl je na řádku %d, krok %s.\n  mělo být: %s\n  je teď:   %s\nPředtím:\n  %s"
				% [i + 1, _step_of(old, new), old, new, "\n  ".join(before)]
			)
	return ""


## Krok, ve kterém se hra začala chovat jinak: ten dřívější z obou řádků.
static func _step_of(old: String, new: String) -> String:
	var steps: Array[int] = []
	for line: String in [old, new]:
		if line.get_slice(" ", 0).is_valid_int():
			steps.append(line.get_slice(" ", 0).to_int())
	if steps.is_empty():
		return "neznámý"
	var first: int = steps.min()
	return "%d (%.1f s hry)" % [first, first * BotPlayer.TICK]


static func load_lines(name: StringName) -> PackedStringArray:
	return FileAccess.get_file_as_string(FOLDER + name + ".txt").strip_edges().split("\n")


# --- co se hraje


func _play_story(chick: StringName, difficulty: StringName) -> void:
	bot.open(chick, difficulty, _path)
	bot.play(func() -> bool: return bot.game.chick.deeds.has(Letter.ENDED))


func _open(chick: StringName, difficulty: StringName, map: StringName) -> void:
	bot.open(chick, difficulty, _path)
	bot.game.hatching.skip()
	bot.step()
	bot.visit(map)


func _continue(save: String, chick: StringName, difficulty: StringName) -> void:
	DirAccess.copy_absolute(SAVES + save, _path)
	bot.open(chick, difficulty, _path)


## Juli ho vzbudí, uteče mu a v noci se k němu unavená vrátí. V lehčí hře jí jen uhýbá, u pelíšku
## usne a ráno odejde. V těžší ji kouše, usnout nestihne a přijde o srdíčka.
func _play_spider() -> void:
	for difficulty: StringName in DifficultyData.ALL:
		bot.seen.clear()
		_open(&"red", difficulty, &"web_meadow")
		var level := bot.game.level as WebLevel
		level.web_cuts = WebLevel.WEB_CUTS
		level.key_given = true
		level.nest_shown = true
		level.repair.settle()
		var den := bot.place(&"den")
		var home := bot.game.map.door
		bot.is_reckless = true
		bot.walk_to(den + Vector2(-1.4, 1.4), 0.3)
		bot.wait_for(
			func() -> bool: return bot.has_seen(&"spider_bit") or level.den.phase == &"waiting", 8.0
		)
		bot.wait_for(func() -> bool: return not bot.is_busy(), 5.0)
		bot.walk_to(den + Vector2(-9.0, 5.0), 0.3, 12.0)
		bot.walk_to(den + Vector2(-4.6, 2.0), 0.3)
		bot.wait(4.0)
		bot.walk_to(den + Vector2(1.0, 2.0), 0.3, 3.0)
		_get_tired_at_night()
		bot.wait(6.0)
		bot.walk_to(home, 0.5, 20.0)
		SaveFile.new(_path).erase()


## Vzbudí ho skokem a schová se, nechá se zasáhnout, zavolá vlka, usne u něj, přijde o srdíčka
## a hru načte.
func _play_bear() -> void:
	_open(&"rainbow", DifficultyData.HARD, &"wolf_forest")
	BearLevel.prepare(bot.game.chick)
	bot.visit(&"bear_forest")
	var level := bot.game.level as BearLevel
	var by_the_bear := level.bear.character.position + Vector2(-4.5, 3.0)
	bot.walk_to(by_the_bear, 0.3)
	bot.wake_the_bear()
	bot.flee()
	bot.is_reckless = true
	bot.walk_to(by_the_bear, 0.3)
	bot.wake_the_bear()
	bot.wait_for(func() -> bool: return bot.has_seen(&"clawed"), 12.0)
	bot.is_reckless = false
	bot.flee()
	bot.walk_to(by_the_bear, 0.3)
	bot.game.whistle()
	bot.wait_for(func() -> bool: return level.bear.phase == &"held", 12.0)
	bot.wait(3.0)
	bot.walk_to(bot.place(&"burrow_3"), 1.6, 15.0)
	bot.wait(25.0)
	bot.walk_to(by_the_bear, 0.3)
	bot.wake_the_bear()
	_get_tired_at_night()
	bot.wait(6.0)
	bot.lose_all(Vector2.ZERO, 1.9)
	bot.wait(4.0)
	bot.restart()
	bot.wait(3.0)


## S druhým kuřátkem a vlkem domů: chůze, skoky a lety, píšťalka, píp a kámen. Cestou vezme bílé
## pírko, doma s ním mávne ve dne i v noci, probdí svítání, další noc prospí a hru načte.
func _play_friend() -> void:
	_continue("3_after_trap.json", &"red", DifficultyData.EASY)
	var random := RandomNumberGenerator.new()
	random.seed = SameDice.SEED
	bot.wait(8.0)
	for map: StringName in [&"wolf_forest", &"web_meadow", &"meadow"]:
		bot.travel_to(map)
		if bot.game.level.offers_white_feather:
			bot.walk_to(bot.game.map.white_feather, 0.3)
			bot.wait(1.0)
		bot.wander(20.0, random)
		bot.game.whistle()
		bot.wait(6.0)
		bot.game.peep()
		bot.wander(8.0, random)
		bot.roll_a_rock()
	_fly_and_flap()
	bot.game.clock.time = DayClock.DAWN
	_fly_and_flap()
	bot.wander(Tuning.DAWN_SECONDS, random)
	bot.game.clock.time = DayClock.DUSK
	bot.play(func() -> bool: return bot.nights.has(&"meadow"))
	bot.wait(8.0)
	bot.restart()
	bot.wander(20.0, random)


## Na louce se rozběhne k vodě, vzlétne a mávne.
func _fly_and_flap() -> void:
	bot.walk_to(Vector2(-4.4, -1.0), 0.3)
	bot.wait(1.0)
	var way := bot.at().direction_to(bot.game.map.bowl)
	for _i in 45:
		bot.step(way)
	bot.press(&"jump")
	for _i in 12:
		bot.step(way)
	bot.press(&"jump")
	bot.wait_for(func() -> bool: return not bot.game.chick.leap.is_airborne(), 5.0)


## Nepřesný hráč na leknínech v těžší hře: před písničkou, v ní i po ní, z obou břehů. Hlídá, že
## se změnou lehčí hry (docs/specs/048-easier-pads.md) nezměnila. Nakonec na leknínu usne.
func _play_lake() -> void:
	for chick: StringName in [&"red", &"rainbow"]:
		for verses in 4:
			bot.seen.clear()
			bot.open(chick, DifficultyData.HARD, _path)
			var shore := 1 if verses == 3 and chick == &"red" else 0
			LakeMoves.start(bot, verses, shore)
			var moves := LakeMoves.new(bot, SameDice.SEED + verses)
			for _i in 40:
				moves.play()
			_get_tired_at_night()
			bot.wait(6.0)
			SaveFile.new(_path).erase()


## V noci samo usne jen kuřátko, které je unavené a stojí.
func _get_tired_at_night() -> void:
	bot.game.clock.time = DayClock.NIGHT
	bot.game.chick.energy.value = StoryBot.TIRED


# --- co se píše


## Co bylo v uložené hře. Desetinná čísla jen na setiny, verze se mění sama od sebe.
func _on_open() -> void:
	if not FileAccess.file_exists(_path):
		return
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path))
	saved.erase("version")
	for key: String in saved:
		if saved[key] is float:
			var number: float = saved[key]
			saved[key] = snappedf(number, 0.01)
	lines.append("%d načteno: %s" % [_step, JSON.stringify(saved)])


func _after_tick() -> void:
	_step += 1
	if _step % EVERY == 0:
		_write_down()


func _on_event(event: WorldEvent) -> void:
	# Kůra na kmenech šustí pořád a hru to nemění, záznam by byl jen delší.
	if event.kind == &"bark_rustled":
		return
	lines.append(
		"%d ! %s %s %d" % [_step + 1, event.kind, _place(event.position), roundi(event.loudness)]
	)


func _write_down() -> void:
	var game := bot.game
	var chick := game.chick
	var state := "%s den %d energie %.2f srdíčka %d/%d"
	_note(
		"hra",
		(
			state
			% [
				bot.where(),
				game.clock.day,
				chick.energy.value,
				chick.hearts.value,
				chick.hearts.most
			]
		)
	)
	_note("věci", " ".join(chick.things))
	_note(
		"skutky",
		"%d %s" % [chick.deeds.size(), &"" if chick.deeds.is_empty() else chick.deeds.back()]
	)
	_note("nabídka", game.context())
	_note_character("kuřátko", chick)
	_note_character("druhé", game.friend.chick, game.friend.is_shown())
	_note_character("vlk", game.wolf.character, game.wolf.is_shown())
	if game.level is MeadowLevel or game.finale:
		_note_character("veverka", game.meadow.squirrel)
		var mother := game.meadow.mother
		_note_character("máma", mother.character, mother.is_home() or game.finale != null)
	if game.level is WebLevel:
		var level := game.level as WebLevel
		_note_character("myška", level.mouse)
		_note_character("pavouk", level.spider, not level.repair.phase.is_empty())
	elif game.level is ForestLevel:
		var level := game.level as ForestLevel
		_note_character("vlk v pasti", level.wolf.character, not level.is_trap_open())
	elif game.level is BearLevel:
		var level := game.level as BearLevel
		_note_character("medvěd", level.bear.character, not level.bear.is_gone())
		_note_character("máma", level.reunion.mother, level.is_leading)


func _note_character(who: String, character: Character, is_here: bool = true) -> void:
	if not is_here:
		_note(who, "není")
		return
	var parts: Array[String] = [
		_place(character.position),
		"%d°" % roundi(rad_to_deg(character.facing.angle())),
		character.action(),
		character.icon()
	]
	if character.leap.is_airborne():
		parts.append("výška %.2f" % character.leap.height)
	_note(who, " ".join(parts).strip_edges())


func _note(what: String, state: String) -> void:
	if _last.get(what, "") != state:
		_last[what] = state
		lines.append("%d %s: %s" % [_step, what, state])


func _place(at: Vector2) -> String:
	return "%.2f;%.2f" % [at.x, at.y]
