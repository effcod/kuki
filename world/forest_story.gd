class_name ForestStory
extends Story
## Vlk v pasti a past po něm, keř s dřívkem na prut, chytání v tůni a houští,
## ze kterého vyběhne druhé kuřátko.

const WIDTH := 6.4
const LEAVES := 10
const BUSH_WIDTH := 2.9
const BRANCH_WIDTH := 1.35
## Z podzimního lístku udělá zelený.
const GREEN := Color(0.55, 1.0, 0.5)
const OPEN_TRAP_WIDTH := 1.15
const TWIG_SECONDS := 0.55

var _level: ForestLevel
var _thicket: Thicket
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


func refresh(darkness: float, delta: float) -> void:
	super(darkness, delta)
	_bush.visible = not _level.is_bush_cut()
	_cut_bush.visible = _level.is_bush_cut()
	_branch.visible = _level.is_branch_lying()
	_fishing.refresh(delta)
	_wolf.refresh(delta)
	_open_trap.visible = _level.is_trap_open()


func react(event: WorldEvent) -> void:
	super(event)
	match event.kind:
		&"thicket_rustled", &"friend_came_out":
			_shake(_thicket)
			_drop_leaves(_thicket.position + Vector3(0, 1.5, -0.6), 1.9, LEAVES)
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


func _build_thicket() -> void:
	var at := _level.map.places[&"thicket"]
	Picture.shadow(self, WIDTH * 0.5, at + Vector2(0, -0.55))
	_thicket = Thicket.new(at + Vector2(0, -0.15), WIDTH)
	add_child(_thicket)


## Uříznuté dřívko odskočí od keře ke kuřátku.
func _throw_twig(from: Vector2, to: Vector2) -> void:
	var twig := Picture.stand(self, "scenery/stick", from, BRANCH_WIDTH, 0.5)
	var start := Vector3(from.x, 1.3, from.y + 0.6)
	Picture.fly(twig, start, Vector3(to.x, 0.7, to.y + 0.3), 0.8, TWIG_SECONDS)
	var tween := twig.create_tween()
	tween.tween_property(twig, "rotation:z", 0.4, TWIG_SECONDS).from(0.4 - TAU)
	tween.tween_callback(twig.queue_free)
