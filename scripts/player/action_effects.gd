class_name ActionEffects
extends CanvasLayer
## Turns what the player does and feels into effects: blur and lines for speed, shakes and
## recoil for hits, a red flash for pain, and a tiny stop when a hit really lands.
## It lies above the 3D world and below all texts.

## Seconds that the shutter is open. More is more motion blur.
const SHUTTER := 0.014
const MAXIMUM_PAN := 0.055
const RUSH_BLUR := 0.075
## A hit with at least this share of the target's health stops time for a moment.
const HEAVY_HIT := 0.5
const STOP_TIME := 0.045
const STOP_BREAK := 0.3
## Falling faster than this makes the camera feel the landing, in m/s.
const HARD_LANDING := 9.0

var _hurt := 0.0
var _split := 0.0
var _burst := 0.0
var _last_health := 0
var _fall_speed := 0.0
var _time_to_next_stop := 0.0

@onready var player: Player = get_parent()
@onready var screen: ColorRect = $Screen
@onready var _material: ShaderMaterial = screen.material


func _ready() -> void:
	# After the player, whose components are not ready before.
	await player.ready
	_last_health = player.health.health
	player.health.health_changed.connect(_on_health_changed)
	player.dodging.dodged.connect(func() -> void: _speed_up(1.0))
	player.wall_jumping.jumped.connect(func() -> void: _speed_up(0.55))
	player.items.attacked.connect(_on_attacked)
	var events: CombatEventsComponent = Component.find(player, CombatEventsComponent)
	events.dealt_damage.connect(_on_dealt_damage)
	events.killed.connect(func(_target: Node3D) -> void: player.camera.shake(0.42))


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	_hurt = move_toward(_hurt, 0.0, delta * 2.2)
	_split = move_toward(_split, 0.0, delta * 0.12)
	_burst = move_toward(_burst, 0.0, delta * 3.0)
	_time_to_next_stop -= delta
	var camera := player.camera
	var blur := GameSettings.motion_blur
	var view := deg_to_rad(camera.lens.fov)
	var size := screen.size
	var pan := Vector2(-camera.turn_rate.x / (view * size.x / size.y), camera.turn_rate.y / view) * SHUTTER * blur
	_material.set_shader_parameter("pan", pan.limit_length(MAXIMUM_PAN * maxf(blur, 0.01)))
	_material.set_shader_parameter("rush", (camera.rush + _burst * 1.3) * RUSH_BLUR * blur)
	_material.set_shader_parameter("lines", clampf(camera.rush * 0.75 + _burst, 0.0, 1.0) * minf(blur, 1.0))
	_material.set_shader_parameter("hurt", _hurt)
	_material.set_shader_parameter("split", _split + (_burst * 0.012 + camera.rush * 0.004) * minf(blur, 1.0))
	var middle := player.get_global_transform_interpolated().origin + Vector3.UP * 0.8
	if not camera.lens.is_position_behind(middle):
		_material.set_shader_parameter("focus", camera.lens.unproject_position(middle) / size)


func _physics_process(_delta: float) -> void:
	if player.is_on_floor():
		if _fall_speed > HARD_LANDING:
			var strength := inverse_lerp(HARD_LANDING, 30.0, _fall_speed)
			player.camera.bump(0.0, 0.18 + strength * 0.55)
			player.camera.shake(0.2 + strength * 0.4)
		_fall_speed = 0.0
	else:
		_fall_speed = maxf(-player.velocity.y, 0.0)


func _speed_up(strength: float) -> void:
	_burst = maxf(_burst, strength)
	player.camera.punch(strength)


func _on_health_changed(current: int, maximum: int) -> void:
	var lost := _last_health - current
	_last_health = current
	if lost <= 0:
		return
	var share := float(lost) / maximum
	_hurt = clampf(0.45 + share * 2.5, 0.0, 1.0)
	_split = 0.03
	player.camera.shake(0.5 + share * 2.0)


func _on_attacked(attack: AttackComponent) -> void:
	var weight := clampf(attack.cooldown, 0.1, 1.2) * (1.6 if attack.is_special else 1.0)
	if attack is ProjectileAttackComponent:
		player.camera.bump(0.55 * weight)
	else:
		player.camera.bump(-0.4 * weight, 0.03 * weight)


func _on_dealt_damage(target: Node3D, amount: int) -> void:
	var health: HealthComponent = Component.find(target, HealthComponent)
	var share := float(amount) / health.max_health
	player.camera.shake(clampf(0.12 + share * 0.5, 0.0, 0.45))
	if share >= HEAVY_HIT and _time_to_next_stop <= 0.0:
		_stop_time()


func _stop_time() -> void:
	_time_to_next_stop = STOP_BREAK
	if GameSettings.screen_shake <= 0.0:
		return
	Engine.time_scale = 0.08
	await get_tree().create_timer(STOP_TIME, true, false, true).timeout
	Engine.time_scale = 1.0
