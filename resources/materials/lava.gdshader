shader_type spatial;
render_mode cull_disabled, shadows_disabled;

// Slow lava: plates of dark crust that float on glowing rock and never stop moving.
// UV is in meters, x across and y along the way it flows. UV2.x is how far it is to the edge.
uniform vec3 hot : source_color = vec3(1.0, 0.62, 0.16);
uniform vec3 warm : source_color = vec3(0.95, 0.2, 0.03);
uniform vec3 crust : source_color = vec3(0.09, 0.055, 0.06);
// Meters per second.
uniform float speed = 0.55;
// 0 is glowing all over, 1 is mostly crust.
uniform float crusty = 0.6;
uniform float brightness = 1.7;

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

// x is how far the nearest crack is, y a random number for the plate.
vec2 plates(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float nearest = 8.0;
	float second = 8.0;
	float number = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 other = vec2(float(x), float(y));
			vec2 random = hash2(cell + other);
			// Every plate drifts around a little.
			vec2 spot = other + 0.5 + 0.38 * sin(TIME * 0.5 + random * 6.28);
			float away = distance(spot, f);
			if (away < nearest) {
				second = nearest;
				nearest = away;
				number = random.x;
			} else if (away < second) {
				second = away;
			}
		}
	}
	return vec2(second - nearest, number);
}

void fragment() {
	// The middle flows faster than the edges, but every spot has to keep up, so it only sways.
	vec2 p = vec2(UV.x, UV.y - mod(TIME * speed, 512.0));
	vec2 bent = p + (vec2(noise(p * 0.9 + TIME * 0.12), noise(p.yx * 0.9 - TIME * 0.1)) - 0.5) * 0.8;
	vec2 plate = plates(bent * 0.85);
	float small = noise(bent * 5.0);
	float edge = smoothstep(0.75, 0.0, UV2.x);
	// Some plates are still thin and glow through. Close to the edge everything has cooled down.
	float cover = clamp(crusty + (plate.y - 0.5) * 0.7 + edge * 0.45, 0.0, 1.0);
	float solid = smoothstep(0.02, 0.22, plate.x + (small - 0.5) * 0.12) * cover;
	float heat = 1.0 - solid;
	float pulse = 0.88 + 0.12 * sin(TIME * 0.8 + p.y * 0.6);
	vec3 glow = mix(warm, hot, smoothstep(0.45, 1.0, heat * (0.75 + small * 0.4)));
	ALBEDO = mix(glow * 0.4, crust * (0.6 + small * 0.8), solid);
	ROUGHNESS = 0.9;
	EMISSION = glow * pow(heat, 1.9) * brightness * pulse * (1.0 - edge * 0.45);
}
