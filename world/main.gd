class_name Main
extends GameView
## Hlavní scéna: spustí hru, posouvá ji, předává jí, co hráč udělal, a obrazu, co se stalo.
## Pravidla hry jsou v core/. Obraz světa je ve WorldView, ukazatele a tlačítka v GameView.

## Kuřátko samo je široké asi 80 bodů. Hned vedle něj už hráč ukazuje, kam jít.
const PET_TAP_DISTANCE := 65.0
## Střed pohlazení nad zemí, uprostřed obrázku kuřátka i s hřebínkem.
const PET_HEIGHT := 0.86
## Polovina šířky a výšky samotného těla. Víc pohlazení nedostane, když kuřátko zakrývá postel.
const PET_BODY := Vector2(45, 58)
const LONGEST_FRAME := 0.1
const SMOKE_SECONDS := 5.0
## Rovnou na zvolenou mapu, třeba --map=web_meadow.
const MAP_ARGUMENT := "--map="
## K mapě i místo, kde kuřátko začne, třeba --at=frog. Jména míst jsou v popisu mapy.
const PLACE_ARGUMENT := "--at="
## Rovnou závěrečná animace.
const FINALE_ARGUMENT := "--finale"
## Jak těžká hra se spustí, třeba --difficulty=hard. Bez něj lehčí.
const DIFFICULTY_ARGUMENT := "--difficulty="
## Spuštění jen na zkoušku, většinou od AI. S kterýmkoli z těchhle argumentů hra hráčovo uložené
## vůbec nečte a nic na disk nezapíše, ani když se z ní vyjde na úvodní obrazovku.
const TRIALS: Array[String] = [
	MAP_ARGUMENT,
	PLACE_ARGUMENT,
	FINALE_ARGUMENT,
	DIFFICULTY_ARGUMENT,
	"--new-game",
	"--smoke-test",
]
const HATCHING_PET_DISTANCE := 260.0
## O stejnou věc jde nejvýš takhle daleko, v metrech: pod bublinou, nebo než se prst zvedne.
const SAME_PLACE := 1.2
## Kdo ťukne do vteřiny skoro na totéž místo obrazovky, myslí pořád totéž. Kamera mezitím ujela.
const AGAIN_WITHIN := 1.0
const AGAIN_NEAR := 50.0
const MENU := "res://world/choose.tscn"
## Barva hrudek, které odlétnou od hlíny.
const EARTH := Color("7a5233")
const STIRRED_GRASS := Color("c4e66a")
const BARK := Color("8a6a48")

const CHICK := "res://content/chicks/%s/chick.tres"
## Každé kuřátko má svou uloženou hru, výběr druhého tak nic nepřepíše.
const SAVES: Dictionary[StringName, String] = {&"red": "save.json", &"rainbow": "save_rainbow.json"}
const NAMES_FILE := "names.json"

## Za koho se hraje. Nastavuje úvodní obrazovka.
static var chosen: StringName = &"red"
## Jak těžká bude hra, která začíná od začátku. Uložená i rozehraná má svou. Nastavuje úvodní
## obrazovka.
static var difficulty: StringName = DifficultyData.EASY
## Kam se hra a jména ukládají. Testy mají vlastní složku, aby nepřepsaly hráčovy.
static var folder: String = "user://"
## Rozehrané hry kuřátek, ke kterým se hráč z úvodní obrazovky vrátí. Drží se, dokud se hra
## nezavře, na disku je jen to, co se stihlo uložit.
static var _paused: Dictionary[StringName, Game] = {}
## Jména, která kuřátkům dal hráč, prázdné je původní.
static var _nicknames: Dictionary[StringName, String] = {}

## Kam se tahle hra ukládá.
var save_path: String = saved_at(chosen)
## S čím se hra spustila. Testy si nastaví vlastní.
var arguments: PackedStringArray = OS.get_cmdline_user_args()
var opens_menu: bool = true
## Nová hra začíná líhnutím. Testy, které zkoušejí louku, si ho vypnou.
var opens_with_hatching: bool = true

## Obrazovka po konci příběhu. Dokud ji hráč nezavře, hra stojí.
var _end: EndScreen
## Co se stalo, zatímco se stavěla mapa. Ukáže se to, až bude na čem.
var _unseen: Array[WorldEvent] = []
var _smoke_seconds: float = 0.0
var _aim: TapAim
## Poslední ťuknutí, po kterém se kuřátko vydalo, a jak je to dlouho.
var _last: TapAim
var _since_tap: float = INF

@onready var _ui: CanvasLayer = $Ui


## Jméno od hráče, prázdné znamená původní. Kde soubor se jmény není, řekne ho uložená hra.
static func nickname(chick: StringName) -> String:
	if not _nicknames.has(chick):
		var saved := SaveFile.new(saved_at(chick)).read()
		_nicknames[chick] = saved.chick_name if saved else ""
		_nicknames.merge(_names_file().read(), true)
	return _nicknames[chick]


## Přejmenuje kuřátko a hned to uloží.
static func rename(chick: StringName, text: String) -> void:
	# Soubor je pro všechna kuřátka společný, jméno druhého se nesmí ztratit.
	for other in SAVES:
		nickname(other)
	_nicknames[chick] = Character.tidy_name(text)
	if not _names_file().write(_nicknames):
		push_error("Jméno se nepodařilo uložit.")


## Náročnost rozehrané nebo uložené hry kuřátka, prázdná znamená, že žádnou nemá.
static func difficulty_of(chick: StringName) -> StringName:
	if _paused.has(chick):
		return _paused[chick].chick.rules.id
	var saved := SaveFile.new(saved_at(chick)).read()
	return saved.difficulty if saved else &""


## Kuřátko má uloženou hru, kterou nejde přečíst. Nová ji nepřepíše, jen odloží vedle.
static func is_lost(chick: StringName) -> bool:
	return not _paused.has(chick) and SaveFile.new(saved_at(chick)).is_unreadable()


## Vymaže postup kuřátka, hra začne zase líhnutím. Jméno mu zůstane a druhého se to netýká.
static func start_over(chick: StringName) -> void:
	rename(chick, nickname(chick))
	_paused.erase(chick)
	if not SaveFile.new(saved_at(chick)).erase():
		push_error("Uloženou hru se nepodařilo smazat.")


## Soubor s uloženou hrou kuřátka.
static func saved_at(chick: StringName) -> String:
	return on_disk(SAVES[chick])


static func _names_file() -> NamesFile:
	return NamesFile.new(on_disk(NAMES_FILE))


## Kam hra ukládá soubor. Při spuštění na zkoušku nikam.
static func on_disk(file: String) -> String:
	return SaveFile.NOWHERE if is_trial(OS.get_cmdline_user_args()) else folder.path_join(file)


## Spustila se hra jen na zkoušku?
static func is_trial(started_with: PackedStringArray) -> bool:
	for argument in started_with:
		for trial in TRIALS:
			if argument.begins_with(trial):
				return true
	return false


func _ready() -> void:
	Language.start()
	if is_trial(arguments):
		save_path = SaveFile.NOWHERE
	if arguments.has("--smoke-test"):
		_smoke_seconds = SMOKE_SECONDS
	var preview := ""
	var place := ""
	for argument in arguments:
		if argument.begins_with(MAP_ARGUMENT):
			preview = argument.trim_prefix(MAP_ARGUMENT)
		elif argument.begins_with(PLACE_ARGUMENT):
			place = argument.trim_prefix(PLACE_ARGUMENT)
		elif argument.begins_with(DIFFICULTY_ARGUMENT):
			difficulty = StringName(argument.trim_prefix(DIFFICULTY_ARGUMENT))
	if arguments.has(FINALE_ARGUMENT) or (preview.is_empty() and not place.is_empty()):
		preview = Levels.FIRST
	if not preview.is_empty() and not Levels.exists(preview):
		printerr("Mapu „%s“ hra nemá. Jména map jsou složky v content/maps/." % preview)
		set_process(false)
		get_tree().quit(1)
		return
	game = _paused.get(chosen)
	_paused.erase(chosen)
	if game == null:
		var data: CharacterData = load(CHICK % chosen)
		game = Game.new(data, SaveFile.new(save_path), difficulty)
		if not preview.is_empty():
			if preview == "bear_forest":
				BearLevel.prepare(game.chick)
			if arguments.has(FINALE_ARGUMENT):
				Finale.prepare(game.chick)
			game.visit(StringName(preview), StringName(place))
			if game.level is WebLevel or game.level is ForestLevel:
				FamilyFeather.give(game.chick)
			if game.level is ForestLevel:
				game.chick.things.append(&"key")
		elif game.is_new and opens_with_hatching:
			game.hatch()
	if _nicknames.has(chosen):
		game.chick.nickname = _nicknames[chosen]
	game.happened.connect(_on_happened)
	game.travelled.connect(_on_travelled)
	_controls.action_pressed.connect(_unless_dark(game.act))
	_controls.dig_pressed.connect(_unless_dark(game.act.bind(ChickActions.GRASS)))
	_controls.dunk_pressed.connect(_unless_dark(game.act.bind(HeadDunk.KIND)))
	_controls.jump_pressed.connect(_unless_dark(game.jump))
	_controls.pet_pressed.connect(_unless_dark(game.pet))
	_controls.whistle_pressed.connect(_unless_dark(game.whistle))
	_controls.thing_pressed.connect(
		func(thing: StringName) -> void: _unless_dark(game.hold.bind(thing)).call()
	)
	_controls.peep_pressed.connect(_unless_dark(game.peep))
	_controls.skip_pressed.connect(_unless_dark(game.skip))
	_controls.aimed.connect(_on_aimed)
	_controls.tapped.connect(_on_tapped)
	_controls.column = _hud.column
	# Odejít jde i ze tmy, čekat na mapu by nemělo smysl.
	_controls.menu_pressed.connect(_go_back)
	_show_map()
	if game.advice.step:
		# Hráč při radě odešel na úvodní obrazovku a vrátil se.
		_unseen.append(game.advice.told)
	# Scéna se poprvé nakreslí dřív, než přijde první _process(). Bez zatmění by bliklo poledne.
	if _passage.is_building():
		_start_in_dark()
	else:
		_show_ui()


## Co hráč zmáčkne ve tmě při přechodu, se neprovede ani potom.
func _unless_dark(action: Callable) -> Callable:
	return func() -> void:
		if not _passage.is_dark:
			action.call()


## Hra už je na jiné mapě a uložená. Po porážce a v závěru je obraz zatmělý už teď.
func _on_travelled() -> void:
	_passage.shade = _hud.travel_shade
	_show_map()


## Úvodní obrazovka. Rozehraný den počká, dokud se hráč nevrátí nebo hru nezavře.
func leave_to_menu() -> void:
	# Joystick po návratu taky nikam nevede.
	game.stand_still()
	_paused[chosen] = game
	if opens_menu:
		get_tree().change_scene_to_file(MENU)


## Zpět na telefonu a Esc obrazovku po konci příběhu jen zavřou.
func _go_back() -> void:
	if _end:
		_close_end()
	else:
		leave_to_menu()


func _open_end() -> void:
	# Prst, který na věci zůstal, by ji po zvednutí vzal i pod obrazovkou konce.
	_controls.forget_tap()
	_end = EndScreen.new()
	add_child(_end)
	_end.play_pressed.connect(_close_end)
	_end.leave_pressed.connect(leave_to_menu)
	_ui.hide()


func _close_end() -> void:
	_end.queue_free()
	_end = null
	_ui.show()


func _process(delta: float) -> void:
	var step := minf(delta, LONGEST_FRAME)
	_since_tap += step
	if _end:
		game.stand_still()
		_chick.may_play = false
		_show_world(step, true)
		_show_lights()
		return
	if _passage.is_dark:
		# Prst položený ve tmě a zvednutý po ní nesmí platit jako klepnutí.
		_controls.forget_tap()
	_passage.tick(delta)
	if _passage.is_building():
		_show_dark()
		return
	for event in _unseen:
		_show_event(event)
	_unseen.clear()
	var wanted := _controls.direction()
	if _smoke_seconds > 0.0:
		wanted = Vector2.RIGHT
	if _passage.is_dark:
		# Mapa je hotová, ale hráč ji uvidí až v dalším snímku. Do té doby hra stojí.
		step = 0.0
	else:
		game.tick(step, wanted)
		if _passage.is_building():
			return
	# Stojící kuřátka se smějí bavit sama, jen ne obě najednou, viz i _show_world().
	var is_quiet := _company.friend_body().pastime.doing.is_empty()
	var is_walked := wanted != Vector2.ZERO or game.is_going
	_chick.may_play = not is_walked and is_quiet and game.is_carefree()
	_show_world(step)
	_show_lights()
	_show_ui(step)
	_show_name(step)
	if _met():
		game.chick.remember(_met())
	if _smoke_seconds > 0.0:
		_smoke_seconds -= step
		# Vteřina líhnutí ověří i jeho obrázky a zvuky, potom se jde na louku.
		if _smoke_seconds < SMOKE_SECONDS - 1.0:
			game.skip()
		if _smoke_seconds <= 0.0:
			_finish_smoke_test()


## Hráč položil prst, který může být ťuknutí. Jestli je, řekne až _on_tapped().
func _on_aimed(at: Vector2) -> void:
	_aim = null if _passage.is_dark else _meant_by(at)


func _on_tapped(at: Vector2) -> void:
	if _passage.is_dark:
		return
	var aim := _aim if _aim and _aim.at == at else _meant_by(at)
	_aim = null
	if aim.is_chick or aim.goal:
		_last = null
	if aim.is_chick:
		game.pet()
	# Pohlazení už klepnutí k činnosti předalo samo, jen při líhnutí ne.
	if (game.hatching or not aim.is_chick) and not game.help() and aim.goal:
		aim.goal = _as_is_now(aim.goal)
		if _go_to(aim.goal):
			_last = aim
			_since_tap = 0.0


## Voda, hlína a leknín leží na zemi, kruh se na nich rozběhne pod prstem. Ostatní věci zazáří.
func _go_to(goal: TapGoal) -> bool:
	if not game.go(goal):
		return false
	if goal.tall > 0.0:
		_tap_glow.light_up(goal)
	else:
		_tap_mark.point_at(TapGoal.new(goal.touched) if goal.touched.is_finite() else goal)
	return true


## Než se prst zvedl, kuřátko popošlo. Věc je pořád ta, na kterou hráč ukázal, ale použije se
## z místa, které je nejblíž teď.
func _as_is_now(goal: TapGoal) -> TapGoal:
	for thing in game.tap_things:
		if _is_same(thing, goal):
			thing.settle(goal.touched)
			return thing
	return goal


func _is_same(one: TapGoal, other: TapGoal) -> bool:
	return one.what == other.what and one.seen_at().distance_to(other.seen_at()) <= SAME_PLACE


## Co hráč ťuknutím sem myslí. Většinou to, co tam je. Když ale jen znovu ťuká na totéž místo
## obrazovky, myslí pořád první cíl, i když pod prstem už je kvůli kameře něco jiného.
func _meant_by(at: Vector2) -> TapAim:
	var now := _under(at)
	now.view = _camera.global_transform
	var is_again := _last and _since_tap <= AGAIN_WITHIN and _last.at.distance_to(at) <= AGAIN_NEAR
	if not is_again or not (now.goal or now.is_chick) or _is_new_target(now.goal, at):
		return now
	var body := game.chick
	var is_busy := game.is_going or body.brain.is_holding() or body.leap.is_airborne()
	var again := TapAim.new(at)
	again.view = _last.view
	if _last.goal.what.is_empty():
		again.goal = _last.goal
		return again if game.is_going else now
	var is_there := game.tap_things.any(_is_same.bind(_last.goal))
	# Z leknínu, na kterém kuřátko přistálo, vede stejné ťuknutí na další.
	var is_next := not is_there and now.goal and now.goal.what == _last.goal.what
	if not is_busy and (now.is_chick or is_next):
		return now
	# Věc, kterou kuřátko mezitím vzalo, tu není. Druhé ťuknutí na ni neplatí pro zem za ní.
	again.goal = _last.goal if is_there else null
	return again


## Přesunul hráč prst na jinou věc? Jen když by na ní byl i bez pohybu kamery.
func _is_new_target(goal: TapGoal, at: Vector2) -> bool:
	if goal == null or not goal.is_useful or _is_same(goal, _last.goal):
		return false
	var view := _camera.global_transform
	_camera.global_transform = _last.view
	var before := TapFinder.thing(game.tap_things, at, _camera)
	_camera.global_transform = view
	return before != null and _is_same(before, goal)


## Na co prst ukazuje: na kuřátko, na věc, nebo na zem. Jen tady se místo na obrazovce převádí.
func _under(at: Vector2) -> TapAim:
	var aim := TapAim.new(at)
	var on_screen := _camera.unproject_position(_chick.position + Vector3(0, PET_HEIGHT, 0))
	var from_chick := at - on_screen
	var reach := HATCHING_PET_DISTANCE if game.hatching else PET_TAP_DISTANCE
	aim.is_chick = from_chick.length() < reach
	# Ukazatelům na obrazovce ťuknutí patří, i když nic nedělají.
	for area: Rect2 in _hud.taken() + _controls.taken():
		if area.has_point(at):
			return aim
	aim.goal = _thing_at(at, from_chick)
	aim.is_chick = aim.is_chick and aim.goal == null
	if aim.goal == null and not aim.is_chick:
		var place := TapFinder.ground(at, _camera)
		aim.goal = TapGoal.new(place) if place.is_finite() else null
	return aim


## Věc pod prstem. Kuřátku, které stojí hned vedle ní, ťuknutí patří, jen když je prst blíž k němu
## nebo se s věcí nedá nic dělat. V hnízdě a v úkrytu mu patří jen jeho tělo.
func _thing_at(at: Vector2, from_chick: Vector2) -> TapGoal:
	if game.hatching or game.finale:
		return null
	var goal := _asking_at(at)
	if goal:
		return goal
	goal = TapFinder.thing(game.tap_things, at, _camera)
	if goal and goal.is_under_chick:
		return null if (from_chick / PET_BODY).length() < 1.0 else goal
	if goal == null or from_chick.length() >= PET_TAP_DISTANCE:
		return goal
	var is_closer := TapFinder.center(goal, _camera).distance_to(at) < from_chick.length()
	return goal if goal.is_useful and is_closer else null


## Zvíře, na jehož bublinu hráč ťukl, ať ji má nad hlavou, nebo u okraje obrazovky (044).
func _asking_at(at: Vector2) -> TapGoal:
	var bubble := _bubble_at(at)
	if bubble == null:
		return null
	var stands := Vector2(bubble.stands.x, bubble.stands.z)
	var asks := TapGoal.new(stands)
	var nearest := SAME_PLACE
	for goal in game.tap_things:
		var gap := goal.seen_at().distance_to(stands)
		if goal.tall > 0.0 and gap <= nearest:
			asks = goal
			nearest = gap
	asks.settle()
	return asks


func _on_happened(event: WorldEvent) -> void:
	_sounds.react(event, game.chick.position)
	if _passage.is_building():
		_unseen.append(event)
	else:
		_show_event(event)


func _show_event(event: WorldEvent) -> void:
	if _hatching:
		_hatching.react(event)
	match event.kind:
		&"water_poured", &"thirst_gone", &"water_taken", &"squirrel_drinks", &"splashed", &"bounced_back":
			_meadow.scatter_dirt(event.position + Vector2(0, 0.3), Color("7cc8ee"))
		&"web_cut", &"mouse_freed":
			_meadow.scatter_dirt(event.target, Color("eef4ee"))
		&"grass_cut", &"grass_opened", &"nest_shown":
			_meadow.scatter_dirt(event.target, Color("7fae3e"))
		&"sickle_broke":
			_meadow.drop_sickle(event.position)
		&"stone_rolled", &"log_slid", &"rock_rolled", &"rock_empty":
			_meadow.scatter_dirt(event.target, EARTH)
		FallenLog.CRACKED:
			_meadow.scatter_dirt(event.target + Meadow.BEFORE_LOG, BARK)
		&"bark_peeled":
			_meadow.scatter_dirt(event.target + Meadow.BEFORE_LOG, BARK)
		&"rainbow_worm_found", Beetle.EATEN:
			_meadow.scatter_dirt(event.target, EARTH)
			# Tu pod kamenem ukazuje RockView.
			_show_found(event, true)
		Beetle.HID:
			_meadow.scatter_dirt(event.target, STIRRED_GRASS)
		&"worm_found":
			_meadow.scatter_dirt(event.target, EARTH)
			_show_found(event, false)
		&"grass_dug":
			_meadow.scatter_dirt(event.target, EARTH)
		&"worm_peeked":
			_meadow.peek_worm(event.target)
		&"heart_lost":
			_chick.weep()
		Letter.ENDED:
			_open_end()
		&"whistled":
			_chick.blow()
		Advice.SHOWN, Advice.THROWN:
			_show_way(event)
		&"flapped":
			_chick.flap()
		WhiteFeather.FOUND:
			_hud.feathers.arrive(_camera.unproject_position(_story.white_feather_at()))
		&"peeped":
			_chick.reply()
			_chick.sing()
		FamilyFeather.SUNG:
			_chick.reply()
			_chick.sing()
			_sounds.sing()
		&"friend_answered":
			_company.friend_body().reply()
			_company.friend_body().sing()
		&"nothing_found":
			_meadow.scatter_dirt(event.target, Color("b9a988"))
	_story.react(event)


## Z půdy v trávě a z kmene kuřátko žížalku vytáhne, v záhonu sama vykoukne.
func _show_found(event: WorldEvent, is_rainbow: bool) -> void:
	if game.level.dug.spot_at(event.target) or game.level.food.is_at(event.target):
		_story.pull_worm(event.target, event.position, is_rainbow)
	elif not is_rainbow:
		_meadow.show_worm(event.target)


func _show_way(told: WorldEvent) -> void:
	var from := told.position if told.kind == Advice.THROWN else Vector2.INF
	_way_view.lead(game.advice.way, _meadow, game.advice.is_here, from)
	# Naváže tam, kde rada zrovna je.
	_way_view.refresh(game.advice.age, false, game.level.advice_shuns)


## Krátké samočinné spuštění vyexportované hry, viz verify.sh.
func _finish_smoke_test() -> void:
	var walked := game.chick.position.distance_to(game.map.door)
	var pictures := find_children("*", "Sprite3D", true, false).size()
	var result := "uslo %.1f m, obrazku %d, zvuku %d" % [walked, pictures, _sounds.played]
	var is_ok := walked > 1.0 and pictures > 5 and _sounds.played > 5
	if is_ok:
		print("SMOKE OK, " + result)
	else:
		push_error("Smoke test selhal: " + result)
	# Zvuk dohrává ve vlastním vlákně. Bez krátké pauzy by Godot při konci hlásil chybu.
	set_process(false)
	_sounds.stop()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0 if is_ok else 1)
