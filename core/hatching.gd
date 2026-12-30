class_name Hatching
extends RefCounted
## První večer: kuřátko se vylíhne, nikoho nenajde, usne a ráno začíná hra.
## Drží jen děj, vajíčko a kameru podle něj ukazuje world/hatching_view.gd.

signal happened(event: WorldEvent)

const CRACKS_NEEDED := 3
## Vajíčko čeká na ťuknutí hráče. Když se dlouho nic neděje, praskne samo.
const CRACK_SECONDS := 12.0
## Jak rychle po sobě se ťuknutí počítá, aby každou prasklinu bylo vidět a slyšet.
const TAP_GAP := 0.5
const SOB_SECONDS := 1.8
## Po pohlazení kuřátko nepláče už skoro vůbec.
const COMFORT_SECONDS := 2.2
const RUN := 1.7
const STROLL := 0.75
const PRIORITY := 90
const CLOSE := 0.06
const FOREVER := 1000.0
const DUSK := 0.6
const DEEP_DUSK := 0.76

## Kroky děje po řadě: jméno, trvání v sekundách, co kuřátko předvádí, ikona a co je slyšet.
## Krok bez trvání je cesta na místo z WALKS a skončí, až tam kuřátko dojde.
## Smutné je pokaždé, když zavolá nebo vyhlédne ven a nikdo se neozve.
const STEPS: Array[Array] = [
	[&"arrive", 4.5, &"curl", &"", &""],
	[&"wobble", 3.6, &"curl", &"", &"egg_peeped"],
	[&"crack", FOREVER, &"curl", &"", &""],
	[&"peek", 2.6, &"curl", &"", &"egg_opened"],
	[&"pop", 3.0, &"peek", &"", &"head_popped"],
	[&"break", 1.6, &"sit", &"", &"shell_broke"],
	[&"shake", 1.4, &"shake_off", &"", &"first_peep"],
	[&"to_floor", 0.0, &"", &"", &""],
	[&"call_left", 1.5, &"call", &"", &"called"],
	[&"listen_left", 1.7, &"look_around", &"sad", &""],
	[&"to_right", 0.0, &"", &"", &""],
	[&"call_right", 1.5, &"call", &"", &"called"],
	[&"listen_right", 1.9, &"look_around", &"sad", &""],
	[&"to_photo", 0.0, &"", &"", &""],
	[&"see_photo", 5.0, &"gaze", &"", &"photo_seen"],
	[&"to_door", 0.0, &"", &"", &""],
	[&"look_out", 1.8, &"gaze", &"sad", &""],
	[&"fright", 1.0, &"startle", &"alert", &"owl_hooted"],
	[&"to_nest", 0.0, &"", &"", &""],
	[&"cry", 12.6, &"cry", &"sad", &""],
	[&"sleep", 5.0, &"sleep", &"sleep", &""],
	[&"dawn", 2.4, &"sleep", &"", &""],
	[&"stretch", 2.0, &"stretch", &"", &""],
	[&"wonder", 1.6, &"gaze", &"", &"photo_changed"],
	[&"surprise", 1.6, &"startle", &"alert", &""],
	[&"to_start", 0.0, &"", &"", &""],
]
## Kam která cesta vede, místa jsou v popisu mapy.
const WALKS: Dictionary[StringName, StringName] = {
	&"to_floor": &"room_left",
	&"to_right": &"room_right",
	&"to_photo": &"room_photo",
	&"to_door": &"room_door",
	&"to_nest": &"room_nest",
	&"to_start": &"room_left",
}
## Kam se kuřátko při kroku dívá. Bez záznamu k hráči.
const LOOKS: Dictionary[StringName, Vector2] = {
	&"call_left": Vector2(-1, 0.5),
	&"listen_left": Vector2(-0.8, 1),
	&"call_right": Vector2(1, 0.4),
	&"listen_right": Vector2(0.6, 1),
	&"see_photo": Vector2(0.25, -1),
	&"look_out": Vector2(0.8, 1),
	&"fright": Vector2(0.8, 1),
	&"wonder": Vector2(1, -0.7),
	&"surprise": Vector2(1, 0.3),
}

var cracks: int = 0
## Kolik z prasklin udělal hráč.
var taps: int = 0
## Jak dlouho trvá současný krok.
var passed: float = 0.0
var is_comforted: bool = false

var _chick: Character
var _map: MapData
var _at: int = -1
var _since_crack: float = 0.0
var _sobs: int = 0
var _is_skipped: bool = false


func _init(chick: Character, map: MapData) -> void:
	_chick = chick
	_map = map
	_chick.position = map.places[&"room_nest"]
	_next()


func step() -> StringName:
	return STEPS[_at][0] if not is_over() else &""


## Jestli děj už došel k danému kroku nebo za něj.
func has_reached(name: StringName) -> bool:
	return _at >= _index_of(name)


func is_over() -> bool:
	return _at >= STEPS.size()


## Kolik ze současného kroku uběhlo, od 0.0 do 1.0.
func progress() -> float:
	var seconds := _seconds()
	return clampf(passed / seconds, 0.0, 1.0) if seconds > 0.0 else 0.0


## Šero při líhnutí houstne, v noci je tma a pak se rozední.
func darkness() -> float:
	if has_reached(&"stretch"):
		return 0.0
	if step() == &"dawn":
		return 1.0 - progress()
	if step() == &"sleep":
		return lerpf(DEEP_DUSK, 1.0, minf(1.0, progress() * 1.6))
	return lerpf(DUSK, DEEP_DUSK, clampf(float(_at) / _index_of(&"cry"), 0.0, 1.0))


## Jak daleko je kuřátko z hnízda na podlahu, od 0.0 do 1.0.
func out_of_nest() -> float:
	var nest := _map.places[&"room_nest"]
	var way := nest.distance_to(_map.places[&"room_left"])
	return minf(1.0, _chick.position.distance_to(nest) / way)


## Kdo fotografii do rána překreslil, je záhada.
func is_photo_finished() -> bool:
	return has_reached(&"dawn")


## Čeká vajíčko na ťuknutí?
func wants_taps() -> bool:
	return step() in [&"wobble", &"crack"]


## Ťuknutí hráče přidá prasklinu. Dokud kamera k vajíčku teprve jede, jen ho zakývá.
func help() -> void:
	if _since_crack < TAP_GAP:
		return
	if step() == &"arrive":
		_since_crack = 0.0
		_tell(&"egg_tapped")
	elif wants_taps():
		if step() == &"wobble":
			_next()
		taps += 1
		_crack()


## Kuřátku z vajíčka hráč nepomohl, nebo jen zčásti. Kdo úvod přeskočil, za to nemůže.
func was_alone() -> bool:
	return not _is_skipped and taps < CRACKS_NEEDED


func can_pet() -> bool:
	return step() == &"cry" and not is_comforted


## Zatmění, když kuřátko usne a než se rozední.
func sleep_shade() -> float:
	if step() == &"sleep":
		return smoothstep(0.55, 1.0, progress())
	return 1.0 - smoothstep(0.0, 0.7, progress()) if step() == &"dawn" else 0.0


## Pohlazení plačící kuřátko utěší.
func pet() -> void:
	if not can_pet():
		return
	is_comforted = true
	passed = maxf(passed, _seconds() - COMFORT_SECONDS)
	_show(&"enjoy", &"pet")
	_tell(&"comforted")


func skip() -> void:
	_is_skipped = true
	_finish()


func _finish() -> void:
	_at = STEPS.size()
	_chick.brain.stop()
	_chick.walking = false
	_chick.position = _map.places[&"room_left"]
	_chick.facing = Vector2.DOWN


func tick(delta: float) -> void:
	if is_over():
		return
	passed += delta
	_since_crack += delta
	_chick.brain.tick(delta)
	if WALKS.has(step()):
		if _walk(delta):
			_next()
		return
	if step() == &"crack":
		if minf(passed, _since_crack) >= CRACK_SECONDS:
			_crack()
		return
	if step() == &"cry" and not is_comforted and passed >= _sobs * SOB_SECONDS + 0.4:
		_sobs += 1
		_tell(StringName("sobbed_%d" % mini(_sobs, 6)))
	if passed >= _seconds():
		_next()


func _crack() -> void:
	cracks += 1
	_since_crack = 0.0
	_tell(StringName("shell_cracked_%d" % cracks))
	if cracks >= CRACKS_NEEDED:
		_next()


func _next() -> void:
	_at += 1
	passed = 0.0
	_chick.walking = false
	_chick.brain.stop()
	if is_over():
		_finish()
		return
	var parts := STEPS[_at]
	var action: StringName = parts[2]
	var icon: StringName = parts[3]
	var sound: StringName = parts[4]
	if not action.is_empty():
		var look: Vector2 = LOOKS.get(step(), Vector2(0.25, 1))
		_chick.facing = look.normalized()
		_show(action, icon)
	if not sound.is_empty():
		_tell(sound)


func _show(action: StringName, icon: StringName) -> void:
	_chick.brain.stop()
	var intent := Intent.new(action, PRIORITY, FOREVER)
	intent.icon = icon
	_chick.brain.start(intent)


## Vrátí true, když kuřátko došlo na místo.
func _walk(delta: float) -> bool:
	var target := _map.places[WALKS[step()]]
	_chick.walking = true
	_chick.look_at(target)
	var pace := RUN if step() == &"to_nest" else STROLL
	_chick.position = _chick.position.move_toward(target, _chick.data.walk_speed * pace * delta)
	return _chick.position.distance_to(target) <= CLOSE


func _seconds() -> float:
	return STEPS[_at][1] if not is_over() else 0.0


func _index_of(name: StringName) -> int:
	return STEPS.find_custom(func(parts: Array) -> bool: return parts[0] == name)


func _tell(kind: StringName) -> void:
	happened.emit(WorldEvent.new(kind, _chick.position))
