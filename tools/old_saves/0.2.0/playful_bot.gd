extends StoryBot
## Hráč, který si ve verzi 0.2.0 kromě příběhu i hraje: trénuje skok a let, vyjí všechny záhony,
## unaví se a nechá se pokousat. StoryBot z tests/ té verze tohle sám od sebe nedělá.

## Na které mapě trénuje, než v příběhu půjde dál.
var trains_on: StringName = &""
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
		_fly()
	else:
		trains_on = &""


## Rozběhne se volným směrem a za běhu zmáčkne skok. Kde na to není místo, popojde k domečku.
func _fly() -> void:
	var way := _free_way()
	if way == Vector2.ZERO:
		walk_to(game.map.door, 0.3, 3.0)
		return
	for _i in 60:
		step(way)
		if game.will_fly:
			press(&"jump")
			break
	while is_free() and game.chick.leap.is_airborne():
		step(way)


func _free_way() -> Vector2:
	var walkable := Walkable.new(game.map)
	for _try in 16:
		var way := Vector2.from_angle(_random.randf() * TAU)
		var is_free_there := func(far: int) -> bool:
			return walkable.is_free(at() + way * far * 0.5, ROOM, game.level.obstacles())
		if range(1, 15).all(is_free_there):
			return way
	return Vector2.ZERO


func eat_everything() -> void:
	while is_ok() and _food() >= 0:
		if is_free():
			_eat()
		else:
			step()


## Čeká, až bude taková část dne.
func wait_until(time: float) -> void:
	while is_ok() and game.clock.time < time:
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


## Vrátí se po hotových leknínech na břeh, ze kterého písnička začíná.
func return_to_shore() -> void:
	var first := _pad(0)
	for i in game.map.pads.size():
		if _pad(i).distance_to(SHORES[0]) < first.distance_to(SHORES[0]):
			first = _pad(i)
	for _i in 20:
		if at().distance_to(first) <= 0.5:
			break
		wait_for(func() -> bool: return is_free() and not is_busy(), 5.0)
		var next := first if at().distance_to(first) <= HOP else _next_leaf(first)
		if next.is_finite():
			_hop(next)
	if not follow([SHORES[0]], 0.4):
		give_up("Z leknínů se nevrátilo")
