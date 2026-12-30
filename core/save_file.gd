class_name SaveFile
extends RefCounted
## Čtení a zápis uložené hry na disk.

## Místo cesty k souboru: hra se nečte ani nezapisuje.
const NOWHERE := ""

var _path: String


func _init(path: String = "user://save.json") -> void:
	_path = path


## Zapisuje nejdřív vedle, aby přerušený zápis nezničil starší uloženou hru.
func write(data: SaveData) -> bool:
	if _path == NOWHERE:
		return true
	var draft := _path + ".new"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(data.to_dictionary()))
	file.close()
	return written and _keep_unreadable() and DirAccess.rename_absolute(draft, _path) == OK


func read() -> SaveData:
	if not FileAccess.file_exists(_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path)) != OK or not json.data is Dictionary:
		return null
	var content: Dictionary = json.data
	return SaveData.from_dictionary(content)


## Hru, kterou nejde přečíst (poškozenou nebo z novější verze), odloží vedle místo přepsání.
## Každá má vlastní jméno, aby další špatná nepřepsala jedinou dobrou kopii.
func _keep_unreadable() -> bool:
	if not FileAccess.file_exists(_path) or read():
		return true
	var backup := _path + ".bak"
	var number := 1
	while FileAccess.file_exists(backup):
		number += 1
		backup = "%s.bak%d" % [_path, number]
	push_warning("Uloženou hru nejde přečíst, odkládám ji do %s" % backup)
	return DirAccess.rename_absolute(_path, backup) == OK
