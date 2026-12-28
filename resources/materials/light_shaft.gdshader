shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// A beam of light in dusty air: strongest at the top, soft at its edges, with slow streaks.
uniform vec3 color : source_color = vec3(0.6, 0.82, 1.0);
uniform float strength = 0.1;

void fragment() {
	// Where the surface is seen from the side, the beam ends.
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float streaks = 0.75 + 0.25 * sin(UV.x * 50.0 + sin(TIME * 0.23) * 3.0) * sin(UV.x * 31.0 - TIME * 0.31);
	float fall = smoothstep(1.0, 0.25, UV.y);
	// Nothing right in front of the camera.
	float near = smoothstep(1.0, 5.0, -VERTEX.z);
	ALBEDO = color * strength * edge * streaks * fall * near;
}
