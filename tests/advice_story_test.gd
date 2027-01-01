extends GdUnitTestSuite
## Rada u KAŽDÉHO kroku příběhu na všech čtyřech mapách (docs/specs/045-advice.md). Celou hru
## projde StoryBot, a než se do čeho pustí poprvé, 35 vteřin jen stojí. Kdo přidá do příběhu krok,
## musí ho naučit bota. Dokud k němu nepřidá i radu a místo sem do _expected(), test neprojde.
## Kde se má něco zmáčknout, tam bot po stopách i dojde a na konci to musí tlačítko nabízet.

const LONGEST_WAIT := 35.0
## O co se smí ukázané místo lišit od věci samotné.
const NEAR := 0.6
## Tolik před koncem stop se zastaví ten, kdo po nich jde.
const SHORT_OF := 0.3
## Kroky, u kterých se něco mačká a bot k nim po stopách dojde. K trávě ho pošle už veverka (H47),
## tu zkouší advice_obey_test.gd.
const PRESSED: Array[StringName] = [
	&"water",
	&"pour",
	&"stone",
	&"stick",
	&"give",
	&"sickle",
	&"web",
	&"bush",
	&"rod",
	&"feed",
	&"trap",
	&"log",
	&"mailbox"
]
## Cíle bota, ke kterým rada není, protože nejsou krokem příběhu. Pod listím je jen hnízdo na noc.
const NOT_STEPS: Array[String] = ["ven z domečku", "listí", "bílé pírko", "počkat na píšťalku"]
## Co leží pořád na stejném místě mapy.
const PLACES: Dictionary[String, StringName] = {
	"nakrmit vlka": &"wolf",
	"odemknout past": &"wolf",
	"pírko": &"feather",
	"kláda": &"log",
	"vlk ke kládě": &"log",
	"zavolat vlka": &"log",
	"úl": &"hive"
}
## Tady hráč na chvíli čeká na někoho jiného. Počítá se až od chvíle, kdy je zase na řadě.
const WAITS_FOR_OTHERS: Array[String] = ["srp z pařezu"]
const LONGEST_FOR_OTHERS := 45.0
## Vlk vezme kládu sám, když u kuřátka ještě je. Příběh tu pokračuje i tomu, kdo jen stojí.
const GOES_ON_ITSELF: Array[String] = ["vlk ke kládě"]
## Do těchhle kroků se bot nedostane, každý má vlastní test v next_step_test.gd.
const TESTED_ALONE: Array[StringName] = [&"board", &"haul"]


func after_test() -> void:
	GameFixture.forget_save()


func test_every_step_of_the_hard_game_gets_advice_in_time() -> void:
	_play(&"red", DifficultyData.HARD)


func test_every_step_of_the_easy_game_gets_advice_in_time() -> void:
	_play(&"rainbow", DifficultyData.EASY)


func _play(chick: StringName, difficulty: StringName) -> void:
	GameFixture.forget_save()
	var bot := StandingBot.new()
	bot.judge = _what_is_wrong
	bot.open(chick, difficulty, GameFixture.save_path())
	bot.play(func() -> bool: return bot.game.chick.deeds.has(Letter.ENDED))
	assert_str(bot.trouble).is_empty()
	assert_array(bot.problems).is_empty()
	var missing := NextStep.KINDS.filter(
		func(kind: StringName) -> bool: return not (kind in bot.kinds or kind in TESTED_ALONE)
	)
	assert_array(missing).is_empty()
	assert_array(bot.reached).contains(PRESSED)
	# Přejít dál se radí na každé mapě zvlášť, z medvědího lesa odvede závěr.
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest"]:
		assert_array(bot.asked).contains(["%s: na mapu" % map])


## Kde má být další krok, když si bot jde pro svůj cíl. Záměrně nepoužívá NextStep.
static func _expected(bot: StoryBot, goal: String) -> Vector2:
	var game := bot.game
	if goal == "na mapu":
		return game.map.gates[-1].place
	if PLACES.has(goal):
		return bot.place(PLACES[goal])
	var moving: Dictionary[String, Vector2] = {}
	if game.level is MeadowLevel:
		moving = {
			"nalít vodu": game.map.bowl,
			"kámen": game.meadow.stone.position,
			"dát dřívko": game.map.gift,
			"vzít dřívko": game.meadow.stick.position,
			"srp z pařezu": game.map.stump,
			"posekat trávu": game.map.exit,
			"schránka": game.meadow.letter.at
		}
	elif game.level is WebLevel:
		# Před pavučinu, za ní by kuřátko nebylo vidět.
		moving["pavučina"] = bot.place(&"web") + Vector2(0, 1.5)
		moving["za myškou"] = (game.level as WebLevel).mouse.position
		if not game.level.song.is_over():
			moving["písnička"] = bot._pad(game.level.song.next_pad())
	elif game.level is ForestLevel:
		var is_cut := (game.level as ForestLevel).is_branch_lying()
		moving["prut"] = bot.place(&"branch" if is_cut else &"bush")
	return moving.get(goal, Vector2.INF)


## Vede tam rada opravdu? Prázdné znamená, že ano.
static func _what_is_wrong(bot: StoryBot, goal: String, shown: Vector2) -> String:
	if goal in ["nabrat vodu", "ryba"]:
		var is_by_water := bot.game.map.water_distance(shown) <= 0.7
		return "" if is_by_water else "ukázala %s, a tam voda není" % shown
	var place := _expected(bot, goal)
	if not place.is_finite():
		return "je nový krok, přidej ho do NextStep a sem do _expected()"
	var gap := shown.distance_to(place)
	return "" if gap <= NEAR else "ukázala %s místo %s" % [shown, place]


## Před každým novým krokem příběhu si stoupne a počká, jestli mu někdo poradí.
class StandingBot:
	extends StoryBot

	var asked: Array[String] = []
	var kinds: Array[StringName] = []
	var problems: Array[String] = []
	## Řekne, co je na ukázaném místě špatně, viz _what_is_wrong().
	var judge: Callable
	## U kterých kroků už po stopách došel a tlačítko tam bylo.
	var reached: Array[StringName] = []
	var _shown := Vector2.INF
	var _told_by: StringName = &""

	func _init() -> void:
		after_tick = _keep_the_morning
		on_event = _notice
		limit = 3600.0

	## Hlad a noc by zdržovaly. Kdy se radí za šera, zkouší advice_test.gd.
	func _keep_the_morning() -> void:
		if game.finale == null and game.hatching == null:
			game.clock.time = minf(game.clock.time, 0.3)
			game.chick.energy.value = Energy.FULL

	func _notice(event: WorldEvent) -> void:
		# Vlk, který drží medvěda, ukazuje na úl sám, a veverka jednou denně na konec louky (H47).
		if event.kind in [Advice.SHOWN, Advice.THROWN, &"place_shown", &"bear_held"]:
			_shown = event.target
			_told_by = event.kind
			var next := NextStep.find(game.level, game.chick, game.wolf)
			if next and not next.kind in kinds:
				kinds.append(next.kind)

	func _aim(goal: String) -> void:
		super(goal)
		var name := goal.rstrip("0123456789.").strip_edges()
		if name.begins_with("na mapu"):
			name = "na mapu"
			if where() == &"web_meadow" and not game.level.song.is_over():
				# Nejdřív písnička, na tu se bot zeptá hned potom.
				return
		if name in NOT_STEPS:
			return
		var key := "%s: %s" % [where(), name]
		if name == "prut" and (game.level as ForestLevel).is_branch_lying():
			key += " ze země"
		if not key in asked:
			asked.append(key)
			_stand(name, key)

	func _stand(name: String, key: String) -> void:
		var level := game.level
		# Vlk ukázal na úl ve chvíli, kdy medvěda chytil, a od té doby ho drží.
		if name != "úl" or _told_by != Advice.WOLF_SHOWS:
			_shown = Vector2.INF
		var waited := 0.0
		var for_others := 0.0
		while waited <= LONGEST_WAIT and not _shown.is_finite() and is_free():
			step()
			if name in WAITS_FOR_OTHERS and NextStep.find(level, game.chick, game.wolf) == null:
				for_others += TICK
				waited = 0.0
			waited += TICK
			if for_others > LONGEST_FOR_OTHERS:
				break
		if name in GOES_ON_ITSELF and not is_free():
			return
		if not _shown.is_finite():
			problems.append("%s: rada nepřišla" % key)
			return
		var wrong: String = judge.call(self, name, _shown)
		if not wrong.is_empty():
			problems.append("%s: rada %s" % [key, wrong])
		elif game.advice.step and not game.advice.step.action.is_empty():
			_obey(key, game.advice.step.kind, game.advice.step.action)

	## Jde jen po stopách. Zastaví se kousek před koncem, dítě taky nedojde na centimetr.
	func _obey(key: String, kind: StringName, action: StringName) -> void:
		var points: Array[Vector2] = []
		points.assign(game.advice.way)
		var goal: Vector2 = points.pop_back()
		if not (_walk_along(points, 0.15) and _walk_along([goal], SHORT_OF)):
			problems.append("%s: po stopách se dojít nedá, stojí na %s" % [key, at()])
		elif game.main_action != action:
			problems.append("%s: na konci je %s, ne %s" % [key, game.main_action, action])
		elif not kind in reached:
			reached.append(kind)

	func _walk_along(points: Array[Vector2], near: float) -> bool:
		for point in points:
			var end := seconds + LONGEST_WAIT
			while at().distance_to(point) > near:
				if seconds > end or not is_free():
					return false
				step(Vector2.ZERO if _should_freeze() else at().direction_to(point))
		return true
