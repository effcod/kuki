class_name LakeMoves
extends RefCounted
## Nepřesný hráč u jezera v levelu 2: chodí, skáče a ťuká, jak ho napadne, někdy i na správný
## leknín. Se stejným číslem hraje pokaždé stejně. Hru ovládá jen přes bota.

## Osm směrů, kterými se dá jít šipkami.
const WAYS := 8
const SHORES: Array[Vector2] = [Vector2(9.4, 0.1), Vector2(19.7, 0.1)]

var _bot: BotPlayer
var _random := RandomNumberGenerator.new()


func _init(bot: BotPlayer, number: int) -> void:
	_bot = bot
	_random.seed = number


## Hra na druhé mapě, kuřátko stojí na břehu a žába má za sebou tolik slok.
static func start(bot: BotPlayer, verses: int, shore: int) -> void:
	if bot.game.hatching:
		bot.game.hatching.skip()
		bot.step()
	bot.visit(&"web_meadow")
	bot.game.level.song.verses = verses
	bot.game._appear_at(SHORES[shore])


## Jeden nápad: kam se vydat, kdy skočit a jestli u toho držet směr.
func play() -> void:
	var way := _way()
	match _random.randi_range(0, 7):
		0:
			_hold(way, _random.randi_range(1, 25))
		1:
			_hold(Vector2.ZERO, _random.randi_range(1, 20))
		2:
			# Ťuknutí bez směru.
			_jump(Vector2.ZERO)
		3:
			# Do strany a hned zpátky.
			_jump(way.orthogonal())
			_jump(-way.orthogonal())
		4:
			# Rozběh, z břehu i let.
			_hold(way, _random.randi_range(20, 45))
			_jump(way)
		5:
			# Netrpělivé mačkání.
			for _i in _random.randi_range(5, 40):
				_bot.press(&"jump")
				_bot.step(way)
		_:
			_hold(way, _random.randi_range(1, 6))
			_jump(way)


## Častěji míří tam, kam má: na další leknín, nebo po písničce přes jezero. Jen šipkami.
func _way() -> Vector2:
	var way := Vector2.from_angle(_random.randf() * TAU)
	if _random.randf() < 0.5:
		var song := _bot.game.level.song
		way = Vector2.RIGHT if _random.randf() < 0.7 else Vector2.LEFT
		if not song.is_over():
			var pad := _bot.game.map.pads[song.next_pad()]
			way = _bot.at().direction_to(Vector2(pad.x, pad.y))
	return Vector2.from_angle(snappedf(way.angle(), TAU / WAYS))


func _hold(way: Vector2, ticks: int) -> void:
	for _i in ticks:
		_bot.step(way)


func _jump(way: Vector2) -> void:
	_bot.press(&"jump")
	_bot.step(way)
	for _i in 60:
		if not _bot.game.chick.leap.is_airborne():
			break
		_bot.step(way)
	_hold(Vector2.ZERO, _random.randi_range(0, 12))
