class_name Hud
extends Control
## Ukazatel energie, denní doba a zatmění při spánku. Hodnoty jen zobrazuje.

const BAR := Rect2(84, 28, 250, 30)
const DAY_BAR_WIDTH := 230.0
const DAWN := Color("ffd9a0")
const DAY := Color("9bdcf7")
const SUNSET := Color("f7a067")
const NIGHT := Color("47529a")
const HEART_PLACE := Vector2(376, 43)
const HEART_STEP := 46.0
const HEART_SIZE := 21.0
## Když energie přibude, její ikona na chvíli povyroste a ukazatel zesvětlá.
const JOY_SECONDS := 0.7
const JOY_GROWS := 0.35
## Kolik energie musí naráz ubýt, aby to ukazatel zvýraznil. Nejméně tolik stojí strčení do kamene,
## víc než druhé číslo ubere jen noc. Ztracený kousek chvíli svítí a pak se rozplyne.
const LOST := Vector2(0.035, 0.15)
const LOST_SECONDS := 0.9
const LOST_COLOR := Color("fff3dc")
const GIFT_SIZE := 74.0
const GIFT_FLIES_FROM := 0.5
## Kdy po příletu dotluče.
const GIFT_ENDS := 1.45
const GIFT_TRAIL := 5
const RAINBOW_WIDTH := 6.0
const RAINBOW_SPEED := 0.15
const BADGE_RADIUS := 36.0
## Mámino pírko z řady zmizí s malým zábleskem, ať si toho hráč všimne.
const GIVEN := &"feather"
const FLASH_SECONDS := 0.9
const FLASH_RAYS := 8
## Kam až dolů sahá horní řada ukazatelů.
const BADGE_BOTTOM := 81.0
## Barva zatmění při přechodu jinam, úvodní obrazovka se zatmívá do stejné.
const TRAVEL_SHADE := Color(0.05, 0.12, 0.05)
## Věci, které mají vlastní tlačítko, viz Controls. V řadě věcí by byly podruhé.
const WITH_BUTTON: Array[StringName] = [&"whistle"]

var energy: float = 1.0
## Energie dnes neubývá, kolem ukazatele proto běží duha.
var is_rainbow: bool = false
var day_time: float = 0.0
var dusk_at: float = 0.7
var sleep_shade: float = 0.0
var travel_shade: float = 0.0
## Zatmění schová i ukazatele. Jinak zůstanou vidět nad ním.
var is_shade_over: bool = false
## V úvodu ukazatele nejsou, nic by ještě neříkaly.
var is_story: bool = false
## Ikony věcí, které má kuřátko u sebe.
var things: Array[StringName] = []
## Srdíčka vedle energie. Dokud nic neznamenají, nejsou vidět.
var shows_hearts: bool = false
var hearts: int = 0
## Ikona plného srdíčka, každé kuřátko má svou.
var heart: StringName = &"heart"
var most_hearts: int = 0

## Srdíčko navíc: odkud na obrazovce letí a kolik cesty má za sebou. 1.0 je přílet, 0.0 neletí.
var gift_from: Vector2
var gift: float = 0.0
## Srdíčko, které ze stejného místa letí k druhému kuřátku: kam, jaké a kolik cesty má za sebou.
var friend_gift_to: Vector2
var friend_heart: StringName = &"heart"
var friend_gift: float = 0.0

var _shown_energy: float = 1.0
var _last_energy: float = 1.0
var _joy_left: float = 0.0
## Kam sahal ukazatel, než energie naráz ubyla, a jak dlouho je to ještě vidět.
var _lost_from: float = 0.0
var _lost_left: float = 0.0
var _time: float = 0.0
## Kolikáté v řadě pírko je, -1 není. Kde zmizelo a jak dlouho se tam ještě bude blýskat.
var _given_at: int = -1
var _flash_place: Vector2
var _flash_left: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_shown_energy = move_toward(_shown_energy, energy, delta * 0.6)
	_joy_left = JOY_SECONDS if energy > _last_energy + 0.001 else maxf(0.0, _joy_left - delta)
	_lost_left = maxf(0.0, _lost_left - delta)
	var lost := _last_energy - energy
	# Hned po načtení hry se ukazatel teprve chytá.
	if _time > 1.0 and lost >= LOST.x and lost <= LOST.y:
		_lost_from = _last_energy
		_lost_left = LOST_SECONDS
	_last_energy = energy
	_watch_given(delta)
	queue_redraw()


func _draw() -> void:
	if sleep_shade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.06, 0.16, sleep_shade * 0.92))
		Icons.draw(self, &"sleep", size / 2.0, 90.0 * sleep_shade)
	if not is_shade_over:
		_draw_travel_shade()
	if is_story:
		return
	_draw_energy()
	_draw_day()
	if shows_hearts:
		for i in most_hearts:
			var icon := heart if i < hearts else &"heart_empty"
			Icons.draw(self, icon, heart_place(i), HEART_SIZE)
	var row := row_things()
	for i in row.size():
		_badge(row[i], thing_place(i))
	_draw_flash()
	_draw_gift()
	_draw_friend_gift()
	if is_shade_over:
		_draw_travel_shade()


## Ve tmě se nic neblýská, tam se vrací celý level na začátek.
func _watch_given(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	var at := row_things().find(GIVEN)
	if at < 0 and _given_at >= 0 and travel_shade <= 0.0:
		_flash_place = thing_place(_given_at)
		_flash_left = FLASH_SECONDS
	_given_at = at


## Pírko se zvedne a rozplyne, kolem se rozběhnou paprsky.
func _draw_flash() -> void:
	if _flash_left <= 0.0:
		return
	var passed := 1.0 - _flash_left / FLASH_SECONDS
	var fades := 1.0 - smoothstep(0.2, 1.0, passed)
	draw_circle(_flash_place, BADGE_RADIUS * (0.6 + 0.7 * passed), Color(1, 0.96, 0.8, 0.7 * fades))
	for i in FLASH_RAYS:
		var way := Vector2.from_angle(TAU * i / FLASH_RAYS)
		var from := _flash_place + way * BADGE_RADIUS * (0.8 + 0.7 * passed)
		draw_line(from, from + way * 16.0 * fades, Color(1, 0.88, 0.5, fades), 5.0, true)
	var up := _flash_place - Vector2(0, 14.0 * passed)
	Icons.draw(self, GIVEN, up, 20.0 * (1.0 + 0.5 * passed), Color(1, 1, 1, fades))


func _draw_travel_shade() -> void:
	if travel_shade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(TRAVEL_SHADE, travel_shade))


## Srdíčko navíc vyroste nad rodinou, chvilku se vznáší a obloukem doletí na poslední místo v řadě.
func _draw_gift() -> void:
	if gift <= 0.0 or gift >= GIFT_ENDS:
		return
	if gift >= 1.0:
		var size_now := HEART_SIZE * (1.0 + 0.8 * _beat(gift))
		Icons.draw(self, heart, heart_place(most_hearts - 1), size_now)
		return
	_draw_flight(heart, heart_place(most_hearts - 1), gift)


## Srdíčko druhého kuřátka u něj jednou zatluče a rozplyne se.
func _draw_friend_gift() -> void:
	if friend_gift <= 0.0 or friend_gift >= GIFT_ENDS:
		return
	if friend_gift >= 1.0:
		var fading := Color(1, 1, 1, 1.0 - smoothstep(1.2, GIFT_ENDS, friend_gift))
		var size_now := HEART_SIZE * (1.0 + 1.2 * _beat(friend_gift))
		Icons.draw(self, friend_heart, friend_gift_to, size_now, fading)
		return
	_draw_flight(friend_heart, friend_gift_to, friend_gift)


## Jak moc je srdíčko po příletu zrovna větší.
static func _beat(share: float) -> float:
	return sin((share - 1.0) / (GIFT_ENDS - 1.0) * PI)


func _draw_flight(icon: StringName, to: Vector2, share: float) -> void:
	for i in range(GIFT_TRAIL, 0, -1):
		var before := share - 0.025 * i
		if before > GIFT_FLIES_FROM:
			var tint := Color(1, 1, 1, 0.4 * (1.0 - float(i) / (GIFT_TRAIL + 1)))
			Icons.draw(self, icon, _flight_place(before, to), _gift_size(before) * 0.7, tint)
	Icons.draw(self, icon, _flight_place(share, to), _gift_size(share))


func _gift_place(share: float) -> Vector2:
	return _flight_place(share, heart_place(most_hearts - 1))


func _flight_place(share: float, to: Vector2) -> Vector2:
	var way := smoothstep(GIFT_FLIES_FROM, 1.0, share)
	var rise := Vector2(0, -50.0 * smoothstep(0.0, GIFT_FLIES_FROM, share))
	return (gift_from + rise).lerp(to, way) + Vector2(0, -90.0 * sin(way * PI))


func _gift_size(share: float) -> float:
	var grown := smoothstep(0.0, 0.25, share) * (1.0 + 0.12 * sin(share * 24.0))
	return lerpf(GIFT_SIZE * grown, HEART_SIZE, smoothstep(GIFT_FLIES_FROM, 1.0, share))


func heart_place(index: int) -> Vector2:
	return HEART_PLACE + Vector2(HEART_STEP * index, 0)


## Kde na obrazovce ukazatele jsou. Bubliny a jmenovky postav se jim vyhnou.
func taken() -> Array[Rect2]:
	if is_story:
		return []
	var right := heart_place(most_hearts - 1).x + HEART_SIZE if shows_hearts else BAR.end.x
	var areas: Array[Rect2] = [Rect2(0, 0, right, BADGE_BOTTOM)]
	var day := size.x - DAY_BAR_WIDTH - 60.0 - BADGE_RADIUS
	areas.append(Rect2(day, 0, size.x - day, BADGE_BOTTOM))
	var count := row_things().size()
	if count > 0:
		var end := thing_place(count - 1) + Vector2.ONE * BADGE_RADIUS
		areas.append(Rect2(Vector2.ZERO, end))
	return areas


func thing_place(index: int) -> Vector2:
	return Vector2(56 + 84 * index, 122)


func row_things() -> Array[StringName]:
	return things.filter(func(thing: StringName) -> bool: return not WITH_BUTTON.has(thing))


func _draw_energy() -> void:
	if is_rainbow:
		_rainbow(BAR.grow(7.0 + RAINBOW_WIDTH))
	_frame(BAR, Color("5b3a20"))
	if _lost_left > 0.0:
		var fades := smoothstep(0.0, LOST_SECONDS / 2.0, _lost_left)
		var before := Rect2(BAR.position, Vector2(BAR.size.x * _lost_from, BAR.size.y))
		_box(before, Color(LOST_COLOR, fades))
	var width := maxf(BAR.size.y, BAR.size.x * _shown_energy)
	if _shown_energy > 0.02:
		var color := Color("e2553c").lerp(Color("f2b632"), smoothstep(0.1, 0.4, _shown_energy))
		color = color.lerp(Color("8cc63f"), smoothstep(0.4, 0.75, _shown_energy))
		var fill := Rect2(BAR.position, Vector2(width, BAR.size.y))
		_box(fill, color)
		_box(fill.grow_individual(-9, -5, -9, -17), Color(1, 1, 1, 0.35))
		if joy() > 0.0:
			_box(fill, Color(1, 1, 1, 0.6 * joy()))
	_badge(&"energy", Vector2(56, 43), 1.0 + JOY_GROWS * joy())


## Duhový podklad, zpod kterého je vidět jen okraj kolem ukazatele. Barvy po něm pomalu běží.
func _rainbow(area: Rect2) -> void:
	var radius := area.size.y / 2.0
	var steps := 32
	for i in steps:
		var ends: Array[float] = [float(i) / steps, float(i + 1) / steps]
		var corners := PackedVector2Array()
		var colors := PackedColorArray()
		for x: float in [ends[0], ends[1]]:
			var side := minf(x, 1.0 - x) * area.size.x
			var half := sqrt(maxf(0.0, radius ** 2 - maxf(0.0, radius - side) ** 2))
			var middle := Vector2(area.position.x + area.size.x * x, area.get_center().y)
			var first := -half if corners.is_empty() else half
			for up: float in [first, -first]:
				corners.append(middle + Vector2(0, up))
				colors.append(Color.from_hsv(fposmod(x - _time * RAINBOW_SPEED, 1.0), 0.75, 1.0))
		draw_polygon(corners, colors)


## Jak moc je zrovna vidět, že energie přibyla, od 0.0 do 1.0.
func joy() -> float:
	return sin(PI * _joy_left / JOY_SECONDS)


## Obloha od rána do noci, po které putuje slunce a večer měsíc.
func _draw_day() -> void:
	var sky := Rect2(size.x - DAY_BAR_WIDTH - 60.0, 32, DAY_BAR_WIDTH, 22)
	_frame(sky, NIGHT)
	var stops := PackedFloat32Array([0.0, 0.12, dusk_at - 0.12, dusk_at, dusk_at + 0.12, 1.0])
	var colors: Array[Color] = [DAWN, DAY, DAY, SUNSET, NIGHT, NIGHT]
	var inner := sky.grow_individual(-9, 0, -9, 0)
	for i in stops.size() - 1:
		var left := inner.position.x + inner.size.x * stops[i]
		var right := inner.position.x + inner.size.x * stops[i + 1]
		var corners := PackedVector2Array(
			[
				Vector2(left, sky.position.y),
				Vector2(right, sky.position.y),
				Vector2(right, sky.end.y),
				Vector2(left, sky.end.y)
			]
		)
		var shades := PackedColorArray([colors[i], colors[i + 1], colors[i + 1], colors[i]])
		draw_polygon(corners, shades)
	var at := Vector2(inner.position.x + inner.size.x * day_time, sky.get_center().y)
	_badge(&"sleep" if day_time >= dusk_at else &"sun", at)


func _badge(icon: StringName, at: Vector2, scale_by: float = 1.0) -> void:
	Icons.draw(self, &"button", at + Vector2(0, 2), BADGE_RADIUS * scale_by)
	Icons.draw(self, icon, at, 20.0 * scale_by)


## Dřevěný rámeček kolem ukazatele.
func _frame(area: Rect2, inside: Color) -> void:
	_box(area.grow(7.0), Color("4a2a14"))
	_box(area.grow(5.0), Color("c08a52"))
	_box(area, inside)


func _box(area: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(area.size.y / 2.0))
	draw_style_box(style, area)
