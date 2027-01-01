class_name FriendTrail
extends RefCounted
## Stopa hráče, po které za ním jde druhé kuřátko, když na něj nevidí. Projde proto všude, kudy
## prošel on. Kam stopa nevede, tam si místo ní najde cestu.

## Drobky od nejstaršího, první je ten, ke kterému jde teď.
var crumbs := PackedVector2Array()
## Vidí na hráče, jde rovnou za ním a stopu nepotřebuje.
var sees: bool = true
var _chick: Character
var _player: Character
var _place: FriendPlace
var _map: MapData
## Založení trvá pár milisekund, proto až když je potřeba.
var _finder: Pathfinder
var _last_crumb: Vector2
## Dohlédlo na hráče nad vodou? Po dosednutí to už neplatí, vodu mezi nimi musí obejít.
var _sees_over_water: bool = false


func _init(chick: Character, player: Character, place: FriendPlace) -> void:
	_chick = chick
	_player = player
	_place = place


func enter(level: Level) -> void:
	_map = level.map
	_finder = null


## Začne znovu od místa, kde hráč stojí teď.
func forget() -> void:
	crumbs.clear()
	_last_crumb = _player.position
	_look_at(_last_crumb)
	if not sees:
		crumbs.append(_last_crumb)


## Pamatuje si, kudy hráč šel od chvíle, kdy zmizel z dohledu.
func watch() -> void:
	var at := _player.position
	var has_landed := sees and _sees_over_water and not _place.may_cross_water()
	if at.distance_to(_last_crumb) < Friend.CRUMB and not has_landed:
		return
	_look_at(at)
	if sees:
		crumbs.clear()
	else:
		if crumbs.is_empty():
			crumbs.append(_last_crumb)
		crumbs.append(at)
	_last_crumb = at


## Přesune kuřátko po stopě tak, aby mu k hráči zbývalo jen left metrů.
func skip_to(left: float) -> void:
	for i in range(crumbs.size() - 1, 0, -1):
		var part := crumbs[i].distance_to(crumbs[i - 1])
		if part >= left:
			_chick.position = crumbs[i].move_toward(crumbs[i - 1], left)
			crumbs = crumbs.slice(i)
			return
		left -= part


## Pořadí poslední stopy, u které se dá počkat a není to hráči moc blízko. -1, když žádná není.
func last_stop() -> int:
	# Ve stopě mohl mezitím někdo zůstat stát, třeba vlk. Taková stopa se přeskočí.
	while not crumbs.is_empty() and (_is_at(crumbs[0]) or not _place.fits(crumbs[0])):
		crumbs.remove_at(0)
	for i in range(crumbs.size() - 1, -1, -1):
		if crumbs[i].distance_to(_player.position) >= Friend.STOPS - Friend.CRUMB / 2.0:
			if _place.stays(crumbs[i]):
				return i
	return -1


## Najde k hráči cestu kolem překážek. Vrátí, jestli nějaká je.
func find_way() -> bool:
	if _finder == null:
		_finder = Pathfinder.new(_map, _chick.data.radius)
	var way := _place.path(_finder, _player.position)
	if way[-1].distance_to(_player.position) > Friend.CRUMB or not _place.stands(_player.position):
		return false
	if way.size() == 1 and not _place.is_clear(_chick.position, way[0], false):
		return false
	# Drobky jsou hustě, aby se podle nich dalo zastavit i počítat, kolik zbývá.
	crumbs.clear()
	var from := _chick.position
	for corner in way:
		while from.distance_to(corner) > Friend.CRUMB:
			from = from.move_toward(corner, Friend.CRUMB)
			crumbs.append(from)
		from = corner
		crumbs.append(corner)
	_last_crumb = _player.position
	sees = false
	return true


func _look_at(place: Vector2) -> void:
	_sees_over_water = _place.may_cross_water()
	sees = _place.is_clear(_chick.position, place, _sees_over_water)


func _is_at(place: Vector2) -> bool:
	return _chick.position.distance_to(place) < 0.15
