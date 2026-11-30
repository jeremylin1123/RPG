shader_type canvas_item;
// Blends dirt and empty ground over the grass tiles from a per-cell material mask.
// Mask texels hold material ids: 0 empty, 1 grass, 2 dirt.

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform sampler2D dirt_tex : filter_linear, repeat_enable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
uniform vec2 map_px = vec2(1920.0, 1152.0);
uniform vec4 void_color : source_color = vec4(0.085, 0.145, 0.15, 1.0);

vec4 weights(float t) {
	float s = 1.0 - t;
	return vec4(s * s * s, 3.0 * t * t * t - 6.0 * t * t + 4.0, 3.0 * s * s * s - 6.0 * s * s + 4.0, t * t * t) / 6.0;
}

// Cubic B-spline over the 4x4 neighbourhood: x = dirt coverage, y = land coverage.
vec2 coverage(vec2 px) {
	ivec2 size = textureSize(mask, 0);
	vec2 cell = px / map_px * vec2(size) - 0.5;
	ivec2 base = ivec2(floor(cell));
	vec2 f = fract(cell);
	vec4 wx = weights(f.x);
	vec4 wy = weights(f.y);
	vec2 total = vec2(0.0);
	for (int j = 0; j < 4; j++) {
		for (int i = 0; i < 4; i++) {
			ivec2 at = clamp(base + ivec2(i - 1, j - 1), ivec2(0), size - 1);
			float id = floor(texelFetch(mask, at, 0).r * 255.0 + 0.5);
			total += wx[i] * wy[j] * vec2(id == 2.0 ? 1.0 : 0.0, id > 0.5 ? 1.0 : 0.0);
		}
	}
	return total;
}

void fragment() {
	vec2 px = UV * map_px;
	vec3 broad = texture(noise_tex, px / 620.0).rgb - 0.5;
	vec3 mid = texture(noise_tex, px / 230.0).rgb - 0.5;
	// Stretched grain reads as upright grass blades along the border.
	float blades = texture(noise_tex, px / vec2(150.0, 420.0)).b - 0.5;
	vec2 c = coverage(px + mid.rg * 16.0 + broad.rg * 10.0);
	float d = c.x + blades * 0.24 * smoothstep(0.02, 0.35, c.x) * (1.0 - smoothstep(0.65, 1.0, c.x));
	float dirt = smoothstep(0.45, 0.53, d);
	vec3 soil = texture(dirt_tex, px / 512.0).rgb;
	soil *= 1.0 + broad.r * 0.10;
	float rim = 1.0 - smoothstep(0.50, 0.78 + mid.g * 0.16, d);
	soil = mix(soil, soil * vec3(0.87, 0.79, 0.63), rim * 0.75);
	float line = smoothstep(0.43, 0.48, d) * (1.0 - smoothstep(0.50, 0.57, d));
	soil = mix(soil, vec3(0.47, 0.42, 0.15), line * 0.5);
	float shade = smoothstep(0.20, 0.46, d) * 0.16;
	vec4 result = vec4(mix(vec3(0.33, 0.33, 0.08), soil, dirt), max(shade, dirt));
	float hole = 1.0 - smoothstep(0.44, 0.54, c.y + blades * 0.2);
	COLOR = mix(result, void_color, hole);
}
