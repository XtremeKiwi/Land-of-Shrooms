class_name LavaFlood
extends Node3D
## A pool of lava that rises out of the ground for a while. A ring shows where, in time to leave.


static func rise(source: Node3D, spot: Vector3, radius: float, delay: float, duration: float) -> void:
	var flood := LavaFlood.new()
	source.get_parent().add_child(flood)
	flood.global_position = WorldQuery.to_ground(flood, spot)
	flood._start(radius, delay, duration)


func _start(radius: float, delay: float, duration: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Shockwave.announce(self, radius, delay)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(delay)
	tween.tween_callback(_open.bind(radius))
	tween.tween_property(self, "scale", Vector3.ONE, 0.35).from(Vector3(0.1, 1.0, 0.1)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(duration)
	tween.tween_property(self, "scale", Vector3(0.05, 1.0, 0.05), 0.6)
	tween.tween_callback(queue_free)


func _open(radius: float) -> void:
	Sounds.play_at(Sounds.BUBBLE, self, 0.45, 4.0)
	# A little higher than usual, because the ground here may be uneven.
	var lava := Lava.create([Vector2.ZERO], [radius])
	lava.position.y = 0.06
	add_child(lava)
