class_name HatchingView
extends Node3D
## Obraz prvního večera: vajíčko, čepička ze skořápky, slzy, fotografie a záběry kamery.
## Děj řídí core/hatching.gd, tady se podle něj jen všechno nastaví.

## Díl běžné velikosti kuřátka, od vykouknutí až po usnutí stejný. Zbytek doroste ve spánku.
const NEWBORN := 0.6
## O kolik výš než kuřátko na okraji vajíčko leží, aby bylo uprostřed hnízda.
const IN_NEST := 0.16
const SEAT := IN_NEST + 0.17
const HEAD_OUT := IN_NEST + 0.36
## Jak vysoko kuřátko vyskočí, když přeskakuje okraj hnízda.
const HOP := 0.4
const CRACKING: Array[StringName] = [&"shell_cracked_1", &"shell_cracked_2", &"shell_cracked_3"]
## Jak velká čepička zůstane ležet ve slámě a jak vysoko má střed, měřeno od spodku vajíčka.
const CAP_FALLEN := 0.8
const CAP_MIDDLE := 0.85
const CRUMBS := 9
const CRUMB_SECONDS := 0.55
## Z jaké části běžné vzdálenosti se kamera dívá večer a ráno. Ráno je dál o tolik, o kolik
## kuřátko povyrostlo, na obrazovce je proto pořád stejně velké (H140).
## Večer blíž být nesmí, vajíčko by vypadalo obří (H133).
const EVENING := 0.36
const MORNING := 0.65
## Záběry: na co se kamera dívá v místnosti a jako poslední z jaké části běžné vzdálenosti.
const HOUSE := Vector4(-10.0, 2.4, -3.2, 0.95)
const NEST := Vector4(-10.75, 2.85, -3.5, EVENING)
const ROOM := Vector4(-9.95, 2.75, -3.5, EVENING)
const PHOTO := Vector4(-9.35, 2.85, -3.5, EVENING)
const DOOR := Vector4(-8.8, 2.0, -2.8, EVENING)
const WAKING := Vector4(-10.4, 2.75, -3.5, MORNING)
const SHOTS: Dictionary[StringName, Vector4] = {
	&"to_floor": ROOM,
	&"call_left": ROOM,
	&"listen_left": ROOM,
	&"to_right": ROOM,
	&"call_right": ROOM,
	&"listen_right": ROOM,
	&"to_photo": PHOTO,
	&"see_photo": PHOTO,
	&"to_door": DOOR,
	&"look_out": DOOR,
	&"fright": DOOR,
	&"to_nest": ROOM,
}

var _hatching: Hatching
var _egg := EggBody.new()
var _photo: Sprite3D
var _chick: ChickBody
var _time: float = 0.0


func build(hatching: Hatching, chick: ChickBody, hero: StringName, meadow: Meadow) -> void:
	_hatching = hatching
	_chick = chick
	add_child(_egg)
	_egg.build(hero)
	_egg.position = meadow.stand_at(meadow.nest()) + Vector3(0, IN_NEST, 0)
	_egg.rotation.x = ChickBody.TILT * 0.6
	_photo = meadow.hang_photo("scenery/photo_%s" % hero)


## Volá se v každém snímku až po ChickBody.refresh(), které kuřátko postaví na podlahu.
func refresh(delta: float) -> void:
	_time += delta
	_photo.visible = not _hatching.is_photo_finished()
	_egg.crack(_hatching.cracks, _hatching.has_reached(&"peek"))
	_rock_egg()
	_egg.fall_apart(_share_of(&"break"), smoothstep(0.3, 1.0, _share_of(&"shake")))
	var popped := ease(_share_of(&"pop", 3.0), 0.4)
	var free := smoothstep(0.25, 0.75, _share_of(&"break"))
	var height := lerpf(lerpf(SEAT, HEAD_OUT, popped), _hop(), free)
	_chick.visible = _hatching.has_reached(&"peek")
	_chick.scale = Vector3.ONE * _chick_size()
	_chick.position += Vector3(0, height, 0)
	_place_cap(_share_of(&"pop", 5.0))


## Vrátí kuřátko do běžné podoby a uklidí po sobě.
func close() -> void:
	_chick.visible = true
	_chick.scale = Vector3.ONE
	_photo.queue_free()
	queue_free()


## Na co se má dívat kamera a z jaké části běžné vzdálenosti.
func shot() -> Vector4:
	if _hatching.step() == &"arrive" and _hatching.progress() < 0.3:
		return HOUSE
	if _hatching.has_reached(&"sleep"):
		return NEST.lerp(WAKING, smoothstep(0.0, 1.0, _share_of(&"sleep")))
	return SHOTS.get(_hatching.step(), NEST)


## Kde nad vajíčkem má být vidět, že se na něj má ťukat. INF znamená, že teď nikde.
func tap_place() -> Vector3:
	if not _hatching.wants_taps():
		return Vector3.INF
	return _egg.position + Vector3(EggBody.WIDTH * 0.3, EggBody.HEIGHT * 0.6, 0.2)


func react(event: WorldEvent) -> void:
	if event.kind == &"egg_tapped" or event.kind in CRACKING:
		_time = 0.0
	if event.kind in CRACKING or event.kind == &"shell_broke":
		for i in CRUMBS:
			_drop_crumb(i)
	if String(event.kind).begins_with("sobbed"):
		_chick.drop_tears()


## Kolik z kroku už proběhlo: před ním 0.0, po něm 1.0. speed děj na jeho začátku zkrátí.
func _share_of(step: StringName, speed: float = 1.0) -> float:
	if _hatching.step() == step:
		return minf(1.0, _hatching.progress() * speed)
	return 1.0 if _hatching.has_reached(step) else 0.0


## Kývání: dvakrát se pohne, chvíli nic, a po každém prasknutí sebou škubne.
func _rock_egg() -> void:
	var angle := 0.0
	match _hatching.step():
		&"wobble":
			var t := _hatching.passed
			var is_moving := (t > 0.3 and t < 1.2) or t > 2.1
			angle = sin(t * 13.0) * (0.05 if t < 1.5 else 0.1) if is_moving else 0.0
		&"arrive", &"crack":
			angle = sin(_time * 24.0) * 0.14 * exp(-_time * 4.0) + sin(_time * 9.0) * 0.025
		&"peek":
			angle = sin(_time * 15.0) * 0.04
	_egg.rotation.z = angle


func _chick_size() -> float:
	return lerpf(NEWBORN, 1.0, smoothstep(0.0, 1.0, _share_of(&"sleep")))


## Přes okraj hnízda kuřátko přeskočí, ať jde ven, nebo dovnitř.
func _hop() -> float:
	var gone := _hatching.out_of_nest()
	return HOP * 4.0 * gone * (1.0 - gone)


func _place_cap(lifted: float) -> void:
	var cap := _egg.cap()
	var fallen := _share_of(&"stretch")
	var on_egg := _egg.global_transform
	if lifted <= 0.0:
		cap.global_transform = on_egg
		return
	var on_head := _chick.crown()
	cap.global_transform = on_egg.interpolate_with(on_head, lifted)
	if fallen <= 0.0:
		return
	# Čepička se svezla z hlavy do slámy. Když kuřátko odchází, zmizí.
	var drop := ease(clampf(fallen * 1.8 - 0.5, 0.0, 1.0), 2.0)
	var tipped := Basis.from_euler(Vector3(0.3, 0.2, -0.7)) * CAP_FALLEN
	var straw := _egg.position + Vector3(0.62, 0.3, 0.3)
	var lying := Transform3D(tipped, straw - tipped * Vector3(0, CAP_MIDDLE, 0))
	cap.global_transform = on_head.interpolate_with(lying, drop)
	cap.scale *= 1.0 - _share_of(&"surprise")
	cap.visible = _share_of(&"surprise") < 1.0


## Drobek skořápky vyletí do strany a spadne do slámy, každý jinam.
func _drop_crumb(index: int) -> void:
	var crumb := Picture.dot(self, 0.05 + 0.02 * (index % 3), Color("fff0d6"))
	var away := Vector2.from_angle(index * 2.4) * (0.6 + 0.4 * (index % 4) / 3.0)
	var from := _egg.position + Vector3(0.3 * away.x, 0.62, 0.42)
	var to := _egg.position + Vector3(0.75 * away.x, 0.1 + 0.16 * away.y, 0.5)
	Picture.fly(crumb, from, to, 0.16 + 0.04 * (index % 3), CRUMB_SECONDS)
	crumb.create_tween().tween_callback(crumb.queue_free).set_delay(CRUMB_SECONDS + 0.15)
