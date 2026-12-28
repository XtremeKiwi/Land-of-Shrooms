shader_type spatial;

// Checkerboard with 2 m tiles, so movement and distances are easy to read.
uniform vec3 color_a : source_color = vec3(0.35, 0.5, 0.36);
uniform vec3 color_b : source_color = vec3(0.4, 0.56, 0.41);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tile = floor((world_pos.xz + 1.0) / 2.0);
	ALBEDO = mix(color_a, color_b, mod(tile.x + tile.y, 2.0));
	ROUGHNESS = 1.0;
}
