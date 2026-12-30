class_name ErrorCounter
extends Logger
## Počítá chyby, které Godot vypíše.

var count: int = 0


func _log_error(
	_function: String,
	_file: String,
	_line: int,
	_code: String,
	_rationale: String,
	_editor_notify: bool,
	error_type: int,
	_backtraces: Array[ScriptBacktrace]
) -> void:
	if error_type != ErrorType.ERROR_TYPE_WARNING:
		count += 1
