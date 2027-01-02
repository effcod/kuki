class_name MischiefBot
extends StoryBot
## Jde příběhem jako StoryBot a mezitím zlobí: mačká všechno, ťuká, bloudí, usíná hladový, zavírá
## hru uprostřed činnosti. Přitom hlídá pravidla, která platí vždycky (docs/specs/084-replay.md).

## Jak často se místo dalšího kroku příběhu zlobí.
const WILD := 0.35
const BUTTONS: Array[StringName] = [&"act", &"dig", &"jump", &"pet", &"whistle"]
## Po kolika krocích se kontroluje, kde kuřátko stojí.
const LOOKS_EVERY := 15
## O kolik déle se na radu čeká, než má podle náročnosti přijít.
const LATE := 3.0
## Uloží se až s dalším důležitým krokem. Kdo hru zavře dřív, udělá to znovu, uváznout se tím nedá.
const SAVED_LATER: Array[StringName] = [
	WebLevel.MOUSE_FREE, &"leaves_cleared", FallenLog.TRIED, Friend.PEEKED, WhiteFeather.FLAPPED
]

## Co se pokazilo: popis a kolikrát. Jen první nález má místo a čas.
var findings: Dictionary[String, int] = {}
var restarts: int = 0
## Číslo semínka, podle kterého se nález přehraje znovu.
var dice: int
var obeyed: int = 0
var _random := RandomNumberGenerator.new()
var _steps: int = 0
## Otisk uložené hry, a co v tu chvíli kuřátko mělo a na které mapě byl jaký postup.
var _saved: int = 0
var _had: Array[StringName] = []
var _progress_on: Dictionary[StringName, Dictionary] = {}
## Mapy, které se po načtení ještě neotevřely, a jejich postup se proto nezkontroloval.
var _unchecked: Array[StringName] = []


func _init(seed_number: int) -> void:
	dice = seed_number
	_random.seed = seed_number


func report(what: String) -> void:
	if not findings.has(what):
		var when := "%s %s, den %d, %.0f s" % [where(), at(), game.clock.day, seconds]
		print("  NÁLEZ v semínku %d, %s: %s" % [dice, what, when])
	findings[what] = findings.get(what, 0) + 1


func step(way: Vector2 = Vector2.ZERO) -> void:
	super(way)
	_watch_saving()
	_steps += 1
	if _steps % LOOKS_EVERY == 0 and is_free():
		_check_place()


## Kuřátko je někde, odkud se dá odejít.
func _check_place() -> void:
	if not at().is_finite():
		report("kuřátko není nikde")
		return
	if game.chick.leap.is_airborne() or game.is_in_water() or game.level.song.holds(at()):
		return
	var walkable := Walkable.new(game.map)
	var walls := game.level.obstacles()
	for i in 16:
		var away := Vector2.from_angle(TAU * i / 16.0) * 0.1
		if not walkable.move(at(), away, game.chick.data.radius, walls).is_equal_approx(at()):
			return
	report("kuřátko se nemůže hnout")


func _think() -> void:
	if is_free() and _random.randf() < WILD:
		_misbehave()
		# Zlobením se krok příběhu mohl vrátit, pokusy se počítají znovu.
		_goal = ""
	if is_ok():
		super()


func _misbehave() -> void:
	match _random.randi_range(0, 9):
		0, 1:
			_mash()
		2:
			_wander()
		3:
			_tap_things()
		4:
			_come_close_to_danger()
		5:
			_close_and_open()
		6:
			_get_hungry_or_tired()
		_:
			_obey_advice()


func _somewhere() -> Vector2:
	return Vector2.from_angle(_random.randf() * TAU)


## Všechna tlačítka bez rozmyslu, chvílemi za chůze.
func _mash() -> void:
	for _i in _random.randi_range(3, 30):
		press(BUTTONS[_random.randi_range(0, BUTTONS.size() - 1)])
		var way := _somewhere() if _random.randf() < 0.4 else Vector2.ZERO
		for _k in _random.randi_range(1, 12):
			step(way)


func _wander() -> void:
	for _i in _random.randi_range(1, 4):
		var way := _somewhere()
		for _k in _random.randi_range(10, 60):
			step(way)


func _tap_things() -> void:
	for _i in _random.randi_range(1, 4):
		var things := game.tap_things
		if not is_free() or things.is_empty():
			return
		var goal: TapGoal = things[_random.randi_range(0, things.size() - 1)]
		goal.settle(goal.seen_at())
		game.go(goal)
		wait(_random.randf_range(0.2, 5.0))


## K jinému místu na mapě, i když je u něj pavouk nebo medvěd, a tam mačkat.
func _come_close_to_danger() -> void:
	is_reckless = true
	_come_near_something()
	is_reckless = false
	_mash()


func _come_near_something() -> void:
	var names := game.map.places.keys()
	var goal: Vector2 = game.map.places[names[_random.randi_range(0, names.size() - 1)]]
	walk_to(goal + _somewhere() * _random.randf_range(0.3, 2.0), 0.3, 8.0, is_reckless)


## Zavře hru třeba uprostřed činnosti. Načíst se musí všechno, co kuřátko mělo.
func _close_and_open() -> void:
	for _i in _random.randi_range(0, 15):
		press(BUTTONS[_random.randi_range(0, 2)])
		step()
	var before := game.chick.things + game.chick.deeds
	var map := where()
	restart()
	restarts += 1
	var after := game.chick.things + game.chick.deeds
	for name in before:
		# Ráno se samo neukládá, po načtení je zase předchozí den a důlky s ním.
		var is_hole := name.match(WormRocks.GONE % "*") or name.match("rock_*_growing_*")
		if not (after.has(name) or name in SAVED_LATER or is_hole):
			report("po načtení chybí %s" % name)
	for name in _had:
		if not after.has(name):
			report("po načtení chybí uložené %s" % name)
	# Závěr po nalezení mámy se po načtení schválně pouští doma na louce, ať se zavřelo kdekoli.
	var is_finale_at_home := game.finale != null and where() == Levels.FIRST
	if where() != map and not is_finale_at_home:
		report("po načtení je jiná mapa")
	_unchecked.assign(_progress_on.keys())
	_check_maps()


## Při každém uložení si opíše, jak na tom hra opravdu je. Ze SaveData to nečte, ztrátu při zápisu
## by tak nepoznal.
func _watch_saving() -> void:
	_check_maps()
	var content := game._progress.data.to_dictionary()
	# První krok a první písknutí se připíšou samy, zbytek hry se přitom neukládá.
	var deeds: Array[StringName] = game._progress.data.deeds.duplicate()
	deeds.erase(Progress.NOT_WALKED)
	deeds.erase(FreeWolf.CALLED)
	content["deeds"] = deeds
	var saved := content.hash()
	if saved == _saved:
		return
	_saved = saved
	_had = game.chick.things + game.chick.deeds
	_had.erase(Progress.NOT_WALKED)
	for map in game._levels:
		_progress_on[map] = _progress_of(game._levels[map])


## Mapa si uložený postup přečte, až když na ni kuřátko přijde.
func _check_maps() -> void:
	for map: StringName in _unchecked.duplicate():
		if not game._levels.has(map):
			continue
		_unchecked.erase(map)
		var now := _progress_of(game._levels[map])
		for what: String in _progress_on[map]:
			if now[what] < _progress_on[map][what]:
				report("po načtení chybí uložené: %s" % what)


## Kam příběh na mapě došel, mimo skutky kuřátka. Kdo přidá do SaveData postup, přidá ho i sem.
func _progress_of(level: Level) -> Dictionary[String, int]:
	if level is MeadowLevel:
		var meadow := level as MeadowLevel
		return {
			"první voda": int(meadow.water.solved),
			"odvalený kámen": int(meadow.stone_quest.solved),
			"předané dřívko": int(meadow.stick.is_given),
			"budka": int(meadow.quest.solved),
			"otevřený pařez": int(meadow.stump.is_open),
			"vzatý srp": int(meadow.stump.sickle_taken),
			"posekaná tráva": meadow.cuts,
		}
	if level is WebLevel:
		var web := level as WebLevel
		return {
			"nastříhaná pavučina": web.web_cuts,
			"objevené hnízdo": int(web.nest_shown),
			"předaný klíč": int(web.key_given),
			"sloky písničky": web.song.verses,
		}
	if level is BearLevel:
		return {"odehnaný medvěd": int((level as BearLevel).is_bear_gone())}
	return {}


func _get_hungry_or_tired() -> void:
	game.chick.energy.value = _random.randf_range(0.0, 0.3)
	if _random.randf() < 0.3:
		game.clock.time = maxf(game.clock.time, 0.9)
	wait(_random.randf_range(0.5, 6.0))


## Stojí, dokud nepřijde rada, a udělá přesně to, co ukáže. Na místě musí mít tlačítko.
func _obey_advice() -> void:
	# Rada musí platit i hladovému u místa, kde se dělá něco jiného.
	if _random.randf() < 0.5:
		_come_near_something()
		game.chick.energy.value = _random.randf_range(0.02, 0.3)
	var told := game.advice.told
	var is_told := func() -> bool: return game.advice.told != told or not is_free()
	if not wait_for(is_told, game.chick.rules.advice_after + LATE) or not is_free():
		return
	var advised := game.advice.step
	if advised == null or advised.action.is_empty() or advised.kind == NextStep.BED:
		return
	# Místo může být uvnitř věci, třeba pařezu. Stačí dojít tam, kde tlačítko činnost nabídne.
	walk_to(advised.place, NextStep.STOPS_SHORT, 30.0)
	if not is_free():
		return
	# Co se cestou udělalo samo nebo změnilo, na to už rada neplatí.
	var now := game.advice.step
	if now == null or now.kind != advised.kind or now.action != advised.action:
		return
	if not now.place.is_equal_approx(advised.place):
		return
	# Koho někdo honí, ten hrabat nesmí.
	if game.level.is_hunted:
		return
	obeyed += 1
	var is_offered := func() -> bool:
		return not is_free() or is_busy() or game.level.is_hunted or _offers(advised)
	if not wait_for(is_offered, 2.0):
		report("rada vede sem, ale „%s“ tu nejde (%s)" % [advised.action, offered()])


func _offers(advised: NextStep) -> bool:
	return advised.is_offered(game.chick, game.nearby)
