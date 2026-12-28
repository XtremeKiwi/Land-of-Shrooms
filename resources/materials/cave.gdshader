shader_type spatial;
render_mode cull_disabled;

// Rock, crystal and moss: colored by the mesh. How see-through a color is, is how much it shines.
// Dissolves right in front of the camera, so nothing in a narrow cave ever blocks the view.
uniform float shine = 1.6;
// A little light of its own, so rock never disappears in the dark.
uniform vec3 faint_light : source_color = vec3(0.36, 0.46, 0.52);
uniform float sway = 0.0;
uniform float fade_start = 3.4;
uniform float fade_end = 1.4;

void vertex() {
	// Only what hangs or stands loose moves: the further from where it holds on, the more.
	float phase = TIME * 0.9 + VERTEX.x * 0.6 + VERTEX.z * 0.8;
	float amount = sway * min(abs(VERTEX.y), 5.0);
	VERTEX.x += sin(phase) * amount;
	VERTEX.z += cos(phase * 0.7) * amount * 0.6;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.0));
	ROUGHNESS = mix(0.25, 0.92, COLOR.a);
	EMISSION = ALBEDO * ((1.0 - COLOR.a) * shine + faint_light);
	float near = smoothstep(fade_end, fade_start, -VERTEX.z);
	float dots = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (near < dots) {
		discard;
	}
}
