class_name BlastPot
extends Breakable
## A pot full of explosive spores. When it is hit it hisses for a moment, and then it blows up.
## It hurts everybody close to it, sets off other ones, and breaks boulders and pots.

const COLOR := Color(1.0, 0.5, 0.12)

@export var fuse := 0.4
@export var radius := 3.4
## For enemies, and less for the player and companions.
@export var damage := 65
@export var friendly_damage := 18
@export var knockback := 13.0

@onready var glow: Node3D = $Visual/Glow
@onready var light: OmniLight3D = $Light


func _ready() -> void:
	super()
	collision_layer = Pot.LAYER


func _process(_delta: float) -> void:
	# It breathes, as a warning.
	glow.scale = Vector3.ONE * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.006))


## Swells up before it bursts.
func _break() -> void:
	Sounds.play_at(Sounds.FUSE, self)
	Shockwave.spawn(self, radius, Boss.WARNING_COLOR, 0.12, fuse, false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(visual, "scale", Vector3(1.35, 1.2, 1.35), fuse).set_trans(Tween.TRANS_ELASTIC)
	tween.parallel().tween_property(light, "light_energy", 5.0, fuse)
	tween.tween_callback(_explode)


func _explode() -> void:
	var center := global_position + Vector3.UP * 0.4
	for body in WorldQuery.find_bodies(self, center, radius):
		if body == self:
			continue
		var amount := damage
		if body is Breakable:
			# Whatever it is, it breaks.
			amount = 9999
		elif body.is_in_group(AttackComponent.ALLIES):
			amount = friendly_damage
		AttackComponent.hurt(null, body, amount, knockback, center)
	_throw_shards(12, 0.26, Vector3.UP * 0.4, 2.6)
	Shockwave.spawn_at(self, global_position, radius, COLOR, 0.4)
	Shockwave.spawn_at(self, global_position + Vector3.UP * 0.5, radius * 0.6, Color(1.0, 0.85, 0.4), 0.3)
	FollowCamera.shake_near(self, global_position, 0.7, 20.0)
	Sounds.play_explosion(self, radius)
	_leave_flash()
	queue_free()


## A ball of light that is gone in a moment.
func _leave_flash() -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = ShapeBuilder.ball(16, 8)
	var material := Materials.glowing(Color(COLOR, 0.75), 2.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material_override = material
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_parent().add_child(ball)
	ball.global_position = global_position + Vector3.UP * 0.5
	ball.scale = Vector3.ONE * 0.4
	var tween := ball.create_tween()
	tween.tween_property(ball, "scale", Vector3.ONE * radius * 0.75, 0.14).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.32)
	tween.tween_callback(ball.queue_free)
