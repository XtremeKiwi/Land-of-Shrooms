shader_type spatial;

// Black stone that has cracked in the heat, ash in the hollows, dark moss, and here and there
// a crack that still glows. Paths of light ash lead from the doors to the middle.
// Has the same settings as the forest floor.
uniform vec3 moss : source_color = vec3(0.3, 0.2, 0.34);
uniform vec3 dark_moss : source_color = vec3(0.16, 0.12, 0.2);
uniform vec3 stone : source_color = vec3(0.235, 0.215, 0.255);
uniform vec3 dirt : source_color = vec3(0.4, 0.36, 0.37);
// 1 for every side with a door: up (-z), right (+x), down (+z), left (-x).
uniform vec4 doors = vec4(0.0);
uniform float path_width = 1.5;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// x is how far the nearest crack is, y a random number for the slab.
vec2 slabs(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float nearest = 8.0;
	float second = 8.0;
	float number = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 other = vec2(float(x), float(y));
			float away = distance(other + hash2(cell + other), f);
			if (away < nearest) {
				second = nearest;
				nearest = away;
				number = hash(cell + other + 3.0);
			} else if (away < second) {
				second = away;
			}
		}
	}
	return vec2(second - nearest, number);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float large = noise(p * 0.2) * 0.65 + noise(p * 0.55 + 7.0) * 0.35;
	float small = noise(p * 3.1);
	vec2 slab = slabs(p * 0.42 + (vec2(noise(p * 0.8), noise(p.yx * 0.8 + 4.0)) - 0.5) * 0.35);
	vec3 rock = stone * (0.72 + slab.y * 0.4) * (0.86 + small * 0.28);
	rock *= smoothstep(0.0, 0.07, slab.x) * 0.6 + 0.4;
	// Moss grows in patches, and first of all in the cracks.
	float green = smoothstep(0.42, 0.62, large + (0.13 - min(slab.x, 0.13)) * 1.6 + (small - 0.5) * 0.12);
	vec3 color = mix(rock, mix(dark_moss, moss, smoothstep(0.35, 0.8, large + small * 0.2)) * (0.8 + small * 0.4), green);

	// The distance to the nearest path. Paths wind a little.
	vec2 bent = p + (vec2(noise(p.yx * 0.25), noise(p * 0.25 + 3.0)) - 0.5) * 2.6;
	float away = length(p) - 1.0;
	away = mix(away, min(away, abs(bent.x) + step(0.0, p.y) * 100.0), doors.x);
	away = mix(away, min(away, abs(bent.y) + step(p.x, 0.0) * 100.0), doors.y);
	away = mix(away, min(away, abs(bent.x) + step(p.y, 0.0) * 100.0), doors.z);
	away = mix(away, min(away, abs(bent.y) + step(0.0, p.x) * 100.0), doors.w);
	float worn = 1.0 - smoothstep(path_width * 0.5, path_width, away + (small - 0.5) * 0.9);
	float gravel = noise(p * 7.0) * 0.5 + noise(p * 13.0) * 0.5;
	color = mix(color, dirt * (0.6 + gravel * 0.7), worn * 0.8);

	// Deep below some of the cracks there is still fire.
	float fire = smoothstep(0.62, 0.8, noise(p * 0.16 + 60.0)) * 0.6 * (1.0 - worn);
	float glow = (1.0 - smoothstep(0.0, 0.035, slab.x + (small - 0.5) * 0.02)) * fire;
	glow *= 0.75 + 0.25 * sin(TIME * 0.9 + p.x * 0.4 + p.y * 0.3);
	ALBEDO = color;
	EMISSION = vec3(0.75, 0.12, 0.02) * glow;
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
}
