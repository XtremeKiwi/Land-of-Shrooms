class_name Breakable
extends StaticBody3D
## Base class for things that break when they are hit, such as pots and cracked boulders.
## Needs a HealthComponent. Extend it and override _break().

signal broken

const GROUP := &"breakables"

## What shakes when it is hit. Everything if this is empty.
@export var visual: Node3D
@export var shard_color := Color(0.6, 0.35, 0.22)

var _shake_tween: Tween = null

@onready var health: HealthComponent = $HealthComponent


func _ready() -> void:
	add_to_group(GROUP)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)


## Override this. Called once, when it breaks.
func _break() -> void:
	pass


func _on_health_changed(current: int, _maximum: int) -> void:
	if current > 0 and visual:
		Sounds.play_at(Sounds.LAND, self, 1.4, 4.0)
		if _shake_tween:
			_shake_tween.kill()
		visual.position = Vector3.ZERO
		_shake_tween = create_tween()
		for i in 5:
			_shake_tween.tween_property(visual, "position:x", 0.07 if i % 2 else -0.07, 0.03)
		_shake_tween.tween_property(visual, "position:x", 0.0, 0.03)


func _on_died() -> void:
	# It cannot be hit or touched from now on.
	set_deferred(&"collision_layer", 0)
	broken.emit()
	_break()


## Throws pieces around. They belong to the parent, so this object can be removed at once.
func _throw_shards(count: int, size: float, center := Vector3.UP * 0.35, reach := 1.1) -> void:
	for i in count:
		var shard := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(size, size * 0.8, size * 0.35) * randf_range(0.6, 1.3)
		mesh.material = Materials.plain(shard_color.lightened(randf_range(-0.1, 0.15)))
		shard.mesh = mesh
		shard.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		get_parent().add_child(shard)
		shard.global_position = global_transform * center
		var angle := TAU * (i + randf()) / count
		var landing := shard.position + Vector3(sin(angle), 0.0, cos(angle)) * randf_range(0.4, reach)
		var tween := shard.create_tween()
		tween.set_parallel()
		tween.tween_property(shard, "position:x", landing.x, 0.45)
		tween.tween_property(shard, "position:z", landing.z, 0.45)
		tween.tween_property(shard, "rotation", Vector3(randf(), randf(), randf()) * 9.0, 0.45)
		var up := shard.create_tween()
		up.tween_property(shard, "position:y", shard.position.y + randf_range(0.3, 0.8),
				0.17).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		up.tween_property(shard, "position:y", global_position.y + 0.04, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		up.tween_interval(0.8)
		up.tween_property(shard, "scale", Vector3.ONE * 0.01, 0.35)
		up.tween_callback(shard.queue_free)
