class_name Texts
extends RefCounted
## Texty na obrazovce. V kódu a v datech jsou česky, překládá je tr() podle texts/en.po.
## Čeština vlastní soubor nemá, text bez překladu se proto ukáže česky a nikdy jako klíč.

const CZECH := &"cs"
const ENGLISH := &"en"

## Texty, které už se v angličtině ukázaly. Podle nich zkouška pozná, že viděla všechny.
static var shown: Dictionary[String, bool] = {}
static var _english: Translation


static func is_english() -> bool:
	return TranslationServer.get_locale().begins_with(ENGLISH)


## Anglicky, ať je hra v kterémkoli jazyce.
static func in_english(text: String) -> String:
	return english().get_message(text)


static func english() -> Translation:
	if _english == null:
		_english = load("res://texts/en.po")
	return _english


## Je text tenhle překlad, i s doplněným číslem nebo jménem? „Day 3“ je „Day %d“.
static func is_filled(translated: String, text: String) -> bool:
	if not "%" in translated:
		return text == translated
	return text.match(RegEx.create_from_string("%[\\d.]*[a-z]").sub(translated, "*", true))


## Ohlásí text, který se v anglické hře ukázal nepřeložený. Hráč vidí češtinu, zkoušky spadnou.
static func check(text: String) -> void:
	if text.is_empty() or shown.has(text) or not is_english():
		return
	shown[text] = true
	if not Array(english().get_translated_message_list()).any(is_filled.bind(text)):
		push_error("Text „%s“ není přeložený, viz docs/architecture.md, oddíl Text." % text)
