class_name ShapeBuilder
extends RefCounted
## Joins many primitive shapes into one mesh, so a detailed model is still cheap to draw.

## Shows every triangle as a flat face with a slightly different shade, like cut paper.
var faceted := false
## With faceted on: faces that point up get this color, e.g. moss on a rock. Off when transparent.
var top_color := Color.TRANSPARENT

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


## Adds a copy of a primitive, moved, turned and stretched by the transform.
## Roughness moves the points around, up to that share of the size of the primitive.
func add(primitive: PrimitiveMesh, place: Transform3D, color: Color, roughness := 0.0) -> void:
	var arrays := primitive.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if roughness > 0.0:
		for i in points.size():
			points[i] += _get_bump(points[i], place.origin) * roughness
	add_triangles(points, arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX], place, color)


func add_triangles(points: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array,
		place: Transform3D, color: Color) -> void:
	if faceted:
		_add_faces(points, indices, place, color)
		return
	var first := _vertices.size()
	var normal_basis := place.basis.inverse().transposed()
	for point in points:
		_vertices.append(place * point)
		_colors.append(color)
	for normal in normals:
		_normals.append((normal_basis * normal).normalized())
	for index in indices:
		_indices.append(first + index)


func _add_faces(points: PackedVector3Array, indices: PackedInt32Array, place: Transform3D, color: Color) -> void:
	for i in range(0, indices.size(), 3):
		var a := place * points[indices[i]]
		var b := place * points[indices[i + 1]]
		var c := place * points[indices[i + 2]]
		var normal := (c - a).cross(b - a)
		if normal.length_squared() < 0.0000001:
			continue
		normal = normal.normalized()
		var shade := color
		if top_color.a > 0.0 and normal.y > 0.72:
			shade = top_color
		var change := fposmod(sin(a.dot(Vector3(12.9, 78.2, 37.7)) + b.x * 9.1) * 4375.85, 1.0) * 0.16 - 0.08
		shade = shade.lightened(change) if change > 0.0 else shade.darkened(-change)
		for point: Vector3 in [a, b, c]:
			_indices.append(_vertices.size())
			_vertices.append(point)
			_normals.append(normal)
			_colors.append(shade)


## Adds a round stick from one point to another.
func add_stick(from: Vector3, to: Vector3, start: float, end: float, color: Color, sides := 6) -> void:
	var way := to - from
	var turn := Basis(Quaternion(Vector3.UP, way.normalized()))
	add(cone(end, start, way.length(), sides, 0), Transform3D(turn, (from + to) / 2.0), color)


## The same for equal points, so neighboring triangles stay connected.
func _get_bump(point: Vector3, offset: Vector3) -> Vector3:
	var p := point.snapped(Vector3.ONE * 0.001) + offset
	return Vector3(
		sin(p.x * 5.1 + p.y * 7.3 + p.z * 3.7), sin(p.x * 6.7 + p.y * 3.1 + p.z * 8.3 + 2.0),
		sin(p.x * 4.3 + p.y * 8.9 + p.z * 5.9 + 4.0)) * 0.5


## All points, for making a collision shape.
func get_points() -> PackedVector3Array:
	return _vertices


## Everything added so far as one mesh. With glow above 0 it lights up in its own colors.
## Give it a material to use that instead of the standard one.
func build(glow := 0.0, custom_material: Material = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, custom_material if custom_material else _create_material(glow))
	return mesh


func _create_material(glow: float) -> StandardMaterial3D:
	var material := Materials.vertex_colored()
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = _colors[0]
		material.emission_energy_multiplier = glow
	return material


# --- Primitives to add ---

static func cone(top: float, bottom: float, height: float, sides: int, rings := 1) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = rings
	return mesh


## A ball with a radius of 1.
static func ball(segments: int, rings: int) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh


static func at(spot: Vector3, stretch := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_scale(stretch), spot)
