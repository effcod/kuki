class_name GameView
extends WorldView
## Co je na obrazovce nad světem: ukazatele, tlačítka, bubliny a jmenovky. Ukáže, co hra a svět
## zrovna říkají. Co se stane po stisku, patří do Main.

## Jak rychle tlačítka zmizí, když postavy vede příběh.
const CONTROLS_FADE := 3.0
## Na kolik metrů kuřátko pozná, jak se zvíře jmenuje, a skutek, který si o tom zapamatuje.
const MEETS_AT := 4.0
const MET := "met_%s"
## Kolik místa kolem nohou kuřátka má zůstat bez jmenovky.
const CHICK_WIDTH := 90.0
## Kdo je za kamerou, toho Godot na obrazovku přepočítat neumí, stačí ale vědět, kterým směrem je.
const FAR_AWAY := 100000.0
## Zvíře, které něco chce, se ozve brzy a potom čím dál míň, ať to při dlouhém hledání neotravuje.
const FIRST_CALL := 3.0
const CALLS_AGAIN := 10.0
const LONGEST_SILENCE := 40.0
## Do jaké dálky je slyšet.
const CALLS_TO := 16.0

## Bubliny, jak jsou zrovna na obrazovce. Pořadí je stejné jako v _animal_icons.
var _bubbles: Array[Bubble] = []
## Zvíře, u kterého je teď jmenovka.
var _named: Body
var _until_call: float = FIRST_CALL
var _silence: float = CALLS_AGAIN
## Co chce ten, kdo teď volá. Prázdné znamená, že v doslechu nikdo takový není.
var _calls_for: StringName = &""

@onready var _controls: Controls = $Ui/Controls
@onready var _hud: Hud = $Ui/Hud
@onready var _chick_icon: HeadIcon = $Ui/ChickIcon
@onready var _animal_icons: Control = $Ui/AnimalIcons
@onready var _name_tag: NameTag = $Ui/NameTag
@onready var _footsteps: Footsteps = $Ui/Footsteps
@onready var _walk_hint: WalkHint = $Ui/WalkHint


## Než se poprvé postaví mapa, je na obrazovce jen tma.
func _start_in_dark() -> void:
	_hud.is_story = true
	_hud.energy = game.chick.energy.value
	_hud.travel_shade = _passage.shade
	_controls.hide()


## Během stavby ukazatele zůstanou, jak byly, jen se zatmí a tmou jdou stopy.
func _show_dark() -> void:
	_hud.travel_shade = _passage.shade
	_footsteps.strength = _passage.steps()
	_footsteps.goes_left = game.chick.facing.x < 0.0
	# Po přeskočeném přivítání schová tma i ukazatele, v závěru už nejsou.
	_hud.is_shade_over = game.finale != null and not _hud.is_story


func _show_ui(delta: float = get_process_delta_time()) -> void:
	_controls.show()
	_footsteps.strength = _passage.steps()
	# Na začátku závěru zmizí ukazatele až ve tmě, jinak by bliknutím zmizely z lesa.
	_hud.is_shade_over = game.finale != null and not game.finale.is_at_home()
	_hud.is_story = _is_story() and not _hud.is_shade_over
	_controls.offers_pet = game.hatching != null and game.hatching.can_pet()
	_controls.tap_hint = _tap_hint()
	_sounds.is_lonely = _is_quiet()
	_hud.energy = game.chick.energy.value
	_hud.is_rainbow = game.chick.energy.is_rainbow
	_hud.day_time = game.clock.time
	_hud.dusk_at = DayClock.DUSK
	_hud.sleep_shade = _sleep_shade()
	_hud.travel_shade = maxf(_passage.shade, game.defeat_shade())
	if game.finale:
		_hud.travel_shade = maxf(_passage.shade, game.finale.shade())
	_hud.things = game.chick.belongings()
	if _story.family_feather().is_flying():
		_hud.things.erase(Reunion.FEATHER)
	_hud.shows_hearts = game.chick.deeds.has(&"saw_forest")
	_hud.hearts = game.chick.hearts.value
	_hud.heart = (game.chick.data as ChickData).heart
	_hud.most_hearts = game.chick.hearts.most
	_story.show_white_feather(game.finale == null)
	_hud.feathers.show(game.chick.leap.feathers, game.chick.leap.flaps_left())
	_controls.wants_taps = game.chick.is_tapped()
	_controls.offers_peep = game.can_peep
	_controls.things = _hud.things
	# V medvědím lese radí, kdy pískat, kláda a medvěd. Po přivítání už píšťalka potřeba není.
	var knows_whistle := game.level is BearLevel or game.chick.deeds.has(BearLevel.MOTHER)
	var is_new_whistle := not knows_whistle and not game.chick.deeds.has(FreeWolf.CALLED)
	var offered := game.nearby
	var advised := game.advice.button(offered)
	_controls.hints_whistle = is_new_whistle or game.level.hints.has(&"whistle")
	_controls.hints_jump = game.level.hints.has(&"jump") or advised == &"jump"
	_controls.hints_action = advised == &"action"
	_controls.hints_dig = advised == &"dig"
	var can_act := not game.is_sleeping() and game.finale == null
	_controls.action_icon = game.main_action if can_act else &""
	_controls.offers_dig = can_act and offered == ChickActions.GRASS
	_controls.offers_dunk = can_act and offered == HeadDunk.KIND
	_show_column()
	var leap := game.chick.leap
	_controls.jump_icon = &"fly" if leap.flying or game.will_fly else &"jump"
	var can_flap := leap.flying and leap.flaps_left() > 0
	_controls.hints_flap = can_flap and not game.chick.deeds.has(WhiteFeather.FLAPPED)
	_controls.is_flap_spent = leap.flying and leap.feathers > 0 and not can_flap
	var icon := game.chick.icon()
	var is_busy := game.chick.hunger.is_calling() or game.chick.is_crying()
	if game.finale:
		icon = &""
	elif game.is_waiting:
		# Hráč ťukl a kuřátko nejde. Ať je vidět, že o tom ví.
		icon = &"alert"
	elif _yawns.is_on():
		icon = &"sleep"
	elif icon.is_empty() and game.is_sleepy and not (is_busy or game.chick.is_tapped()):
		icon = &"sleep"
	# I po konci děje, než se kamera vrátí ke kuřátku, na obrazovce nic navíc není.
	var is_led := game.level.is_leading or _story.shot().w > 0.0
	_show_story(is_led, delta)
	_hud.shows_day = not is_led and game.finale == null
	if is_led:
		icon = &""
	var is_dark := _hud.travel_shade > 0.0 or _hud.sleep_shade > 0.0
	var is_first_walk := game.chick.deeds.has(Progress.NOT_WALKED)
	_walk_hint.is_wanted = is_first_walk and not (is_led or is_dark)
	var taken := _hud.taken() + _controls.taken() + _walk_hint.taken()
	taken.append_array(_hud.below_things())
	var above := _camera.unproject_position(_chick.position + _chick.above_head())
	_chick_icon.show_at(icon, above, taken, 0, 0, delta)
	var bubbles := _company.bubbles() + _story.bubbles()
	if is_led or game.finale:
		for bubble in bubbles:
			bubble.icon = &""
			bubble.wish = &""
	# Bubliny zvířat uhnou i té nad kuřátkem.
	if _chick_icon.visible:
		taken.append(_chick_icon.area())
	_show_bubbles(bubbles, taken, delta)
	_call(bubbles, delta)


func _show_column() -> void:
	var column := _hud.column
	column.held = game.chick.in_wing
	column.touched = _controls.touched
	column.hinted = &"whistle" if _controls.is_whistle_hinted() else &""
	column.feather_pull = _story.family_feather().pull
	column.feather_sway = _story.family_feather().sway
	column.from = _camera.unproject_position(_chick.position + Vector3(0, 0.6, 0))


## Když postavy vede příběh, tlačítka se rozplynou a místo nich se vynoří to na přeskočení.
## Srdíčko navíc letí k ukazateli.
func _show_story(is_led: bool, delta: float) -> void:
	var is_story := is_led or _is_story()
	var is_fading := is_led and not (_is_story() or _controls.is_story)
	is_fading = is_fading and _controls.modulate.a > 0.0
	_controls.is_story = is_story and not is_fading
	var shown := 0.0 if is_fading else 1.0
	_controls.modulate.a = move_toward(_controls.modulate.a, shown, delta * CONTROLS_FADE)
	var gift := _story.gift()
	_hud.gift = gift.w
	_hud.gift_from = _camera.unproject_position(Vector3(gift.x, gift.y, gift.z))
	var friends := _story.friend_gift()
	_hud.friend_gift = friends.w
	_hud.friend_gift_to = _camera.unproject_position(Vector3(friends.x, friends.y, friends.z))
	_hud.friend_heart = (game.friend.chick.data as ChickData).heart


## Každá bublina má svůj uzel, přidají se podle potřeby. Nadbytečné se schovají.
func _show_bubbles(
	bubbles: Array[Bubble], taken: Array[Rect2] = [], delta: float = get_process_delta_time()
) -> void:
	_bubbles = bubbles
	while _animal_icons.get_child_count() < bubbles.size():
		var added := HeadIcon.new()
		added.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_animal_icons.add_child(added)
	var asking: Array[int] = []
	for i in _animal_icons.get_child_count():
		var icon := _animal_icons.get_child(i) as HeadIcon
		if i < bubbles.size():
			var bubble := bubbles[i]
			if bubble.wish.is_empty():
				var at := _camera.unproject_position(bubble.place)
				icon.show_at(bubble.icon, at, taken, bubble.total, bubble.done, delta)
			else:
				asking.append(i)
		else:
			icon.show_at(&"", icon.position, [], 0, 0, delta)
	_show_asking(bubbles, asking, taken, delta)


## Bublina toho, kdo něco chce, na tomhle místě obrazovky. Null, když tam žádná není.
func _bubble_at(at: Vector2) -> Bubble:
	for i in mini(_bubbles.size(), _animal_icons.get_child_count()):
		var icon := _animal_icons.get_child(i) as HeadIcon
		if icon.visible and not _bubbles[i].wish.is_empty() and icon.area().has_point(at):
			return _bubbles[i]
	return null


## Bubliny těch, kdo od hráče něco chtějí. Kdo není vidět, má ji u okraje obrazu. Když by se tam
## dvě potkaly, uhne ta vzdálenější.
func _show_asking(
	bubbles: Array[Bubble], asking: Array[int], taken: Array[Rect2], delta: float
) -> void:
	var from := _chick.position
	asking.sort_custom(
		func(a: int, b: int) -> bool:
			return (
				bubbles[a].stands.distance_squared_to(from)
				< bubbles[b].stands.distance_squared_to(from)
			)
	)
	var screen := get_viewport().get_visible_rect().size
	var covers := _hud.taken()
	var walls := taken.duplicate()
	walls.append(_chick_area())
	for i in asking:
		var bubble := bubbles[i]
		var icon := _animal_icons.get_child(i) as HeadIcon
		var body := _on_screen(bubble.middle())
		var away := ScreenEdge.hidden(body, screen, covers)
		var is_away := away > 0.0
		var kind := bubble.icon
		if is_away:
			# Radost ani smutek toho, koho není vidět, by u okraje jen mátly.
			kind = bubble.wish if _may_point() else &""
		icon.hold(kind, _on_screen(bubble.place), body, away, walls if is_away else taken, delta)
		if icon.visible:
			walls.append(icon.area())


## Smí se teď ukazovat, kde kdo co chce? Ne, když vede hra, je tma, kuřátko spí nebo loví. Ani
## když vedou po zemi stopy rady: dva různé směry by dítě nepochopilo.
func _may_point() -> bool:
	var is_dark := _passage.shade > 0.0 or game.is_defeated() or game.is_sleeping()
	var is_led := _is_story() or game.level.is_leading or _story.shot().w > 0.0
	return not (is_dark or is_led or game.chick.is_tapped() or _way_view.is_leading())


## Kdo na sebe volá, je slyšet z místa, kde je. Je to jen zvuk, ve hře se tím nic nestane.
## S novým přáním a s každým příchodem do doslechu začne znovu.
func _call(bubbles: Array[Bubble], delta: float) -> void:
	if not _may_point():
		return
	var caller := _caller(bubbles)
	var wish := caller.wish if caller else &""
	if wish != _calls_for:
		_calls_for = wish
		_until_call = FIRST_CALL
		_silence = CALLS_AGAIN
	if caller == null:
		return
	_until_call -= delta
	if _until_call > 0.0:
		return
	_until_call = _silence
	_silence = minf(_silence * 2.0, LONGEST_SILENCE)
	var at := Vector2(caller.stands.x, caller.stands.z)
	_sounds.react(WorldEvent.new(caller.call_sound, at, CALLS_TO), game.chick.position)


func _caller(bubbles: Array[Bubble]) -> Bubble:
	for bubble in bubbles:
		var at := Vector2(bubble.stands.x, bubble.stands.z)
		var is_heard := at.distance_to(game.chick.position) <= CALLS_TO
		if is_heard and not (bubble.wish.is_empty() or bubble.call_sound.is_empty()):
			return bubble
	return null


## Místo na obrazovce i pro toho, kdo je za kamerou.
func _on_screen(place: Vector3) -> Vector2:
	if not _camera.is_position_behind(place):
		return _camera.unproject_position(place)
	var way := _camera.to_local(place)
	var middle := get_viewport().get_visible_rect().get_center()
	return middle + Vector2(way.x, -way.y).normalized() * FAR_AWAY


func _tap_hint() -> Vector2:
	var place := _hatching.tap_place() if _hatching else Vector3.INF
	return _camera.unproject_position(place) if place.is_finite() else Vector2.INF


func _sleep_shade() -> float:
	if game.hatching:
		return game.hatching.sleep_shade()
	if not game.is_sleeping():
		return 0.0
	var passed := 1.0 - game.chick.brain.current.seconds_left / Game.SLEEP_SECONDS
	return sin(clampf(passed, 0.0, 1.0) * PI)


## Když kuřátko potká zvíře poprvé zblízka, na pár vteřin se u něj ukáže jeho jméno.
func _show_name(delta: float) -> void:
	var is_dark := _passage.shade > 0.0 or game.is_defeated() or game.is_sleeping()
	if _is_story() or is_dark:
		_name_tag.visible = false
		return
	# Dokud jmenovka čeká na volné místo, může kuřátko od zvířete zase odejít.
	if not is_instance_valid(_named) or _name_tag.is_waiting() or _name_tag.is_over():
		_named = _stranger()
		if _named:
			_introduce(_named.who.data)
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


## Česká jmenovka učí i anglický druh, anglická je jen anglicky (H252).
func _introduce(data: CharacterData) -> void:
	var kind := tr(data.kind)
	if not Texts.is_english():
		kind = "%s · %s" % [kind, Texts.in_english(data.kind)]
	_name_tag.start(tr(data.name), kind)


## Skutek, že kuřátko zná zvíře, u kterého je teď vidět jmenovka. Bez jmenovky je prázdný.
func _met() -> StringName:
	return StringName(MET % _named.who.data.id) if _name_tag.visible else &""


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
	var taken := _hud.taken() + _controls.taken() + _walk_hint.taken()
	for icon: HeadIcon in _animal_icons.get_children():
		if icon.visible:
			taken.append(icon.area())
	taken.append(_chick_icon.area())
	taken.append(_chick_area())
	return taken


func _chick_area() -> Rect2:
	var feet := Rect2(_camera.unproject_position(_chick.position), Vector2.ZERO)
	return feet.grow_individual(CHICK_WIDTH / 2.0, CHICK_WIDTH, CHICK_WIDTH / 2.0, 0.0)
