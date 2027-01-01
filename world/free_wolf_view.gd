class_name FreeWolfView
extends Node3D
## Vysvobozený vlk: tělo, bublina a píšťalka, kterou podá kuřátku. Co dělá, určuje FreeWolf.

const WHISTLE_WIDTH := 0.6
const WHISTLE_FLIES := 0.45
## O kolik se nemohl posunout sám, objevil se jinde.
const JUMPS_FROM := 1.5

## Tělo se postaví, až když je vlk poprvé vidět. Potom už zůstane.
var _body: WolfBody
var _game: Game
var _was_ending: bool = false


func build(game: Game) -> void:
	_game = game
	game.happened.connect(_react)


func refresh(delta: float, meadow: Meadow) -> void:
	visible = _game.wolf.is_shown()
	if not visible:
		return
	_change_bed_side()
	_make_body()
	var at := _game.wolf.character.position
	# Ve vodě se brodí stejně hluboko jako kuřátko.
	var depth := Vector3(0, _game.map.water_depth(at), 0)
	var place := meadow.stand_at(at) - depth + Vector3(0, _game.wolf.height(), 0)
	if _game.wolf.phase == &"sleeping" and place.distance_to(_body.position) > JUMPS_FROM:
		_settle(place)
	_body.refresh(_game.wolf.character, delta, place)


func bubble() -> Bubble:
	if _body == null or not visible:
		return Bubble.new(&"", Vector3.ZERO)
	var shown := Bubble.of(_game.wolf.character, _body)
	# S píšťalkou jde za kuřátkem. Když drží medvěda, ukazuje na úl, a tam vede bublina z HiveView.
	if _game.wolf.phase != &"giving":
		shown.wish = &""
	return shown


func _make_body() -> void:
	if _body == null:
		_body = WolfBody.new()
		add_child(_body)


## V závěru hry leží vlk v pelíšku hlavou k rodině, ráno zase od ní. Vleže se neotáčí,
## tak se při střihu postaví nové tělo.
func _change_bed_side() -> void:
	var is_ending := _game.finale != null and _game.finale.is_at_home()
	if is_ending != _was_ending and _body:
		_body.queue_free()
		_body = null
	_was_ending = is_ending


## Hráč přišel na louku a vlk už spí, lehat si nemá před ním.
func _settle(place: Vector3) -> void:
	for _i in 2:
		_body.refresh(_game.wolf.character, 1.0, place)


func _react(event: WorldEvent) -> void:
	match event.kind:
		&"trap_opened":
			_get_up()
		&"wolf_answered":
			if _body:
				_body.reply()
				_body.sing()
		FreeWolf.GIFT:
			_throw_whistle(event.position)


## Vyskočí z místa a pózy, ve které ležel v pasti.
func _get_up() -> void:
	_make_body()
	var trapped := (_game.level as ForestLevel).wolf.character
	_body.is_trapped = true
	for _i in 2:
		_body.refresh(trapped, 1.0, Vector3(trapped.position.x, 0, trapped.position.y))
	_body.is_trapped = false


## Píšťalka přeletí z tlamy ke kuřátku.
func _throw_whistle(chick: Vector2) -> void:
	if _body == null:
		return
	var picture := load("res://assets/ui/whistle.svg") as Texture2D
	var whistle := Picture.carried(self, picture, WHISTLE_WIDTH)
	var to := Vector3(chick.x, 0.9, chick.y + 0.3)
	Picture.fly(whistle, _body.position + _body.snout(), to, 0.5, WHISTLE_FLIES)
	whistle.create_tween().tween_callback(whistle.queue_free).set_delay(WHISTLE_FLIES)
