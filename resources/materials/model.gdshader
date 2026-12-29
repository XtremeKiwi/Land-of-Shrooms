shader_type spatial;

// For models that ModelMerger has joined. What used to be in many materials is in the points:
// COLOR is the color, and its alpha how metallic it is. UV.x is how much it shines by itself, UV.y the roughness.

vec3 to_linear(vec3 color) {
	return mix(pow((color + vec3(0.055)) / 1.055, vec3(2.4)), color / 12.92, lessThan(color, vec3(0.04045)));
}

void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = to_linear(COLOR.rgb);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	METALLIC = COLOR.a;
	ROUGHNESS = UV.y;
	EMISSION = COLOR.rgb * UV.x;
}
