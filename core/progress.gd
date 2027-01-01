class_name Progress
extends RefCounted
## Ukládání a načítání: přenáší postup mezi hrou, která běží, a uloženou hrou. Kdy se ukládá,
## rozhoduje Game. Co v uložené hře je, popisuje SaveData, na disk ji píše SaveFile.

## Skutek kuřátka, které se vylíhlo a hráč s ním ještě nevykročil. Hry ze starších verzí ho nemají,
## tam už hráč chodit umí.
const NOT_WALKED := &"not_walked"

## Naposledy uložená hra. Mapy si z ní berou svůj postup, až když se otevřou.
var data: SaveData
## Hra začíná od začátku, žádná uložená není.
var is_new: bool
var _file: SaveFile
var _chick: Character
var _clock: DayClock
var _night: Night


## Náročnost platí pro novou hru, uložená pokračuje se svou.
func _init(
	file: SaveFile, chick: Character, clock: DayClock, night: Night, difficulty: StringName
) -> void:
	_file = file
	_chick = chick
	_clock = clock
	_night = night
	var found := file.read()
	is_new = found == null
	data = found if found else SaveData.new()
	data.difficulty = difficulty if is_new else (chick.data as ChickData).difficulty_in(data)


## Vrátí do hry, co neleží na mapách. Ty si svůj postup čtou samy v Level.read().
func restore() -> void:
	_clock.day = data.day
	_chick.energy.value = data.energy
	_night.has_eaten = data.has_eaten
	_night.nights_outside = data.nights_outside
	_chick.energy.is_rainbow = data.is_rainbow
	_chick.things = data.things.duplicate()
	_chick.deeds = data.deeds.duplicate()
	if _chick.deeds.has(BearLevel.MOTHER):
		# Hra uložená dřív, než ho kuřátko mámě začalo dávat, ho ještě má.
		Reunion.give_feather(_chick)
	_chick.hearts.most = data.most_hearts
	_chick.hearts.value = data.hearts
	_chick.nickname = data.chick_name
	_chick.leap.jump_skill = data.jump_skill
	_chick.leap.flight_skill = data.flight_skill
	_chick.leap.feathers = WhiteFeather.count(data.deeds)


## Uloží celou hru: levels jsou všechny navštívené mapy a level ta, na které kuřátko je.
func save(levels: Dictionary[StringName, Level], level: Level) -> void:
	data.day = _clock.day
	data.energy = _chick.energy.value
	data.has_eaten = _night.has_eaten
	data.nights_outside = _night.nights_outside
	data.is_rainbow = _chick.energy.is_rainbow
	data.map = levels.find_key(level)
	data.things = _chick.things.duplicate()
	data.deeds = _chick.deeds.duplicate()
	data.hearts = _chick.hearts.value
	data.most_hearts = _chick.hearts.most
	data.chick_name = _chick.nickname
	data.jump_skill = _chick.leap.jump_skill
	data.flight_skill = _chick.leap.flight_skill
	for visited: Level in levels.values():
		visited.write(data)
	_write()


## Že hráč píšťalku už zkusil, se připíše k naposledy uložené hře, jinak by po načtení tlačítko zase
## pulzovalo. Nic dalšího se neuloží, to jde jen doma a s milníkem (H23).
func save_first_whistle() -> void:
	if not data.deeds.has(FreeWolf.CALLED):
		data.deeds.append(FreeWolf.CALLED)
		_write()


## Ani první krok nečeká na další uložení, nápověda k chůzi by se jinak po načtení ukázala znovu.
func save_first_step() -> void:
	_chick.deeds.erase(NOT_WALKED)
	data.deeds.erase(NOT_WALKED)
	_write()


func _write() -> void:
	if not _file.write(data):
		push_error("Hru se nepodařilo uložit.")
