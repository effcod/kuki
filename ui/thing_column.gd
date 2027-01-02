class_name ThingColumn
extends RefCounted
## Věci, které má kuřátko u sebe: vlevo pod sebou, v pořadí, jak je dostalo. Kreslí je Hud,
## klepnutí na ně pozná Controls.

## Kde je první věc a jak daleko jsou od sebe sousední sloupce a řádky.
const FIRST := Vector2(56, 132)
const STEP := Vector2(84, 80)
## Kolik věcí se vejde pod sebe, další jdou do druhého sloupce.
const ROWS := 7
const RADIUS := 36.0
## Kam nejdál sahá zvýraznění.
const REACH := 40.0
const ICON := 23.0
const GOLD := Color("ffd98a")
const BRIGHT := Color("ffe9b0")
const RING := Color("ff9f1c")
const RING_WIDTH := 5.0
## Záře pod věcí, na kterou má hráč klepnout.
const HALO := 50.0
const BEATS := 6.0
const PRESSED := 0.9
## Nová věc přiletí obloukem od kuřátka a na místě poskočí.
const FLIES := 0.8
const FLIES_BIG := 52.0
const FLIES_UP := 60.0
const LANDS := 0.3
const GROWS := 0.1
## Věc, o kterou kuřátko přišlo, se zvedne a rozplyne v paprscích. Ostatní se posunou až potom.
const FLASH := 0.9
const FLASH_RAYS := 8
const SLIDES_AFTER := 0.4
const SLIDES := 9.0
const FEATHER := &"feather"
## Záře mámina pírka, které cítí rodinu, a kolikrát víc než ve světě se na ikoně vychýlí.
const FEATHER_GLOW := Color("ff8f2e")
const FEATHER_SWAYS := 1.3

## Která je v ruce, na které je prst a na kterou má hráč klepnout.
var held: StringName = &""
var touched: StringName = &""
var hinted: StringName = &""
## Jak silně mámino pírko cítí rodinu a o kolik je vychýlené, viz FamilyFeatherView.
var feather_pull: float = 0.0
var feather_sway: float = 0.0
## Odkud nové věci přilétají.
var from: Vector2

## Kde která věc zrovna je.
var _places: Dictionary[StringName, Vector2] = {}
## Kolik vteřin už nová věc letí a odkud vyletěla.
var _flown: Dictionary[StringName, float] = {}
var _flew_from: Dictionary[StringName, Vector2] = {}
var _flashes: Array[Flash] = []
var _seconds: float = 0.0
var _is_new: bool = true


## Věc, která právě mizí.
class Flash:
	var thing: StringName
	var place: Vector2
	var left: float = FLASH


static func place(index: int) -> Vector2:
	return FIRST + STEP * Vector2(floori(float(index) / ROWS), index % ROWS)


## Kam platí klepnutí na věc, která je na místě at: až k sousedním a u kraje obrazovky až ke kraji,
## dětský prst je široký.
static func touch_area(at: Vector2) -> Rect2:
	var area := Rect2(at - STEP / 2.0, STEP)
	var is_first_column := at.x < FIRST.x + STEP.x / 2.0
	return area.grow_individual(area.position.x, 0, 0, 0) if is_first_column else area


## Místo, které count věcí zabírá.
static func taken(count: int) -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for start in range(0, count, ROWS):
		var end := place(mini(count, start + ROWS) - 1) + Vector2.ONE * REACH
		# Od samého kraje, ve škvíře vedle věcí by stejně nic vidět nebylo.
		areas.append(Rect2(Vector2(0, FIRST.y - REACH), end - Vector2(0, FIRST.y - REACH)))
	return areas


## Dokud věci nejsou vidět, nic se neanimuje, a potom jsou hned na svých místech.
func hide() -> void:
	_is_new = true


## Všimne si, co přibylo a co zmizelo. Potichu se to stane ve tmě, tam to nikdo nevidí.
func tick(things: Array[StringName], is_dark: bool, delta: float) -> void:
	_seconds += delta
	var is_quiet := is_dark or _is_new
	_is_new = false
	for flash in _flashes:
		flash.left -= delta
	_flashes = _flashes.filter(func(flash: Flash) -> bool: return flash.left > 0.0)
	for thing: StringName in _places.keys():
		if not things.has(thing):
			if not is_quiet:
				_flash(thing)
			_places.erase(thing)
			_flown.erase(thing)
	var waits := _flashes.any(func(flash: Flash) -> bool: return flash.left > FLASH - SLIDES_AFTER)
	for i in things.size():
		var thing := things[i]
		if not _places.has(thing):
			_places[thing] = place(i)
			if not is_quiet:
				_flown[thing] = 0.0
				_flew_from[thing] = from
		elif is_quiet:
			_places[thing] = place(i)
			_flown.erase(thing)
		elif not waits:
			_places[thing] = _places[thing].lerp(place(i), minf(1.0, delta * SLIDES))
		if _flown.has(thing):
			_flown[thing] += delta
			if _flown[thing] >= FLIES + LANDS:
				_flown.erase(thing)


## Věc, kterou hráč na tomhle místě vidí, i když se řada zrovna posouvá. Která sem teprve letí, ta
## dá přednost té, co tu ještě stojí.
func thing_at(at: Vector2) -> StringName:
	var nearest: StringName = &""
	for thing in _places:
		if not touch_area(_places[thing]).has_point(at):
			continue
		if nearest.is_empty() or _is_closer(thing, nearest, at):
			nearest = thing
	return nearest


func _is_closer(thing: StringName, other: StringName, at: Vector2) -> bool:
	if is_flying(thing) != is_flying(other):
		return is_flying(other)
	return _places[thing].distance_to(at) < _places[other].distance_to(at)


func is_flying(thing: StringName) -> bool:
	return _flown.has(thing) and _flown[thing] < FLIES


## Kde věc zrovna je, třeba i cestou od kuřátka. INF znamená, že ji kuřátko nemá.
func where(thing: StringName) -> Vector2:
	if not _places.has(thing):
		return Vector2.INF
	if not is_flying(thing):
		return _places[thing]
	var share := smoothstep(0.0, 1.0, _flown[thing] / FLIES)
	return _flew_from[thing].lerp(_places[thing], share) - Vector2(0, FLIES_UP * sin(share * PI))


## Věci, které zrovna mizí.
func vanishing() -> Array[StringName]:
	var those: Array[StringName] = []
	for flash in _flashes:
		those.append(flash.thing)
	return those


func draw(canvas: CanvasItem) -> void:
	if _places.has(hinted) and not is_flying(hinted):
		var beat := _beat()
		var glow := Color(GOLD, 0.35 + 0.45 * beat)
		canvas.draw_circle(_places[hinted], lerpf(RADIUS, HALO, beat), glow, true, -1.0, true)
	for thing in _places:
		if not is_flying(thing):
			_draw_badge(canvas, thing)
	for flash in _flashes:
		_draw_flash(canvas, flash)
	for thing in _places:
		if is_flying(thing):
			var size := lerpf(FLIES_BIG, ICON, smoothstep(0.3, 1.0, _flown[thing] / FLIES))
			Icons.draw(canvas, thing, where(thing), size)


func _beat() -> float:
	return maxf(0.0, sin(_seconds * BEATS))


func _draw_badge(canvas: CanvasItem, thing: StringName) -> void:
	var at := _places[thing]
	var grows := 1.0
	if thing == hinted:
		grows += GROWS * _beat()
	if _flown.has(thing):
		grows += GROWS * sin(PI * (_flown[thing] - FLIES) / LANDS)
	if thing == touched:
		grows *= PRESSED
	var is_feather := thing == FEATHER and feather_pull > 0.0
	if is_feather:
		var glow := Color(FEATHER_GLOW, lerpf(0.25, 0.8, feather_pull))
		canvas.draw_circle(at, lerpf(RADIUS, HALO, feather_pull), glow, true, -1.0, true)
	var is_bright := thing in [held, touched, hinted]
	Icons.draw(canvas, &"button", at, RADIUS * grows, BRIGHT if is_bright else Color.WHITE)
	if thing == held:
		var radius := REACH - RING_WIDTH / 2.0
		canvas.draw_arc(at, radius, 0.0, TAU, 48, RING, RING_WIDTH, true)
	if is_feather:
		canvas.draw_set_transform(at, feather_sway * FEATHER_SWAYS)
		Icons.draw(canvas, thing, Vector2.ZERO, ICON * grows)
		canvas.draw_set_transform(Vector2.ZERO)
		return
	Icons.draw(canvas, thing, at, ICON * grows)


func _flash(thing: StringName) -> void:
	var flash := Flash.new()
	flash.thing = thing
	flash.place = where(thing)
	_flashes.append(flash)


func _draw_flash(canvas: CanvasItem, flash: Flash) -> void:
	var passed := 1.0 - flash.left / FLASH
	var fades := 1.0 - smoothstep(0.2, 1.0, passed)
	var pale := Color(1, 0.96, 0.8, 0.7 * fades)
	canvas.draw_circle(flash.place, RADIUS * (0.6 + 0.7 * passed), pale)
	for i in FLASH_RAYS:
		var way := Vector2.from_angle(TAU * i / FLASH_RAYS)
		var start := flash.place + way * RADIUS * (0.8 + 0.7 * passed)
		canvas.draw_line(start, start + way * 16.0 * fades, Color(1, 0.88, 0.5, fades), 5.0, true)
	var up := flash.place - Vector2(0, 14.0 * passed)
	Icons.draw(canvas, flash.thing, up, ICON * (1.0 + 0.5 * passed), Color(1, 1, 1, fades))
