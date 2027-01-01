class_name FamilyHome
extends Node3D
## Co u domečku přibylo po závěru hry: máma, nová fotka na zdi a pírko ve schránce.

const FEATHER_WIDTH := 0.42
## Odkud pírko ze schránky vykukuje, posun od jejího místa.
const IN_BOX := Vector3(-0.12, 0.98, 0.05)
const ABOVE_BOX := Vector3(0, 1.55, -0.9)
const FEATHER_FLIES := 0.5
const FEATHER_SHOWN := 2.6

var _level: MeadowLevel
var _mother := MotherBody.new()
var _photo := WallPhoto.new()
var _feather: Sprite3D


func build(level: MeadowLevel, hero: StringName) -> void:
	_level = level
	add_child(_mother)
	add_child(_photo)
	_photo.build(hero, level.map.home)
	_feather = Picture.stand(self, "scenery/feather_tail", Vector2.ZERO, FEATHER_WIDTH, 0.0)
	_feather.position = Vector3(level.letter.at.x, 0, level.letter.at.y) + IN_BOX
	_feather.rotation.z = 0.25


func refresh(delta: float) -> void:
	visible = _level.mother.is_home()
	_feather.visible = _level.letter.is_waiting()
	if not visible:
		return
	var mother := _level.mother.character
	_mother.refresh(mother, delta, Vector3(mother.position.x, 0, mother.position.y))


## Vykřičník nad schránkou. Dokud v ní nic není, bublina vůbec není potřeba.
func bubbles() -> Array[Bubble]:
	if not _level.letter.is_waiting():
		return []
	var box := Vector3(_level.letter.at.x, 0, _level.letter.at.y)
	return [Bubble.new(&"alert", box + ABOVE_BOX).asks(&"alert", box)]


## Pírko vyletí ze schránky ke kuřátku a chvíli je ho u něj vidět.
func react(event: WorldEvent) -> void:
	if event.kind == &"mother_answered":
		_mother.reply()
		_mother.sing()
	if event.kind != Letter.FOUND:
		return
	var feather := Picture.stand(self, "scenery/feather_tail", Vector2.ZERO, FEATHER_WIDTH, 0.0)
	var to := Vector3(event.position.x + 0.55, 0.7, event.position.y + 0.3)
	Picture.fly(feather, _feather.position, to, 0.6, FEATHER_FLIES)
	feather.create_tween().tween_callback(feather.queue_free).set_delay(FEATHER_SHOWN)
