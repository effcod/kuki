class_name FallenLog
extends RefCounted
## Kláda, která zavalila dutý strom. Kuřátka ji po kouskách odstrčí samy, s vlkem naráz.
## Potom leží vedle vchodu a nepřekáží. Strčení se neukládají.

## Skutek: kuřátko už kládu zkusilo a ví, že to nebude jen tak.
const TRIED := &"log_tried"
## Jak strčení dopadlo: jen se pohnula, zavrzala, praskla, nebo povolila a začíná přivítání.
const BUDGED := &"log_budged"
const CREAKED := &"log_creaked"
const CRACKED := &"log_cracked"
const RELEASED := &"log_released"
const PARTS: Array[float] = [-1.0, 0.0, 1.0]
const RADIUS := 0.6
const REACH := 0.3
const PUSH_SECONDS := 1.6
## Když povolí, jede daleko a trvá to déle.
const RELEASE_SECONDS := 2.5
## Za kolik vteřin se při strčení hne. Do té doby k ní všichni doběhnou.
const GIVES_AFTER := 0.7
## Kde se do ní opře kuřátko a kde mu pomáhá druhé: u pravého konce, posuny od jejího středu.
const PUSHES_FROM := Vector2(2.05, 0.35)
const HELPS_FROM := Vector2(1.2, 1.1)
## Kudy se ke konci obejde, aby se nešlo skrz ni: po její přední straně.
const FRONT := 1.1
## Kudy kolem levého konce, těsně u něj: kousek dál stojí vlk.
const LEFT_CORNER := Vector2(-1.75, 0.75)
## Kam k ní vede rada: na její přední stranu. Do mezery za ní, u stromu, se dojít nedá.
const SHOWN_AT := Vector2(0, 0.4)
## Kam ji odstrčí: podél kmene, šikmo dolů ke kameře.
const AWAY := Vector2(-2.6, 1.2)
## Jakou část cesty ujede, než povolí. Vchod je do té doby zavalený.
const HOLDS_TO := 0.4

## Kudy se přes kládu neprojde.
var obstacles: Array[ObstacleData] = []
## Kolik strčení už má za sebou a kolik jich chce, viz Tuning.
var pushes: int = 0
var needs: int = Tuning.LOG_PUSHES
var needs_with_wolf: int = Tuning.LOG_PUSHES_WITH_WOLF
var creaks_at: int = Tuning.LOG_CREAKS_AT
var cracks_from: int = Tuning.LOG_CRACKS_FROM
## Už jednou praskla, hráč tedy ví, že to budí medvěda.
var has_cracked: bool = false
## Zrovna se do ní někdo opírá a vlk mu pomáhá.
var is_wolf_asked: bool = false
var _at: Vector2
## Jakou část cesty od vchodu má za sebou.
var _dragged: float = 0.0
## Odkud kam se při tomhle strčení pohne a čím skončí. Prázdné znamená, že ji nikdo nestrká.
var _from: float
var _to: float
var _ends: StringName = &""
## Jak dlouho tohle strčení trvá.
var _seconds: float


func _init(at: Vector2) -> void:
	_at = at
	for part in PARTS:
		obstacles.append(ObstacleData.create(&"log", at + Vector2(part, 0), RADIUS))


## Vchod do stromu je zavalený.
func is_there() -> bool:
	return _dragged < 1.0


## Vchod je volný.
func remove() -> void:
	drag(1.0)


## Kuřátka začínají od začátku.
func put_back() -> void:
	let_go()
	pushes = 0
	has_cracked = false
	drag(0.0)


## Posune kládu po zemi, share je celkový díl cesty od vchodu.
func drag(share: float) -> void:
	_dragged = share
	for i in PARTS.size():
		obstacles[i].position = _at + Vector2(PARTS[i], 0) + offset()


## Jak daleko je od místa, kde zavalila vchod.
func offset() -> Vector2:
	return AWAY * _dragged


func center() -> Vector2:
	return _at + offset()


func is_by(chick: Character) -> bool:
	if not is_there():
		return false
	return obstacles.any(
		func(part: ObstacleData) -> bool:
			var limit := part.radius + chick.data.radius + REACH
			return chick.position.distance_to(part.position) <= limit
	)


## Kuřátko se do klády opře. V target je místo vedle něj, kde mu pomáhá druhé, viz Friend.
## Když is_held, medvěd je ještě v lese a kláda poslednímu strčení nepovolí.
func push(has_wolf: bool, is_held: bool, priority: int) -> Intent:
	var now := pushes + 1
	var is_enough := now >= (mini(needs_with_wolf, needs) if has_wolf else needs)
	is_wolf_asked = has_wolf
	_from = _dragged
	_to = maxf(_from, HOLDS_TO * mini(now, needs - 1) / maxi(needs - 1, 1))
	_ends = BUDGED
	if is_enough and not is_held:
		_ends = RELEASED
		_to = 1.0
	elif has_wolf or is_enough or now >= cracks_from:
		_ends = CRACKED
	elif now == creaks_at:
		_ends = CREAKED
	_seconds = RELEASE_SECONDS if _ends == RELEASED else PUSH_SECONDS
	var intent := Intent.new(&"push", priority, _seconds)
	intent.target = _at + offset() + HELPS_FROM
	return intent


func is_pushed() -> bool:
	return not _ends.is_empty()


## Hne se, až se do ní všichni opřou. left je, kolik vteřin strčení ještě zbývá. Vrátí, jestli se
## hnula právě teď.
func slide(left: float) -> bool:
	var was_still := _dragged == _from
	drag(lerpf(_from, _to, smoothstep(GIVES_AFTER, _seconds, _seconds - left)))
	return was_still and _dragged > _from


## Strčení je u konce. Vrátí, jak dopadlo.
func finish() -> StringName:
	var how := _ends
	drag(_to)
	pushes = mini(pushes + 1, needs if how == RELEASED else needs - 1)
	has_cracked = has_cracked or how == CRACKED
	let_go()
	return how


## Kdo strkat přestal v půlce, tomu se strčení nepočítá. Kláda zůstane, kde je.
func let_go() -> void:
	_ends = &""
	is_wolf_asked = false


## Kam má jít kuřátko, které stojí v from a chce se opřít. Nejdřív kolem klády, potom na místo.
func way_to_push(from: Vector2) -> Vector2:
	var there := from - center()
	if there.x >= HELPS_FROM.x - 0.1:
		return center() + PUSHES_FROM
	if there.x < LEFT_CORNER.x - 0.1 and there.y < LEFT_CORNER.y - 0.05:
		return center() + LEFT_CORNER
	if there.y < FRONT - 0.05:
		return center() + Vector2(there.x, FRONT)
	return center() + Vector2(HELPS_FROM.x, FRONT)
