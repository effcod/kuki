class_name NamesFile
extends RefCounted
## Jména, která kuřátkům dal hráč. Leží vedle uložených her, vymazání postupu proto přežijí
## a platí i pro kuřátko, za které se ještě nehrálo.

var _path: String


func _init(path: String = "user://names.json") -> void:
	_path = path


func write(names: Dictionary[StringName, String]) -> bool:
	return _path == SaveFile.NOWHERE or SaveFile.write_text(_path, JSON.stringify(names))


## Jen kuřátka, která hráč pojmenoval. Prázdné jméno znamená, že jim vrátil původní.
func read() -> Dictionary[StringName, String]:
	var names: Dictionary[StringName, String] = {}
	if not FileAccess.file_exists(_path):
		return names
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) != OK or not json.data is Dictionary:
		return names
	var content: Dictionary = json.data
	for chick: Variant in content:
		if content[chick] is String:
			names[StringName(str(chick))] = Character.tidy_name(str(content[chick]))
	return names
