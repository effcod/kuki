class_name ForestStory
extends Story
## Vlk v pasti a past po něm, keř s dřívkem na prut, chytání v tůni, houští, ze kterého hráč
## vysvobodí druhé kuřátko, a smrky, které se potom rozestoupí.

const WIDTH := 6.4
const LEAVES := 10
## Kde v roští spí hráčovo a kde druhé kuřátko. Díra je větší než v křoví u medvěda.
const INSIDE: Array[Vector3] = [Vector3(-0.28, -0.8, -0.3), Vector3(0.46, -0.72, -0.6)]
const BUSH_WIDTH := 2.9
const BRANCH_WIDTH := 1.35
## Z podzimního lístku udělá zelený.
const GREEN := Color(0.55, 1.0, 0.5)
const OPEN_TRAP_WIDTH := 1.15
const TWIG_SECONDS := 0.55
## Kam a jak odlétne odtažená větev.
const BRANCH_FLIES := Vector3(3.4, 0.2, 2.2)
const BRANCH_SECONDS := 0.8
const BRANCH_LIES := 0.8
## O kolik se smrky rozestoupí, za jak dlouho a v jaké výšce se na ně kamera dívá.
const TREES_PART_BY := 2.6
const TREES_PART_IN := 1.1
## Odkud od středu průchodu už smrk uhýbá dolů.
const TREES_PART_FROM := 0.6
const TREE_WIDTH := 3.1
const WAY_LOOKS_AT := 0.6
const WAY_SEEN_FROM := 2.5
## Kam před roštím ještě sahají na obrazovce větve přes díru.
const HOLE_REACHES := Vector3(0, 0, 0.9)

var _level: ForestLevel
var _thicket: Thicket
var _bed := BushBed.new()
var _bush: Sprite3D
var _cut_bush: Sprite3D
var _branch: Sprite3D
var _fishing := FishingView.new()
var _wolf := TrappedWolfView.new()
var _open_trap: Sprite3D


func _init(level: ForestLevel) -> void:
	super(level)
	_level = level


func _ready() -> void:
	_build_thicket()
	var bush := _level.map.places[&"bush"]
	Picture.shadow(self, BUSH_WIDTH * 0.55, bush + Vector2(0, 0.1))
	var front := bush + Vector2(0, ForestLevel.BUSH_RADIUS * 0.7)
	_bush = Picture.stand(self, "scenery/bush", front, BUSH_WIDTH, 0.05)
	_cut_bush = Picture.stand(self, "scenery/bush_cut", front, BUSH_WIDTH, 0.05)
	Picture.cast_from(_bush)
	Picture.cast_from(_cut_bush)
	var branch := _level.map.places[&"branch"]
	_branch = Picture.stand(self, "scenery/stick", branch, BRANCH_WIDTH, 0.1)
	add_child(_fishing)
	_fishing.build(_level, self)
	add_child(_wolf)
	_wolf.build(_level, chick)
	_open_trap = Picture.stand(self, "scenery/trap_open", _wolf.trap_at, OPEN_TRAP_WIDTH)


func _exit_tree() -> void:
	BushBed.let_out([chick, friend])


func refresh(darkness: float, delta: float) -> void:
	super(darkness, delta)
	_bush.visible = not _level.is_bush_cut()
	_cut_bush.visible = _level.is_bush_cut()
	_branch.visible = _level.is_branch_lying()
	_fishing.refresh(delta)
	_wolf.refresh(delta)
	_open_trap.visible = _level.is_trap_open()
	_thicket.refresh(_level.rescue.closed(), delta)
	_sleep_in_thicket(delta)


func react(event: WorldEvent) -> void:
	super(event)
	match event.kind:
		&"thicket_rustled", &"friend_came_out":
			_rustle_thicket()
		&"friend_peeped", &"friend_peeped_near":
			_shake(_thicket)
		&"branch_pulled":
			_drop_leaves(_thicket.position + Vector3(0, 1.1, 0.1), 1.2, LEAVES, GREEN)
			_throw_branch()
		&"bear_way_opened":
			_part_trees()
		&"bush_rustled":
			_shake(_bush)
			_drop_leaves(_bush.position + Vector3(0, 1.3, 0.1), 1.0, LEAVES, GREEN)
		&"branch_cut":
			_shake(_cut_bush)
			_drop_leaves(_cut_bush.position + Vector3(0, 1.1, 0.1), 1.0, LEAVES, GREEN)
			_throw_twig(event.target, event.position)
	_fishing.react(event)
	_wolf.react(event)


func bubbles() -> Array[Bubble]:
	var those: Array[Bubble] = [_wolf.bubble(), _fishing.bubble()]
	return those + super()


## Pírko by zakrylo větve i toho, kdo za nimi vykukuje.
func _clear_of() -> Vector3:
	return super() if _level.rescue.is_done() else _thicket.position + HOLE_REACHES


## Kamera se na chvíli podívá, kudy se jde k medvědovi.
func shot() -> Vector4:
	if not _level.rescue.is_showing_way():
		return Vector4.ZERO
	var way := _level.rescue.way()
	return Vector4(way.x - WAY_SEEN_FROM, WAY_LOOKS_AT, way.y, 1.0)


func _build_thicket() -> void:
	var at := _level.map.places[&"thicket"]
	Picture.shadow(self, WIDTH * 0.5, at + Vector2(0, -0.55))
	_thicket = Thicket.new(at + Vector2(0, -0.15), WIDTH)
	add_child(_thicket)


func _rustle_thicket() -> void:
	_shake(_thicket)
	_drop_leaves(_thicket.position + Vector3(0, 1.5, -0.6), 1.9, LEAVES)


func _sleep_in_thicket(delta: float) -> void:
	if chick == null or chick.who == null:
		return
	var was_used := _bed.is_used
	_bed.watch(chick.who, _level.sleeps_in_shelter, _level.rescue.is_showing_way())
	if _bed.is_used != was_used:
		_rustle_thicket()
	BushBed.move_both(chick, friend, _thicket if _bed.is_used else null, INSIDE, delta)


## Odtažená větev odletí obloukem stranou, každá na druhou než ta před ní, a na zemi zmizí.
func _throw_branch() -> void:
	var pulled := _level.rescue.pulled
	var from := _thicket.branch_at(pulled - 1)
	var side := -1.0 if pulled % 2 == 1 else 1.0
	var branch := Picture.stand(self, Thicket.BRANCH, Vector2.ZERO, Thicket.BRANCH_WIDTH, 0.5)
	branch.transform = from
	var to := from.origin + BRANCH_FLIES * Vector3(side, 0, 1)
	to.y = BRANCH_FLIES.y
	Picture.fly(branch, from.origin, to, 1.6, BRANCH_SECONDS)
	var tween := branch.create_tween()
	tween.tween_property(branch, "rotation:z", branch.rotation.z - side * TAU, BRANCH_SECONDS)
	tween.tween_interval(BRANCH_LIES)
	tween.tween_property(branch, "modulate:a", 0.0, 0.4)
	tween.tween_callback(branch.queue_free)


## Smrky z průchodu, které už jsou pryč, se ještě rozestoupí na obě strany a zmizí mezi ostatními.
func _part_trees() -> void:
	for gate in _level.map.gates:
		for at in gate.trees:
			var tree := Picture.stand(self, "scenery/spruce_dark", at, TREE_WIDTH, 0.04)
			var side := -1.0 if at.y < gate.place.y + TREES_PART_FROM else 1.0
			var tween := tree.create_tween().set_ease(Tween.EASE_IN_OUT)
			tween.set_trans(Tween.TRANS_SINE).set_parallel()
			var to := tree.position.z + side * TREES_PART_BY
			tween.tween_property(tree, "position:z", to, TREES_PART_IN)
			tween.tween_property(tree, "modulate:a", 0.0, 0.3).set_delay(TREES_PART_IN - 0.3)
			tween.chain().tween_callback(tree.queue_free)


## Uříznuté dřívko odskočí od keře ke kuřátku.
func _throw_twig(from: Vector2, to: Vector2) -> void:
	var twig := Picture.stand(self, "scenery/stick", from, BRANCH_WIDTH, 0.5)
	var start := Vector3(from.x, 1.3, from.y + 0.6)
	Picture.fly(twig, start, Vector3(to.x, 0.7, to.y + 0.3), 0.8, TWIG_SECONDS)
	var tween := twig.create_tween()
	tween.tween_property(twig, "rotation:z", 0.4, TWIG_SECONDS).from(0.4 - TAU)
	tween.tween_callback(twig.queue_free)
