class_name BearStory
extends Story
## Medvědí les: medvěd, trní na kraji, dub s úlem a dutý strom, který zavalila kláda.

const THORNS_WIDTH := 2.4
const TREE := "scenery/mother_tree"
const DARK := "scenery/mother_tree_dark"
const TREE_WIDTH := 6.9
const TREE_SINK := 0.04
## Jak daleko za stromem je zadní stěna dutiny, před ní stojí máma.
const BACK := Vector3(0, 0, -2.2)
const LEAVES := 5
## Odkud je medvěd slyšet chrápat a jak hlasitě zblízka.
const SNORES_TO := 14.0
## Jakou část cesty k medvědovi se při řvaní a při honičce kamera posune a o kolik metrů nejvýš.
const GLANCES := Vector2(0.55, 0.3)
const MOST_GLANCE := 3.4
## Jak dlouho se kamera dívá, že vlk medvěda drží. Potom je na řadě cesta k úlu.
const SHOWS_WOLF_FOR := 2.5

var _level: BearLevel
var _bear := BearBody.new()
var _burrows: BurrowView
var _tree: BlockedTreeView
var _hive: HiveView
var _reunion: ReunionView
## Jak dlouho už vlk medvěda drží.
var _since_held: float = 0.0


func _init(level: BearLevel) -> void:
	super(level)
	_level = level


func _ready() -> void:
	var places := _level.map.places
	var thorns := places[&"feather"]
	Picture.shadow(self, THORNS_WIDTH * 0.55, thorns + Vector2(0, 0.1))
	Picture.stand(self, "plants/thorns", thorns + Vector2(0, 0.6), THORNS_WIDTH, 0.0)
	build_tree(self, places[&"tree"])
	_tree = BlockedTreeView.new(_level.trunk, places)
	add_child(_tree)
	_hive = HiveView.new(_level)
	_hive.chick = chick
	add_child(_hive)
	add_child(_bear)
	_burrows = BurrowView.new(_level)
	_burrows.chick = chick
	_burrows.friend = friend
	add_child(_burrows)
	_reunion = ReunionView.new(_level.reunion, _level.is_mother_free())
	add_child(_reunion)


func refresh(darkness: float, delta: float) -> void:
	super(darkness, delta)
	var bear := _level.bear.character
	_bear.visible = not _level.is_bear_gone()
	_bear.refresh(bear, delta, Vector3(bear.position.x, 0, bear.position.y))
	_burrows.refresh(darkness, delta)
	_tree.refresh()
	_since_held = _since_held + delta if _level.bear.phase == &"held" else 0.0
	# Ukazuje na něj vlk: buď medvěda drží, nebo k spícímu přiběhl na hvizd zdálky.
	var is_wolf_idle := _level.is_wolf_here and _level.bear.is_lying()
	_hive.leads_to_hive = _since_held >= SHOWS_WOLF_FOR or is_wolf_idle
	_hive.refresh(darkness, delta)
	_reunion.refresh(delta)


func react(event: WorldEvent) -> void:
	super(event)
	_tree.react(event)
	_hive.react(event)
	match event.kind:
		&"bear_gave_up":
			# Křoví si lístky shazuje samo, tohle je pro kraj lesa.
			if _level.bear.is_chick_safe() and not _burrows.is_chick_near():
				_rustle()
		&"heart_lost":
			Feathers.fall(self, chick, _level.hearts.is_empty())


func bubbles() -> Array[Bubble]:
	var bear := Bubble.new(_level.bear.character.icon(), _bear.position + _bear.above_head())
	var those: Array[Bubble] = [bear, _hive.bubble()]
	return those + super()


## Chrápe, jen dokud opravdu spí. Když přestane, je to znamení, že se něco děje.
func loops() -> Dictionary[StringName, float]:
	var heard: Dictionary[StringName, float] = {}
	if _hive.buzz() > 0.0:
		heard[&"bees"] = _hive.buzz()
	if _level.bear.phase == &"sleeping":
		heard[&"snore"] = clampf(1.0 - _level.bear.distance() / SNORES_TO, 0.0, 1.0)
	return heard


## Vztyčený medvěd je vysoký, u horního okraje by nebylo vidět, že řve.
func glance() -> Vector2:
	var bear := _level.bear
	var share := 0.0
	if bear.phase == &"roaring" or bear.is_fleeing() or _since_held > 0.0:
		share = GLANCES.x if _since_held < SHOWS_WOLF_FOR else 0.0
	elif bear.is_hunting():
		share = GLANCES.y
	return (bear.offset() * share).limit_length(MOST_GLANCE)


func shot() -> Vector4:
	return _reunion.shot(Vector2(chick.position.x, chick.position.z))


func gift() -> Vector4:
	return _reunion.gift()


func friend_gift() -> Vector4:
	return _reunion.friend_gift()


func sunny() -> float:
	return _reunion.sunny()


func dusk(darkness: float) -> float:
	return _reunion.dusk(darkness)


func night_darkness() -> float:
	return Tuning.BEAR_FOREST_DARKNESS


func mood() -> StringName:
	if _reunion.is_on():
		return _reunion.mood()
	var bear := _level.bear
	var is_dangerous := bear.is_hunting() or bear.is_fleeing() or bear.phase == &"held"
	return &"danger" if is_dangerous else &"calm"


## Kolem kuřátka spadne pár lístků, medvěd ho ztratil.
func _rustle() -> void:
	for i in LEAVES:
		var side := Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.2, 0.7))
		var from := chick.position + Vector3(0, 1.4, 0) + side * 0.4
		_throw_leaf(from, chick.position + side, 0.3, randf_range(0.6, 1.0))


## Dutina je průhledná, tmu v ní dělá dvakrát stejný obrázek: jednou je to její podlaha, podruhé
## zadní stěna, která zakryje, co roste za stromem. Před ní se vejde máma.
static func build_tree(parent: Node3D, at: Vector2) -> void:
	Picture.shadow(parent, TREE_WIDTH * 0.45, at + Vector2(0, -0.6))
	Picture.stand_inside(parent, DARK, at, TREE_WIDTH, TREE_SINK)
	var back := Picture.stand_inside(parent, DARK, at, TREE_WIDTH, TREE_SINK)
	var paint := back.material_override as ShaderMaterial
	paint.set_shader_parameter("plane_at", back.position + BACK)
	paint.set_shader_parameter("plane_faces", Picture.toward())
	Picture.cast_from(Picture.stand(parent, TREE, at, TREE_WIDTH, TREE_SINK))
