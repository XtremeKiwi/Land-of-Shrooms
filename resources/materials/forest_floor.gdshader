shader_type spatial;

// Mossy ground with darker patches, and worn paths from the doors to the middle.
uniform vec3 moss : source_color = vec3(0.2, 0.32, 0.16);
uniform vec3 dark_moss : source_color = vec3(0.11, 0.2, 0.12);
uniform vec3 dirt : source_color = vec3(0.33, 0.25, 0.17);
// 1 for every side with a door: up (-z), right (+x), down (+z), left (-x).
uniform vec4 doors = vec4(0.0);
uniform float path_width = 1.5;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float large = noise(p * 0.22) * 0.65 + noise(p * 0.6 + 7.0) * 0.35;
	float small = noise(p * 3.1);
	vec3 color = mix(dark_moss, moss, smoothstep(0.25, 0.75, large));
	color *= 0.82 + small * 0.36;

	// The distance to the nearest path. Paths wind a little.
	vec2 bent = p + (vec2(noise(p.yx * 0.25), noise(p * 0.25 + 3.0)) - 0.5) * 2.6;
	float away = length(p) - 1.0;
	away = mix(away, min(away, abs(bent.x) + step(0.0, p.y) * 100.0), doors.x);
	away = mix(away, min(away, abs(bent.y) + step(p.x, 0.0) * 100.0), doors.y);
	away = mix(away, min(away, abs(bent.x) + step(p.y, 0.0) * 100.0), doors.z);
	away = mix(away, min(away, abs(bent.y) + step(0.0, p.x) * 100.0), doors.w);
	float worn = 1.0 - smoothstep(path_width * 0.5, path_width, away + (small - 0.5) * 0.9);
	float bare = smoothstep(0.72, 0.85, noise(p * 0.35 + 20.0));
	ALBEDO = mix(color, dirt * (0.8 + small * 0.4), max(worn, bare * 0.7) * 0.85);
	ROUGHNESS = 1.0;
}
