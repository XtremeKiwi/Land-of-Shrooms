class_name RoomTimer
extends Node
## Counts down while a room is being cleared. The faster it is stopped, the bigger the bonus.

signal ran_out

## Seconds to clear the room.
var time_limit := 60.0
## Gold for clearing the room instantly. The real bonus shrinks with the time.
var max_bonus := 30
var time_left := 0.0
var is_running := false


func start() -> void:
	time_left = time_limit
	is_running = true


func stop() -> void:
	is_running = false


## The bonus for stopping right now.
func get_bonus() -> int:
	return ceili(max_bonus * time_left / time_limit)


func _physics_process(delta: float) -> void:
	if not is_running:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left == 0.0:
		stop()
		ran_out.emit()
