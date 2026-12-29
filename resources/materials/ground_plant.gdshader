shader_type spatial;
render_mode cull_disabled;

// Everything small that grows on the ground: grass, flowers and mushrooms. It moves in the wind,
// bends away from whoever walks through it, and wobbles for a while after they have passed.
// PlantSway tells it who is walking where.
const int MAX_WALKERS = 8;
const int MAX_STEPS = 16;

// How much it moves in the wind, and how much it gives way. Mushrooms are stiffer than grass.
uniform float sway = 0.05;
uniform float sway_speed = 1.4;
uniform float bend = 1.0;
uniform float wobble_speed = 13.0;
// How bright the lights are, for those that light up a room.
uniform float glow = 0.0;
// The same for those with small lights.
uniform float shine = 0.0;
// Painted models bring a picture. Without one, only the colors of the mesh count.
uniform sampler2D picture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
// Where it lights up by itself.
uniform sampler2D lights : source_color, hint_default_black, filter_linear_mipmap;
uniform float fade_start = 3.2;
uniform float fade_end = 1.2;

// Where somebody walks: the position of the feet and how far around them plants give way.
uniform vec4 walkers[MAX_WALKERS];
uniform int walker_count = 0;
// Where somebody stepped a moment ago: the position, and how long ago in seconds.
uniform vec4 steps[MAX_STEPS];
// The direction of every step in x and y, and its strength in z.
uniform vec4 step_ways[MAX_STEPS];
uniform int step_count = 0;

void vertex() {
	mat3 turn = mat3(MODEL_MATRIX);
	float size = length(turn[1]);
	vec3 origin = MODEL_MATRIX[3].xyz;
	float height = min(VERTEX.y * size, 1.6);
	float phase = TIME * sway_speed + origin.x * 0.7 + origin.z * 0.5 + VERTEX.x * 0.4;
	vec2 push = vec2(sin(phase), cos(phase * 0.8) * 0.6) * sway;
	float press = 0.0;

	for (int i = 0; i < walker_count; i++) {
		vec2 away = origin.xz - walkers[i].xz;
		float distance = length(away);
		// Someone who jumps over it does not touch it.
		float near = 1.0 - smoothstep(0.15, walkers[i].w, distance);
		near *= 1.0 - smoothstep(0.5, 1.1, walkers[i].y - origin.y);
		push += away / max(distance, 0.05) * near * 1.2 * bend;
		press = max(press, near);
	}
	for (int i = 0; i < step_count; i++) {
		float age = steps[i].w;
		float near = 1.0 - smoothstep(0.2, 1.3, distance(origin.xz, steps[i].xz));
		// Every plant starts at a slightly different moment.
		float swing = sin(age * wobble_speed - origin.x * 3.0) * exp(-age * 3.2);
		push += step_ways[i].xy * near * swing * step_ways[i].z * 0.55 * bend;
	}

	push *= min(1.0, 1.1 / max(length(push), 0.001));
	// Tilting: the tip moves the most, and gets lower the further it moves.
	float lean = height * (0.45 + 0.55 * clamp(height / 0.5, 0.0, 1.0));
	vec3 moved = vec3(push.x * lean, -height * (min(dot(push, push) * 0.2, 0.5) + press * 0.15 * bend), push.y * lean);
	// From the world back to the plant, which is turned and scaled.
	VERTEX += transpose(turn) * moved / (size * size);
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.0)) * texture(picture, UV).rgb;
	ROUGHNESS = 0.85;
	BACKLIGHT = ALBEDO * 0.35 * (1.0 - step(0.001, glow));
	EMISSION = texture(lights, UV).rgb * max(glow, shine);
	float near = smoothstep(fade_end, fade_start, -VERTEX.z);
	// A fixed dot pattern looks transparent without the cost of sorting.
	float dots = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (near < dots) {
		discard;
	}
}
