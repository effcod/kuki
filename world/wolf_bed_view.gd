class_name WolfBedView
extends Node3D
## Vlčí pelíšek. Vlk leží mezi jeho dvěma díly: sláma je pod ním, přední okraj před ním.

const WIDTH := 2.9
## Spodní roh bedýnky je na obrázku blíž ke kameře než střed pelíšku.
const CORNER := 1.2
const SINK := 0.02
const SHADE := 1.7


func build(at: Vector2) -> void:
	var corner := at + Vector2(0, CORNER)
	Picture.shadow(self, SHADE, at + Vector2(0, 0.2))
	# Sláma je promítnutá na zem. Na obrazovce vypadá stejně, ale vlka nikdy nezakryje.
	var straw := Picture.stand(self, "scenery/wolf_bed", corner, WIDTH, SINK)
	straw.rotation.x = -PI / 2.0
	straw.scale.y = Meadow.DEPTH_PER_HEIGHT
	Picture.stand(self, "scenery/wolf_bed_front", corner, WIDTH, SINK)
