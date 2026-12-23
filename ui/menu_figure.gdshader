shader_type canvas_item;
// A PAINTED FIGURE, from a picture of flat shapes: brush grain, torn soft
// edges, darkness gathering toward the feet, and thin cold light on the edges
// that face `light_dir`. `darken` 0 = a pure black shape.
uniform vec4 rim_color : source_color = vec4(0.72, 0.68, 0.6, 1.0);
uniform vec2 light_dir = vec2(-0.5, -0.85);
uniform float rim = 1.0;
uniform float rim_width = 5.0;        // in picture pixels
uniform float back_rim = 0.3;
uniform float shade = 0.5;
uniform float darken = 1.0;
uniform float gain = 1.0;
uniform float grain = 0.5;
uniform float mute = 0.0;             // 1 = all colour gone (ash)
uniform float ragged = 1.0;

float hash(vec2 v) {
	vec3 a = fract(vec3(v.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
float noise(vec2 v) {
	vec2 i = floor(v);
	vec2 f = fract(v);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
varying vec4 tint;
void vertex() {
	tint = COLOR;     // (inside fragment() COLOR already holds the picture)
}
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 fp = UV / px;
	vec2 uv = UV + (vec2(noise(fp * 0.16), noise(fp * 0.16 + 40.0)) - 0.5) * px * 3.0 * ragged;
	vec4 c = texture(TEXTURE, uv);
	float a = c.a;
	vec2 l = normalize(light_dir) * px;
	float soft = 0.0;
	float back = 0.0;
	for (int i = 1; i <= 4; i++) {
		float d = float(i) / 4.0 * rim_width * 1.8;
		soft += 1.0 - texture(TEXTURE, uv + l * d).a;
		back += 1.0 - texture(TEXTURE, uv - l * d * 0.6).a;
	}
	soft *= 0.25;
	back *= 0.25;
	float hard = 1.0 - texture(TEXTURE, uv + l * rim_width * 0.36).a;
	float n = noise(fp * vec2(0.09, 0.03)) * 0.5 + noise(fp * 0.3) * 0.3 + noise(fp * vec2(0.9, 0.5)) * 0.2;
	vec3 rgb = c.rgb / max(c.a, 0.02);     // (pictures of shapes come premultiplied)
	rgb = mix(rgb, vec3(dot(rgb, vec3(0.3, 0.55, 0.15))), mute);
	rgb *= darken * (1.0 + grain * (n - 0.5) * 2.2);
	rgb *= 1.0 - shade * smoothstep(0.3, 1.0, UV.y);
	rgb += rim_color.rgb * (soft * soft * 0.4 + hard * 0.8) * rim * (0.35 + 1.1 * n) * mix(1.0, 0.4, UV.y);
	rgb += rim_color.rgb * back * back * back_rim * 0.5;
	COLOR = vec4(rgb * gain, a) * tint;
}
