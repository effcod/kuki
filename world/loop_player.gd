class_name LoopPlayer
extends AudioStreamPlayer
## Hudba, ptáci a smyčky. Hrají dlouho a hlasitost se jim mění každý snímek, vždy jen přes loudness.
## Měnit za hraní volume_db je nebezpečné: Godot 4.8 předchozí hodnotu po dvou snímcích smaže,
## i když ji zvukové vlákno ještě čte, a na vytíženém počítači hra občas spadla. Každý přehrávač
## má proto vlastní cestu zvuku a zesiluje se ta.

const SILENT := -60.0

var loudness: float = SILENT:
	set(value):
		loudness = value
		_volume.volume_db = value

var _volume := AudioEffectAmplify.new()


func _init(way: StringName, sound: AudioStream) -> void:
	stream = sound
	# V prohlížeči by Godot jinak zesílení na cestě vynechal a hudba by hrála naplno.
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_volume.volume_db = SILENT
	var index := AudioServer.get_bus_index(way)
	if index < 0:
		index = AudioServer.bus_count
		# Ne add_bus(): v Godotu 4.8 přidá cestu, i když zvukové vlákno cesty zrovna čte.
		AudioServer.bus_count += 1
		AudioServer.set_bus_name(index, way)
	else:
		# Cesta patří celé hře a obrazovku přežije. Nová začíná potichu, ne tam, kde skončila stará.
		AudioServer.remove_bus_effect(index, 0)
	AudioServer.add_bus_effect(index, _volume)
	bus = way
