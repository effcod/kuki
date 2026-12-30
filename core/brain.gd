class_name Brain
extends RefCounted
## Vybírá nejdůležitější chování. Stejný mozek má kuřátko i zvířata, liší se jen pravidly.

var current: Intent
var _reactions: Array[ReactionData]


func _init(reactions: Array[ReactionData]) -> void:
	_reactions = reactions


func notice(event: WorldEvent) -> bool:
	var best: ReactionData = null
	for reaction in _reactions:
		if reaction.event == event.kind and (best == null or reaction.priority > best.priority):
			best = reaction
	if best == null:
		return false
	var intent := Intent.new(best.intent, best.priority, best.seconds, best.hold_seconds)
	intent.icon = best.icon
	intent.target = event.target
	return start(intent)


func start(intent: Intent) -> bool:
	if current != null and current.priority > intent.priority:
		return false
	current = intent
	return true


func stop() -> void:
	current = null


## Vrátí záměr, který právě skončil, jinak null.
func tick(delta: float) -> Intent:
	if current == null:
		return null
	current.seconds_left -= delta
	current.hold_left -= delta
	if current.seconds_left > 0.0:
		return null
	var finished := current
	current = null
	return finished


func is_holding() -> bool:
	return current != null and current.hold_left > 0.0
