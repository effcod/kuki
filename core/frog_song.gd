class_name FrogSong
extends RefCounted
## Žabí písnička: žába zakváká tóny a rozsvítí lekníny. Kuřátko po nich skáče ve stejném pořadí,
## na první jde v lehčí hře i dojít, viz DifficultyData. Co žába začne zpívat, dozpívá,
## ať kuřátko mezitím dělá cokoli.
## Lekníny z dozpívaných slok zůstanou nad vodou, po poslední sloce už jen jedna cesta z nich.

const TONE_SECONDS := 0.65
const PAUSE := 1.0
const REPEAT_AFTER := 5.0
const SINGS_TO := 9.5
## O kolik dál žába kuřátko pustí. Kdo jde po hranici, nemá střídavě bublinu myšky a žáby.
const LETS_GO := 1.5
const HEARD_TO := 14.0
const LONGEST_HOP := 2.5
const CLOSEST_AIM := 0.7
const SURE_AIM := 0.98
## Z jaké dálky už kuřátko na první leknín sloky dojde, i když jde trochu vedle.
const STEP_FROM := 1.2
## Kdo stojí takhle blízko prvního leknínu sloky, skočí na něj, i když se dívá i dost vedle.
const START_AIM := 0.5
## Jak dlouho po došlápnutí na něj ještě platí, že skok patřil jemu. Dál než ke kraji leknínu
## kuřátko za tu dobu nedojde.
const ARRIVES_FOR := 0.8
const EDGE_FROM := 0.3
## Do jaké dálky má v lehčí hře pevný leknín přednost před břehem, i když je břeh blíž.
const PAD_BEFORE_SHORE := 3.0

## Kdo zpívá. Nastaví ho level, na jehož mapě lekníny jsou.
var frog: Character
## Kolik slok už kuřátko zvládlo, ukládá se.
var verses: int = 0
## Leknín, který právě zní, jinak -1.
var lit: int = -1
## Řada, která po písničce zůstane, v pořadí od vchodu.
var crossing: PackedInt32Array

var _map: MapData
var _rules: DifficultyData
## Odchází kuřátko, ale žába si ho ještě drží? Písnička mu přitom už v ničem nebrání.
var _is_leaving: bool = false
var _steps: int = 0
var _mistakes: int = 0
## Hodiny zpěvu: záporné odpočítávají pauzu, od nuly běží tóny.
var _clock: float = -PAUSE
## Lekníny, které žába právě zpívá. Když mlčí, je prázdná.
var _melody := PackedInt32Array()
## Začala už žába tuhle sloku zpívat od prvního leknínu? Po chybě ji zazpívá celou znovu.
var _is_sung: bool = false
## Jak dlouho už je na prvním leknínu sloky ten, kdo na něj došel pěšky.
var _since_step: float = INF
## Lekníny, které se pod špatným skokem potopily nadobro. Neukládají se.
var _lost := PackedInt32Array()


func _init(map: MapData, rules: DifficultyData) -> void:
	_map = map
	_rules = rules
	crossing = map.straight_crossing if rules.is_crossing_straight else map.crossing


func is_over() -> bool:
	return verses >= _map.songs.size()


## Kuřátko je u žáby a písnička ještě není hotová.
func is_on() -> bool:
	return frog != null and not frog.wish.is_empty() and not _is_leaving


func finish() -> void:
	verses = _map.songs.size()
	_steps = 0
	frog.wish = &""


## Žába hned zmlkne: kuřátko usnulo, nebo je jinde. Sloku potom zazpívá celou.
func hush() -> void:
	_melody.clear()
	_is_sung = false
	_be_quiet(PAUSE)


func is_singing() -> bool:
	return not _melody.is_empty()


## Žába tolik vteřin počká, aby její lekníny nesvítily jinde, než kam vede rada.
func rest(seconds: float) -> void:
	_be_quiet(seconds)


## Leknín, na který má kuřátko teď skočit.
func next_pad() -> int:
	return -1 if is_over() else _map.songs[verses][_steps]


## Leknín, který žába prozrazuje: někomu úplně první, potom až po několika chybách.
func hint() -> int:
	var is_first := verses == 0 and _steps == 0 and _rules.is_first_pad_shown
	return next_pad() if is_first or _mistakes >= _rules.pad_help_after else -1


## Je leknín pod vodou a už se nevynoří?
func is_gone(pad: int) -> bool:
	return not crossing.has(pad) if is_over() else _lost.has(pad)


func is_solid(pad: int) -> bool:
	if is_over():
		return not is_gone(pad)
	for i in verses:
		if _map.songs[i].has(pad):
			return true
	return _map.songs[verses].slice(0, _steps).has(pad)


## Drží kuřátko na tomhle místě leknín nad vodou?
func holds(point: Vector2) -> bool:
	for i in _map.pads.size():
		if _distance(i, point) <= MapData.PAD_RADIUS and is_solid(i):
			return true
	return false


## Střed pevného leknínu, na kterém kuřátko na tomhle místě stojí, jinak INF. Lekníny se na krajích
## překrývají a soused, který nedrží, tam může být blíž.
func pad_under(point: Vector2) -> Vector2:
	var pad := _nearest(point, true)
	return _place(pad) if pad >= 0 else Vector2.INF


## Kam proud donese toho, kdo spadl: na nejbližší pevný leknín, nebo na břeh, když je blíž.
## Kdo má kus cesty hotový, nezačíná tak pokaždé od břehu. Kde lekníny odpouštějí, skončí na břehu
## jen ten, kdo spadl daleko od nich.
func nearest_solid(from: Vector2, shore: Vector2) -> Vector2:
	var best := Vector2.INF
	for i in _map.pads.size():
		if is_solid(i) and _distance(i, from) < best.distance_to(from):
			best = _place(i)
	var gap := best.distance_to(from)
	var is_close := _rules.are_pads_forgiving and gap <= PAD_BEFORE_SHORE
	return best if is_close or gap < shore.distance_to(from) else shore


## Dá se na tohle místo šlápnout? Kromě pevných leknínů i na první leknín sloky.
func can_step(point: Vector2) -> bool:
	return holds(point) or is_start(point)


## Je tu první leknín sloky, na kterou se teprve čeká, a dá se na něj dojít?
func is_start(point: Vector2) -> bool:
	return _can_walk_on() and _nearest(point) == next_pad()


## Kdo jde k prvnímu leknínu sloky, dojde na něj. Jinak by se vedle něj zastavil o vodu. Kde
## lekníny odpouštějí, platí to ze břehu i pro krajní leknín řady, když už drží.
func steer(from: Vector2, wanted: Vector2) -> Vector2:
	for pad: int in [next_pad() if _can_walk_on() else -1, _end_of_row(from)]:
		if pad < 0 or _distance(pad, from) > STEP_FROM:
			continue
		var way := from.direction_to(_place(pad))
		if way.dot(wanted.normalized()) >= CLOSEST_AIM:
			return way * wanted.length()
	return wanted


## Dá se odtud na leknín doskočit? Jestli skok nemíří radši na jiný, říká hop_target().
func reaches(from: Vector2, pad: Vector2) -> bool:
	var under := _hops_off(from)
	return pad.distance_to(_place(under) if under >= 0 else from) <= LONGEST_HOP


## Leknín, na který kuřátko doskočí, když se dívá tímhle směrem, jinak INF.
func hop_target(from: Vector2, direction: Vector2) -> Vector2:
	var under := _hops_off(from)
	# Z leknínu se míří od jeho středu, ať kuřátko stojí kdekoli na něm.
	var origin := _place(under) if under >= 0 else from
	# Kdo se z jeho kraje dívá přímo na ten správný, skočí na něj.
	var right := next_pad()
	if right >= 0 and _looks_at(right, from, origin, direction):
		return _place(right)
	# Kdo se ke sloce teprve vrací, tomu špatný leknín cestu po hotových nezkazí.
	var is_returning := right >= 0 and _distance(right, origin) > LONGEST_HOP
	var best := -1
	var best_score := -INF
	for i in _map.pads.size():
		var gap := _place(i) - origin
		var aim := gap.normalized().dot(direction.normalized())
		if i == under or is_gone(i) or gap.length() > LONGEST_HOP or aim < CLOSEST_AIM:
			continue
		var score := aim - 0.1 * gap.length()
		if is_returning and is_solid(i):
			score += 1.0
		if score > best_score:
			best_score = score
			best = i
	if best >= 0 and best != right and not is_solid(best):
		# Než by se vedle potopil, radši na pevný leknín, na který se dívá.
		for i in _map.pads.size():
			if i != under and is_solid(i) and _looks_at(i, from, origin, direction):
				return _place(i)
		if _is_by_start(from, direction):
			return _place(right)
		if _is_arriving(under, from, direction):
			return _place(under)
	return _place(best) if best >= 0 else Vector2.INF


func tick(delta: float, chick: Character, is_on_land: bool) -> Array[WorldEvent]:
	_since_step += delta
	# Kde lekníny odpouštějí, musí na druhém břehu i dopadnout. Kdo by ho jen přeskočil a spadl za ním
	# do vody, tomu by se s koncem písničky potopil leknín, na který se má vrátit.
	var is_there := not (_rules.are_pads_forgiving and chick.leap.is_airborne())
	if not is_over() and is_on_land and is_there and _is_across(chick.position):
		# Kdo jezero přeletěl, tomu žába lekníny pro cestu zpět vynoří sama.
		finish()
		return [WorldEvent.new(&"song_done", chick.position, HEARD_TO)]
	var far := chick.position.distance_to(frog.position) if not is_over() else INF
	var is_near := far <= SINGS_TO
	var was_singing := is_singing()
	var is_called := is_near or was_singing
	_is_leaving = not is_called and not frog.wish.is_empty() and far <= SINGS_TO + LETS_GO
	frog.wish = &"note" if is_called or _is_leaving else &""
	if not was_singing and not (is_near and _may_begin(chick, is_on_land)):
		_be_quiet(PAUSE)
		return []
	frog.look_at(chick.position)
	var before := floori(_clock / TONE_SECONDS)
	_clock += delta
	var now := floori(_clock / TONE_SECONDS)
	if _clock < 0.0 or now == before:
		return []
	if not was_singing:
		_melody = _map.songs[verses].slice(_steps if _is_sung else 0)
		_is_sung = true
	if now >= _melody.size():
		_melody.clear()
		_be_quiet(REPEAT_AFTER if _is_sung else PAUSE)
		return []
	lit = _melody[now]
	return [_tone(lit)]


## Kuřátko dopadlo, nebo šláplo na první leknín sloky.
## Na správném leknínu se posune dál, špatný se pod ním potopí. Kde lekníny odpouštějí, tam sloka
## pokračuje a žába po chvilce zazpívá, co z ní zbývá.
func land(at: Vector2) -> Array[WorldEvent]:
	var pad := _nearest(at)
	if is_over() or pad < 0 or is_solid(pad) or is_gone(pad):
		return []
	if pad != next_pad():
		if _rules.are_pads_forgiving and holds(at):
			# Vyskočilo na kraji pevného leknínu a dopadlo zase na něj, soused je jen blíž.
			return []
		if _rules.is_wrong_pad_lost and not _is_sung_about(pad):
			_lost.append(pad)
		_mistakes += 1
		if not _rules.are_pads_forgiving:
			_steps = 0
			_is_sung = false
		_be_quiet(PAUSE)
		return [WorldEvent.new(&"pad_sank", _place(pad), HEARD_TO)]
	_steps += 1
	# Kdo doskočil, je uprostřed.
	_since_step = 0.0 if _distance(pad, at) > EDGE_FROM else INF
	if _is_sung:
		_be_quiet(REPEAT_AFTER)
	var events: Array[WorldEvent] = [_tone(pad)]
	if _steps < _map.songs[verses].size():
		return events
	verses += 1
	_steps = 0
	_mistakes = 0
	_is_sung = false
	_be_quiet(PAUSE * 1.5)
	if is_over():
		finish()
	events.append(WorldEvent.new(&"song_done" if is_over() else &"verse_done", at, HEARD_TO))
	return events


## Míří skokem na první leknín sloky, u kterého stojí? Přeskočit by ho nechtěl.
func _is_by_start(from: Vector2, direction: Vector2) -> bool:
	if _steps > 0 or _distance(next_pad(), from) > STEP_FROM:
		return false
	var way := from.direction_to(_place(next_pad()))
	return way.dot(direction.normalized()) >= START_AIM


## Došlo na první leknín sloky teprve teď, nebo je na jeho kraji a dívá se k jeho středu?
## Hráč skok zmáčkl kvůli němu, skočí proto doprostřed a písnička čeká na další leknín.
func _is_arriving(under: int, from: Vector2, direction: Vector2) -> bool:
	if _steps != 1 or under != _map.songs[verses][0]:
		return false
	var way := _place(under) - from
	var is_on_edge := way.length() > EDGE_FROM
	return (
		_since_step < ARRIVES_FOR
		or (is_on_edge and way.normalized().dot(direction.normalized()) >= CLOSEST_AIM)
	)


## Patří leknín do některé sloky? Bez takového by se jezero přejít nedalo.
func _is_sung_about(pad: int) -> bool:
	return _map.songs.any(func(verse: PackedInt32Array) -> bool: return verse.has(pad))


func _can_walk_on() -> bool:
	return _rules.walks_on_first_pad and not is_over() and _steps == 0


## Krajní leknín řady, na který se odtud dá vkročit ze břehu, jinak -1.
func _end_of_row(from: Vector2) -> int:
	if not _rules.are_pads_forgiving or crossing.is_empty() or holds(from):
		return -1
	var is_first := _distance(crossing[0], from) < _distance(crossing[-1], from)
	var pad := crossing[0] if is_first else crossing[-1]
	return pad if is_solid(pad) else -1


## Ve vodě žába čeká. Skákání odloží jen opakování, první zpěv sloky ne.
func _may_begin(chick: Character, is_on_land: bool) -> bool:
	if chick.leap.is_airborne():
		return not _is_sung
	return is_on_land or holds(chick.position)


## Další zpěv začne až za tolik vteřin. Rozezpívanou žábu to nepřeruší.
func _be_quiet(seconds: float) -> void:
	if _melody.is_empty():
		lit = -1
		_clock = -seconds


func _tone(pad: int) -> WorldEvent:
	return WorldEvent.new(StringName("tone_%d" % int(_map.pads[pad].z)), _place(pad), HEARD_TO)


func _is_across(point: Vector2) -> bool:
	var first := _place(_map.songs[0][0])
	var last := _place(_map.songs[-1][-1])
	return point.distance_to(last) < point.distance_to(first)


func _nearest(point: Vector2, only_solid: bool = false) -> int:
	var best := -1
	for i in _map.pads.size():
		if _distance(i, point) <= MapData.PAD_RADIUS and (not only_solid or is_solid(i)):
			if best < 0 or _distance(i, point) < _distance(best, point):
				best = i
	return best


## Dívá se kuřátko z místa from přímo na leknín, na který se z origin dá doskočit?
func _looks_at(pad: int, from: Vector2, origin: Vector2, direction: Vector2) -> bool:
	var aim := from.direction_to(_place(pad)).dot(direction.normalized())
	return aim >= SURE_AIM and _distance(pad, origin) <= LONGEST_HOP


## Leknín, ze kterého by kuřátko na tomhle místě skákalo, jinak -1.
func _hops_off(from: Vector2) -> int:
	var under := _nearest(from, _rules.are_pads_forgiving)
	# Na kraji břehu kuřátko nestojí na leknínu, i když je u něj.
	return under if under >= 0 and is_solid(under) else -1


func _distance(pad: int, point: Vector2) -> float:
	return _place(pad).distance_to(point)


func _place(pad: int) -> Vector2:
	return Vector2(_map.pads[pad].x, _map.pads[pad].y)
