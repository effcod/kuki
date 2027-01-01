class_name WorldView
extends Node3D
## Obraz světa v hlavní scéně: mapa, její příběh, postavy, kamera, světlo a zvuky. Každý snímek ho
## srovná se stavem hry. Ukazatele nad ním jsou v GameView, hru a hráče řídí Main.

## Jak rychle se kamera v úvodu přesouvá mezi záběry.
const FILM_SPEED := 1.3
const STORY_SPEED := 1.8
const HATCHING_LAMP := 0.45
## O kolik se za vteřinu smí změnit, jak tmavá je noc. Závěr v noci je světlejší než hra, bez
## tohohle by na jeho začátku obraz bliknul.
const NIGHT_CHANGES_BY := 0.15
## Jak rychle se tělo vrátí ze zívnutí, když kuřátko začne dělat něco jiného, za vteřinu.
const YAWN_CHANGES_BY := 6.0

## Mapy, které už se od spuštění nakreslily.
static var _drawn: Dictionary[StringName, bool] = {}

var game: Game

## Obraz mapy, na které kuřátko je. V paměti je vždy jen jeden, při přechodu se postaví nový.
var _meadow: Meadow
var _story: Story
## Hráčovo kuřátko, druhé a další, kdo chodí s ním. Vzniknou s první mapou a změnu mapy přežijí.
var _chick: ChickBody
var _company: Company
## Cesta k dalšímu kroku příběhu, když kuřátko nebo veverka radí.
var _way_view: AdviceView
## Kam hráč právě ťukl.
var _tap_mark: TapMark
## Obraz úvodu. Když je po něm, nic tu není.
var _hatching: HatchingView
## Obraz závěru, jen dokud běží.
var _finale: FinaleView
## Věc, na kterou hráč právě ťukl.
var _tap_glow: TapGlow
## Zatmění při přechodu na jinou mapu a z úvodní obrazovky, zakryje stavbu mapy.
var _passage := Passage.new()
var _unveiling: Unveiling
## Jak tmavá je noc v dálce a kolem kuřátka, viz Daylight.refresh().
var _night := Daylight.STORY_NIGHT
var _yawns := NightYawns.new()

@onready var _daylight: Daylight = $Daylight
@onready var _sounds: Sounds = $Sounds
@onready var _camera: FollowCamera = $Camera


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_passage.come_back()


## Zatmí se a po kusech postaví obraz mapy, na které kuřátko teď je. S první mapou i to, co ještě
## chybí.
func _show_map() -> void:
	# Čte se už při zatmívání, tma je pak kratší.
	var map := StringName(game.map.resource_path.get_base_dir().get_file())
	Ahead.start(map)
	var parts: Array[Callable] = [Ahead.is_ready]
	if _company == null:
		parts.append(_build_company)
	parts.append_array([_build_meadow, _open_story, Ahead.let_go])
	if game.hatching and _hatching == null:
		parts.append(_open_hatching)
	parts.append(_unveil.bind(map))
	_passage.begin(parts)


func _build_company() -> void:
	_chick = ChickBody.new()
	_chick.name = "Chick"
	add_child(_chick)
	move_child(_chick, _daylight.get_index() + 1)
	_chick.build(game.chick.data.id)
	_company = Company.new()
	add_child(_company)
	_company.build(game)
	_tap_glow = TapGlow.new()
	add_child(_tap_glow)
	_way_view = AdviceView.new()
	add_child(_way_view)
	_tap_mark = TapMark.new()
	add_child(_tap_mark)


## Předchozí mapu uvolní z paměti, i rozestavěnou. Nová je schovaná a nikdo na ni nesahá, dokud
## není celá.
func _build_meadow() -> void:
	if _meadow:
		_meadow.queue_free()
	if _story:
		_story.queue_free()
		_story = null
	_way_view.clear()
	_meadow = Meadow.new()
	_meadow.hide()
	add_child(_meadow)
	_passage.insert(_meadow.build_steps(game.map))


func _open_story() -> void:
	_story = Story.open(game.level)
	_story.chick = _chick
	_story.friend = _company.friend_body()
	_story.flowers = _meadow.flowers()
	_story.hide()
	add_child(_story)
	_camera.look_over(game.map.half_size)
	_camera.jump_to(game.chick.position)


## Hotovou mapu začne kreslit: poprvé od spuštění hry po dávkách, potom celou naráz. Vrátí, jestli
## už je celá.
func _unveil(map: StringName) -> bool:
	if _meadow.visible:
		_way_view.clear()
		return _unveiling.next()
	_meadow.show()
	_story.show()
	if _drawn.has(map):
		return true
	_drawn[map] = true
	# Od nejrůznějších věcí k rostlinám, ty si jsou podobné a zvládnou se najednou.
	_chick.position = _meadow.stand_at(game.chick.position)
	_way_view.rehearse(_chick.position)
	_story.rehearse(_chick.position)
	var things: Array[Node] = [_chick]
	if _hatching:
		things.append_array(_hatching.get_children())
	things.append_array(_story.get_children() + _meadow.get_children())
	_unveiling = Unveiling.new(things)
	return _unveiling.next()


## Když hra stojí (is_stopped), nebaví se ani druhé kuřátko.
func _show_world(delta: float, is_stopped: bool = false) -> void:
	var darkness := game.darkness()
	_show_darkness(darkness, delta)
	var moving := _moving(delta)
	_show_yawn(moving, is_stopped)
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
	_meadow.holes = _story.holes()
	var is_calm := _chick.pastime.doing.is_empty() and game.is_carefree()
	_company.may_play = is_calm and not is_stopped
	_company.refresh(moving, _meadow)
	_tap_glow.refresh(moving)
	_way_view.walker = game.chick.position
	_way_view.refresh(moving, game.advice.step == null, game.level.advice_shuns)
	_tap_mark.refresh(moving)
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


func _show_yawn(delta: float, is_stopped: bool) -> void:
	var chick := game.chick
	var is_busy := chick.leap.is_airborne() or chick.brain.current != null
	var may_start := not (is_busy or game.is_waiting)
	if _yawns.tick(delta, game.clock, may_start, not is_stopped and _may_yawn()):
		_sounds.react(WorldEvent.new(&"yawned", chick.position), chick.position)
	# Kdo při zívání vyskočí nebo hrabe, má nad hlavou dál měsíc, tělo ale dělá to druhé.
	var wanted := 0.0 if is_busy else _yawns.share()
	_chick.yawn = move_toward(_chick.yawn, wanted, delta * YAWN_CHANGES_BY)


## Zívnutí neruší scény, honičku ani pláč. U medvěda a hladového vlka má hráč koukat na ně, ne na
## měsíc. Doma a v úkrytu není potřeba.
func _may_yawn() -> bool:
	var at := game.chick.position
	var is_shown := _passage.shade <= 0.0 and _story.shot().w <= 0.0
	var is_at_home := game.map.is_on_home(at) or game.level.is_at_bed
	var is_in_trouble := game.chick.is_crying() or game.level.is_by_danger
	return game.can_peep() and is_shown and not (is_at_home or is_in_trouble)


func _show_darkness(darkness: float, delta: float) -> void:
	var wanted := Daylight.STORY_NIGHT
	if not _is_story():
		wanted = Vector2(_story.night_darkness(), Tuning.NIGHT_CIRCLE_DARKNESS)
	# Ve dne to není vidět, tam se smí změnit hned.
	_night = _night.move_toward(wanted, delta * NIGHT_CHANGES_BY) if darkness > 0.0 else wanted
	_daylight.refresh(_story.dusk(darkness), game.map.gloom, _story.sunny(), _night)


## Až když kamera stojí, kde má být. Světla v bodech obrazovky by jinak byla o snímek pozadu.
func _show_lights() -> void:
	_way_view.glow(_daylight.dims())
	var circle := _circle(_chick.position, Tuning.NIGHT_CIRCLE_RADIUS)
	_daylight.light_chick(Vector2(circle.x, circle.y), circle.z)
	var lantern := _meadow.shining_lantern()
	if lantern == null:
		_daylight.light_up(Vector2.ZERO, 1.0, 0.0)
		return
	circle = _circle(lantern.middle(), Lantern.SHINES_TO)
	_daylight.light_up(Vector2(circle.x, circle.y), circle.z, lantern.light_around())


## Kruh kolem místa ve světě v bodech obrazovky: střed a na konci poloměr.
func _circle(middle: Vector3, meters: float) -> Vector3:
	var at := _camera.unproject_position(middle)
	var edge := _camera.unproject_position(middle + Vector3(meters, 0, 0))
	return Vector3(at.x, at.y, edge.x - at.x)


func _open_hatching() -> void:
	_hatching = HatchingView.new()
	add_child(_hatching)
	_hatching.build(game.hatching, _chick, game.chick.data.id, _meadow)
	_camera.film(_hatching.shot(), 0.0, 0.0)


## Závěr hry se ukazuje, až když je rodina u domečku. Po něm se kamera vrátí ke kuřátku.
func _show_finale(delta: float) -> void:
	if game.finale == null:
		_finale.close()
		_finale = null
		_passage.shade = 1.0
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


## Večer při líhnutí i v závěru je slyšet jen vítr, hudba se vrátí až ráno a k titulkům.
func _is_quiet() -> bool:
	if game.finale:
		return game.finale.is_at_home() and not game.finale.has_reached(&"titles")
	return game.hatching != null and not game.hatching.has_reached(&"dawn")
