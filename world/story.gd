class_name Story
extends Node3D
## Obraz úkolů jedné mapy: zvířata a věci, které se během hry mění. Mapa bez úkolů si vystačí s ním,
## sám ukazuje jen kameny k odvalení.
## Mapa s vlastními úkoly má třídu, která z téhle dědí, a zapíše se do open().

const SHAKE_SECONDS := 0.9

## Tělo hráčova kuřátka, když s ním má příběh něco společného, třeba prut.
var chick: ChickBody
## Tělo druhého kuřátka, i když zrovna není vidět.
var friend: ChickBody
## Kde na mapě rostou květiny.
var flowers := PackedVector2Array()
var _rocks: RockView
var _white_feather: WhiteFeatherView
var _dug: DugView
var _logs: LogView
var _family_feather: FamilyFeatherView
var _dunk: DunkView
var _any_level: Level


func _init(level: Level) -> void:
	_any_level = level
	_rocks = RockView.new(level)
	add_child(_rocks)
	_white_feather = WhiteFeatherView.new(level)
	add_child(_white_feather)
	_dug = DugView.new(level.dug)
	add_child(_dug)
	_logs = LogView.new(level)
	add_child(_logs)
	_family_feather = FamilyFeatherView.new()
	add_child(_family_feather)
	_dunk = DunkView.new(self)
	add_child(_dunk)


static func open(level: Level) -> Story:
	if level is MeadowLevel:
		return MeadowStory.new(level as MeadowLevel)
	if level is WebLevel:
		return WebStory.new(level as WebLevel)
	if level is ForestLevel:
		return ForestStory.new(level as ForestLevel)
	if level is BearLevel:
		return BearStory.new(level as BearLevel)
	return Story.new(level)


func refresh(_darkness: float, delta: float) -> void:
	_rocks.refresh(delta)
	_white_feather.refresh(delta)
	_dug.refresh(delta)
	_logs.refresh(delta)
	if chick.who:
		var pull := 0.0 if _any_level.is_leading else FamilyFeather.pull(_any_level, chick.who)
		_family_feather.is_tucked = chick.hiding != null
		_family_feather.refresh(pull, chick.position, _clear_of(), delta)


## Čemu se mámino pírko vyhne, když to má hned vedle sebe.
func _clear_of() -> Vector3:
	return friend.position if friend.visible else Vector3.INF


## Lístek přeletí obloukem z místa na místo a zmizí.
func _throw_leaf(from: Vector3, to: Vector3, height: float, seconds: float) -> Sprite3D:
	var leaf := Picture.stand(self, "scenery/leaf", Vector2.ZERO, 0.32)
	leaf.rotation.z = randf_range(-PI, PI)
	# Točí se kolem středu, ten proto musí zůstat nad zemí.
	leaf.centered = true
	leaf.offset = Vector2.ZERO
	var up := Vector3(0, 0.12, 0)
	Picture.fly(leaf, from + up, to + up, height, seconds)
	leaf.create_tween().tween_callback(leaf.queue_free).set_delay(1.8)
	return leaf


func _shake(what: Node3D) -> void:
	var shake := func(t: float) -> void:
		what.rotation.z = sin(t * 38.0) * (1.0 - t) * 0.018
		what.scale.y = 1.0 + sin(t * 30.0) * (1.0 - t) * 0.03
	create_tween().tween_method(shake, 0.0, 1.0, SHAKE_SECONDS)


## Pár lístků spadne na zem, spread je v metrech na každou stranu.
func _drop_leaves(top: Vector3, spread: float, count: int, tint: Color = Color.WHITE) -> void:
	for _i in count:
		var from := top + Vector3(randf_range(-spread, spread), 0, 0)
		var to := from + Vector3(randf_range(-0.6, 0.6), 0, randf_range(1.2, 1.9))
		to.y = Picture.LIFT
		_throw_leaf(from, to, 0.5, randf_range(0.7, 1.2)).modulate = tint


func react(event: WorldEvent) -> void:
	_rocks.react(event)
	_logs.react(event)
	_dunk.react(event)


## Nakreslí ve tmě to, co se na mapě objeví až při hraní, viz DugView.rehearse().
func rehearse(at: Vector3) -> void:
	_dug.rehearse(at)


## Hnědá půda na mapě, viz DugView.holes.
func holes() -> PackedVector4Array:
	return _dug.holes


## Kuřátko vytáhne žížalku z kmene nebo z půdy v trávě se středem ve spot.
func pull_worm(spot: Vector2, at: Vector2, is_rainbow: bool) -> void:
	var hole := _logs.hole_at(spot)
	if hole.w > 0.0:
		_dug.pull_from(Vector3(hole.x, hole.y, hole.z), hole.w, chick, is_rainbow)
	else:
		_dug.pull_worm(spot, at, chick, is_rainbow)


func show_white_feather(is_shown: bool) -> void:
	_white_feather.is_shown = is_shown


## Mámino pírko, které právě letí nebo se vznáší u kuřátka.
func family_feather() -> FamilyFeatherView:
	return _family_feather


## Kde ve 3D je nebo bylo bílé pírko.
func white_feather_at() -> Vector3:
	return _white_feather.middle()


## Bubliny nad zvířaty, každé má v seznamu pořád stejné místo. Kdo nic nechce, má prázdnou ikonu.
## Tady je jen řada strčení nad kuřátkem.
func bubbles() -> Array[Bubble]:
	return _rocks.bubbles(chick.position + chick.above_head())


## Smyčky ze Sounds.LOOPS, které mají znít, a jak silně, od 0.0 do 1.0.
func loops() -> Dictionary[StringName, float]:
	return {}


## O kolik se má kamera posunout od kuřátka, aby bylo vidět něco důležitého.
func glance() -> Vector2:
	return Vector2.ZERO


## Záběr, který příběh ukazuje místo kuřátka, viz FollowCamera.film(). S nulou na konci žádný není.
func shot() -> Vector4:
	return Vector4.ZERO


## Srdíčko navíc letí k ukazateli: odkud a jaký kus cesty má za sebou. S nulou na konci neletí.
func gift() -> Vector4:
	return Vector4.ZERO


## Srdíčko, které ze stejného místa letí k druhému kuřátku: kam a jaký kus cesty má za sebou.
func friend_gift() -> Vector4:
	return Vector4.ZERO


## Jak silné je zlaté světlo na mapě, viz Daylight.
func sunny() -> float:
	return 0.0


## Jak tmavý večer se na mapě ukáže. Čas ani postavy se tím nemění.
func dusk(darkness: float) -> float:
	return darkness


## Jak tmavá je na mapě noc, viz Tuning.
func night_darkness() -> float:
	return Tuning.NIGHT_DARKNESS


## Nálada hudby, viz Sounds.MUSIC. Prázdná je ticho.
func mood() -> StringName:
	return &"calm"
