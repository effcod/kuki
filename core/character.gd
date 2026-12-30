class_name Character
extends RefCounted
## Postava ve světě: kde je, co vnímá a co chce. O svém vzhledu nic neví.

## Kolik znaků nejvýš má jméno od hráče.
const LONGEST_NAME := 12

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
## Jak rychle teď po zemi doběhne podle únavy a stmívání. Nastavuje Game.
var top_speed: float = 0.0
## Jakou částí té rychlosti právě jde. Míň než 1.0 znamená, že se plíží. Určuje mapa.
var pace: float = 1.0
## Co nese a co si dlouhodobě přeje. Přání je vidět, když zrovna nedělá nic jiného.
var carrying: StringName = &""
var wish: StringName = &""
## Věci, které má u sebe napořád nebo dokud je nespotřebuje, třeba srp.
var things: Array[StringName] = []
## Co už se v příběhu stalo a platí na všech mapách, třeba mouse_free. Ukládá se.
var deeds: Array[StringName] = []
var senses: Senses
var brain: Brain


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


## Co má tělo právě předvádět. Koho něco odhodilo, ten pláče už ve vzduchu.
func action() -> StringName:
	if leap.is_airborne() and not (is_crying() and brain.is_holding()):
		return &"fly" if leap.flying else &"jump"
	if brain.current != null and (brain.is_holding() or not walking):
		return brain.current.kind
	if walking:
		return &"sneak" if is_sneaking() else &"walk"
	return &"idle"


## Hlad přebije ostatní ikony, jen spící ani plačící postava o jídlo neprosí. Při činnosti, kterou
## hráč ovládá klepnutím, ikona není žádná, aby ho nic nerušilo.
func icon() -> StringName:
	var is_sleeping := brain.current != null and brain.current.kind == &"sleep"
	if is_tapped():
		return &""
	if hunger.is_calling() and not (is_sleeping or is_crying()):
		return hunger.icon()
	if brain.current != null and not brain.current.icon.is_empty():
		return brain.current.icon
	return wish
