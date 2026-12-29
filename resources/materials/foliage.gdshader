shader_type spatial;
render_mode cull_disabled;

// Leaves, grass and flowers: moving in the wind,
// and dissolving close to the camera so they never block the view.
uniform float sway = 0.05;
uniform float sway_speed = 1.4;
// Painted models bring a picture. Without one, only the colors of the mesh count.
uniform sampler2D picture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform float fade_start = 3.2;
uniform float fade_end = 1.2;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = TIME * sway_speed + origin.x * 0.7 + origin.z * 0.5 + VERTEX.x * 0.4;
	// The higher above its own ground, the more it moves.
	float amount = sway * min(VERTEX.y, 3.0);
	VERTEX.x += sin(phase) * amount;
	VERTEX.z += cos(phase * 0.8) * amount * 0.6;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.0)) * texture(picture, UV).rgb;
	ROUGHNESS = 0.9;
	BACKLIGHT = ALBEDO * 0.35;
	float near = smoothstep(fade_end, fade_start, -VERTEX.z);
	// A fixed dot pattern looks transparent without the cost of sorting.
	float dots = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (near < dots) {
		discard;
	}
}
