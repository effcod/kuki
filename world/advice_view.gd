class_name AdviceView
extends Node3D
## Cesta k dalšímu kroku příběhu, když kuřátko radí, viz Advice: na zemi před ním září stopy a celou
## cestu proletí světluška, na louce veverčin oříšek. Je to jen obraz, nikomu nepřekáží.

const GOLD := Color("ffc83d")
## Kolik stop je nejvýš vidět najednou, víc by jich vypadalo jako návod.
const MOST := 3
## Šířka obrázku i se září, samotná stopa má asi tři čtvrtiny.
const WIDTH := 1.3
const STRIDE := 1.05
## O kolik je levá a pravá stopa vedle cesty.
const ASIDE := 0.17
## Stopy se rozzáří jedna po druhé směrem od kuřátka, pohasnou a znovu.
const STEP_SECONDS := 0.3
const PULSE_SECONDS := 1.5
## Pohaslá stopa je menší a tmavší, průhledná skoro není: na písku a za šera by se ztratila.
const DIMMED := Color(1.0, 0.92, 0.72, 0.95)
const SMALLER := 0.88
const LIGHTS_UP := 0.25
## Přes vodu se jde po leknínech, stopa se na ně musí vejít.
const ON_PAD := 0.5
## Kdo po stopách jde, tomu ta, ke které takhle blízko došel, zhasne a rozsvítí se další vpředu.
const REACHED := 0.8
## Kam až zakrývá zem kuřátko, které stojí před ní, a jeho bublina: do stran a dozadu.
const HIDES := Vector2(0.7, 3.8)
## Vedle kuřátka je tolik místa, aby stopu nezakryla ani bublina.
const BESIDE := 1.0
const SPEED := 6.5
## Kde začínají, aby je kuřátko nezakrylo, a kolik jich chybí k cíli.
const FROM_CHICK := 1.1
const TO_GOAL := 0.35
## Na kratší cestě k cíli za kuřátkem by byly všechny za jeho tělem. Obejdou ho a kreslí se přes
## všechno.
const SHORT := FROM_CHICK + 3.0 * STRIDE + TO_GOAL
const LASTS := Advice.LASTS
const RING := 0.95
const ACORN_WIDTH := 0.42
const HOLLOW := 1.9
const FLIES := 0.9
const HOP := 1.1
const HOP_HEIGHT := 0.45
## Jak vysoko nad zemí je střed ležícího oříšku.
const LIES := 0.2

## Kde je teď kuřátko. Kdo po stopách jde, vidí vždycky ty další před sebou.
var walker: Vector2

var _way := PackedVector2Array()
var _length: float = 0.0
var _meadow: Meadow
var _since: float = INF
## Za jak dlouho se světluška nebo oříšek dostane na začátek cesty.
var _delay: float = 0.0
var _thrown_from: Vector3
var _shuns: ObstacleData
## Kam všude se šlape, od kuřátka k cíli: místo na mapě a k němu, jak tam stopa leží. V domečku se
## to liší, jeho podlaha je v rovině obrázku.
var _spots := PackedVector2Array()
var _places: Array[Transform3D] = []
## První z nich, která je vidět, a která to byla na začátku rady.
var _first: int = 0
var _lit_first: int = 0
var _prints: Array[Sprite3D] = []
## Kterou stopu každý obrázek kreslí a jak moc už je rozsvícená.
var _drawn: Array[int] = []
var _lit: Array[float] = []
var _glow := AdviceGlow.new()
var _ring := Node3D.new()
var _firefly: MeshInstance3D
var _acorn: Sprite3D


func _ready() -> void:
	for i in MOST:
		var step := Picture.stand(self, "scenery/footprint", Vector2.ZERO, WIDTH)
		step.centered = true
		step.offset = Vector2.ZERO
		step.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_prints.append(step)
	_drawn.resize(MOST)
	_lit.resize(MOST)
	add_child(_glow)
	add_child(_ring)
	Picture.ripple(_ring, 1.0, GOLD)
	_firefly = Picture.dot(self, 0.7, Color("fff0a0"), true)
	_acorn = Picture.stand(self, "scenery/acorn", Vector2.ZERO, ACORN_WIDTH)
	_acorn.centered = true
	_acorn.offset = Vector2.ZERO
	clear()


func clear() -> void:
	_since = INF
	_first = 0
	_drawn.fill(-1)
	for step in _prints:
		step.hide()
	_glow.hide()
	_ring.hide()
	_firefly.hide()
	_acorn.hide()


## Ukáže ve tmě všechno, co rada umí, v obou podobách. Karta si to při prvním kreslení připravuje a
## první rada by jinak hru na chvíli zasekla. Schová to clear().
func rehearse(at: Vector3) -> void:
	for i in _prints.size():
		_prints[i].transform = Transform3D(_lying(Vector2.UP), at + Vector3.UP * 0.05)
		_prints[i].modulate = Color.WHITE
		_lie_on_top(_prints[i], i == 0)
		_prints[i].show()
	_glow.light_up(_prints, 1.0)
	_ring.scale = Vector3.ONE
	for part: Node3D in [_ring, _firefly, _acorn]:
		part.position = at
		part.show()


## Ukáže cestu way. Kdo tlačítko ještě nemá, vidí aspoň jednu stopu, i když už je skoro u cíle.
## Když radí veverka, přiletí na cestu z místa thrown_from oříšek.
func lead(
	way: PackedVector2Array,
	meadow: Meadow,
	is_here: bool = false,
	thrown_from: Vector2 = Vector2.INF
) -> void:
	if way.size() < 2:
		return
	clear()
	_way = way
	walker = way[0]
	_meadow = meadow
	_length = 0.0
	for i in range(1, way.size()):
		_length += way[i - 1].distance_to(way[i])
	_lay(_length > 0.05 and not is_here)
	_skip_passed()
	_lit_first = _first
	for step in _prints:
		_lie_on_top(step, _length < SHORT)
	_since = 0.0
	_delay = FLIES if thrown_from.is_finite() else 0.0
	_thrown_from = Vector3(thrown_from.x, HOLLOW, thrown_from.y + 0.9)
	_ring.show()
	_ring.position = _meadow.stand_at(way[-1])
	_acorn.visible = _delay > 0.0
	_firefly.visible = not _acorn.visible


## Vedou teď po zemi stopy? Oříšek, který potom zůstane u cíle, se nepočítá.
func is_leading() -> bool:
	return _since < LASTS


## is_over říká, že hráč krok udělal, odešel jinam nebo je v nebezpečí. shuns je kruh, do kterého se
## teď vést nesmí, viz Level.
func refresh(delta: float, is_over: bool, shuns: ObstacleData = null) -> void:
	_shuns = shuns
	if is_over:
		if _since < INF:
			clear()
		return
	if not is_leading():
		# Leží už jen oříšek, není co počítat.
		return
	_since += delta
	_run(_ran())
	_shine(delta)
	_ring.visible = _is_calm_at(_ring.position)
	if not _acorn.visible:
		_firefly.visible = _is_calm_at(_firefly.position)
	var beat := 1.0 + 0.12 * sin(_since * 6.0)
	_ring.scale = Vector3.ONE * RING * beat * (1.0 - _fades())
	if not is_leading():
		for step in _prints:
			step.hide()
		_ring.hide()
		_firefly.hide()
		_acorn.position = _place(_length) + Vector3.UP * LIES


## dimmed je, o kolik je okolí tmavší než ve dne, viz AdviceGlow.
func glow(dimmed: float) -> void:
	_glow.light_up(_prints, dimmed if is_leading() else 0.0)


## Oříšek po cestě doskáče až k cíli a zůstane tam ležet. Světluška zmizí se stopami.
func _run(ran: float) -> void:
	var start := minf(FROM_CHICK, _length)
	var runner: Node3D = _firefly
	if _acorn.visible:
		runner = _acorn
	if _since < _delay:
		var share := _since / _delay
		var to := _place(start)
		runner.position = _thrown_from.lerp(to, share) + Vector3.UP * 8.0 * share * (1.0 - share)
	else:
		var along := minf(maxf(ran, start), _length)
		var hop := absf(sin(PI * (along - start) / HOP)) if along < _length else 0.0
		runner.position = _place(along) + Vector3.UP * (LIES + HOP_HEIGHT * hop)
	_acorn.rotation.z = -runner.position.x * 2.5


## Rozvrhne stopy po cestě, levou a pravou střídavě. Na vodu nešlápne.
func _lay(needs_one: bool) -> void:
	_spots.clear()
	_places.clear()
	var along := FROM_CHICK
	while along <= _length - TO_GOAL:
		if _is_firm(_point(along)):
			var heading := (_point(along + 0.3) - _point(along - 0.3)).normalized()
			_step_on(_point(along), heading)
		along += STRIDE
	if _places.is_empty() and needs_one:
		var straight := _way[0].direction_to(_way[-1])
		var ahead := _way[0] + straight * FROM_CHICK
		_step_on(ahead if _is_firm(ahead) else _way[-1], straight)


func _step_on(at: Vector2, heading: Vector2) -> void:
	var side := ASIDE if _spots.size() % 2 == 0 else -ASIDE
	var spot := at + heading.orthogonal() * side
	if _length < SHORT and _is_behind_chick(spot):
		spot.x = walker.x + (-BESIDE if _way[-1].x < walker.x else BESIDE)
		heading = (heading + spot.direction_to(_way[-1])).normalized()
	_spots.append(spot)
	_places.append(Transform3D(_lying(heading), _meadow.stand_at(spot) + Vector3.UP * 0.05))


## Suchá zem, nebo leknín. Přes vodu vede cesta ze středu jednoho do středu druhého.
func _is_firm(at: Vector2) -> bool:
	if _meadow.is_dry(at):
		return true
	for corner in _way:
		if at.distance_to(corner) <= ON_PAD:
			return true
	return false


## Svítí nejbližší tři stopy, ke kterým kuřátko ještě nedošlo a které nezakrývá.
func _shine(delta: float) -> void:
	_skip_passed()
	for number in range(_first, _first + MOST):
		# Každou třetí stopu kreslí tentýž obrázek, ostatní dvě tak při chůzi zůstanou na místě.
		var i := number % MOST
		var step := _prints[i]
		var walked := _since - _delay - (number - _lit_first) * STEP_SECONDS
		# Na vlnu se čeká jen na začátku, kdo už jde, by ji předběhl.
		var is_reached := walked >= 0.0 or number >= _lit_first + MOST
		step.visible = is_reached and number < _places.size()
		if not step.visible:
			continue
		if _drawn[i] != number:
			_drawn[i] = number
			_lit[i] = 0.0
		step.transform = _places[number]
		step.visible = _is_calm_at(step.position)
		_lit[i] = move_toward(_lit[i], 1.0, delta / LIGHTS_UP)
		var wave := 0.5 + 0.5 * cos(TAU * (walked - LIGHTS_UP) / PULSE_SECONDS)
		step.modulate = DIMMED.lerp(Color.WHITE, wave)
		step.modulate.a *= _lit[i] * (1.0 - _fades())
		step.scale = Vector3.ONE * lerpf(SMALLER, 1.0, wave)


func _skip_passed() -> void:
	while _first + MOST < _places.size() and _is_passed(_first):
		_first += 1


## I ta, kterou kuřátko minulo stranou: další už má blíž. Dítě přesně po stopách nejde.
func _is_passed(number: int) -> bool:
	var spot := _spots[number]
	var gap := spot.distance_to(walker)
	return gap < REACHED or gap > _spots[number + 1].distance_to(walker) or _is_behind_chick(spot)


func _is_behind_chick(spot: Vector2) -> bool:
	var gap := spot - walker
	return absf(gap.x) < HIDES.x and gap.y < 0.0 and gap.y > -HIDES.y


func _lie_on_top(step: Sprite3D, is_on_top: bool) -> void:
	step.no_depth_test = is_on_top
	step.render_priority = Material.RENDER_PRIORITY_MAX if is_on_top else 0


## Obrázek naplocho na zemi, špičkou tímhle směrem.
static func _lying(heading: Vector2) -> Basis:
	return Basis(Vector3.UP, atan2(-heading.x, -heading.y)) * Basis(Vector3.RIGHT, -PI / 2.0)


func _is_calm_at(at: Vector3) -> bool:
	return _shuns == null or Vector2(at.x, at.z).distance_to(_shuns.position) > _shuns.radius


## Jak daleko od kuřátka už je světluška nebo oříšek.
func _ran() -> float:
	return FROM_CHICK + (_since - _delay) * SPEED


## 0.0 = je vidět celé, 1.0 = už zmizelo.
func _fades() -> float:
	return smoothstep(LASTS - 0.6, LASTS, _since)


func _place(along: float) -> Vector3:
	return _meadow.stand_at(_point(along))


## Místo na cestě, tolik metrů od kuřátka.
func _point(along: float) -> Vector2:
	var left := maxf(0.0, along)
	for i in range(1, _way.size()):
		var part := _way[i - 1].distance_to(_way[i])
		if left <= part and part > 0.0:
			return _way[i - 1].lerp(_way[i], left / part)
		left -= part
	return _way[-1]
