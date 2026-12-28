class_name SoundEffect
extends Resource
## One sound, and how it is played. The same recording is used for many things:
## whoever plays it can make it higher for something small and lower for something heavy.

@export var stream: AudioStream
@export_range(-40.0, 12.0, 0.5, "suffix:dB") var volume := 0.0
## Every time it is played a little higher or lower, so it does not get boring.
@export_range(0.0, 0.5) var variation := 0.05
## It does not start again within this many seconds, so a crowd does not turn into noise.
@export var pause := 0.05

## When it can start again, in milliseconds.
var _next_time := 0


## Returns whether it may start now, and remembers that it did.
func try_start() -> bool:
	var now := Time.get_ticks_msec()
	if now < _next_time:
		return false
	_next_time = now + roundi(pause * 1000.0)
	return true
