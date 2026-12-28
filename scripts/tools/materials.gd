class_name Materials
extends RefCounted
## Creates the simple materials that are used all over the game.


static func plain(color: Color, roughness := 0.85) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


## Lights up in its own color.
static func glowing(color: Color, energy: float) -> StandardMaterial3D:
	var material := plain(color, 1.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## For meshes from a ShapeBuilder, which carry their own colors.
static func vertex_colored(roughness := 0.75) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = roughness
	return material
