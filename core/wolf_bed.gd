class_name WolfBed
extends RefCounted
## Vlkův pelíšek u domečku: kdy tam je, kudy se obchází a co v něm vlk dělá. Vlk v něm spí,
## na kuřátko, které přijde blízko, se podívá, a z pelíšku i do něj přeskočí jeho okraj.
## Kdy vlk běží domů a kdy ke kuřátku, řídí FreeWolf.

## Místo na mapě a skutek, po kterém se vlk přistěhuje. Dřív po pelíšku není ani stopa.
const PLACE := &"wolf_bed"
const MOVES_IN_AFTER := &"wolf_free"
const RADIUS := 1.3
## Odkud na písknutí vyběhne z pelíšku. Z větší dálky jen tehdy, když je na pelíšek vidět.
const RUNS_FROM := 12.0
## Kdo přijde blízko, na toho se vlk jednou podívá. Znovu, až když kuřátko odejde a vrátí se,
## jinak by na hranici otevíral a zavíral oči pořád.
const WAKES_AT := 2.5
const FORGETS_AT := 3.5
const PEEK_SECONDS := 3.0
## Kam v něm vlk leží otočený a jak vysoko nad zemí je sláma.
const FACING := Vector2(-0.8, 0.6)
const STRAW := 0.35
## Než vyskočí, postaví se. Výška skoku přes okraj je podíl tréninku, viz Leap.
const GETS_UP := 0.35
const HOP := 0.2
## Kolik stran pelíšku zkusí, když hledá, kudy ven a dovnitř.
const WAYS := 16
const GAP := 0.15
## Přes kuřátka neskáče.
const CHICK_GAP := 1.1

var at: Vector2
## Pelíšek na mapě stojí. Hráči se nikdy neobjeví před očima.
var is_ready: bool = false
var _obstacle: ObstacleData
var _map: MapData
var _walkable: Walkable
var _has_peeked: bool = false
var _hop_to: Vector2 = Vector2.INF
var _until_hop: float = 0.0


func _init(map: MapData) -> void:
	_map = map
	_walkable = Walkable.new(map, false)
	at = map.places[PLACE]
	_obstacle = ObstacleData.create(PLACE, at, RADIUS)


func obstacles() -> Array[ObstacleData]:
	return [_obstacle] if is_ready else []


## Kuřátko se právě objevilo na mapě, obrazovka je ještě zatmělá.
func arrive(chick: Character) -> void:
	is_ready = chick.deeds.has(MOVES_IN_AFTER)
	_hop_to = Vector2.INF


## Kdo dostane píšťalku až na louce, tomu se pelíšek postaví, až když se tam nedívá.
func prepare(chick: Character) -> void:
	is_ready = is_ready or (chick.deeds.has(MOVES_IN_AFTER) and not is_seen(chick))


func is_seen(chick: Character) -> bool:
	return Sight.shows(_map, chick.position, at)


## Vyběhne vlk na písknutí odsud? Kdyby byl pelíšek vidět, nesmí z něj zmizet.
func is_start(chick: Character) -> bool:
	return is_ready and (chick.position.distance_to(at) < RUNS_FROM or is_seen(chick))


## Je v pelíšku, nebo zrovna skáče přes jeho okraj?
func holds(place: Vector2) -> bool:
	return is_ready and place.distance_to(at) < RADIUS


## Jak vysoko na slámě stojí, kdo je na tomhle místě.
func height(place: Vector2) -> float:
	return STRAW * smoothstep(RADIUS, RADIUS * 0.5, place.distance_to(at)) if is_ready else 0.0


func lie_down(wolf: Character, chick: Character) -> void:
	wolf.position = at
	wolf.facing = FACING
	wolf.walking = false
	wolf.leap.land()
	_hop_to = Vector2.INF
	# Kdo u pelíšku stojí, když si vlk lehá, toho už viděl.
	_has_peeked = chick.position.distance_to(at) <= WAKES_AT
	_do(wolf, &"sleep", INF)


## Vlk spí. Když přijde kuřátko, otevře oči, zavrtí ocasem a zase usne.
func rest(wolf: Character, chick: Character) -> void:
	var is_asleep := chick.brain.current != null and chick.brain.current.kind == &"sleep"
	var distance := chick.position.distance_to(at)
	if distance > FORGETS_AT:
		_has_peeked = false
	elif distance <= WAKES_AT and not _has_peeked and not is_asleep:
		_has_peeked = true
		_do(wolf, &"peek_awake", PEEK_SECONDS)
	if wolf.brain.current == null:
		_do(wolf, &"sleep", INF)


## Místo těsně u pelíšku, kudy je to nejblíž k místu toward.
func edge(toward: Vector2, radius: float, extra: Array[ObstacleData], chicks: Array) -> Vector2:
	var best := Vector2.INF
	for i in WAYS:
		var place := at + Vector2.from_angle(TAU * i / WAYS) * (RADIUS + radius + GAP)
		var is_taken := chicks.any(
			func(chick: Character) -> bool: return chick.position.distance_to(place) < CHICK_GAP
		)
		if is_taken or not _walkable.is_free(place, radius, extra):
			continue
		if place.distance_to(toward) < best.distance_to(toward):
			best = place
	return best


func is_hopping() -> bool:
	return _hop_to.is_finite()


## Přeskočí okraj ven na místo to. Nejdřív se postaví.
func hop_out(wolf: Character, to: Vector2) -> void:
	wolf.brain.stop()
	_until_hop = GETS_UP
	_hop_to = to


func hop_in(wolf: Character) -> void:
	wolf.brain.stop()
	_until_hop = 0.0
	_hop_to = at


## Vrátí true ve chvíli, kdy vlk doskočí.
func tick_hop(wolf: Character, delta: float) -> bool:
	wolf.look_at(_hop_to)
	_until_hop -= delta
	if _until_hop > 0.0:
		return false
	if not wolf.leap.is_airborne():
		wolf.leap.jump_skill = HOP
		wolf.leap.start(false)
	wolf.walking = true
	var left := wolf.leap.seconds_left()
	wolf.position = wolf.position.lerp(_hop_to, minf(1.0, delta / maxf(delta, left)))
	if not wolf.leap.tick(delta):
		return false
	wolf.position = _hop_to
	_hop_to = Vector2.INF
	return true


func _do(wolf: Character, what: StringName, seconds: float) -> void:
	wolf.brain.stop()
	wolf.brain.start(Intent.new(what, FreeWolf.PRIORITY, seconds))
