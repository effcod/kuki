class_name SaveData
extends RefCounted
## Obsah uložené hry. Když by se hra ze starší verze načetla špatně, zvyš VERSION: SaveFile ji smaže
## a začne nová. Platí to, dokud je hra ve verzi 0.x (H781).

const VERSION := 14
## Strop pro počty, které samy žádný cíl nemají.
const MOST := 100000
const MOST_SEED := 0xffffffff

var day: int = 1
var quest_solved: bool = false
## Kolik zobáčků vody je v korýtku, jestli už veverka dostala první vodu, kdy se korýtko naplnilo
## a který den bude mít zase žízeň. Nula místo dne znamená, že plné není.
var water_cups: int = 0
var water_done: bool = false
var poured_on: int = 0
var thirsty_on: int = 0
var jump_skill: float = 0.0
var flight_skill: float = 0.0
var energy: float = 1.0
## Jestli kuřátko ten den už jedlo, kolikátou noc po sobě spalo venku a jestli na něj do rána
## působí duhová žížalka.
var has_eaten: bool = false
var nights_outside: int = 0
var is_rainbow: bool = false
var stone_tries: int = 0
var stone_rolled: bool = false
## Dřívko: jestli ho kuřátko drží, jestli ho dalo veverce a kde leží (INF = pod kamenem).
var has_stick: bool = false
var stick_given: bool = false
var stick: Vector2 = Vector2.INF
var stump_open: bool = false
var sickle_taken: bool = false
## Kolikrát už kuřátko seklo do vysoké trávy na konci louky.
var meadow_cuts: int = 0
## Mapa, na které kuřátko usnulo, a co má u sebe.
var map: StringName = Levels.FIRST
var things: Array[StringName] = []
## Level 2: kolikrát kuřátko seklo do pavučiny, hnízdo, klíč a pavouk zase doma. Že je myška volná,
## ví skutek WebLevel.MOUSE_FREE.
var web_cuts: int = 0
var nest_shown: bool = false
var key_given: bool = false
var spider_home: bool = false
## Kolik slok žabí písničky kuřátko přeskákalo po leknínech.
var frog_verses: int = 0
## Co už se v příběhu stalo, viz Character.deeds, a srdíčka.
var deeds: Array[StringName] = []
var hearts: int = Hearts.START
var most_hearts: int = Hearts.START
## Jméno od hráče, prázdné znamená původní.
var chick_name: String = ""
var difficulty: StringName = DifficultyData.EASY
## Podle čeho v levelech 2 až 4 leží kameny. Každá nová hra dostane jiné, viz WormRocks.copy_of().
var rocks_seed: int = 0


func to_dictionary() -> Dictionary:
	var lies_at: Array = [stick.x, stick.y] if stick.is_finite() else [null, null]
	return {
		"version": VERSION,
		"day": day,
		"quest_solved": quest_solved,
		"water_cups": water_cups,
		"water_done": water_done,
		"poured_on": poured_on,
		"thirsty_on": thirsty_on,
		"jump_skill": jump_skill,
		"flight_skill": flight_skill,
		"energy": energy,
		"has_eaten": has_eaten,
		"nights_outside": nights_outside,
		"is_rainbow": is_rainbow,
		"stone_tries": stone_tries,
		"stone_rolled": stone_rolled,
		"has_stick": has_stick,
		"stick_given": stick_given,
		"stick_x": lies_at[0],
		"stick_y": lies_at[1],
		"stump_open": stump_open,
		"sickle_taken": sickle_taken,
		"meadow_cuts": meadow_cuts,
		"map": map,
		"things": things,
		"web_cuts": web_cuts,
		"nest_shown": nest_shown,
		"key_given": key_given,
		"spider_home": spider_home,
		"frog_verses": frog_verses,
		"deeds": deeds,
		"hearts": hearts,
		"most_hearts": most_hearts,
		"chick_name": chick_name,
		"difficulty": difficulty,
		"rocks_seed": rocks_seed,
	}


## Je to hra ze starší verze? Číslo, které žádná verze neměla, je poškozená hra.
static func is_outdated(source: Dictionary) -> bool:
	var version: Variant = source.get("version")
	return (version is float or version is int) and version >= 1 and version < VERSION


## Vrátí null, když je obsah poškozený nebo z jiné verze.
static func from_dictionary(source: Dictionary) -> SaveData:
	var version: Variant = source.get("version")
	var saved_day: Variant = source.get("day")
	var solved: Variant = source.get("quest_solved")
	if not (version is float or version is int) or not (saved_day is float or saved_day is int):
		return null
	if version != VERSION or not solved is bool:
		return null
	var data := SaveData.new()
	data.day = maxi(1, _count(source, "day", MOST))
	data.quest_solved = solved
	data.jump_skill = clampf(_number(source, "jump_skill", 0.0), 0.0, 1.0)
	data.flight_skill = clampf(_number(source, "flight_skill", 0.0), 0.0, 1.0)
	data.energy = clampf(_number(source, "energy", Energy.FULL), 0.0, Energy.FULL)
	data.has_eaten = _flag(source, "has_eaten", false)
	data.nights_outside = _count(source, "nights_outside", MOST)
	data.is_rainbow = _flag(source, "is_rainbow", false)
	data.deeds = _names(source, "deeds")
	data._read_counts(source)
	data.has_stick = _flag(source, "has_stick", false)
	data.stick_given = _flag(source, "stick_given", false)
	data.stick = Vector2(_number(source, "stick_x", INF), _number(source, "stick_y", INF))
	data.stump_open = _flag(source, "stump_open", false)
	data.sickle_taken = _flag(source, "sickle_taken", false)
	data.meadow_cuts = _count(source, "meadow_cuts", Level.CUTS_NEEDED)
	var saved_map: Variant = source.get("map")
	if saved_map is String and Levels.exists(str(saved_map)):
		data.map = StringName(str(saved_map))
	data.things = _names(source, "things")
	data.nest_shown = _flag(source, "nest_shown", false)
	data.key_given = _flag(source, "key_given", false)
	data.spider_home = _flag(source, "spider_home", false)
	data.frog_verses = _count(source, "frog_verses", MOST)
	data.most_hearts = clampi(
		int(_number(source, "most_hearts", Hearts.START)), Hearts.START, Hearts.MOST
	)
	data.hearts = clampi(int(_number(source, "hearts", data.most_hearts)), 1, data.most_hearts)
	var saved_name: Variant = source.get("chick_name")
	if saved_name is String:
		data.chick_name = Character.tidy_name(str(saved_name))
	var saved_difficulty := StringName(str(source.get("difficulty")))
	if DifficultyData.ALL.has(saved_difficulty):
		data.difficulty = saved_difficulty
	data.rocks_seed = _count(source, "rocks_seed", MOST_SEED)
	return data


## Co je hotové, zůstane hotové, i když se v ladění změnil počet. Nedodělanému vždycky aspoň jednou
## chybí, jinak by se dodělalo samo při načtení a to, co po něm v příběhu následuje, by se nestalo.
func _read_counts(source: Dictionary) -> void:
	water_done = _flag(source, "water_done", false)
	if water_done:
		poured_on = _count(source, "poured_on", day)
		thirsty_on = _count(source, "thirsty_on", day + Tuning.THIRSTY_AFTER_DAYS.y)
	water_cups = _so_far(_count(source, "water_cups", MOST), WaterQuest.NEEDED, thirsty_on > 0)
	stone_rolled = _flag(source, "stone_rolled", false)
	stone_tries = _so_far(_count(source, "stone_tries", MOST), StoneQuest.NEEDED, stone_rolled)
	var is_mouse_free := deeds.has(WebLevel.MOUSE_FREE)
	web_cuts = _so_far(_count(source, "web_cuts", MOST), WebLevel.WEB_CUTS, is_mouse_free)


static func _so_far(count: int, needed: int, is_done: bool) -> int:
	return needed if is_done else mini(count, needed - 1)


## Neznámá jména projdou: seznam známých by někdo zapomněl doplnit a hráč by přišel o postup.
static func _names(source: Dictionary, key: String) -> Array[StringName]:
	var names: Array[StringName] = []
	var value: Variant = source.get(key)
	if value is Array:
		for name: Variant in value:
			var is_text := name is String or name is StringName
			if is_text and not names.has(StringName(str(name))):
				names.append(StringName(str(name)))
	return names


## Meze platí ještě pro desetinné číslo, obrovské by se na celé převést nedalo.
static func _count(source: Dictionary, key: String, most: int) -> int:
	return int(clampf(_number(source, key, 0.0), 0.0, most))


static func _number(source: Dictionary, key: String, fallback: float) -> float:
	var value: Variant = source.get(key)
	return float(str(value)) if value is float or value is int else fallback


static func _flag(source: Dictionary, key: String, fallback: bool) -> bool:
	var value: Variant = source.get(key)
	return value if value is bool else fallback
