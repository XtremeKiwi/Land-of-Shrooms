class_name Bluebell
extends RangedMob
## A flower that rings its bell to heal the other enemies, and throws dewdrops from a distance.
## A line of light shows who is being healed: defeat the bluebell first.

const LIGHT := Color(0.5, 0.75, 1.0)

@onready var aura: HealAuraComponent = $HealAuraComponent
@onready var _bell: Node3D = $Model/Rig/Body/CapJoint/Bell


func _ready() -> void:
	super()
	aura.healed.connect(_ring)


func _ring(targets: Array[Node3D]) -> void:
	Sounds.play_at(Sounds.SPARKLE, self, 0.8)
	Shockwave.spawn(self, aura.radius, LIGHT, 0.12, 0.6)
	for target in targets:
		if target != self:
			Rope.flash(self, global_position + Vector3.UP * 1.2, target.global_position + Vector3.UP * 0.6, LIGHT, 0.35)
	var tween := create_tween()
	for angle: float in [0.55, -0.45, 0.3, 0.0]:
		tween.tween_property(_bell, "rotation:z", angle, 0.13).set_trans(Tween.TRANS_SINE)
