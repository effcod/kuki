class_name Ahead
extends RefCounted
## Velké soubory map se čtou ve vedlejších vláknech: první mapy už při výběru kuřátka, ostatních
## při zatmívání před ní. Hlavní vlákno mezitím kreslí, hra tak nevypadá zamrzle.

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
	"res://assets/animals/beetle_chafer_model.glb",
	"res://assets/animals/beetle_chafer_model.png",
	"res://assets/animals/beetle_chafer_model_blink.png",
	"res://assets/animals/beetle_rose_chafer_model.glb",
	"res://assets/animals/beetle_rose_chafer_model.png",
	"res://assets/animals/beetle_rose_chafer_model_blink.png",
	"res://assets/animals/beetle_dark_model.glb",
	"res://assets/animals/beetle_dark_model.png",
	"res://assets/animals/beetle_dark_model_blink.png",
	"res://assets/animals/beetle_stag_model.glb",
	"res://assets/animals/beetle_stag_model.png",
	"res://assets/animals/beetle_stag_model_blink.png",
	"res://assets/sounds/music/meadow.mp3",
	"res://assets/sounds/meadow/birds.ogg",
]
## Co je na víc mapách.
const COMMON: Array[String] = [
	"res://assets/animals/worm_model.glb",
	"res://assets/animals/worm_model.png",
	"res://assets/animals/worm_model_blink.png",
	"res://assets/animals/worm_model_rainbow.png",
	"res://assets/animals/worm_model_rainbow_blink.png",
	"res://assets/ground/grass.png",
	"res://assets/ground/noise.png",
	"res://assets/ground/soil.png",
	"res://assets/plants/bluebell.png",
	"res://assets/plants/buttercup.png",
	"res://assets/plants/daisy.png",
	"res://assets/plants/poppy.png",
	"res://assets/scenery/birch.png",
	"res://assets/scenery/log.png",
	"res://assets/scenery/oak.png",
	"res://assets/scenery/rock.png",
	"res://assets/scenery/spruce.png",
]
## Co mapa potřebuje navíc. Stačí soubory od 100 kB, menší jsou hned.
const OF_MAPS: Dictionary[StringName, Array] = {
	&"meadow":
	[
		"res://assets/scenery/lantern.png",
		"res://assets/scenery/lantern_dark.png",
		"res://assets/scenery/mailbox.png",
		"res://assets/scenery/photo_family_rainbow.png",
		"res://assets/scenery/photo_family_red.png",
		"res://assets/scenery/stump.png",
		"res://assets/scenery/stump_open.png",
		"res://assets/scenery/wolf_bed.png",
	],
	&"web_meadow":
	[
		"res://assets/animals/frog.png",
		"res://assets/animals/mouse_model.glb",
		"res://assets/animals/mouse_model.png",
		"res://assets/animals/mouse_model_blink.png",
		"res://assets/animals/spider_model.glb",
		"res://assets/animals/spider_model.png",
		"res://assets/animals/spider_model_angry.png",
		"res://assets/animals/spider_model_blink.png",
		"res://assets/scenery/grass_nest.png",
		"res://assets/scenery/grass_nest_front.png",
		"res://assets/scenery/stump.png",
		"res://assets/scenery/web.png",
		"res://assets/scenery/web_half.png",
		"res://assets/scenery/willow.png",
	],
	&"wolf_forest":
	[
		"res://assets/animals/wolf_model.glb",
		"res://assets/animals/wolf_model.png",
		"res://assets/animals/wolf_model_blink.png",
		"res://assets/animals/wolf_model_growl.png",
		"res://assets/scenery/bush.png",
		"res://assets/scenery/bush_cut.png",
		"res://assets/scenery/spruce_dark.png",
		"res://assets/scenery/thicket.png",
	],
	&"bear_forest":
	[
		"res://assets/animals/bear_model.glb",
		"res://assets/animals/bear_model.png",
		"res://assets/animals/bear_model_blink.png",
		"res://assets/animals/bear_model_roar.png",
		"res://assets/scenery/mother_tree.png",
		"res://assets/scenery/spruce_dark.png",
		"res://assets/scenery/stump.png",
		"res://assets/scenery/thicket.png",
	],
}

## Zůstávají v paměti celou hru. Na louku se kuřátko vrací spát a návrat je tak dvakrát rychlejší.
static var _kept: Array[Resource] = []
## Co se ještě čte.
static var _asked: Array[String] = []
## Co si drží jen stavba mapy. Potom už to drží mapa sama a s ní to z paměti zmizí.
static var _borrowed: Array[Resource] = []


static func start(map: StringName = Levels.FIRST) -> void:
	if map == Levels.FIRST and _kept.is_empty():
		for file in FILES:
			_ask(file)
	for file: String in COMMON + OF_MAPS.get(map, []):
		if ResourceLoader.has_cached(file):
			# Drží to jen stará mapa, a ta zmizí dřív, než se nová postaví.
			_borrowed.append(load(file))
		else:
			_ask(file)


static func _ask(file: String) -> void:
	if not _asked.has(file):
		ResourceLoader.load_threaded_request(file)
		_asked.append(file)


## Je přečtené všechno, o co se žádalo?
static func is_ready() -> bool:
	for file in _asked:
		if ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	take()
	return true


## Vyzvedne, co se načetlo, a na zbytek počká. Bez start() nedělá nic.
static func take() -> void:
	for file in _asked:
		var found := ResourceLoader.load_threaded_get(file)
		if FILES.has(file):
			_kept.append(found)
		else:
			_borrowed.append(found)
	_asked.clear()


static func let_go() -> void:
	_borrowed.clear()
