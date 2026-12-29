class_name ModelMerger
extends RefCounted
## Makes models cheap to draw. In the editor a creature consists of dozens of simple shapes that are
## easy to change. In the game, all shapes that always move together are joined into one mesh.
## Every model is joined only once, and then shared by all of its copies.

const SHADER := preload("res://resources/materials/model.gdshader")
## Shapes in this group stay on their own, because a script changes them.
const KEEP_GROUP := &"keep_separate"

## By scene and parent node.
static var _meshes: Dictionary[StringName, ArrayMesh] = {}
static var _material: ShaderMaterial = null


## Call it for NOTIFICATION_SCENE_INSTANTIATED. That is before any script looks for its nodes.
static func merge(root: Node) -> void:
	if root.scene_file_path:
		_merge_below(root, root)


static func _merge_below(root: Node, parent: Node) -> void:
	var parts: Array[MeshInstance3D] = []
	for child in parent.get_children():
		if child.get_child_count() > 0:
			_merge_below(root, child)
		elif _can_merge(child):
			parts.append(child)
	if parts.size() < 2:
		return
	var key := StringName("%s:%s" % [root.scene_file_path, root.get_path_to(parent)])
	if not _meshes.has(key):
		_meshes[key] = _join(parts)
	var merged := MeshInstance3D.new()
	merged.name = &"Merged"
	merged.mesh = _meshes[key]
	parent.add_child(merged)
	for part in parts:
		part.free()


static func _can_merge(node: Node) -> bool:
	if node is not MeshInstance3D or node.get_script() or node.is_in_group(KEEP_GROUP) or node.unique_name_in_owner:
		return false
	var part: MeshInstance3D = node
	if part.mesh == null or part.mesh.get_surface_count() != 1 or not part.visible or part.transform.basis.determinant() <= 0.0:
		return false
	if part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or part.material_overlay or part.transparency > 0.0:
		return false
	var look := part.get_active_material(0) as StandardMaterial3D
	return look != null and look.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and look.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL \
		and look.albedo_texture == null and (not look.emission_enabled or look.emission.is_equal_approx(look.albedo_color))


static func _join(parts: Array[MeshInstance3D]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	for part in parts:
		var look := part.get_active_material(0) as StandardMaterial3D
		var source := part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
		var colors := PackedColorArray()
		colors.resize(points.size())
		colors.fill(Color(look.albedo_color, look.metallic))
		var looks := PackedVector2Array()
		looks.resize(points.size())
		looks.fill(Vector2(look.emission_energy_multiplier if look.emission_enabled else 0.0, look.roughness))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = part.transform * points
		# Stretched shapes need this, or they would be lit from the wrong side.
		arrays[Mesh.ARRAY_NORMAL] = Transform3D(part.transform.basis.inverse().transposed(), Vector3.ZERO) * normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = looks
		arrays[Mesh.ARRAY_INDEX] = source[Mesh.ARRAY_INDEX]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tool.append_from(mesh, 0, Transform3D.IDENTITY)
	tool.set_material(_get_material())
	return tool.commit()


static func _get_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material
