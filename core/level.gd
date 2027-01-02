class_name Level
extends RefCounted
## Jedna mapa a co se na ní děje. Sama umí to, co platí všude: žížalky, kameny k odvalení
## a zarostlé přechody.
## Mapa s vlastními úkoly má třídu, která z téhle dědí, a zapíše se do Levels.

## V jednom záhonu jsou za den jedna nebo dvě žížalky.
const MOST_WORMS := 2
const CUTS_NEEDED := 3
const CUT_SECONDS := 0.6
const CUT_REACH := 0.7
const ACT_PRIORITY := 50
const PUSH_SECONDS := 1.0
const LEFT := &"left_map"

var map: MapData
## Kolik žížalek dnes zbývá v každé kypré půdě.
var worms: Array[int] = []
## Na kypré půdě ještě něco leží. Není vidět a žížalky se z ní vyhrabat nedají.
var is_soil_covered: bool = false
## U postele se zrovna odehrává kus příběhu. Kdo tam kvůli němu stojí, nechce prospat den.
var is_story_by_bed: bool = false
## Kolikrát už kuřátko seklo do trávy v zarostlém přechodu.
var cuts: int = 0
## Lekníny a písnička, podle které se po nich skáče. Na mapě bez leknínů nedělá nic.
var song: FrogSong
## Kolikátý je den. Nastavuje Game.
var day: int = 1
## Kdo na mapě ještě stojí a zvířata do něj nesmí vrazit, třeba přivolaný vlk. Nastavuje Game.
var avoids: Array[ObstacleData] = []
## Čemu se druhé kuřátko a vlk vyhnou, i když hráče to nezastaví, třeba běžícímu medvědovi.
var dangers: Array[ObstacleData] = []
## Druhé kuřátko a vlk. Nastavuje Game.
var companions: Array[Character] = []
## Vlk je na mapě s kuřátkem. Nastavuje Game.
var is_wolf_here: bool = false
## Broučci, kteří jsou zrovna venku. Nastavuje Game.
var beetles: Array[Character] = []
## Tlačítka, která mají pulzovat, protože jedno z nich hráč teď potřebuje: whistle, jump.
var hints: Array[StringName] = []
## Kam kuřátko z tohohle místa vyskočí, když ne na leknín. INF znamená obyčejný skok.
var hop_to: Vector2 = Vector2.INF
## Události, po kterých hra uloží postup: milníky příběhu (H20, H22). Kameny jsou všude, zbytek
## přidá level.
var milestones: Array[StringName] = [
	&"rock_rolled", &"rock_empty", &"rainbow_worm_found", WhiteFeather.FOUND
]
## Události, které kuřátku vezmou srdíčko, a jak daleko od svého místa ho v metrech odhodí.
var hits: Dictionary[StringName, float] = {}
## Leží na mapě ještě bílé pírko?
var offers_white_feather: bool:
	get:
		return WhiteFeather.is_there(map, _chick)
## Jestli kuřátko po ztrátě všech srdíček začíná level znovu až další ráno.
var restarts_in_the_morning: bool = true
## Srdíčka kuřátka. Příběh podle nich pozná, že přišlo o poslední.
var hearts: Hearts
## Kde je druhé kuřátko, INF znamená, že s námi nechodí. Nastavuje Game.
var friend_at: Vector2 = Vector2.INF
## Mapa chvíli vede všechny postavy sama, třeba při přivítání s mámou. Čas přitom stojí, noc ani
## únava proto nepřijdou, a hráč se jen dívá.
var is_leading: bool:
	get = _is_leading
## Někdo nebezpečný je vzhůru. Stisk z doby předtím už neplatí, kuřátko má utíkat, ne stát (H271).
var is_alarmed: bool:
	get = _is_alarmed
## Kuřátko právě někdo honí. Medvěd, který se jen vrtí nebo rozhlíží, ještě ne.
var is_hunted: bool:
	get = _is_hunted
## Kdo na mapě by teď odpověděl na pípnutí kuřátka, viz Peeping. Zvířatům se tím nic nezmění.
var replies: Array[WorldEvent]:
	get = _replies
## Pípat jde kdykoli, jen ne při ději, který vede hra, při honičce, a dokud žába zpívá.
var allows_peep: bool:
	get = _allows_peep
## Broučci se před dějem, který vede hra, a před honičkou schovají.
var allows_beetles: bool:
	get = _allows_beetles
## Rada, kam dál, počká, když kuřátku jde o srdíčka, viz Advice.
var allows_advice: bool:
	get = _allows_advice
## Kruh, do kterého teď rada nevede, protože je tam někdo nebezpečný vzhůru. Null, když je klid.
var advice_shuns: ObstacleData:
	get = _advice_shuns
## Kuřátko má někoho nebezpečného nablízku, i když se zrovna nic neděje.
var is_by_danger: bool:
	get = _is_by_danger
## Kolik strčení kámen, do kterého kuřátko strká, potřebuje a kolik už jich dostal.
## Nula znamená, že kuřátko u žádného takového není, nebo že má hrát bez téhle nápovědy.
var pushes: Vector2i:
	get = _pushes
## Hnízdo nebo úkryt, u kterého se spánek nabídne. INF znamená, že tu teď spát nejde.
var nest: Vector2:
	get = _nest_place
## Je kuřátko pořád tam, kde se vyspalo? Dokud neodejde, spánek se mu nenabídne (H136).
var is_at_bed: bool:
	get = _is_at_bed
## Kam si kuřátko a pak i druhé kuřátko skočí lehnout. Prázdné znamená, že spí, kde stojí.
var beds: Array[Vector2] = []
## Kameny, které jdou odvalit.
var rocks: WormRocks
## Kmeny a pařezy se žížalkou.
var food: FoodLogs
## Hnědá půda, kterou kuřátko vyhrabalo v trávě.
var dug: DugGround
var _chick: Character
var _walkable: Walkable
var _grass: Array[ObstacleData] = []
var _random := RandomNumberGenerator.new()


func _init(map_data: MapData, chick: Character) -> void:
	map = map_data
	_chick = chick
	hearts = chick.hearts
	rocks = WormRocks.new(map, chick)
	# Kdo přišel o srdíčka a začíná level znovu, najde kameny tam, kam je odvalil.
	rocks.restore(chick.deeds)
	_walkable = Walkable.new(map)
	song = FrogSong.new(map, chick.rules)
	_random.randomize()
	food = FoodLogs.new(map, chick, _random)
	dug = DugGround.new(_random)
	for gate in map.gates:
		if gate.is_overgrown:
			_grass.append(ObstacleData.create(&"tall_grass", gate.place, gate.reach))


## Začal nový den. Kdo ho nezaspal, nemá has_slept a zvířata mu zůstanou tam, kde jsou.
func start_day(_has_slept: bool = true) -> void:
	worms.clear()
	for _i in map.soils.size():
		worms.append(_random.randi_range(1, MOST_WORMS))
	food.grow()


## Co se na mapě stalo, zatímco na ní kuřátko je a nespí.
func tick(_delta: float, _day_time: float) -> Array[WorldEvent]:
	return []


## Mozky zvířat běží, i když kuřátko spí.
func tick_animals(_delta: float) -> void:
	pass


## Co tady může kuřátko udělat, prázdné znamená nic zvláštního.
func offer() -> StringName:
	if _has_sickle() and _is_by_tall_grass():
		return &"cut"
	# Žížalku pod kamenem vyhrabe a sní stejně jako obyčejnou.
	if rocks.worm_here() >= 0:
		return &"dig"
	if rocks.rock_here() >= 0:
		return &"push"
	return &"dig" if food.here() else &""


## Hráč ťuknul, zatímco kuřátko něco dělá. Vrátí, jestli ťuknutí k činnosti patřilo.
func help() -> bool:
	return false


## Záměr, kterým kuřátko nabídnutou věc provede.
func begin(what: StringName) -> Intent:
	match what:
		&"cut":
			_chick.look_at(_grass[0].position)
			return Intent.new(&"cut", ACT_PRIORITY, CUT_SECONDS)
		&"push" when rocks.rock_here() >= 0:
			_chick.look_at(rocks.rocks[rocks.rock_here()].position)
			return Intent.new(&"push", ACT_PRIORITY, PUSH_SECONDS)
		&"dig" when rocks.worm_here() >= 0:
			_chick.look_at(rocks.rocks[rocks.worm_here()].worm)
		&"dig" when food.here():
			_chick.look_at(food.here().position)
	return null


## Kuřátko činnost dokončilo. Vrátí, co se tím stalo.
func finish(what: StringName) -> Array[WorldEvent]:
	match what:
		&"cut":
			cuts = mini(cuts + 1, CUTS_NEEDED)
			var event := &"grass_opened" if is_open() else &"grass_cut"
			return [WorldEvent.new(event, _chick.position, 0.0, _grass[0].position)]
		&"push" when rocks.rock_here() >= 0:
			return [_push_rock()]
		&"dig" when rocks.worm_here() >= 0:
			return [rocks.eat(rocks.worm_here())]
		&"dig" when food.here():
			return [food.dig()]
	return []


## Překážky, které na mapě nejsou napořád.
func obstacles() -> Array[ObstacleData]:
	var others: Array[ObstacleData] = []
	if not is_open():
		others.append_array(_grass)
	return others


## Kolik trávy v zarostlém přechodu ještě stojí, 1.0 až 0.0.
func grass_left() -> float:
	return 1.0 - float(cuts) / CUTS_NEEDED


func is_open() -> bool:
	return _grass.is_empty() or cuts >= CUTS_NEEDED


## Přechod, ke kterému kuřátko právě došlo, jinak null.
func gate_here() -> GateData:
	for gate in map.gates:
		if _chick.position.distance_to(gate.place) <= gate.reach:
			if is_gate_open(gate):
				return gate
	return null


## Jestli se přechodem dá projít. Mapa, která ho otevírá jinak než srpem, si to určí sama.
func is_gate_open(gate: GateData) -> bool:
	return is_open() or not gate.is_overgrown


## Místo, kde se dá spát jako doma: ráno je plná energie a hra se uloží.
func can_sleep() -> bool:
	return map.is_in_home(_chick.position)


## Kde kuřátko začíná, když se hra načte.
func start_place() -> Vector2:
	return map.door


## Kuřátko přišlo o všechna srdíčka a začne level od začátku. Tady vrátí věci a skutky tak, jak je
## mělo při prvním příchodu. Vrátí false, když už příběh pokračuje dál: pak se nic nemaže.
func forget() -> bool:
	return false


## Zvířata na mapě vnímají, co se stalo. Když kuřátko odejde jinam, dozví se to jako LEFT.
func perceive(_event: WorldEvent) -> void:
	pass


## Nejbližší suché a volné místo.
func nearest_shore(from: Vector2) -> Vector2:
	return _walkable.nearest_free(from, _chick.data.radius, obstacles())


## Kuřátko jde spát, co drží v zobáčku, se může ztratit. at_home znamená, že spí jako doma.
func before_sleep(_at_home: bool) -> void:
	pass


func write(_data: SaveData) -> void:
	pass


func read(_data: SaveData) -> void:
	pass


func _is_leading() -> bool:
	return false


func _is_alarmed() -> bool:
	return false


func _is_hunted() -> bool:
	return is_alarmed


func _replies() -> Array[WorldEvent]:
	return []


func _allows_peep() -> bool:
	return not is_leading and not is_alarmed and not song.is_on()


func _allows_beetles() -> bool:
	return not is_leading and not is_alarmed


func _allows_advice() -> bool:
	return not is_alarmed


func _advice_shuns() -> ObstacleData:
	return null


func _is_by_danger() -> bool:
	return false


func _nest_place() -> Vector2:
	return map.nest() if map.has_home() else Vector2.INF


func _is_at_bed() -> bool:
	return can_sleep()


func _pushes() -> Vector2i:
	if not _chick.rules.shows_pushes:
		return Vector2i.ZERO
	var row := _pushes_here()
	# Kámen na jedno strčení se odvalí hned, nad ním není co počítat.
	if row.x <= 1:
		return Vector2i.ZERO
	var doing := _chick.brain.current
	var is_pushing := doing != null and doing.kind == &"push"
	return row if is_pushing or row.y > 0 else Vector2i.ZERO


## Kolik strčení zbývá u kamene, u kterého kuřátko stojí, i když do něj ještě nestrčilo.
func _pushes_here() -> Vector2i:
	var rock := rocks.rock_here()
	return rocks.pushes(rock) if rock >= 0 else Vector2i.ZERO


func _push_rock() -> WorldEvent:
	var others := obstacles() + avoids
	if friend_at.is_finite():
		others.append(ObstacleData.create(&"chick", friend_at, _chick.data.radius))
	var index := rocks.rock_here()
	var before := rocks.tries[index]
	var event := rocks.push(index, others, _lying_stick())
	# Když kameni někdo stojí v cestě, strčení se nepočítá a energii nebere.
	if rocks.tries[index] > before:
		_chick.energy.spend(_chick.rules.push_energy)
	return event


## Kde leží dřívko, na které se kámen nesmí skutálet. INF znamená, že nikde.
func _lying_stick() -> Vector2:
	return Vector2.INF


func _has_sickle() -> bool:
	return _chick.things.has(&"sickle")


## Komu se srp zlomil a zase ho potřebuje, tomu se vrátí.
func _return_sickle() -> void:
	var is_broken := _chick.deeds.has(&"mouse_free") and _chick.deeds.has(&"branch_cut")
	if not is_broken and not _has_sickle():
		_chick.things.append(&"sickle")


## Srp se zlomí, až je volná myška i uříznuté dřívko, v jakémkoli pořadí (H72).
func _break_sickle() -> Array[WorldEvent]:
	var is_needed := not (_chick.deeds.has(&"mouse_free") and _chick.deeds.has(&"branch_cut"))
	if is_needed or not _has_sickle():
		return []
	_chick.things.erase(&"sickle")
	return [WorldEvent.new(&"sickle_broke", _chick.position)]


func _is_by_tall_grass() -> bool:
	if is_open():
		return false
	var limit := _grass[0].radius + _chick.data.radius + CUT_REACH
	return _chick.position.distance_to(_grass[0].position) <= limit


func _carry(what: StringName) -> void:
	_chick.carrying = what
	_chick.wish = what
