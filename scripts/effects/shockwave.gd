class_name Shockwave
extends MeshInstance3D
## A flat ring that spreads out and removes itself. Only for show; it does no damage.

const SCENE_PATH := "res://scenes/effects/shockwave.tscn"
## Rings at least this big are heavy enough to shake the screen.
const HEAVY_RADIUS := 3.0
## Whatever is about to hurt the player is announced in this color.
const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)

## Kept, because otherwise it would be read from the disk again whenever no ring is left.
static var _scene: PackedScene = null


## Shows a ring around an object. With fade off it stays visible until it reaches
## the full radius, which makes it useful as a warning before an attack lands.
static func spawn(source: Node3D, radius: float, color: Color, height := 0.1, duration := 0.35, fade := true) -> void:
	_add(source, source.global_position + Vector3.UP * height, radius, color, duration, fade)


## A red ring around an object that grows until the danger is there.
static func announce(source: Node3D, radius: float, time: float, height := 0.12) -> void:
	spawn(source, radius, WARNING_COLOR, height, time, false)


## A red ring on the ground at some spot, where something is about to happen.
static func warn(source: Node3D, spot: Vector3, radius: float, time: float) -> void:
	var marker := Node3D.new()
	source.get_parent().add_child(marker)
	marker.global_position = WorldQuery.to_ground(marker, spot, 2.0)
	announce(marker, radius, time)
	marker.create_tween().tween_callback(marker.queue_free).set_delay(time + 0.2)


## The same around a point instead of an object.
static func spawn_at(source: Node3D, spot: Vector3, radius: float, color: Color, duration := 0.35) -> void:
	_add(source, spot + Vector3.UP * 0.15, radius, color, duration, true)


static func _add(source: Node3D, spot: Vector3, radius: float, color: Color, duration: float, fade: bool) -> void:
	if _scene == null:
		_scene = load(SCENE_PATH)
	var ring: Shockwave = _scene.instantiate()
	source.get_parent().add_child(ring)
	ring.global_position = spot
	ring._play(radius, color, duration, fade)


func _play(radius: float, color: Color, duration: float, fade: bool) -> void:
	if fade and radius >= HEAVY_RADIUS:
		FollowCamera.shake_near(self, global_position, clampf(radius * 0.13, 0.0, 0.75), 24.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material_override = material

	# The ring mesh has a radius of 1, so the scale is the radius.
	scale = Vector3.ONE * 0.3
	var tween := create_tween().set_parallel()
	var growth := tween.tween_property(self, "scale", Vector3(radius, 1.0, radius), duration)
	if fade:
		growth.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(material, "albedo_color:a", 0.0, duration).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
