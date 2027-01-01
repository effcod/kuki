class_name Character
extends RefCounted
## Postava ve světě: kde je, co vnímá a co chce. O svém vzhledu nic neví.

## Kolik znaků nejvýš má jméno od hráče.
const LONGEST_NAME := 12
const STICK := &"stick"

var data: CharacterData
## Jméno, které kuřátku dal hráč. Prázdné znamená, že má svoje původní.
var nickname: String = ""
var position: Vector2
var facing: Vector2 = Vector2.DOWN
var walking: bool = false
var energy := Energy.new()
var hunger := Hunger.new()
var leap := Leap.new()
var hearts := Hearts.new()
## Jak těžká hra je. Platí jen pro kuřátko hráče, nastavuje Game. Ptá se na to všechno v core/.
var rules := DifficultyData.new()
## Jak rychle postavě běží čas. Lektvar nebo únava ho změní jen jí, ne celému světu.
var tempo: float = 1.0
## Jak rychle teď po zemi doběhne podle únavy a stmívání. Nastavuje ChickWalk, jen kuřátku hráče.
var top_speed: float = 0.0
## Jakou částí té rychlosti právě jde. Míň než 1.0 znamená, že se plíží. Určuje mapa.
var pace: float = 1.0
## Co nese a co si dlouhodobě přeje. Přání je vidět, když zrovna nedělá nic jiného.
var carrying: StringName = &"":
	set(value):
		if value == STICK and carrying != STICK:
			_before_stick = things.duplicate()
		carrying = value
var wish: StringName = &""
## Co je na konci stop rady, dokud vedou. O jídlo si postava zatím neříká. Nastavuje Advice.
var led_to: StringName = &""
## Věci, které má u sebe napořád nebo dokud je nespotřebuje, třeba srp.
var things: Array[StringName] = []
## Kterou z nich má kuřátko v křídle. Je to jen pro radost, nic na tom nezávisí ani se to neukládá.
var in_wing: StringName = &""
## Co už se v příběhu stalo a platí na všech mapách, třeba mouse_free. Ukládá se.
var deeds: Array[StringName] = []
var senses: Senses
var brain: Brain
## Co mělo u sebe, když vzalo dřívko.
var _before_stick: Array[StringName] = []


func _init(character_data: CharacterData, at: Vector2) -> void:
	data = character_data
	position = at
	senses = Senses.new(data.hearing)
	brain = Brain.new(data.reactions)


## Zareaguje na událost. Ve vzduchu se za ní neotáčí, aby nezměnila směr skoku nebo letu.
func perceive(event: WorldEvent) -> void:
	if senses.perceives(event, position) and brain.notice(event) and not leap.is_airborne():
		look_at(event.target)


func look_at(target: Vector2) -> void:
	if target.distance_to(position) > 0.05:
		facing = position.direction_to(target)


## Jméno, jak ho hráč napsal, bez mezer na krajích a nejvýš tak dlouhé, jak smí být.
static func tidy_name(text: String) -> String:
	var plain := text.strip_escapes().replace("\u00a0", " ")
	return plain.strip_edges().left(LONGEST_NAME).strip_edges()


## Všechno, co má u sebe, v pořadí, jak to dostala. Dřívko v zobáčku k tomu patří, voda ne.
func belongings() -> Array[StringName]:
	var those := things.duplicate()
	if carrying == STICK:
		var at := 0
		while at < those.size() and _before_stick.has(those[at]):
			at += 1
		those.insert(at, STICK)
	return those


## Vezme věc do křídla. Kdo ji tam už má, schová ji.
func hold(thing: StringName) -> void:
	in_wing = &"" if in_wing == thing else thing


func remember(deed: StringName) -> void:
	if not deeds.has(deed):
		deeds.append(deed)


## Jde potichu po špičkách.
func is_sneaking() -> bool:
	return pace < 1.0


## Dělá něco, co hráč ovládá klepnutím kamkoli.
func is_tapped() -> bool:
	return brain.current != null and brain.current.is_tapped


## Pláče: v úvodu, protože je samo, a potom pokaždé, když přijde o srdíčko.
func is_crying() -> bool:
	return brain.current != null and brain.current.kind == &"cry"


## Ukazuje hráči, kam dál, viz Advice.
func is_showing() -> bool:
	return brain.current != null and brain.current.kind == Advice.POSE


## Co má tělo právě předvádět. Koho něco odhodilo, ten pláče už ve vzduchu.
func action() -> StringName:
	if leap.is_airborne() and not (is_crying() and brain.is_holding()):
		return &"fly" if leap.flying else &"jump"
	if brain.current != null and (brain.is_holding() or not walking):
		return brain.current.kind
	if walking:
		return &"sneak" if is_sneaking() else &"walk"
	return &"idle"


## Hlad přebije ostatní ikony, jen spící ani plačící postava o jídlo neprosí. Kdo ukazuje, kam dál,
## taky ne, vypadalo by to, že je tam jídlo. Vyčerpanému ukazuje k jídlu sama rada, viz Advice.
## Při činnosti, kterou hráč ovládá klepnutím, ikona není žádná, aby ho nic nerušilo.
func icon() -> StringName:
	var is_sleeping := brain.current != null and brain.current.kind == &"sleep"
	if is_tapped():
		return &""
	if hunger.is_calling() and not (is_sleeping or is_crying() or is_showing()):
		return hunger.icon() if led_to.is_empty() else led_to
	if brain.current != null and not brain.current.icon.is_empty():
		return brain.current.icon
	return wish
