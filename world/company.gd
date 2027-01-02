class_name Company
extends Node3D
## Kdo chodí s hráčem po všech mapách. Při přechodu na jinou mapu se nestaví znovu.

## Jak hluboko je schované kuřátko přikrčené, než z houští vykoukne, a kde má nohy, když vykukuje.
const CROUCHED := -1.7
const PEEKING := -0.25

## Smí se druhé kuřátko bavit samo? Nikdy ne zároveň s hráčovým. Nastavuje hlavní scéna.
var may_play: bool = false
var _friend := ChickBody.new()
var _wolf := FreeWolfView.new()
var _beetles: Array[BeetleView] = []
var _grass := StirredGrass.new()
var _game: Game


func build(game: Game) -> void:
	_game = game
	_friend.visible = false
	add_child(_friend)
	_friend.build(game.friend.chick.data.id)
	add_child(_wolf)
	_wolf.build(game)
	for beetle in game.beetles:
		var view := BeetleView.new()
		add_child(view)
		view.build(beetle)
		_beetles.append(view)
	add_child(_grass)
	_grass.build()
	game.happened.connect(_on_happened)


func _on_happened(event: WorldEvent) -> void:
	if event.kind == Beetle.HID:
		_grass.stir(event.target)


func friend_body() -> ChickBody:
	return _friend


func refresh(delta: float, meadow: Meadow) -> void:
	_wolf.refresh(delta, meadow)
	for view in _beetles:
		view.refresh(delta, meadow, _game.hatching == null and _game.finale == null)
	var friend := _game.friend
	_friend.visible = friend.is_shown()
	if not _friend.visible:
		return
	var place := meadow.stand_at(friend.chick.position)
	if not friend.is_out():
		place.y = lerpf(CROUCHED, PEEKING, friend.peeking())
	_friend.may_play = may_play and friend.is_out() and friend.chick.icon().is_empty()
	_friend.depth = _friend_depth()
	_friend.refresh(friend.chick, delta, place)


## Jak hluboko ve vodě druhé kuřátko stojí. Nad vodou letí a na leknínu ho voda nenamočí.
func _friend_depth() -> float:
	var chick := _game.friend.chick
	if chick.leap.is_airborne() or _game.level.song.holds(chick.position):
		return 0.0
	return _game.map.water_depth(chick.position)


func bubbles() -> Array[Bubble]:
	var icon := _game.friend.chick.icon() if _friend.visible else &""
	return [Bubble.new(icon, _friend.position + _friend.above_head()), _wolf.bubble()]
