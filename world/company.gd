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
var _game: Game


func build(game: Game) -> void:
	_game = game
	_friend.visible = false
	add_child(_friend)
	_friend.build(game.friend.chick.data.id)
	add_child(_wolf)
	_wolf.build(game)


func friend_body() -> ChickBody:
	return _friend


func refresh(delta: float, meadow: Meadow) -> void:
	_wolf.refresh(delta, meadow)
	var friend := _game.friend
	_friend.visible = friend.is_shown()
	if not _friend.visible:
		return
	var place := meadow.stand_at(friend.chick.position)
	if not friend.is_out():
		place.y = lerpf(CROUCHED, PEEKING, friend.peeking())
	_friend.may_play = may_play and friend.is_out() and friend.chick.icon().is_empty()
	_friend.refresh(friend.chick, delta, place)


func bubbles() -> Array[Bubble]:
	var icon := _game.friend.chick.icon() if _friend.visible else &""
	return [Bubble.new(icon, _friend.position + _friend.above_head()), _wolf.bubble()]
