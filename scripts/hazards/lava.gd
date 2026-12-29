class_name Lava
extends Node3D
## A river or a pool of lava. It burns the player, who jumps up from the pain: use that to get out.
## Creatures from down here are used to it. Whoever dodges through it in time stays unhurt.
## It lies along a line of points that each have their own width. A single point makes a round pool.

const SHADER := preload("res://resources/materials/lava.gdshader")
const EMBERS := preload("res://scenes/nature/embers.tscn")

## A bit above the ground, so both never flicker through each other.
const SURFACE := 0.06
## Whoever is higher than this above the ground stands on something else, or jumps over it.
const REACH := 0.24
const DAMAGE := 14
const BURN_TIME := 0.5
## Upward speed after touching it.
const HOP := 7.6
const LIGHT_COLOR := Color(1.0, 0.42, 0.14)
## A light for every so many meters.
const LIGHT_DISTANCE := 9.0
const POOL_SIDES := 26

static var _material: ShaderMaterial = null

## In meters, from above.
@export var points := PackedVector2Array([Vector2.ZERO])
## Half the width at each point.
@export var widths := PackedFloat32Array([2.0])

var _area := Rect2()
var _time_to_burn := 0.0
var _player: Node3D = null


static func create(line: PackedVector2Array, half_widths: PackedFloat32Array) -> Lava:
	var lava := Lava.new()
	lava.points = line
	lava.widths = half_widths
	lava._measure()
	return lava


## All lava looks the same.
static func get_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


func _ready() -> void:
	_measure()
	var surface := MeshInstance3D.new()
	surface.mesh = _create_pool() if is_pool() else _create_river()
	surface.position.y = SURFACE
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	_add_lights()
	_add_embers()


func _measure() -> void:
	_area = Rect2(points[0], Vector2.ZERO)
	for point in points:
		_area = _area.expand(point)
	_area = _area.grow(Array(widths).max())


## Whether a spot is in the lava, or closer to its edge than this.
func is_near(spot: Vector2, distance: float) -> bool:
	return _area.grow(distance).has_point(spot) and get_distance(spot) < distance


## All points with half the width there as z.
func get_spots() -> PackedVector3Array:
	var spots := PackedVector3Array()
	for i in points.size():
		spots.append(Vector3(points[i].x, points[i].y, widths[i]))
	return spots


## Whether it is a round pool instead of a river.
func is_pool() -> bool:
	return points.size() == 1


## Spots along all of its edges, less than a meter apart.
func get_bank_spots() -> PackedVector2Array:
	var spots := PackedVector2Array()
	if is_pool():
		var count := roundi(widths[0] * TAU / 0.75)
		for i in count:
			spots.append(points[0] + Vector2.from_angle(TAU * i / count) * (widths[0] + 0.02))
		return spots
	for i in range(1, points.size()):
		var side := (points[i] - points[i - 1]).normalized().orthogonal()
		for share: float in [0.25, 0.75]:
			for way: float in [-1.0, 1.0]:
				spots.append(points[i - 1].lerp(points[i], share) + side * way * (lerpf(widths[i - 1], widths[i], share) + 0.02))
	return spots


## How far a spot is from the edge. Below 0 is in the lava.
func get_distance(spot: Vector2) -> float:
	if is_pool():
		return spot.distance_to(points[0]) - widths[0]
	var nearest := INF
	for i in points.size() - 1:
		var on_line := Geometry2D.get_closest_point_to_segment(spot, points[i], points[i + 1])
		var share := points[i].distance_to(on_line) / maxf(points[i].distance_to(points[i + 1]), 0.01)
		nearest = minf(nearest, spot.distance_to(on_line) - lerpf(widths[i], widths[i + 1], share))
	return nearest


func _physics_process(delta: float) -> void:
	_time_to_burn -= delta
	if _time_to_burn > 0.0:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
		return
	var spot := to_local(_player.global_position)
	if spot.y < REACH and spot.y > -1.0 and is_near(Vector2(spot.x, spot.z), -0.1):
		_burn(_player)


func _burn(body: Node3D) -> void:
	if not AttackComponent.hurt(null, body, DAMAGE, 0.0, body.global_position):
		return
	_time_to_burn = BURN_TIME
	Sounds.play_at(Sounds.BUBBLE, body, 0.6, 3.0)
	Shockwave.spawn_at(self, body.global_position + Vector3.UP * 0.1, 1.5, LIGHT_COLOR)
	if body is CharacterBody3D:
		body.velocity.y = HOP


# --- What it looks like ---

func _create_river() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across: Array[float] = [-1.0, -0.6, 0.0, 0.6, 1.0]
	var along := 0.0
	for i in points.size():
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if i > 0:
			along += points[i].distance_to(points[i - 1])
		for side in across:
			var spot := points[i] + way.orthogonal() * side * widths[i]
			tool.set_uv(Vector2(side * widths[i], along))
			tool.set_uv2(Vector2((1.0 - absf(side)) * widths[i], 0.0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(spot.x, 0.0, spot.y))
	for i in points.size() - 1:
		for k in across.size() - 1:
			var a := i * across.size() + k
			var b := a + across.size()
			for index: int in [a, b, b + 1, a, b + 1, a + 1]:
				tool.add_index(index)
	tool.set_material(get_material())
	return tool.commit()


func _create_pool() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in 3:
		for k in POOL_SIDES:
			var angle := TAU * k / POOL_SIDES
			var size: float = [0.0, 0.7, 1.0][ring] * widths[0]
			var spot := Vector2.from_angle(angle) * size
			if ring == 2:
				# Not perfectly round.
				spot *= 1.0 + 0.05 * sin(angle * 3.0 + points[0].x) + 0.03 * sin(angle * 7.0)
			tool.set_uv(spot + points[0])
			tool.set_uv2(Vector2(widths[0] - size, 0.0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(spot.x + points[0].x, 0.0, spot.y + points[0].y))
	for ring in 2:
		for k in POOL_SIDES:
			var a := ring * POOL_SIDES + k
			var b := ring * POOL_SIDES + (k + 1) % POOL_SIDES
			for index: int in [a, a + POOL_SIDES, b + POOL_SIDES, a, b + POOL_SIDES, b]:
				tool.add_index(index)
	tool.set_material(get_material())
	return tool.commit()


## Without shadows, which keeps them cheap.
func _add_lights() -> void:
	var walked := LIGHT_DISTANCE * 0.5
	for i in points.size():
		if i > 0:
			walked += points[i].distance_to(points[i - 1])
		if walked < LIGHT_DISTANCE and not is_pool():
			continue
		walked = 0.0
		var light := FlickerLight.new()
		light.strength = 0.12
		light.speed = 2.0
		light.light_color = LIGHT_COLOR
		light.light_energy = 2.4
		light.omni_range = 9.5
		light.omni_attenuation = 1.1
		light.position = Vector3(points[i].x, 1.6, points[i].y)
		add_child(light)


func _add_embers() -> void:
	var embers: CPUParticles3D = EMBERS.instantiate()
	var spots := PackedVector3Array()
	var total := 0.0
	for i in points.size():
		total += widths[i] * 2.0
		for side: float in [-0.6, 0.0, 0.6]:
			spots.append(Vector3(points[i].x + side * widths[i], 0.1, points[i].y + side * widths[i] * 0.5))
	embers.emission_points = spots
	embers.amount = clampi(roundi(total * 0.3), 8, 40)
	add_child(embers)
