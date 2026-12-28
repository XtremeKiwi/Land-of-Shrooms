shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// A soft round glow that always faces the camera.
instance uniform vec4 color : source_color = vec4(0.4, 1.0, 0.8, 1.0);
uniform float strength = 0.16;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float light = pow(clamp(1.0 - away, 0.0, 1.0), 2.0);
	ALBEDO = color.rgb * light * strength * (0.85 + 0.15 * sin(TIME * 0.9 + NODE_POSITION_WORLD.x));
}
