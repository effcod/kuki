class_name TrappedWolfView
extends Node3D
## Vlk v pasti, kousnutí s pírky a ryba, kterou mu kuřátko hodí. Co vlk dělá, určuje TrappedWolf.

const TRAP_WIDTH := 0.85
## Zadní díl pasti je za tlapkou, přední před ní.
const TRAP_BACK := Vector3(0, 0, -0.12)
const TRAP_FRONT := Vector3(0, 0, 0.18)
const DROP_SIZE := 0.17
const DROP_COLOR := Color("c8202c")
const FISH_WIDTH := 0.95
## Kde má kuřátko zobáček.
const BEAK := Vector3(0, 0.95, 0.4)

## Kde na mapě past je. Zůstane tam i otevřená.
var trap_at: Vector2
var _level: ForestLevel
var _chick: ChickBody
var _body := WolfBody.new()


func build(level: ForestLevel, chick: ChickBody) -> void:
	_level = level
	_chick = chick
	var wolf := level.wolf.character
	# Tělo se v pasti neotáčí, podle prvního směru leží napořád. Potom už se otáčí jen hlava.
	wolf.facing = TrappedWolf.FACING
	_body.is_trapped = true
	add_child(_body)
	refresh(0.0)
	var paw := _body.position + _body.trap_place()
	trap_at = Vector2(paw.x, paw.z)
	stand_trap(self, paw, wolf.facing.x > 0.0)


## Past kolem tlapky. Kolík je na obrázku vpravo, tedy za vlkem, který leží hlavou doleva.
## Když leží doprava, musí se obrázek převrátit, jinak by tlapka byla vedle čelistí.
static func stand_trap(parent: Node3D, paw: Vector3, looks_right: bool) -> Array[Sprite3D]:
	var jaws: Array[Sprite3D] = []
	for jaw: Array in [["scenery/trap_back", TRAP_BACK], ["scenery/trap_front", TRAP_FRONT]]:
		var picture: String = jaw[0]
		var shift: Vector3 = jaw[1]
		var at := Vector2(paw.x + shift.x, paw.z + shift.z)
		jaws.append(Picture.stand(parent, picture, at, TRAP_WIDTH))
		jaws[-1].flip_h = looks_right
	return jaws


func refresh(delta: float) -> void:
	visible = not _level.is_trap_open()
	var wolf := _level.wolf.character
	_body.refresh(wolf, delta, Vector3(wolf.position.x, 0, wolf.position.y))


func react(event: WorldEvent) -> void:
	match event.kind:
		&"wolf_whimpered":
			_body.whine()
		&"bitten":
			_ruffle()
		&"fish_thrown":
			_throw_fish()


func bubble() -> Bubble:
	if not visible:
		return Bubble.new(&"", _body.position + _body.above_head())
	return Bubble.of(_level.wolf.character, _body)


## Z kuřátka vyletí pár pírek a jedna malá kapka.
func _ruffle() -> void:
	var from := _chick.position + Vector3(0, 0.8, 0.3)
	Feathers.fall(self, _chick)
	var drop := Picture.dot(self, DROP_SIZE, DROP_COLOR)
	var ground := Vector3(from.x + 0.35, 0.08, from.z + 0.35)
	Picture.fly(drop, from, ground, 0.3, 0.6)
	drop.create_tween().tween_callback(drop.queue_free).set_delay(1.8)


## Ryba letí obloukem ze zobáčku vlkovi do tlamy.
func _throw_fish() -> void:
	var fish := Picture.stand(self, "scenery/fish", Vector2.ZERO, FISH_WIDTH, 0.5)
	var to := _body.position + _body.snout()
	Picture.fly(fish, _chick.position + BEAK, to, 1.3, TrappedWolf.FISH_FLIES)
	var tween := fish.create_tween()
	tween.tween_property(fish, "rotation:z", -TAU, TrappedWolf.FISH_FLIES).from(0.0)
	tween.tween_callback(fish.queue_free)
