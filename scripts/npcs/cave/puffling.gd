class_name Puffling
extends AggressiveMob
## A puffball that wants a hug. It swells up next to its target and bursts.
## Defeat it before that and nothing happens, or lead it away in time.

const SPORES := Color(0.95, 0.8, 0.45)

@export var fuse_distance := 2.6
@export var fuse_time := 0.85
@export var blast_radius := 3.4
@export var cloud_time := 3.0
@export var cloud_share := 0.12

var _fuse_left := 0.0
var _is_lit := false


func _fight(target: Node3D, delta: float) -> void:
	if not _is_lit:
		if chasing.distance_to(target) < fuse_distance:
			_light()
		follow(chasing.get_direction(), delta)
		return
	_fuse_left -= delta
	# It still waddles after them, but not fast enough.
	movement.move(chasing.get_direction() * 0.35, false, delta)
	if _fuse_left <= 0.0:
		_burst()


func _light() -> void:
	_is_lit = true
	_fuse_left = fuse_time
	Sounds.play_at(Sounds.FUSE, self, 1.3)
	Shockwave.spawn(self, blast_radius, Color(1.0, 0.1, 0.1, 0.9), 0.12, fuse_time, false)
	var tween := create_tween()
	tween.tween_property(model, "scale", _normal_scale * 1.55, fuse_time).set_trans(Tween.TRANS_BOUNCE)


func _burst() -> void:
	set_physics_process(false)
	Shockwave.spawn(self, blast_radius, SPORES)
	Sounds.play_explosion(self, blast_radius)
	AttackComponent.hurt_area(self, self, global_position + Vector3.UP * 0.5, blast_radius, attack.damage, attack.knockback, attack.target_group)
	GroundZone.spawn_hostile(self, global_position, blast_radius * 0.75, cloud_time, SPORES, ceili(attack.damage * cloud_share))
	health.kill()


func _wants_to_leap(target: Node3D) -> bool:
	return not _is_lit and super(target)
