extends GdUnitTestSuite
## Společný začátek testů části 023: medvěd je pryč, kláda leží před stromem.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TICK := GameFixture.TICK
const LOG := Vector2(13.2, -4.2)
const TREE := Vector2(13.2, -5.2)
const HIVE := Vector2(12.2, 6.0)
const BY_LOG := Vector2(12.6, -3.0)
## Přivítání i s příchodem kuřátek z druhého konce lesa musí skončit dřív než za tolik vteřin.
const LONGEST := 45.0

var _game: Game
var _level: BearLevel
var _reunion: Reunion
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _data(id: StringName) -> CharacterData:
	return load("res://content/chicks/%s/chick.tres" % id)


## Včely medvěda vyhnaly a kuřátko stojí na místě at. Vlk je s ním, nebo doma.
func _open(id: StringName, at: Vector2, has_wolf: bool = true) -> void:
	GameFixture.forget_save()
	_game = GameFixture.open(_data(id))
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.chick.remember(FamilyFeather.FOUND)
	_come()
	_level.hive.drop()
	_level.bear.leave()
	_game._appear_at(at)
	if has_wolf:
		_put_wolf(at + Vector2(-1.8, 0.4))


func _come() -> void:
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_reunion = _level.reunion
	_seen.clear()
	if not _game.happened.is_connected(_on_happened):
		_game.happened.connect(_on_happened)


func _put_wolf(at: Vector2, phase: StringName = &"staying", stays: float = 20.0) -> void:
	_game.wolf.phase = phase
	_game.wolf.stays_left = stays
	_game.wolf.character.position = at


func _on_happened(event: WorldEvent) -> void:
	_seen.append(event.kind)


func _wait_until(happens: Callable, limit: float = LONGEST, press: Callable = Callable()) -> float:
	for i in roundi(limit / TICK):
		if happens.call():
			return i * TICK
		if press.is_valid():
			press.call(i)
		_game.tick(TICK)
	return INF


## Kuřátko se opře do klády a strká, dokud nepovolí. Kdo je jinde, objeví se u ní.
func _push_the_log() -> void:
	if _reunion.is_on() or _reunion.is_over():
		return
	if not _level.trunk.is_by(_game.chick):
		_game._appear_at(BY_LOG)
	var push := func(_i: int) -> void:
		if _game.context() == &"push":
			_game.act()
	_game.tick(TICK)
	var begins := func() -> bool: return _reunion.is_on()
	assert_float(_wait_until(begins, 20.0, push)).is_less(20.0)


func _wait_for(step: StringName, limit: float = LONGEST) -> void:
	_push_the_log()
	var waited := _wait_until(func() -> bool: return _reunion.has_reached(step), limit)
	assert_float(waited).is_less(limit)


## Přivítání doběhne samo a skončí, jak má.
func _finish(press: Callable = Callable()) -> void:
	_push_the_log()
	var over := func() -> bool: return _reunion.is_over()
	assert_float(_wait_until(over, LONGEST, press)).is_less(LONGEST)
	assert_bool(_game.chick.deeds.has(&"mother_free")).is_true()
	assert_int(_game.chick.hearts.most).is_equal(4)
	assert_int(_game.chick.hearts.value).is_equal(4)
	assert_bool(_level.trunk.is_there()).is_false()


func _load_again(id: StringName) -> void:
	_game = GameFixture.open(_data(id))
	_game.clock.day_seconds = 100000.0
	_come()


## Závěr hry začne sám, pro zkoušku se přeskočí a kuřátko se vrátí do lesa.
func _skip_finale() -> void:
	_game.tick(TICK)
	_game.finale.skip()
	_game.tick(TICK)
	_come()
