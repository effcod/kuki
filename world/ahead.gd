class_name Ahead
extends RefCounted
## Velké soubory první mapy se čtou ve vedlejších vláknech už při výběru kuřátka.
## Bez toho by po výběru zůstala obrazovka tmavá skoro dvakrát déle.

const FILES: Array[String] = [
	"res://assets/chicks/red_model.png",
	"res://assets/chicks/red_model_blink.png",
	"res://assets/chicks/rainbow_model.png",
	"res://assets/chicks/rainbow_model_blink.png",
	"res://assets/chicks/red_model.glb",
	"res://assets/chicks/rainbow_model.glb",
	"res://assets/ground/grass.png",
	"res://assets/ground/soil.png",
	"res://assets/scenery/coop.png",
	"res://assets/scenery/hollow_tree.png",
	"res://assets/scenery/oak.png",
	"res://assets/scenery/willow.png",
	"res://assets/animals/squirrel_model.glb",
	"res://assets/animals/squirrel_model.png",
	"res://assets/animals/squirrel_model_blink.png",
	"res://assets/animals/mother_model.glb",
	"res://assets/animals/mother_model.png",
	"res://assets/animals/mother_model_blink.png",
	"res://assets/sounds/music/meadow.mp3",
	"res://assets/sounds/meadow/birds.ogg",
]

## Zůstávají v paměti celou hru. Na louku se kuřátko vrací spát a návrat je tak dvakrát rychlejší.
static var _kept: Array[Resource] = []


static func start() -> void:
	if not _kept.is_empty():
		return
	for file in FILES:
		ResourceLoader.load_threaded_request(file)


## Vyzvedne, co se načetlo, a na zbytek počká. Bez start() nedělá nic.
static func take() -> void:
	for file in FILES:
		var status := ResourceLoader.load_threaded_get_status(file)
		if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_kept.append(ResourceLoader.load_threaded_get(file))
