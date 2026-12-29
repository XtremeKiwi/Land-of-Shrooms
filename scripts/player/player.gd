class_name Player
extends CharacterBody3D
## The player: turns keyboard and mouse input into calls to its components.
## Every playable character is a scene that inherits player_base.tscn.
## Always faces where the camera looks, so attacks go where you aim.
## WASD/arrows to move, Space to jump, also off walls, Shift to dodge while moving (hold it to sprint),
## left click to attack (hold it to keep attacking), right click for the special ability,
## hold Alt to look around freely, mouse wheel to swap weapons, E to pick up or use something, F to drop, Tab for the stats, P to dance,
## V for the ability of the character.

@export var kind := "Somebody"
@export_multiline var description := ""
@export var advantages: Array[String] = []
@export var weaknesses: Array[String] = []
## Bonuses, or the opposite, that this character starts with. 0.1 means +10 %.
@export var starting_stats: Dictionary[StatsComponent.Stat, float] = {}

## How tall the cap is compared to Inky's, so that passive items sit on it.
@export var cap_size := 1.0
@export var starting_gold := 0

var controls_enabled := true
## Abilities can turn these off for a while.
var can_fight := true
var can_dodge := true

## Whether the key to look around was pressed and nothing suggests that it was let go.
var _wants_to_look_around := false
## True once the mouse has reported that Alt is down, so its reports can be trusted.
static var _is_alt_reported := false

@onready var health: HealthComponent = $HealthComponent
@onready var stats: StatsComponent = $StatsComponent
@onready var wallet: WalletComponent = $WalletComponent
@onready var movement: MovementComponent = $MovementComponent
@onready var jumping: JumpComponent = $JumpComponent
@onready var wall_jumping: WallJumpComponent = $WallJumpComponent
@onready var dodging: DodgeComponent = $DodgeComponent
@onready var items: ItemHolderComponent = $ItemHolderComponent
@onready var interacting: InteractComponent = $InteractComponent
@onready var companions: CompanionHolderComponent = $CompanionHolderComponent
@onready var passives: PassiveHolderComponent = $PassiveHolderComponent
@onready var dancing: DanceComponent = $DanceComponent
@onready var ability: CharacterAbility = Component.find(self, CharacterAbility)
@onready var respawning: RespawnComponent = $RespawnComponent
@onready var camera: FollowCamera = $FollowCamera
@onready var aim_layer: CanvasLayer = $AimLayer
@onready var crosshair: Crosshair = $AimLayer/Crosshair


func _ready() -> void:
	health.died.connect(_on_died)
	for stat in starting_stats:
		stats.add(stat, starting_stats[stat])
	if starting_gold > 0:
		wallet.add(starting_gold)


## Another window can swallow the moment that Alt is let go, for example with Alt+Tab. The game
## would think that it is still held, and the player would never turn with the camera again.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		# Before any script looks for its nodes.
		ModelMerger.merge(self)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_wants_to_look_around = false


## Every movement of the mouse also tells whether Alt is really down.
func _check_looking_around(event: InputEvent) -> void:
	if event.is_action_pressed("orbit_camera"):
		_wants_to_look_around = true
	elif event is InputEventMouseMotion and Input.is_key_pressed(KEY_ALT):
		if event.alt_pressed:
			_is_alt_reported = true
		elif _is_alt_reported:
			_wants_to_look_around = false


func _unhandled_input(event: InputEvent) -> void:
	_check_looking_around(event)
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera.turn(event.relative)
	elif event.is_action_pressed("interact"):
		if not interacting.interact():
			items.pick_up()
	elif event.is_action_pressed("drop_item"):
		items.drop()
	elif event.is_action_pressed("ability"):
		dancing.stop()
		ability.use()
	elif event.is_action_pressed("dance"):
		dancing.toggle()
	elif event.is_action_pressed("swap_weapon"):
		items.swap()
	elif event.is_action_pressed("special_attack") and can_fight and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		items.use_special(get_aim_direction())
	elif event.is_action_pressed("attack"):
		# After switching to another window, the first click only takes the mouse back.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	camera.is_orbiting = controls_enabled and _wants_to_look_around and Input.is_action_pressed("orbit_camera")
	crosshair.visible = not camera.is_turned_away()
	if not controls_enabled:
		movement.move(Vector3.ZERO, false, delta)
		return
	var direction := _get_input_direction()
	if direction or Input.is_action_pressed("attack") or Input.is_action_pressed("special_attack") or not is_on_floor():
		dancing.stop()
	if Input.is_action_just_pressed("jump"):
		jumping.jump()
	if Input.is_action_just_pressed("sprint") and can_dodge and can_fight:
		dodging.dodge(direction)
	movement.face(get_look_direction())
	movement.move(direction, Input.is_action_pressed("sprint"), delta)

	if can_fight and Input.is_action_pressed("attack") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		items.use(get_aim_direction())
	crosshair.is_on_target = _is_target(camera.find_aim().object)


## Stops the player from being controlled, hurt or healed, e.g. when the round ends.
func disable() -> void:
	ability.stop()
	controls_enabled = false
	health.enabled = false
	aim_layer.hide()


## Turns to the camera and dances. Call this after disable().
func celebrate() -> void:
	movement.face(-get_look_direction())
	dancing.start()


## The body stays, because the camera and the weapons still belong to it.
func _on_died() -> void:
	DeathEffect.play(self, movement.model, 1.0, false)


## Moves the player somewhere else, looking in the given direction.
func place(spot: Vector3, direction: Vector3) -> void:
	global_position = spot
	velocity = Vector3.ZERO
	respawning.spawn_position = spot
	camera.look_towards(direction)
	movement.face(direction)
	# Do not glide to the new spot.
	reset_physics_interpolation()
	camera.snap()
	companions.gather()


## The horizontal direction the camera is looking.
func get_look_direction() -> Vector3:
	return camera.get_look_direction()


## The direction from the player to whatever is under the crosshair.
func get_aim_direction() -> Vector3:
	var origin := global_position + Vector3.UP * ProjectileAttackComponent.FIRE_HEIGHT
	var direction := camera.find_aim().point - origin as Vector3
	# Something right in front of the camera would give a wild angle.
	return direction.normalized() if direction.length() > 1.5 else get_look_direction()


func _is_target(object: Object) -> bool:
	return object is Node and Component.find(object, HealthComponent) != null


## The direction the player is walking, or Vector3.ZERO.
func get_move_direction() -> Vector3:
	return _get_input_direction().normalized()


## The pressed direction, relative to where the camera is looking.
func _get_input_direction() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera.get_yaw())
