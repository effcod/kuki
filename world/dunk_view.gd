class_name DunkView
extends Node3D
## Potopená hlava na hladině: kruhy, šplouchnutí a ryba, která kuřátku vyskočí do zobáčku.
## Šplouchnutí a let ryby má stejné i chytání na prut, viz FishingView.

const FISH_WIDTH := 1.0
const DROPS := 9
## Kruhy se rozbíhají po sobě, dokud je hlava pod vodou.
const RINGS := 3
const RING_EVERY := 0.25
const RING_SECONDS := 0.7
const RING_RADIUS := 1.3
## Kdy se hlava dotkne hladiny.
const TOUCHES_AFTER := 0.12

var _story: Story


func _init(story: Story) -> void:
	_story = story


func react(event: WorldEvent) -> void:
	match event.kind:
		HeadDunk.DUNKED:
			var tween := create_tween()
			tween.tween_interval(TOUCHES_AFTER)
			tween.tween_callback(splash.bind(_story, event.target))
			for _i in RINGS:
				tween.tween_callback(_spread_ring.bind(event.target))
				tween.tween_interval(RING_EVERY)
		HeadDunk.MISSED:
			splash(_story, event.target)
		HeadDunk.EATEN:
			splash(_story, event.target)
			fly_to_beak(_story, event.target)


func _spread_ring(at: Vector2) -> void:
	var ring := Node3D.new()
	add_child(ring)
	Picture.ripple(ring, RING_RADIUS)
	ring.position = Vector3(at.x, Picture.LIFT, at.y)
	var mesh := ring.get_child(0) as MeshInstance3D
	var paint := (mesh.mesh as PlaneMesh).material as StandardMaterial3D
	var spread := func(share: float) -> void:
		ring.scale = Vector3.ONE * lerpf(0.25, 1.0, share)
		paint.albedo_color.a = 1.0 - share
	spread.call(0.0)
	var tween := ring.create_tween()
	tween.tween_method(spread, 0.0, 1.0, RING_SECONDS)
	tween.tween_callback(ring.queue_free)


## Kapky patří příběhu, ať doletí, i když kuřátko mezitím dělá něco jiného.
static func splash(story: Story, at: Vector2) -> void:
	for _i in DROPS:
		var drop := Picture.dot(story, randf_range(0.07, 0.15), Color("d6f3ff"))
		var from := Vector3(at.x, 0.1, at.y)
		var way := Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.5, 0.5))
		Picture.fly(drop, from, from + way, randf_range(0.4, 0.9), 0.5)
		drop.create_tween().tween_callback(drop.queue_free).set_delay(0.5)


static func fly_to_beak(story: Story, at: Vector2) -> void:
	var fish := Picture.stand(story, "scenery/fish", at, FISH_WIDTH, 0.5)
	var to := story.chick.position + Vector3(0, 0.95, 0.6)
	Picture.fly(fish, Vector3(at.x, 0, at.y), to, 0.9, ChickBody.FISH_FLIES)
	var tween := fish.create_tween()
	tween.tween_property(fish, "rotation:z", 0.0, ChickBody.FISH_FLIES).from(TAU)
	tween.tween_callback(fish.queue_free)
