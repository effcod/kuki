class_name Main
extends Node3D
## Spojuje logiku, obraz a ovládání. Pravidla hry jsou v core/, tady se jen pozná,
## co hráč klepnutím myslel, a vybere se, co je zrovna vidět a slyšet.

const PET_TAP_DISTANCE := 90.0
const LONGEST_FRAME := 0.1
const TRAVEL_SECONDS := 0.7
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
## Jak rychle se kamera v úvodu přesouvá mezi záběry.
const FILM_SPEED := 1.3
const STORY_SPEED := 1.8
const HATCHING_PET_DISTANCE := 260.0
const HATCHING_LAMP := 0.45
const MENU := "res://world/choose.tscn"
## Jak rychle tlačítka zmizí, když postavy vede příběh.
const CONTROLS_FADE := 3.0
## Na kolik metrů kuřátko pozná, jak se zvíře jmenuje, a skutek, který si o tom zapamatuje.
const MEETS_AT := 4.0
const MET := "met_%s"
## Kolik místa kolem nohou kuřátka má zůstat bez jmenovky.
const CHICK_WIDTH := 90.0
## Barva hrudek, které odlétnou od hlíny.
const EARTH := Color("7a5233")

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
var game: Game
var opens_menu: bool = true
## Nová hra začíná líhnutím. Testy, které zkoušejí louku, si ho vypnou.
var opens_with_hatching: bool = true

## Obraz mapy, na které kuřátko je. V paměti je vždy jen jeden, při přechodu se postaví nový.
var _meadow: Meadow
var _story: Story
## Druhé kuřátko a další, kdo chodí s hráčem. Přežije změnu mapy.
var _company := Company.new()
## Obraz úvodu. Když je po něm, nic tu není.
var _hatching: HatchingView
## Zvíře, u kterého je teď jmenovka.
var _named: Body
## Obraz závěru, jen dokud běží.
var _finale: FinaleView
## Obrazovka po konci příběhu. Dokud ji hráč nezavře, hra stojí.
var _end: EndScreen
## Zatmění při přechodu na jinou mapu a z úvodní obrazovky, zakryje stavbu mapy.
var _travel_shade: float = 1.0
var _smoke_seconds: float = 0.0

@onready var _daylight: Daylight = $Daylight
@onready var _sounds: Sounds = $Sounds
@onready var _camera: FollowCamera = $Camera
@onready var _chick: ChickBody = $Chick
@onready var _ui: CanvasLayer = $Ui
@onready var _controls: Controls = $Ui/Controls
@onready var _hud: Hud = $Ui/Hud
@onready var _chick_icon: HeadIcon = $Ui/ChickIcon
@onready var _animal_icons: Control = $Ui/AnimalIcons
@onready var _name_tag: NameTag = $Ui/NameTag


## Jméno od hráče, prázdné znamená původní. Do verze 10 bylo jen v uložené hře kuřátka.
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
	return (load(CHICK % chick) as ChickData).difficulty_in(saved) if saved else &""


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
	return _on_disk(SAVES[chick])


static func _names_file() -> NamesFile:
	return NamesFile.new(_on_disk(NAMES_FILE))


static func _on_disk(file: String) -> String:
	return SaveFile.NOWHERE if is_trial(OS.get_cmdline_user_args()) else folder.path_join(file)


## Spustila se hra jen na zkoušku?
static func is_trial(started_with: PackedStringArray) -> bool:
	for argument in started_with:
		for trial in TRIALS:
			if argument.begins_with(trial):
				return true
	return false


func _ready() -> void:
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
	Ahead.take()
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
			if game.level is ForestLevel:
				game.chick.things.append(&"key")
		elif game.is_new and opens_with_hatching:
			game.hatch()
	if _nicknames.has(chosen):
		game.chick.nickname = _nicknames[chosen]
	game.happened.connect(_on_happened)
	game.travelled.connect(_on_travelled)
	_chick.build(game.chick.data.id)
	add_child(_company)
	_company.build(game)
	_controls.action_pressed.connect(game.act)
	_controls.jump_pressed.connect(game.jump)
	_controls.pet_pressed.connect(game.pet)
	_controls.whistle_pressed.connect(game.whistle)
	_controls.peep_pressed.connect(game.peep)
	_controls.menu_pressed.connect(_go_back)
	_controls.tapped.connect(_on_tapped)
	_controls.skip_pressed.connect(_skip_story)
	_show_map()
	if game.hatching:
		_open_hatching()
	# Scéna se poprvé nakreslí dřív, než přijde první _process(). Bez zatmění by bliklo poledne.
	_show_ui()


func _open_hatching() -> void:
	_hatching = HatchingView.new()
	add_child(_hatching)
	_hatching.build(game.hatching, _chick, game.chick.data.id, _meadow)
	_camera.film(_hatching.shot(), 0.0, 0.0)


func _skip_story() -> void:
	if game.hatching:
		game.hatching.skip()
	if game.finale:
		game.finale.skip()


## Závěr hry se ukazuje, až když je rodina u domečku. Po něm se kamera vrátí ke kuřátku.
func _show_finale(delta: float) -> void:
	if game.finale == null:
		_finale.close()
		_finale = null
		_travel_shade = 1.0
		_camera.jump_to(game.chick.position)
		return
	if _finale == null:
		_finale = FinaleView.new()
		add_child(_finale)
		_finale.build(game.finale, game.meadow.mother.character, _chick, _meadow, game.map.home)
	_camera.film(_finale.shot(), _finale.pace(), delta)
	_finale.refresh(_moving(delta))


## Na fotce se nic nehýbe.
func _moving(delta: float) -> float:
	return 0.0 if game.finale and game.finale.is_frozen() else delta


func _is_story() -> bool:
	return game.hatching != null or game.finale != null


## Postaví obraz mapy a ten předchozí uvolní z paměti.
func _show_map() -> void:
	if _meadow:
		_meadow.queue_free()
		_story.queue_free()
	_meadow = Meadow.new()
	add_child(_meadow)
	_meadow.build(game.map)
	_story = Story.open(game.level)
	_story.chick = _chick
	_story.friend = _company.friend_body()
	_story.flowers = _meadow.flowers()
	add_child(_story)
	_camera.look_over(game.map.half_size)
	_camera.jump_to(game.chick.position)


func _on_travelled() -> void:
	_travel_shade = 1.0
	_show_map()


## Úvodní obrazovka. Rozehraný den počká, dokud se hráč nevrátí nebo hru nezavře.
func leave_to_menu() -> void:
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
	if _end:
		game.stand_still()
		_chick.may_play = false
		_show_world(step)
		_show_lamp()
		return
	var wanted := _controls.direction()
	if _smoke_seconds > 0.0:
		wanted = Vector2.RIGHT
	_travel_shade = move_toward(_travel_shade, 0.0, step / TRAVEL_SECONDS)
	game.tick(step, wanted)
	# Stojící kuřátka se smějí bavit sama, jen ne obě najednou, viz i _show_world().
	var is_quiet := _company.friend_body().pastime.doing.is_empty()
	_chick.may_play = wanted == Vector2.ZERO and is_quiet and game.is_carefree()
	_show_world(step)
	_show_lamp()
	_show_ui(step)
	_show_name(step)
	if _smoke_seconds > 0.0:
		_smoke_seconds -= step
		# Vteřina líhnutí ověří i jeho obrázky a zvuky, potom se jde na louku.
		if _smoke_seconds < SMOKE_SECONDS - 1.0:
			_skip_story()
		if _smoke_seconds <= 0.0:
			_finish_smoke_test()


func _show_world(delta: float) -> void:
	var darkness := game.darkness()
	_daylight.refresh(_story.dusk(darkness), game.map.gloom, _story.sunny())
	var moving := _moving(delta)
	_chick.refresh(game.chick, moving, _meadow.stand_at(game.chick.position))
	_chick.depth = (
		game.map.water_depth(game.chick.position)
		if game.is_in_water() and not game.chick.leap.is_airborne()
		else 0.0
	)
	# Zblízka by plné světlo lucerny kuřátko přesvítilo.
	var lamp := darkness * HATCHING_LAMP if _is_story() else darkness
	Picture.part_grass(_chick.global_position)
	_meadow.refresh(game.level.grass_left(), lamp, game.level.is_soil_covered)
	var gloom := game.map.gloom * (1.0 - _story.sunny())
	_meadow.wildlife.refresh(moving, game.chick.position, maxf(darkness, gloom))
	_meadow.show_behind_tree(game.chick.position, moving)
	_story.refresh(darkness, moving)
	_company.may_play = _end == null and _chick.pastime.doing.is_empty() and game.is_carefree()
	_company.refresh(moving, _meadow)
	_sounds.loops = _story.loops()
	var is_ending := game.finale != null and game.finale.has_reached(&"titles")
	_sounds.play_music(&"finale" if is_ending else _story.mood())
	_sounds.refresh(game.chick, darkness, delta)
	if game.hatching:
		_hatching.refresh(delta)
		_camera.film(_hatching.shot(), FILM_SPEED, delta)
		return
	if _hatching:
		_hatching.close()
		_hatching = null
	if _finale or (game.finale and game.finale.is_at_home()):
		_show_finale(delta)
		return
	if _story.shot().w > 0.0:
		_camera.film(_story.shot(), STORY_SPEED, delta)
		return
	_camera.follow(game.chick.position + _story.glance(), delta)


func _show_lamp() -> void:
	var lantern := _meadow.shining_lantern()
	if lantern == null:
		_daylight.light_up(Vector2.ZERO, 1.0, 0.0)
		return
	var at := _camera.unproject_position(lantern.middle())
	var edge := lantern.middle() + Vector3(Lantern.SHINES_TO, 0, 0)
	var radius := _camera.unproject_position(edge).x - at.x
	_daylight.light_up(at, radius, lantern.light_around())


func _show_ui(delta: float = get_process_delta_time()) -> void:
	# Na začátku závěru zmizí ukazatele až ve tmě, jinak by bliknutím zmizely z lesa.
	_hud.is_shade_over = game.finale != null and not game.finale.is_at_home()
	_hud.is_story = _is_story() and not _hud.is_shade_over
	_controls.is_story = _is_story()
	_controls.offers_pet = game.hatching != null and game.hatching.can_pet()
	_controls.tap_hint = _tap_hint()
	_sounds.is_lonely = _is_quiet()
	_hud.energy = game.chick.energy.value
	_hud.is_rainbow = game.chick.energy.is_rainbow
	_hud.day_time = game.clock.time
	_hud.dusk_at = DayClock.DUSK
	_hud.sleep_shade = _sleep_shade()
	_hud.travel_shade = maxf(_travel_shade, game.defeat_shade())
	if game.finale:
		_hud.travel_shade = maxf(_travel_shade, game.finale.shade())
	_hud.things = game.chick.things
	_hud.shows_hearts = game.chick.deeds.has(&"saw_forest")
	_hud.hearts = game.chick.hearts.value
	_hud.heart = (game.chick.data as ChickData).heart
	_hud.most_hearts = game.chick.hearts.most
	_controls.wants_taps = game.chick.is_tapped()
	_controls.offers_peep = game.can_peep()
	_controls.has_whistle = game.chick.things.has(&"whistle")
	var is_new_whistle := not game.chick.deeds.has(FreeWolf.CALLED)
	_controls.hints_whistle = is_new_whistle or game.level.hints.has(&"whistle")
	_controls.hints_jump = game.level.hints.has(&"jump")
	var can_act := not game.is_sleeping() and game.finale == null
	_controls.action_icon = game.context() if can_act else &""
	var leap := game.chick.leap
	_controls.jump_icon = &"fly" if leap.flying or game.will_fly() else &"jump"
	var icon := game.chick.icon()
	var is_busy := game.chick.hunger.is_calling() or game.chick.is_crying()
	if game.finale:
		icon = &""
	elif icon.is_empty() and game.clock.is_dusk() and not (is_busy or game.chick.is_tapped()):
		icon = &"sleep"
	# I po konci děje, než se kamera vrátí ke kuřátku, na obrazovce nic navíc není.
	var is_led := game.level.is_leading or _story.shot().w > 0.0
	_show_story(is_led, delta)
	if is_led:
		icon = &""
	var taken := _hud.taken() + _controls.taken()
	var above := _camera.unproject_position(_chick.position + _chick.above_head())
	_chick_icon.show_at(icon, above, taken, 0, 0, delta)
	var bubbles := _company.bubbles() + _story.bubbles()
	if is_led or game.finale:
		for bubble in bubbles:
			bubble.icon = &""
	# Bubliny zvířat uhnou i té nad kuřátkem.
	if _chick_icon.visible:
		taken.append(_chick_icon.area())
	_show_bubbles(bubbles, taken, delta)


## Když postavy vede příběh, tlačítka nejsou potřeba. Srdíčko navíc letí k ukazateli.
func _show_story(is_led: bool, delta: float) -> void:
	var shown := 0.0 if is_led else 1.0
	var step := delta * CONTROLS_FADE
	_controls.modulate.a = move_toward(_controls.modulate.a, shown, step)
	var gift := _story.gift()
	_hud.gift = gift.w
	_hud.gift_from = _camera.unproject_position(Vector3(gift.x, gift.y, gift.z))
	var friends := _story.friend_gift()
	_hud.friend_gift = friends.w
	_hud.friend_gift_to = _camera.unproject_position(Vector3(friends.x, friends.y, friends.z))
	_hud.friend_heart = (game.friend.chick.data as ChickData).heart


## Večer při líhnutí i v závěru je slyšet jen vítr, hudba se vrátí až ráno a k titulkům.
func _is_quiet() -> bool:
	if game.finale:
		return game.finale.is_at_home() and not game.finale.has_reached(&"titles")
	return game.hatching != null and not game.hatching.has_reached(&"dawn")


## Každá bublina má svůj uzel, přidají se podle potřeby. Nadbytečné se schovají.
func _show_bubbles(
	bubbles: Array[Bubble], taken: Array[Rect2] = [], delta: float = get_process_delta_time()
) -> void:
	while _animal_icons.get_child_count() < bubbles.size():
		var added := HeadIcon.new()
		added.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_animal_icons.add_child(added)
	for i in _animal_icons.get_child_count():
		var icon := _animal_icons.get_child(i) as HeadIcon
		if i < bubbles.size():
			var bubble := bubbles[i]
			var at := _camera.unproject_position(bubble.place)
			icon.show_at(bubble.icon, at, taken, bubble.total, bubble.done, delta)
		else:
			icon.show_at(&"", icon.position, [], 0, 0, delta)


func _tap_hint() -> Vector2:
	var place := _hatching.tap_place() if _hatching else Vector3.INF
	return _camera.unproject_position(place) if place.is_finite() else Vector2.INF


## Když kuřátko potká zvíře poprvé zblízka, na pár vteřin se u něj ukáže jeho jméno.
func _show_name(delta: float) -> void:
	var is_dark := _travel_shade > 0.0 or game.is_defeated() or game.is_sleeping()
	if _is_story() or is_dark:
		_name_tag.visible = false
		return
	# Dokud jmenovka čeká na volné místo, může kuřátko od zvířete zase odejít.
	if not is_instance_valid(_named) or _name_tag.is_waiting() or _name_tag.is_over():
		_named = _stranger()
		if _named:
			var data := _named.who.data
			_name_tag.start(data.name, "%s · %s" % [data.kind, data.kind_in_english])
	if _named == null or not _named.is_visible_in_tree():
		_named = null
		_name_tag.visible = false
		return
	var above := _camera.unproject_position(_named.global_position + _named.above_head())
	# Bublinu nad horním okrajem obrazovky HeadIcon přitáhne dolů.
	above.y = maxf(above.y, HeadIcon.TOP)
	var bubble := Rect2(above, Vector2.ZERO).grow(HeadIcon.RADIUS)
	var feet := _camera.unproject_position(_named.global_position)
	_name_tag.show_by(bubble, feet, _taken(), delta)
	if _name_tag.visible:
		game.chick.remember(StringName(MET % _named.who.data.id))


## Zvíře se jménem, které je poblízku a kuřátko ho ještě nezná.
func _stranger() -> Body:
	for body: Body in get_tree().get_nodes_in_group(Body.GROUP):
		if body.who == null or body.who.data.name.is_empty() or not is_ancestor_of(body):
			continue
		var is_near := body.who.position.distance_to(game.chick.position) <= MEETS_AT
		var is_known := game.chick.deeds.has(StringName(MET % body.who.data.id))
		if is_near and not is_known and body.is_visible_in_tree():
			return body
	return null


## Místa na obrazovce, která jmenovka nesmí zakrýt: ukazatele, tlačítka, bubliny a kuřátko.
func _taken() -> Array[Rect2]:
	var taken := _hud.taken() + _controls.taken()
	for icon: HeadIcon in _animal_icons.get_children():
		if icon.visible:
			taken.append(icon.area())
	var feet := Rect2(_camera.unproject_position(_chick.position), Vector2.ZERO)
	taken.append(_chick_icon.area())
	taken.append(feet.grow_individual(CHICK_WIDTH / 2.0, CHICK_WIDTH, CHICK_WIDTH / 2.0, 0.0))
	return taken


func _sleep_shade() -> float:
	if game.hatching:
		return game.hatching.sleep_shade()
	if not game.is_sleeping():
		return 0.0
	var passed := 1.0 - game.chick.brain.current.seconds_left / Game.SLEEP_SECONDS
	return sin(clampf(passed, 0.0, 1.0) * PI)


func _on_tapped(at: Vector2) -> void:
	var on_screen := _camera.unproject_position(_chick.position + Vector3(0, 0.6, 0))
	var reach := HATCHING_PET_DISTANCE if game.hatching else PET_TAP_DISTANCE
	var is_petted := on_screen.distance_to(at) < reach
	if is_petted:
		game.pet()
	# Pohlazení už klepnutí k činnosti předalo samo, jen při líhnutí ne.
	if game.hatching or not is_petted:
		game.help()


func _on_happened(event: WorldEvent) -> void:
	_sounds.react(event, game.chick.position)
	if _hatching:
		_hatching.react(event)
	match event.kind:
		&"water_poured", &"thirst_gone", &"water_taken", &"squirrel_drinks", &"splashed":
			_meadow.scatter_dirt(event.position + Vector2(0, 0.3), Color("7cc8ee"))
		&"web_cut", &"mouse_freed":
			_meadow.scatter_dirt(event.target, Color("eef4ee"))
		&"grass_cut", &"grass_opened", &"nest_shown":
			_meadow.scatter_dirt(event.target, Color("7fae3e"))
		&"sickle_broke":
			_meadow.drop_sickle(event.position)
		&"stone_rolled", &"log_dragged", &"log_slid", &"rock_rolled", &"rock_empty":
			_meadow.scatter_dirt(event.target, EARTH)
		&"rainbow_worm_found":
			_meadow.scatter_dirt(event.target, EARTH)
		&"worm_found":
			_meadow.scatter_dirt(event.target, EARTH)
			_meadow.show_worm(event.target)
		&"worm_peeked":
			_meadow.peek_worm(event.target)
		&"heart_lost":
			_chick.weep()
		Letter.ENDED:
			_open_end()
		&"peeped":
			_chick.reply()
			_chick.sing()
		&"friend_answered":
			_company.friend_body().reply()
			_company.friend_body().sing()
		&"nothing_found":
			_meadow.scatter_dirt(event.target, Color("b9a988"))
	_story.react(event)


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
