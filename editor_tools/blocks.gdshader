shader_type canvas_item;
// Tints blocked cells. Ids: 1 everyone, 2 player only, 3 monsters only.

uniform sampler2D mask : filter_nearest, repeat_disable;
uniform vec2 map_px = vec2(1.0);

void fragment() {
	float id = floor(texture(mask, UV).r * 255.0 + 0.5);
	vec3 tint = id == 1.0 ? vec3(1.0, 0.2, 0.22) : (id == 2.0 ? vec3(0.2, 0.5, 1.0) : vec3(0.72, 0.25, 0.95));
	// Diagonal hatching keeps the ground readable underneath.
	vec2 px = UV * map_px;
	float stripe = step(0.5, fract((px.x + (id == 2.0 ? -px.y : px.y)) / 24.0));
	COLOR = vec4(tint, id > 0.5 ? 0.34 + stripe * 0.2 : 0.0);
}
