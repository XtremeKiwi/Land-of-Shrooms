class_name LavaFall
extends MeshInstance3D
## Lava that pours down a wall and feeds a river. Its front is towards +z.

const COLUMNS := 6
const ROWS := 9


func setup(width: float, height: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in ROWS:
		var share := r / float(ROWS - 1)
		# Leaves the wall in a bow, and gets wider on its way down.
		var out := 0.35 + sin(minf(share * 1.6, 1.0) * PI * 0.5) * 0.55
		for c in COLUMNS:
			var side := c / float(COLUMNS - 1) * 2.0 - 1.0
			var half := width * lerpf(0.55, 1.0, sqrt(share))
			tool.set_uv(Vector2(side * half, share * height))
			tool.set_uv2(Vector2((1.0 - absf(side)) * half, 0.0))
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(side * half, height * (1.0 - share), out + (1.0 - side * side) * 0.3))
	for r in ROWS - 1:
		for c in COLUMNS - 1:
			var a := r * COLUMNS + c
			for index: int in [a, a + 1, a + COLUMNS + 1, a, a + COLUMNS + 1, a + COLUMNS]:
				tool.add_index(index)
	var material := Lava.get_material().duplicate() as ShaderMaterial
	material.set_shader_parameter("speed", 2.6)
	material.set_shader_parameter("crusty", 0.35)
	tool.set_material(material)
	mesh = tool.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
