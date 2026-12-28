class_name CaveMouth
extends Node3D
## The crooked rock around a door: an uneven opening with a short tunnel that bends into the dark.
## Every one is different, but the same number always gives the same cave.

const STONE := Color(0.4, 0.4, 0.4)
const MOSS := Color(0.27, 0.38, 0.17)
## The opening in the wall behind it. The rock has to cover its edges.
const MAX_HALF_WIDTH := 1.5
const MAX_HEIGHT := 3.4
const TUNNEL_LENGTH := 3.2

var _rng := RandomNumberGenerator.new()
var _glow_material := Materials.glowing(Color.WHITE, 0.9)

@onready var _light: OmniLight3D = $Light


func build(cave_seed: int) -> void:
	_rng.seed = cave_seed
	_build_rock()
	_add_loose_rocks()
	_add_plants()


## Colors the mushrooms and the light from the tunnel, to show where it leads.
func set_color(color: Color) -> void:
	_glow_material.albedo_color = color
	_glow_material.emission = color
	_light.light_color = color


func _build_rock() -> void:
	var count := _rng.randi_range(6, 9)
	var shape := ShapeBuilder.new()
	shape.faceted = true
	var outer := _create_arch(count, 3.0, 3.7, 4.9, 5.7, 0.35)
	var rim := _create_arch(count, 1.7, 2.3, 3.5, 4.3, 1.25)
	var inner := _create_arch(count, 1.2, MAX_HALF_WIDTH - 0.05, 2.6, MAX_HEIGHT - 0.1, 0.6)
	shape.top_color = MOSS
	_connect(shape, outer, rim, STONE)
	_connect(shape, rim, inner, STONE.darkened(0.25))
	shape.top_color = Color.TRANSPARENT
	# The tunnel gets narrower, bends to one side and fades to black.
	var bend := _rng.randf_range(-0.6, 0.6)
	var previous := inner
	for i in range(1, 5):
		var share := i / 4.0
		var ring := PackedVector3Array()
		for point in inner:
			var size := 1.0 - share * 0.3
			ring.append(Vector3(
				point.x * size + bend * share * share + _rng.randf_range(-0.14, 0.14),
				point.y * size + _rng.randf_range(-0.1, 0.1) if point.y > 0.1 else -0.1,
				0.6 - share * (TUNNEL_LENGTH + 0.6)))
		_connect(shape, previous, ring, STONE.darkened(0.25 + share * 0.5))
		previous = ring
	_close_end(shape, previous)
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape.build()
	add_child(mesh)


## Points from the left foot over the top to the right foot, all at uneven distances.
func _create_arch(count: int, min_width: float, max_width: float, min_height: float, max_height: float, depth: float) -> PackedVector3Array:
	var arch := PackedVector3Array()
	for i in count + 1:
		var angle := PI - PI * i / count
		var is_foot := i == 0 or i == count
		if not is_foot:
			angle += _rng.randf_range(-0.12, 0.12)
		arch.append(Vector3(
			cos(angle) * _rng.randf_range(min_width, max_width),
			-0.3 if is_foot else maxf(sin(angle), 0.25) * _rng.randf_range(min_height, max_height),
			depth + _rng.randf_range(-0.2, 0.25)))
	return arch


func _connect(shape: ShapeBuilder, from: PackedVector3Array, to: PackedVector3Array, color: Color) -> void:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in from.size() - 1:
		var first := points.size()
		points.append_array([from[i], from[i + 1], to[i + 1], to[i]])
		indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	shape.add_triangles(points, PackedVector3Array(), indices, Transform3D.IDENTITY, color)


func _close_end(shape: ShapeBuilder, ring: PackedVector3Array) -> void:
	var points := ring.duplicate()
	var indices := PackedInt32Array()
	for i in range(1, ring.size() - 1):
		indices.append_array([0, i, i + 1])
	shape.add_triangles(points, PackedVector3Array(), indices, Transform3D.IDENTITY, Color(0.01, 0.012, 0.015))


func _add_loose_rocks() -> void:
	for i in 9:
		var side := -1.0 if i % 2 else 1.0
		var size := _rng.randf_range(0.25, 0.75)
		var rock := MeshInstance3D.new()
		rock.mesh = NatureShapes.get_mesh(NatureShapes.Kind.ROCK, _rng.randi())
		rock.position = Vector3(side * _rng.randf_range(1.75, 3.6), size * 0.25, _rng.randf_range(0.7, 1.7))
		rock.scale = Vector3(size, size * _rng.randf_range(0.6, 1.0), size)
		rock.rotation = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3))
		add_child(rock)


func _add_plants() -> void:
	for side: float in [-1.0, 1.0]:
		for i in 2:
			var mushrooms := MeshInstance3D.new()
			mushrooms.mesh = NatureShapes.get_mesh(NatureShapes.Kind.GLOW_MUSHROOM, _rng.randi())
			mushrooms.material_override = _glow_material
			mushrooms.position = Vector3(side * _rng.randf_range(1.6, 2.5), 0.0, _rng.randf_range(1.4, 2.0))
			mushrooms.rotation.y = _rng.randf() * TAU
			mushrooms.scale = Vector3.ONE * _rng.randf_range(1.2, 2.2)
			add_child(mushrooms)
	var ivy := MeshInstance3D.new()
	ivy.mesh = NatureShapes.get_mesh(NatureShapes.Kind.IVY, _rng.randi())
	ivy.position = Vector3(_rng.randf_range(-2.4, 2.4), 5.2, 1.0)
	ivy.scale = Vector3(0.6, 0.5, 1.0)
	add_child(ivy)
