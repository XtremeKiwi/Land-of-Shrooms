class_name Silkweaver
extends RangedMob
## A small spider with a big hat. Its silk slows down whoever it hits, and then it pounces on them.

const RING := Color(0.95, 0.95, 1.0)

@export var silk: Status
@export var pounce_distance := 11.0
@export var pounce_pause := 3.0

var _next_pounce := 1.0
var _air_time := 0.0
var _is_pouncing := false

@onready var bite: AttackComponent = $BiteAttackComponent


func _ready() -> void:
	super()
	(attack as ProjectileAttackComponent).fired.connect(func(shot: Projectile) -> void:
		shot.hit.connect(func(target: Node3D) -> void: StatusComponent.give(target, silk, null)))


func _behave(delta: float) -> void:
	if not _is_pouncing:
		super(delta)
		return
	chasing.get_direction()
	_air_time += delta
	movement.move(Vector3.ZERO, false, delta)
	if _air_time > 0.15 and is_on_floor():
		_is_pouncing = false
		movement.stop()
		bite.attack(self, Vector3.FORWARD)
		Shockwave.spawn(self, bite.attack_range, RING)


func _fight(target: Node3D, delta: float) -> void:
	_next_pounce -= delta
	var is_caught := StatusComponent.has_status(target, silk)
	if is_caught and _next_pounce <= 0.0 and is_on_floor() and chasing.distance_to(target) < pounce_distance:
		_next_pounce = pounce_pause
		_is_pouncing = true
		_air_time = 0.0
		LeapComponent.launch(self, target.global_position, 2.2)
		Shockwave.warn(self, target.global_position, bite.attack_range, 0.6)
		return
	super(target, delta)
