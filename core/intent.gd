class_name Intent
extends RefCounted
## Co chce postava právě dělat.

## Spánek a pláč po ztrátě posledního srdíčka. Nic důležitějšího není, žádná reakce je nepřeruší.
const TOP_PRIORITY := 100

var kind: StringName
var priority: int
var seconds_left: float
## Po tuto dobu postava neposlouchá pohyb od hráče.
var hold_left: float
var target: Vector2 = Vector2.INF
var icon: StringName = &""
## Hráč tuhle činnost ovládá klepnutím kamkoli. Její ikona přebije i hlad, jinak by ji neviděl.
var is_tapped: bool = false


func _init(what: StringName, importance: int, seconds: float, hold: float = -1.0) -> void:
	kind = what
	priority = importance
	seconds_left = seconds
	hold_left = seconds if hold < 0.0 else hold
