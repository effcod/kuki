class_name SaveFile
extends RefCounted
## Čtení a zápis uložené hry na disk. Aplikaci na telefonu může systém kdykoli zabít, proto vedle
## hry leží i ta předchozí (.old). Použije se, když poslední nejde přečíst.

## Místo cesty k souboru: hra se nečte ani nezapisuje.
const NOWHERE := ""

var _path: String


func _init(path: String = "user://save.json") -> void:
	_path = path


## Poslední hra zůstane celá na svém místě, dokud ji naráz nenahradí nová.
func write(data: SaveData) -> bool:
	if _path == NOWHERE:
		return true
	return write_text(_path, JSON.stringify(data.to_dictionary()), _keep_last)


## Poslední uložená hra. Když je poškozená, tak ta před ní, a null, když není žádná.
func read() -> SaveData:
	if _path == NOWHERE:
		return null
	_drop_outdated()
	var last := _read(_path)
	return last if last else _read(_older())


## Něco tu uložené je, ale přečíst to nejde. Hra ze starší verze tu po čtení už není.
func is_unreadable() -> bool:
	return read() == null and FileAccess.file_exists(_path)


## Hra zmizí i s tou předchozí. Poslední čitelnou odloží vedle (.erased), aby ji dospělý mohl
## vrátit, hra sama už ji nikdy neotevře. Předchozí musí zmizet první, jinak by po přerušení ožila.
func erase() -> bool:
	if _path == NOWHERE:
		return true
	var is_last_good := _read(_path) != null
	if not is_last_good and _read(_older()):
		if DirAccess.rename_absolute(_older(), _erased()) != OK:
			return false
	for path: String in [_path + ".new", _older()]:
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return false
	if is_last_good:
		return DirAccess.rename_absolute(_path, _erased()) == OK
	return not FileAccess.file_exists(_path) or DirAccess.remove_absolute(_path) == OK


## Zapíše text nejdřív vedle a přečte ho zpátky, plný disk se jinak nepozná. Teprve celý ho naráz
## vymění za starší soubor. before se zavolá těsně před tím a může výměnu zastavit.
static func write_text(path: String, text: String, before: Callable = Callable()) -> bool:
	var draft := path + ".new"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()
	if FileAccess.get_file_as_string(draft) != text:
		return false
	if before.is_valid() and not before.call():
		return false
	return DirAccess.rename_absolute(draft, path) == OK


func _older() -> String:
	return _path + ".old"


func _erased() -> String:
	return _path + ".erased"


func _read(path: String) -> SaveData:
	return SaveData.from_dictionary(_content(path))


## Prázdné znamená, že soubor není, nebo je poškozený.
func _content(path: String) -> Dictionary:
	var json := JSON.new()
	if not FileAccess.file_exists(path) or json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


## Hra ze starší verze se nepřevádí, zmizí i s tou předchozí (H781). Poškozená a novější zůstanou.
func _drop_outdated() -> void:
	for path: String in [_path, _older()]:
		if SaveData.is_outdated(_content(path)):
			DirAccess.remove_absolute(path)


## Než poslední hru nahradí nová, zkopíruje ji vedle. Tu, kterou nejde přečíst (poškozenou nebo
## z novější verze), tam přesune. Každá taková má vlastní jméno, aby další špatná nepřepsala
## jedinou dobrou kopii.
func _keep_last() -> bool:
	if not FileAccess.file_exists(_path):
		return true
	if _read(_path):
		return DirAccess.copy_absolute(_path, _older()) == OK
	var backup := _path + ".bak"
	var number := 1
	while FileAccess.file_exists(backup):
		number += 1
		backup = "%s.bak%d" % [_path, number]
	push_warning("Uloženou hru nejde přečíst, odkládám ji do %s" % backup)
	return DirAccess.rename_absolute(_path, backup) == OK
