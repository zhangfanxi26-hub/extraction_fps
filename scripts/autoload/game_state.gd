extends Node
const RAID_DURATION: float = 720.0
const FLOOD_TIME: float = 480.0
const WARN_TIME: float = 60.0
var elapsed: float = 0.0
var _running: bool = false
var _flooded: bool = false
var _ended: bool = false
var _warned: bool = false

func start_raid() -> void:
	elapsed = 0.0
	_running = true
	_flooded = false
	_ended = false
	_warned = false

func _process(delta: float) -> void:
	if not _running:
		return
	elapsed += delta
	if not _warned and elapsed >= FLOOD_TIME - WARN_TIME:
		_warned = true
		EventBus.flood_warning.emit()
	if not _flooded and elapsed >= FLOOD_TIME:
		_flooded = true
		EventBus.flood_started.emit()
	if not _ended and elapsed >= RAID_DURATION:
		_ended = true
		_running = false
		EventBus.player_timed_out.emit()

func is_flooded() -> bool:
	return _flooded

func stop_raid() -> void:
	_running = false
