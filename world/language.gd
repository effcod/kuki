class_name Language
extends RefCounted
## V jakém jazyce hra mluví: co si hráč vybral vlaječkou, a dokud nevybral, podle zařízení.

const ALL: Array[StringName] = [Texts.CZECH, Texts.ENGLISH]
const FILE := "language.txt"
## Slovák česky rozumí, všem ostatním je bližší angličtina.
const UNDERSTAND_CZECH: Array[String] = ["cs", "sk"]

## Jazyk zařízení. Godot ho zjistí při startu, dá se mu i vnutit: --language en.
static var device: String = TranslationServer.get_locale()
## Co hráč vybral, prázdné znamená, že ještě nic.
static var _chosen: StringName = &""


## Zavolá ji každá obrazovka, na které hra může začít.
static func start() -> void:
	if _chosen.is_empty():
		_chosen = _read()
	TranslationServer.set_locale(for_device(device) if _chosen.is_empty() else _chosen)


static func current() -> StringName:
	return Texts.ENGLISH if Texts.is_english() else Texts.CZECH


## Volba platí hned a pamatuje se. Leží mimo uložené hry, vymazání postupu ji proto nezmění.
static func choose(language: StringName) -> void:
	_chosen = language
	start()
	var path := Main.on_disk(FILE)
	if path != SaveFile.NOWHERE and not SaveFile.write_text(path, language):
		push_error("Jazyk se nepodařilo uložit.")


static func for_device(locale: String) -> StringName:
	var language := locale.get_slice("_", 0).get_slice("-", 0)
	return Texts.CZECH if language in UNDERSTAND_CZECH else Texts.ENGLISH


static func _read() -> StringName:
	var path := Main.on_disk(FILE)
	if path == SaveFile.NOWHERE or not FileAccess.file_exists(path):
		return &""
	var language := StringName(FileAccess.get_file_as_string(path).strip_edges())
	return language if language in ALL else &""
