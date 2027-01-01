extends StoryBot
## Hráč, který si ve verzi 0.3.0 kromě příběhu i hraje: trénuje skok a let, sbírá bílá pírka,
## mává, unaví se a nechá se pokousat. StoryBot z tests/ té verze tohle sám od sebe nedělá.

## Odkud kam se rozbíhá pro pírko, které visí, a co zkouší: kolik metrů před ním vzlétnout
## a po kolika krocích mávnout.
const RUN_UP := 4.5
const TAKES_OFF: Array[float] = [3.0, 2.5, 3.5, 2.0]
const FLAPS: Array[int] = [14, 21, 7, 28]
## Takhle velkým obloukem jde kolem pírka, které nechce sebrat.
const PASSES_BY := 0.8

## Na které mapě trénuje, než v příběhu půjde dál.
var trains_on: StringName = &""
## Vyhýbá se pírku na louce? Leží skoro na cestě a jinak ho sebere každý.
var leaves_feather: bool = false
var _random := RandomNumberGenerator.new()


func _init() -> void:
	_random.seed = SameDice.SEED


func _go_on() -> void:
	var leap := game.chick.leap
	if where() != trains_on:
		super()
	elif leap.jump_skill < 1.0:
		_aim("trénink skoku %.2f" % leap.jump_skill)
		jump_and_land()
	elif leap.flight_skill < 1.0:
		_aim("trénink letu %.2f" % leap.flight_skill)
		fly()
	else:
		trains_on = &""


func _avoided() -> ObstacleData:
	if leaves_feather and where() == &"meadow":
		return ObstacleData.create(&"foe", _feather_place(), PASSES_BY)
	return super()


func _feather_place() -> Vector2:
	return Vector2(game.map.white_feather.x, game.map.white_feather.y)


## Rozběhne se volným směrem, za běhu zmáčkne skok a za letu mávne, když má pírko. Kde na to není
## místo, popojde k domečku.
func fly() -> void:
	var way := _free_way()
	if way == Vector2.ZERO:
		walk_to(game.map.door, 0.3, 3.0)
		return
	for _i in 60:
		step(way)
		if game.will_fly:
			press(&"jump")
			break
	_glide(way, 10)


## Letí, dokud nedopadne, a po tolika krocích mávne.
func _glide(way: Vector2, flap_after: int) -> void:
	var steps := 0
	while is_free() and game.chick.leap.is_airborne():
		if steps == flap_after and game.chick.leap.flaps_left() > 0:
			press(&"jump")
		step(way)
		steps += 1


func _free_way() -> Vector2:
	var walkable := Walkable.new(game.map)
	for _try in 16:
		var way := Vector2.from_angle(_random.randf() * TAU)
		var is_free_there := func(far: int) -> bool:
			return walkable.is_free(at() + way * far * 0.5, ROOM, game.level.obstacles())
		if range(1, 15).all(is_free_there):
			return way
	return Vector2.ZERO


## Vezme bílé pírko téhle mapy, to na louce ze země, to v levelu 2 letem s mávnutím.
func take_feather() -> void:
	var place := _feather_place()
	if game.map.white_feather.z == 0.0:
		walk_to(place, 0.3)
	for away in TAKES_OFF:
		for flap in FLAPS:
			if not is_ok() or not game.level.offers_white_feather:
				return
			_fly_for_feather(place, away, flap)
	if game.level.offers_white_feather:
		give_up("Na pírko nedosáhlo")


func _fly_for_feather(place: Vector2, away: float, flap: int) -> void:
	if not walk_to(place + Vector2.LEFT * RUN_UP, 0.2):
		return
	for _i in 90:
		if at().distance_to(place) <= away and game.will_fly:
			press(&"jump")
			break
		step(at().direction_to(place))
	_glide(Vector2.RIGHT, flap)


## Čeká, až bude taková část dne.
func wait_until(time: float) -> void:
	while is_ok() and game.clock.time < time:
		step()


## Prostojí den i noc až do dalšího rána.
func wait_for_morning() -> void:
	var day := game.clock.day
	while is_ok() and game.clock.day == day:
		step()


## Skáče a přechází na místě, dokud mu nezbude jen tolik energie.
func tire(energy: float) -> void:
	while is_ok() and is_free() and game.chick.energy.value > energy:
		if game.chick.energy.value > energy + 0.02:
			jump_and_land()
		else:
			step(Vector2.LEFT if fmod(seconds, 2.0) < 1.0 else Vector2.RIGHT)


## Chodí k nebezpečnému místu, dokud mu nezbude jen tolik srdíček.
func lose_hearts(danger: Vector2, near: float, left: int) -> void:
	is_reckless = true
	while is_ok() and game.chick.hearts.value > left:
		if is_free() and at().distance_to(danger) > near:
			step(at().direction_to(_way_to(danger)))
		else:
			step()
	is_reckless = false
	wait_for(func() -> bool: return is_free() and not is_busy(), 5.0)


## Odvalí kámen, který to dovolí, po něm se hra uloží.
func save_by_a_rock() -> void:
	var before := game.level.rocks.places.duplicate()
	for _i in 5:
		roll_a_rock()
		if game.level.rocks.places != before:
			return
	give_up("Kámen se neodvalil")
