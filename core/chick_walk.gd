class_name ChickWalk
extends RefCounted
## Jak se hýbe hráčovo kuřátko: chodí, brodí se, letí, doskočí na dané místo a někdo ho odhodí.
## Co se tím na mapě stane, ohlásí hned uprostřed kroku, ne až po něm.

signal happened(event: WorldEvent)

const WADE_SPEED := 0.5
const CURRENT_SPEED := 2.4
const DUSK_SPEED := 0.8
## O kolik stupňů se smí na kraji leknínu odchýlit, kdo se po něm sveze, a po jakých krocích to
## zkouší.
const SLIDES_TO := 80
const SLIDE_STEP := 10

## Místo, na které kuřátko právě skáče. INF znamená obyčejný skok.
var hop: Vector2 = Vector2.INF
var _chick: Character
var _level: Level
var _home_walk: HomeWalk
var _walkable: Walkable
## Poslední místo na suchu. Proud kuřátko vrací tam.
var _dry_place: Vector2
## Břeh, ke kterému kuřátko plave po dozpívané písničce. Lekníny cestou podplave.
var _swims_to: Vector2 = Vector2.INF
## Leknín, na který se kuřátko z vody vyhoupne zpátky, a kam se při skoku z něj dívalo.
## INF znamená, že ho ponese proud.
var _back_to: Vector2 = Vector2.INF
var _aimed: Vector2
var _is_bouncing: bool = false


func _init(chick: Character) -> void:
	_chick = chick


## Kuřátko je na jiné mapě. Kde na ní stojí, řekne put().
func enter(level: Level) -> void:
	_level = level
	_walkable = Walkable.new(level.map)
	_home_walk = HomeWalk.new(level.map)


func put(where: Vector2) -> void:
	_chick.position = where
	_dry_place = where
	_swims_to = Vector2.INF


## Skok, let i cesta domů skončí tam, kde kuřátko zrovna je.
func stop() -> void:
	_chick.leap.land()
	hop = Vector2.INF
	_is_bouncing = false
	_home_walk.stop()


## Do vody jde jen spadnout z výšky. Kuřátko se v ní brodí, dokud nevyleze.
func is_in_water() -> bool:
	if _level.map.is_dry(_chick.position, _chick.data.radius):
		return false
	return _swims_to.is_finite() or not _level.song.holds(_chick.position)


## Vzlétne kuřátko, když teď hráč stiskne skok? U leknínů jen tehdy, když by doletělo na sucho.
func will_fly() -> bool:
	if not _chick.leap.can_fly():
		return false
	if not _level.song.hop_target(_chick.position, _chick.facing).is_finite():
		return true
	var far := _chick.data.walk_speed * Leap.FLIGHT_SPEED * _chick.leap.flight_seconds()
	return _level.map.is_dry(_chick.position + _chick.facing * far, _chick.data.radius)


## Vybere, kam přesně doskočí kuřátko, které se právě odrazilo, a kam se vrátí, když spadne.
func aim() -> void:
	_aimed = _chick.facing
	var may_return := _chick.rules.are_pads_forgiving
	_back_to = _level.song.pad_under(_chick.position) if may_return else Vector2.INF
	hop = _level.hop_to
	if not hop.is_finite() and not _chick.leap.flying:
		hop = _level.song.hop_target(_chick.position, _chick.facing)


## Odhodí kuřátko na volné místo.
func throw(danger: Vector2, distance: float) -> void:
	_home_walk.stop()
	var radius := _chick.data.radius
	hop = _walkable.thrown(_chick.position, danger, distance, radius, _level.obstacles())
	_chick.leap.toss()


func hop_to(where: Vector2) -> void:
	hop = where
	_chick.leap.toss()


func leave_water() -> void:
	if is_in_water():
		_chick.position = _way_out()
		_swims_to = Vector2.INF


## Vrátí true ve chvíli, kdy kuřátko dopadne.
func tick_leap(delta: float) -> bool:
	var has_landed := _chick.leap.tick(delta)
	if has_landed:
		hop = Vector2.INF
		if _is_bouncing:
			_chick.facing = _aimed
			_is_bouncing = false
	return has_landed


## Kdo jde po cestě z TapWalk (is_led), toho cestou nestáčí domeček ani lekníny.
func tick(delta: float, wanted: Vector2, is_dusk: bool, is_led: bool = false) -> void:
	_chick.walking = false
	_chick.top_speed = _chick.data.walk_speed * _chick.energy.speed_factor()
	if is_dusk:
		_chick.top_speed *= DUSK_SPEED
	if _chick.leap.is_airborne() and hop.is_finite():
		if not _chick.is_crying():
			_chick.look_at(hop)
		var share := minf(1.0, delta / maxf(delta, _chick.leap.seconds_left()))
		_chick.position = _chick.position.lerp(hop, share)
		return
	# Za letu kuřátko nezastaví, jen zatáčí.
	if _chick.leap.flying and wanted.length() < 0.1:
		wanted = _chick.facing
	if _chick.leap.is_airborne() or _chick.brain.is_holding() or is_led:
		_home_walk.stop()
	else:
		wanted = _home_walk.steer(_chick.position, wanted)
	var is_drifting := _level.map.has_current and is_in_water() and not _chick.leap.is_airborne()
	# Reakce na událost zastaví kuřátko jen na zemi, skok ani let nepřeruší.
	var is_held := _chick.brain.is_holding() and not _chick.leap.is_airborne()
	if (wanted.length() < 0.1 and not is_drifting) or is_held:
		_chick.leap.running = 0.0
		return
	if is_drifting and _can_bounce_back():
		_bounce_back()
		return
	if is_drifting:
		var out := _swims_to if _swims_to.is_finite() else _way_out()
		if _level.song.is_over() and not _chick.rules.are_pads_forgiving:
			_swims_to = out
		wanted = _chick.position.direction_to(out)
	elif not (_chick.leap.is_airborne() or is_led):
		wanted = _level.song.steer(_chick.position, wanted)
	_chick.facing = wanted.normalized()
	var speed := _chick.top_speed * _chick.pace
	var wades := _chick.leap.is_airborne() or is_in_water()
	if wades and not _chick.leap.is_airborne():
		speed *= WADE_SPEED
	if is_drifting:
		speed = CURRENT_SPEED
	if _chick.leap.flying:
		speed = _chick.data.walk_speed * Leap.FLIGHT_SPEED
	var motion := wanted * speed * delta
	var before := _chick.position
	_chick.position = _step(before, motion, wades)
	_chick.walking = _chick.position.distance_to(before) > motion.length() * 0.1
	var is_on_land := _level.map.is_dry(_chick.position, _chick.data.radius)
	if not _chick.leap.is_airborne() and is_on_land:
		_dry_place = _chick.position
		_swims_to = Vector2.INF
	elif not wades and _level.song.is_start(_chick.position):
		for event in _level.song.land(_chick.position):
			happened.emit(event)
	if not _chick.leap.is_airborne():
		var is_running := _chick.walking and wanted.length() > 0.8 and is_on_land
		is_running = is_running and not _chick.is_sneaking()
		_chick.leap.running = _chick.leap.running + delta if is_running else 0.0
	if _chick.walking:
		var cost := _chick.data.energy_per_walking_second * _chick.rules.walking_cost
		_chick.energy.spend(cost * wanted.length() * delta)


## Potopený leknín kuřátko vyhoupne zpátky tam, odkud skočilo. Dívá se zase, kam chtělo.
func _bounce_back() -> void:
	happened.emit(WorldEvent.new(&"bounced_back", _chick.position, 0.0, _back_to))
	_is_bouncing = true
	hop_to(_back_to)


## Drží leknín, ze kterého kuřátko skočilo? Kdo ve skoku prošel na jinou mapu, tam ho nemá.
func _can_bounce_back() -> bool:
	return _back_to.is_finite() and _level.song.holds(_back_to)


## Kam se kuřátko dostane z vody. Dokud písnička trvá, na druhý břeh ho proud nepustí.
func _way_out() -> Vector2:
	if _can_bounce_back():
		return _back_to
	if not _level.map.has_current:
		return _level.nearest_shore(_chick.position)
	if not _level.song.is_over():
		return _level.song.nearest_solid(_chick.position, _dry_place)
	var shore := _level.nearest_shore(_chick.position)
	if _chick.rules.are_pads_forgiving:
		return _level.song.nearest_solid(_chick.position, shore)
	return shore


## Krok po zemi nebo po leknínech. Z leknínu se nedá spadnout chůzí, jen skokem.
func _step(from: Vector2, motion: Vector2, wades: bool) -> Vector2:
	var radius := _chick.data.radius
	if wades or not (_level.song.can_step(from) or _level.song.can_step(from + motion)):
		return _walkable.move(from, motion, radius, _level.obstacles(), wades)
	if _chick.rules.are_pads_forgiving:
		return _slide(from, motion)
	for part: Vector2 in [motion, Vector2(motion.x, 0.0), Vector2(0.0, motion.y)]:
		var place := _walkable.move(from, part, radius, _level.obstacles(), true)
		if _holds_up(place):
			return place
	return from


## Rovně, a když to nejde, čím dál víc do strany a pomaleji. Kdo se tlačí do kraje leknínu, sveze
## se tak po něm až tam, kde navazuje další nebo břeh.
func _slide(from: Vector2, motion: Vector2) -> Vector2:
	for degrees in range(0, SLIDES_TO + 1, SLIDE_STEP):
		for side: int in [1, -1]:
			var angle := deg_to_rad(degrees * side)
			var part := motion.rotated(angle) * cos(angle)
			if _holds_up(from + part):
				var radius := _chick.data.radius
				var place := _walkable.move(from, part, radius, _level.obstacles(), true)
				if _holds_up(place):
					return place
	return from


## Dá se na tomhle místě jezera stát: na suchu nebo na leknínu?
func _holds_up(place: Vector2) -> bool:
	return _level.song.can_step(place) or _level.map.is_dry(place, _chick.data.radius)
