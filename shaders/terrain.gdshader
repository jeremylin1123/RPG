shader_type canvas_item;
// Blends painted ground over the grass tiles from a per-cell material mask.
// Mask texels hold material ids: 0 empty, 1 grass, 2 dirt, 3 sand, 4 water.

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform sampler2D dirt_tex : filter_linear, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec2 map_px = vec2(1920.0, 1152.0);
uniform vec4 void_color : source_color = vec4(0.085, 0.145, 0.15, 1.0);

vec4 weights(float t) {
	float s = 1.0 - t;
	return vec4(s * s * s, 3.0 * t * t * t - 6.0 * t * t + 4.0, 3.0 * s * s * s - 6.0 * s * s + 4.0, t * t * t) / 6.0;
}

float id_at(ivec2 at, ivec2 size) {
	return floor(texelFetch(mask, clamp(at, ivec2(0), size - 1), 0).r * 255.0 + 0.5);
}

// Cubic B-spline over the 4x4 neighbourhood: dirt, land (not empty), sand, water.
vec4 coverage(vec2 px) {
	ivec2 size = textureSize(mask, 0);
	vec2 cell = px / map_px * vec2(size) - 0.5;
	ivec2 base = ivec2(floor(cell));
	vec2 f = fract(cell);
	vec4 wx = weights(f.x);
	vec4 wy = weights(f.y);
	vec4 total = vec4(0.0);
	for (int j = 0; j < 4; j++) {
		for (int i = 0; i < 4; i++) {
			float id = id_at(base + ivec2(i - 1, j - 1), size);
			total += wx[i] * wy[j] * vec4(id == 2.0 ? 1.0 : 0.0, id > 0.5 ? 1.0 : 0.0, id == 3.0 ? 1.0 : 0.0, id == 4.0 ? 1.0 : 0.0);
		}
	}
	return total;
}

// Share of water within a wide ring: 0.5 at a straight shore, 1 in open water.
float openness(vec2 px) {
	ivec2 size = textureSize(mask, 0);
	float total = 0.0;
	for (int i = 0; i < 24; i++) {
		float angle = float(i) * 2.3999632;
		float reach = 26.0 + 178.0 * sqrt((float(i) + 0.5) / 24.0);
		vec2 at = (px + vec2(cos(angle), sin(angle)) * reach) / map_px * vec2(size);
		vec2 c = at - 0.5;
		ivec2 b = ivec2(floor(c));
		vec2 f = fract(c);
		float w00 = id_at(b, size) == 4.0 ? 1.0 : 0.0;
		float w10 = id_at(b + ivec2(1, 0), size) == 4.0 ? 1.0 : 0.0;
		float w01 = id_at(b + ivec2(0, 1), size) == 4.0 ? 1.0 : 0.0;
		float w11 = id_at(b + ivec2(1, 1), size) == 4.0 ? 1.0 : 0.0;
		total += mix(mix(w00, w10, f.x), mix(w01, w11, f.x), f.y);
	}
	return total / 24.0;
}

vec3 sea(vec2 px, float cover) {
	float open = openness(px);
	float depth = smoothstep(0.45, 1.0, open);
	float t = TIME;
	vec3 slow = texture(noise_tex, px / 760.0 + vec2(t * 0.006, -t * 0.004)).rgb - 0.5;
	vec3 swell = texture(noise_tex, vec2(px.x / 520.0 + slow.r * 0.12, px.y / 230.0 + t * 0.016)).rgb - 0.5;
	vec3 color = mix(vec3(0.50, 0.80, 0.74), vec3(0.24, 0.62, 0.70), smoothstep(0.0, 0.55, depth));
	color = mix(color, vec3(0.13, 0.43, 0.60), smoothstep(0.4, 1.0, depth));
	// Broad painted strokes, then thin glints where two drifting patterns meet.
	color *= 1.0 + swell.r * 0.16 + slow.g * 0.10;
	float a = texture(noise_tex, vec2(px.x / 300.0 + t * 0.018, px.y / 120.0)).r;
	float b = texture(noise_tex, vec2(px.x / 260.0 - t * 0.014, px.y / 105.0 + 0.37)).g;
	float glint = smoothstep(0.055, 0.0, abs(a - b)) * smoothstep(0.35, 0.75, slow.b + 0.55);
	color += vec3(0.55, 0.62, 0.55) * glint * 0.30;
	// Foam hugging the land, and a second line rolling in.
	float edge = cover + swell.g * 0.16;
	float foam = smoothstep(0.50, 0.56, edge) * (1.0 - smoothstep(0.62, 0.80 + 0.06 * sin(t * 1.4 + px.x * 0.01), edge));
	float phase = fract(t * 0.10 + slow.g * 0.35);
	float ring = mix(0.86, 0.56, phase);
	float roll = smoothstep(0.035, 0.0, abs(open + swell.r * 0.05 - ring)) * sin(phase * PI) * step(0.02, depth + 0.3);
	roll *= smoothstep(0.35, 0.6, texture(noise_tex, px / 180.0 + t * 0.01).b);
	return mix(color, vec3(0.95, 0.99, 0.96), clamp(foam * 0.85 + roll * 0.55, 0.0, 1.0));
}

void fragment() {
	vec2 px = UV * map_px;
	vec3 broad = texture(noise_tex, px / 620.0).rgb - 0.5;
	vec3 mid = texture(noise_tex, px / 230.0).rgb - 0.5;
	// Stretched grain reads as upright grass blades along the border.
	float blades = texture(noise_tex, px / vec2(150.0, 420.0)).b - 0.5;
	vec4 c = coverage(px + mid.rg * 16.0 + broad.rg * 10.0);
	vec3 soil_base = texture(dirt_tex, px / 512.0).rgb * (1.0 + broad.r * 0.10);

	// Sand lies under dirt and stretches under the water's edge.
	float sand_cover = c.z + c.w;
	float s = sand_cover + blades * 0.20 * smoothstep(0.02, 0.35, sand_cover) * (1.0 - smoothstep(0.65, 1.0, sand_cover));
	float sand = smoothstep(0.43, 0.55, s);
	vec3 grey = vec3(dot(soil_base, vec3(0.3, 0.59, 0.11)));
	vec3 sand_color = mix(grey, soil_base, 0.42) * vec3(1.17, 1.16, 1.12);
	sand_color *= 1.0 + mid.b * 0.05;
	sand_color = mix(sand_color, sand_color * vec3(0.90, 0.86, 0.72), (1.0 - smoothstep(0.5, 0.8, s)) * 0.7);
	// Damp sand beside the sea.
	sand_color *= mix(vec3(1.0), vec3(0.80, 0.76, 0.70), smoothstep(0.10, 0.42, c.w));
	vec4 result = vec4(mix(vec3(0.33, 0.33, 0.08), sand_color, sand), max(smoothstep(0.22, 0.45, s) * 0.12, sand));

	float d = c.x + blades * 0.24 * smoothstep(0.02, 0.35, c.x) * (1.0 - smoothstep(0.65, 1.0, c.x));
	float dirt = smoothstep(0.45, 0.53, d);
	float rim = 1.0 - smoothstep(0.50, 0.78 + mid.g * 0.16, d);
	vec3 soil = mix(soil_base, soil_base * vec3(0.87, 0.79, 0.63), rim * 0.75);
	float line = smoothstep(0.43, 0.48, d) * (1.0 - smoothstep(0.50, 0.57, d));
	soil = mix(soil, vec3(0.47, 0.42, 0.15), line * 0.5 * (1.0 - sand));
	float shade = smoothstep(0.20, 0.46, d) * 0.16;
	vec4 road = vec4(mix(vec3(0.33, 0.33, 0.08), soil, dirt), max(shade, dirt));
	float alpha = road.a + result.a * (1.0 - road.a);
	result = vec4((road.rgb * road.a + result.rgb * result.a * (1.0 - road.a)) / max(alpha, 0.001), alpha);

	if (c.w > 0.40) {
		float wet = smoothstep(0.47, 0.52, c.w + mid.g * 0.05);
		result = mix(result, vec4(sea(px, c.w), 1.0), wet);
	}
	float hole = 1.0 - smoothstep(0.44, 0.54, c.y + blades * 0.2);
	COLOR = mix(result, void_color, hole);
}
