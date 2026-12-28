shader_type canvas_item;
// Everything on the screen that makes it feel fast: motion blur, speed lines, dark edges
// and a red flash when hurt. The place around the player stays sharp.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
// How far the picture moved during one shot, as a share of the screen.
uniform vec2 pan = vec2(0.0);
// Blur away from the middle, for speed.
uniform float rush = 0.0;
uniform float lines = 0.0;
uniform float hurt = 0.0;
// Splits the colors at the edges.
uniform float split = 0.0;
uniform vec2 focus = vec2(0.5);
uniform float vignette = 0.35;

const int SAMPLES = 12;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 from_middle = uv - vec2(0.5);
	float edge = length(from_middle * vec2(aspect, 1.0) / vec2(1.3, 1.0));
	// The player keeps sharp outlines.
	float sharp = 1.0 - smoothstep(0.1, 0.34, length((uv - focus) * vec2(aspect, 1.0)));
	vec2 way = from_middle * rush * smoothstep(0.12, 0.75, edge) + pan * (1.0 - sharp * 0.85);
	way *= 1.0 - sharp * 0.6;

	// A different start for every pixel hides the steps between the samples.
	float start = hash(FRAGCOORD.xy) - 0.5;
	vec3 color = vec3(0.0);
	for (int i = 0; i < SAMPLES; i++) {
		float t = (float(i) + 0.5 + start) / float(SAMPLES) - 0.5;
		color += texture(screen, uv - way * t).rgb;
	}
	color /= float(SAMPLES);

	vec2 shift = from_middle * edge * split;
	color.r = mix(color.r, texture(screen, uv - shift).r, clamp(split * 40.0, 0.0, 0.75));
	color.b = mix(color.b, texture(screen, uv + shift).b, clamp(split * 40.0, 0.0, 0.75));

	// Thin streaks that rush past at the edges.
	float angle = atan(from_middle.y, from_middle.x * aspect);
	float slot = floor(angle * 38.0);
	float beat = floor(TIME * 22.0);
	float streak = step(0.86, hash(vec2(slot, beat)));
	float middle = 1.0 - abs(fract(angle * 38.0) - 0.5) * 2.0;
	float reach = 0.52 + 0.3 * hash(vec2(slot, beat + 7.0));
	color += vec3(0.75, 0.9, 1.0) * streak * middle * smoothstep(reach, reach + 0.3, edge) * lines * 0.32;

	// A bit more punch: contrast, color and dark edges.
	color = mix(vec3(dot(color, vec3(0.299, 0.587, 0.114))), color, 1.1);
	color = mix(color, color * color * (3.0 - 2.0 * color), 0.18);
	float dark = smoothstep(0.42, 1.0, edge);
	color *= 1.0 - dark * (vignette + rush * 1.2);
	color = mix(color, vec3(0.75, 0.04, 0.06), smoothstep(0.3, 0.95, edge) * hurt * 0.65);
	COLOR = vec4(color, 1.0);
}
