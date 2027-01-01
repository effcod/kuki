class_name Offers
extends RefCounted
## Všechno, co hra na hlavním tlačítku nabízí a kde. Každý řádek v PLACES zkouší spec_042_test
## ve skutečné scéně. Podle seznamu se hlídá i každá nabídka, na kterou při hře narazí boti.

## Všechno, co se na tlačítku může objevit, a co potom kuřátko začne dělat (Intent.kind).
## Píšťalka a záběr činnost nezačínají, ty se poznají podle události a podle chycených klepnutí.
const ALL: Dictionary[StringName, StringName] = {
	&"sleep": &"sleep",
	&"dig": &"dig",
	&"cut": &"cut",
	&"push": &"push",
	&"drink": &"drink",
	&"pour": &"pour",
	&"stick": &"take",
	&"give": &"give",
	&"knock": &"knock",
	&"sickle": &"take",
	&"mailbox": &"take",
	&"rod": &"fish",
	&"bite": &"",
	&"fish": &"throw",
	&"key": &"open",
	&"whistle": &"",
	&"beetle": &"eat",
}
## Místa, na kterých se nabídka zkouší: mapa, místo pro _set_up() ve spec_042_suite a co se
## tam nabízí.
const PLACES: Array[Array] = [
	[&"meadow", &"nest", &"sleep"],
	[&"meadow", &"tuft", &"dig"],
	[&"meadow", &"food_log", &"dig"],
	[&"meadow", &"rock", &"push"],
	[&"meadow", &"rock_worm", &"dig"],
	[&"meadow", &"pond", &"drink"],
	[&"meadow", &"bowl", &"pour"],
	[&"meadow", &"stone", &"push"],
	[&"meadow", &"stick", &"stick"],
	[&"meadow", &"tree", &"give"],
	[&"meadow", &"stump", &"knock"],
	[&"meadow", &"open_stump", &"sickle"],
	[&"meadow", &"grass", &"cut"],
	[&"meadow", &"mailbox", &"mailbox"],
	[&"meadow", &"beetle", &"beetle"],
	[&"web_meadow", &"web", &"cut"],
	[&"web_meadow", &"leaves", &"dig"],
	[&"web_meadow", &"tuft", &"dig"],
	[&"web_meadow", &"food_log", &"dig"],
	[&"web_meadow", &"rock", &"push"],
	[&"web_meadow", &"bed", &"sleep"],
	[&"web_meadow", &"beetle", &"beetle"],
	[&"wolf_forest", &"bush", &"cut"],
	[&"wolf_forest", &"branch", &"stick"],
	[&"wolf_forest", &"water", &"rod"],
	[&"wolf_forest", &"float", &"bite"],
	[&"wolf_forest", &"hungry_wolf", &"fish"],
	[&"wolf_forest", &"trap", &"key"],
	[&"wolf_forest", &"rock", &"push"],
	[&"wolf_forest", &"tuft", &"dig"],
	[&"wolf_forest", &"beetle", &"beetle"],
	[&"bear_forest", &"tuft", &"dig"],
	[&"bear_forest", &"beetle", &"beetle"],
	[&"bear_forest", &"shelter", &"sleep"],
	[&"bear_forest", &"log", &"push"],
	[&"bear_forest", &"tried_log", &"whistle"],
]


## Zkouší tuhle nabídku na téhle mapě nějaký řádek v PLACES?
static func is_tried(map: StringName, offer: StringName) -> bool:
	return PLACES.any(func(place: Array) -> bool: return place[0] == map and place[2] == offer)


## Co chybí, prázdné znamená nic.
static func missing(map: StringName, offer: StringName) -> String:
	if offer.is_empty() or is_tried(map, offer):
		return ""
	return "Nabídka „%s“ na mapě %s není v Offers.PLACES, nikdo ji nezkouší" % [offer, map]
