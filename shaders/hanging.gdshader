shader_type canvas_item;
// Leaves are painted in the sprite: only colour integration and leaf-surface shade.
uniform sampler2D host : filter_linear, repeat_disable;
uniform sampler2D item_tex : filter_linear, repeat_disable;
uniform vec2 host_at;
uniform vec2 host_size;
uniform bool host_flip = false;
uniform bool cluster = false;
uniform vec4 local_color : source_color = vec4(0.48, 0.48, 0.18, 1.0);
varying vec2 world_at;

vec4 foliage(vec2 p) {
 vec2 uv = (p - host_at) / host_size;
 if (host_flip) { uv.x = 1.0 - uv.x; }
 vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
 return texture(host, uv) * inside.x * inside.y;
}

void vertex() {
 vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
 VERTEX += sign(UV - 0.5) * 4.0;
 UV = (UV - 0.5) * (1.0 + 8.0 / size) + 0.5;
 world_at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float mask_at(vec2 uv) {
 vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
 return texture(item_tex, uv).a * inside.x * inside.y;
}

void fragment() {
 vec4 c = texture(TEXTURE, UV);
 c.a = mask_at(UV);
 vec4 behind = foliage(world_at);
 vec3 local = mix(local_color.rgb, behind.rgb, behind.a * 0.35);
 float green = smoothstep(0.88, 1.02, c.g / max(c.r, 0.001)) * smoothstep(1.3, 1.8, c.g / max(c.b, 0.001));
 float light = dot(c.rgb, vec3(0.30, 0.59, 0.11));
 float base = dot(local_color.rgb, vec3(0.30, 0.59, 0.11));
 vec3 leaves = local * clamp(light / max(base, 0.08), 0.72, 1.18);
 vec3 rgb = mix(c.rgb, leaves, green * (cluster ? 0.78 : 0.0));
 rgb *= mix(clamp(0.72 + base * 0.43, 0.80, 1.02), 1.0, green);
 rgb = mix(rgb, rgb * mix(vec3(1.0), local * 1.8, 0.20), 0.26);
 // Shadow direction stays world +right/-up regardless of small rotation.
 vec2 offset = vec2(1.5, -0.8);
 vec2 dx = dFdx(world_at), dy = dFdy(world_at);
 float det = dx.x * dy.y - dx.y * dy.x;
 vec2 shift = vec2(dy.y * offset.x - dy.x * offset.y, -dx.y * offset.x + dx.x * offset.y) / max(abs(det), 0.0001) * sign(det);
 vec2 uv_shift = dFdx(UV) * shift.x + dFdy(UV) * shift.y;
 float drop = 0.0;
 for (int i = 0; i < 8; i++) {
  float a = float(i) * 0.7854;
  drop += mask_at(UV - uv_shift + vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE * 1.2);
 }
 drop *= 0.125 * 0.22 * behind.a;
 float alpha = c.a + drop * (1.0 - c.a);
 COLOR = vec4(mix(vec3(0.23, 0.21, 0.08), rgb, c.a / max(alpha, 0.001)), alpha);
}
