shader_type canvas_item;
// Preserve the painted objects. Warm mushroom ink; grass openings at bush foot.
uniform bool bush = false;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (bush) {
		vec2 px = UV / TEXTURE_PIXEL_SIZE;
		float h = 1.0 / TEXTURE_PIXEL_SIZE.y;
		float wave = sin(px.x * 0.72) * 1.4 + sin(px.x * 1.71 + 0.8) * 1.0 + sin(px.x * 0.22) * 1.8;
		float foot = h - 3.5 - wave;
		c.a *= 1.0 - smoothstep(foot - 1.0, foot + 0.6, px.y);
	} else {
		float dark = 1.0 - smoothstep(0.16, 0.29, dot(c.rgb, vec3(0.30, 0.59, 0.11)));
		c.rgb = mix(c.rgb, vec3(0.35, 0.25, 0.12), dark * 0.85);
		float value = dot(c.rgb, vec3(0.30, 0.59, 0.11));
		c.rgb = mix(vec3(value), c.rgb, 0.88);
	}
	COLOR = c;
}
