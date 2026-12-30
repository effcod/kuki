class_name Feathers
extends RefCounted
## Pár pírek, která z kuřátka vyletí, když mu někdo ublíží.

const COUNT := 6
const WIDTH := 0.34
const STAYING_WIDTH := 0.55
const SECONDS := 1.0
const COLORS: Dictionary[StringName, Array] = {
	&"red": [Color("f2503a"), Color("ff8a3c")],
	&"rainbow":
	[Color("f2503a"), Color("ffc93c"), Color("6fce5a"), Color("4aa8f0"), Color("b07be8")]
}


## Dopadnou kolem kuřátka a zmizí. Když stays, jsou větší a zůstanou ležet.
static func fall(parent: Node3D, chick: ChickBody, stays: bool = false) -> void:
	var from := chick.position + Vector3(0, 0.8, 0.3)
	var width := STAYING_WIDTH if stays else WIDTH
	var colors: Array = COLORS[chick.id]
	for i in COUNT:
		var feather := Picture.stand(parent, "scenery/feather", Vector2.ZERO, width)
		var tint: Color = colors[i % colors.size()]
		feather.modulate = tint
		var side := Vector2.from_angle(TAU * i / COUNT + randf_range(-0.3, 0.3))
		var to := from + Vector3(side.x, 0, side.y * 0.7) * randf_range(0.7, 1.2)
		to.y = Picture.LIFT
		Picture.fly(feather, from, to, randf_range(0.5, 0.9), SECONDS)
		var turn := randf_range(-PI, PI)
		var tween := feather.create_tween()
		tween.tween_property(feather, "rotation:z", turn + 2.0, SECONDS).from(turn)
		if not stays:
			tween.tween_property(feather, "modulate:a", 0.0, 0.5).set_delay(0.7)
			tween.tween_callback(feather.queue_free)
