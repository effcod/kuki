class_name WebStory
extends Story
## Pavučina, myška, pavouk, hnízdo schované v trávě, žába s lekníny a listí v dutém kmeni.

const WEB_WIDTH := 3.4
const WEB_UP := 0.35
## O kolik blíž ke kameře pavučina stojí, než je její místo na mapě.
const WEB_FRONT := 0.4
## O kolik se myška zhoupne k půlce, která ještě drží, a za kolik vteřin.
const MOUSE_ASIDE := 0.35
const MOUSE_SWINGS := 0.5
## Za kolik vteřin odříznutá půlka spadne.
const FALL_SECONDS := 0.9
## Ovál na zemi, který je skrz pavučinu vidět, když k ní kuřátko z kterékoli strany přichází:
## střed měřený od pavučiny a poloviční šířka a hloubka. Ověřuje ho web_view_test.gd.
const SEEN_THROUGH := Rect2(0, -4.1, 3.2, 5.4)
## Hromádky listí: místo vůči středu a šířka. Jedna ucpává ústí kmene, druhá leží před ním.
const LEAVES: Array[Vector3] = [Vector3(0.25, -0.6, 1.6), Vector3(-0.05, 0.3, 2.0)]
## Jak velké jsou hromádky, když z nich skoro nic nezbývá.
const FEW_LEAVES := 0.45
const RUSTLE_SECONDS := 0.9

var _level: WebLevel
var _mouse := MouseBody.new()
var _spider := SpiderBody.new()
var _frog := FrogBody.new()
var _acorns := FallenAcorns.new()
var _pads: LilyPads
var _whole: Sprite3D
var _torn: Sprite3D
var _half: Sprite3D
## Odříznutá polovina, než dopadne. Je to kus celé pavučiny, na obrázku ten pravý.
var _falling: Sprite3D
var _falls: float = 1.0
var _was_half: bool = false
var _mouse_aside: float = 0.0
var _nest := NestView.new()
var _leaves := Node3D.new()
var _heaps: Array[Sprite3D] = []


func _init(level: WebLevel) -> void:
	super(level)
	_level = level


func _ready() -> void:
	var web := _level.map.places[WebLevel.WEB] + Vector2(0, WEB_FRONT)
	_whole = Picture.stand(self, "scenery/web", web, WEB_WIDTH, 0.05)
	_torn = Picture.stand(self, "scenery/web_torn", web, WEB_WIDTH, 0.05)
	_half = Picture.stand(self, "scenery/web_half", web, WEB_WIDTH, 0.05)
	_falling = Picture.stand(self, "scenery/web", web, WEB_WIDTH, 0.05)
	_cut_out_falling()
	for threads: Sprite3D in [_whole, _torn, _half, _falling]:
		Picture.lift(threads, WEB_UP)
		# Vlákna do hloubky nepíšou, rostliny za nimi by je proto přemalovaly.
		threads.sorting_offset = Meadow.AFTER_PLANTS
		threads.flip_h = _level.loose_side < 0.0
	# Při opravě se obě pavučiny prolínají, celá proto musí umět být poloprůhledná.
	_whole.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_falling.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_was_half = _level.is_web_half()
	_mouse_aside = _mouse_hangs()
	add_child(_nest)
	_nest.build(_level.map.places[&"bed"])
	_build_leaves()
	add_child(_acorns)
	add_child(_mouse)
	add_child(_spider)
	_pads = LilyPads.new(_level.song, _level.map.pads)
	add_child(_pads)
	add_child(_frog)


func refresh(darkness: float, delta: float) -> void:
	super(darkness, delta)
	var repair := _level.repair
	var mended := repair.mended() if _level.is_mouse_free() else 1.0
	_whole.modulate.a = mended
	_whole.visible = mended > 0.0 and not _level.is_web_half()
	_torn.visible = mended < 1.0
	_drop_half(delta)
	_nest.refresh(_level.nest_shown)
	_leaves.visible = not _level.leaves.is_gone
	var heap := lerpf(FEW_LEAVES, 1.0, _level.leaves.left())
	_leaves.scale = _leaves.scale.lerp(Vector3.ONE * heap, minf(1.0, delta * 9.0))
	_acorns.refresh(_level.life.acorns.places)
	_mouse.is_caught = not _level.is_mouse_free()
	_mouse_aside = move_toward(_mouse_aside, _mouse_hangs(), delta * MOUSE_ASIDE / MOUSE_SWINGS)
	_show(_mouse, _level.mouse, delta, _mouse_aside)
	_spider.visible = _level.is_mouse_free() and not repair.phase.is_empty()
	_spider.hanging = repair.hanging()
	_spider.is_mending = repair.phase == &"mending"
	_show(_spider, _level.spider, delta)
	_show(_frog, _level.song.frog, delta)
	_pads.refresh(delta)


func react(event: WorldEvent) -> void:
	super(event)
	if event.kind == &"web_cut":
		var swing := func(t: float) -> void:
			_whole.rotation.z = sin(t * 30.0) * (1.0 - t) * 0.12
			_half.rotation.z = _whole.rotation.z
		create_tween().tween_method(swing, 0.0, 1.0, 0.6)
	elif event.kind == &"pad_sank":
		_pads.sink(event.target)
	elif event.kind == &"bounced_back":
		_pads.rise()
	elif event.kind == &"leaves_rustled":
		_rustle_leaves()
		_scatter_leaves(3, 0.5)
	elif event.kind == &"leaves_raked":
		_rustle_leaves()
		_scatter_leaves(9, 1.4)
	elif event.kind == &"leaves_cleared":
		_scatter_leaves(26, 3.0)
	elif event.kind == &"heart_lost":
		Feathers.fall(self, chick, _level.hearts.is_empty())
	elif event.kind == &"mouse_answered":
		_mouse.reply()
		_mouse.sing()
	elif event.kind == &"frog_answered":
		_frog.croak()
		_frog.sing()
	elif event.kind.begins_with("tone_"):
		_frog.croak()


## U jezera má bublinu žába, jinak myška. Vzbuzený pavouk má svou vždycky.
## Spící žádnou nemá, měsíček by vypadal jako výzva ke spaní.
func bubbles() -> Array[Bubble]:
	var frog := Bubble.of(_level.song.frog, _frog)
	var mouse := Bubble.of(_level.mouse, _mouse)
	if not frog.icon.is_empty():
		mouse.icon = &""
		mouse.wish = &""
	var spider := _level.spider.icon() if _spider.visible else &""
	var animals: Array[Bubble] = [
		frog,
		mouse,
		Bubble.new(spider, _spider.position + _spider.above_head()),
	]
	return animals + super()


## Byla by rostlina na místě place vidět skrz pavučinu, nebo by ji zepředu zakrývala?
static func is_seen_through(web: Vector2, place: Vector2) -> bool:
	return ((place - web - SEEN_THROUGH.position) / SEEN_THROUGH.size).length() < 1.0


## Z obrázku celé pavučiny nechá jen polovinu, která po řezu padá.
func _cut_out_falling() -> void:
	var size := _falling.texture.get_size()
	_falling.region_enabled = true
	_falling.region_rect = Rect2(size.x / 2.0, 0, size.x / 2.0, size.y)
	_falling.offset.x = 0.0 if _level.loose_side > 0.0 else -size.x / 2.0


## Jak daleko do strany myška visí, ať ji půlka pavučiny drží za obě tlapky.
func _mouse_hangs() -> float:
	return -_level.loose_side * MOUSE_ASIDE if _level.is_web_half() else 0.0


## Odříznutá polovina se sveze k zemi, přitom se složí a zmizí.
func _drop_half(delta: float) -> void:
	_half.visible = _level.is_web_half()
	if _level.is_web_half() and not _was_half:
		_falls = 0.0
	_was_half = _level.is_web_half()
	_falls = minf(1.0, _falls + delta / FALL_SECONDS)
	_falling.visible = _falls < 1.0
	_falling.rotation.z = -_level.loose_side * 0.5 * _falls
	_falling.scale.y = 1.0 - 0.75 * _falls * _falls
	_falling.modulate.a = 1.0 - smoothstep(0.6, 1.0, _falls)


func _build_leaves() -> void:
	var at := _level.leaves.position
	_leaves.position = Vector3(at.x, 0, at.y)
	add_child(_leaves)
	Picture.shadow(_leaves, 1.2, Vector2(0, 0.1))
	for heap in LEAVES:
		_heaps.append(
			Picture.stand(_leaves, "scenery/leaf_pile", Vector2(heap.x, heap.y), heap.z, 0.05)
		)
	Picture.lift(_heaps[0], 0.2)


## Něco se v listí zavrtí.
func _rustle_leaves() -> void:
	for i in _heaps.size():
		var heap := _heaps[i]
		var side := 1.0 - 2.0 * i
		var shake := func(t: float) -> void:
			heap.rotation.z = side * sin(t * 34.0) * (1.0 - t) * 0.06
			heap.scale.y = 1.0 + sin(t * 26.0) * (1.0 - t) * 0.09
		create_tween().tween_method(shake, 0.0, 1.0, RUSTLE_SECONDS)


## Lístky se rozletí do stran, spread je v metrech.
func _scatter_leaves(count: int, spread: float) -> void:
	var at := _level.leaves.position
	for i in count:
		var side := Vector2.from_angle(TAU * i / count + randf_range(-0.3, 0.3))
		var start := at + side * 0.4
		var end := at + side * spread * randf_range(0.6, 1.0) + side * 0.5
		var from := Vector3(start.x, randf_range(0.2, 0.7), start.y)
		var to := Vector3(end.x, Picture.LIFT, end.y)
		_throw_leaf(from, to, randf_range(0.4, 0.7) + spread * 0.25, randf_range(0.6, 1.1))


func _show(body: Body, animal: Character, delta: float, aside: float = 0.0) -> void:
	body.refresh(animal, delta, Vector3(animal.position.x + aside, 0, animal.position.y))
